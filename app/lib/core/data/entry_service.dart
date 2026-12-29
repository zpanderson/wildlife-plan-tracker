import '../domain/map/logged_site.dart' show LoggedFix;
import '../domain/photos/prepared_photo.dart';
import 'attachment_service.dart';
import 'database.dart';
import 'repositories/census_survey_repository.dart';
import 'repositories/document_repository.dart';
import 'repositories/entry_detail_repository.dart';
import 'repositories/entry_feature_repository.dart';
import 'repositories/harvest_record_repository.dart';
import 'repositories/log_entry_repository.dart';
import 'repositories/nest_box_check_repository.dart';
import 'repositories/photo_repository.dart';

export 'attachment_service.dart' show DocumentChanges;
export 'repositories/entry_detail_repository.dart'
    show DetailChanges, DetailKind;
export 'repositories/photo_repository.dart' show PhotoChanges;

/// What [EntryService.update] did.
typedef EntryUpdate = ({LogEntry entry, bool changed});

/// Saves a log entry with the map features it names (S03-10 AC8; O9, M1,
/// D19), its photos (S03-16 AC3), its receipts and documents (S03-18 AC2)
/// and what was said about the job (S10-1, D84; D10: a service owns a write
/// across repositories), and deletes and restores it with them and with its
/// census survey, lines, harvest record or nest box checks (S03-16 AC13,
/// S03-18 AC7, S07-4 AC6, S17-1, D3, D57, D78).
class EntryService {
  /// [photos], [documents], [surveys], [harvests], [details] and [boxChecks]
  /// default to repositories on [db] that stamp as [entries] does and report
  /// to the same change sink.
  EntryService({
    required this.db,
    required this.entries,
    required this.entryFeatures,
    PhotoRepository? photos,
    DocumentRepository? documents,
    CensusSurveyRepository? surveys,
    HarvestRecordRepository? harvests,
    EntryDetailRepository? details,
    NestBoxCheckRepository? boxChecks,
  }) : boxChecks =
           boxChecks ??
           NestBoxCheckRepository(
             db,
             clock: entries.clock,
             currentUserId: entries.currentUserId,
             changeSink: entries.changeSink,
           ),
       details =
           details ??
           EntryDetailRepository(
             db,
             clock: entries.clock,
             currentUserId: entries.currentUserId,
             changeSink: entries.changeSink,
           ),
       surveys =
           surveys ??
           CensusSurveyRepository(
             db,
             clock: entries.clock,
             currentUserId: entries.currentUserId,
             changeSink: entries.changeSink,
           ),
       harvests =
           harvests ??
           HarvestRecordRepository(
             db,
             clock: entries.clock,
             currentUserId: entries.currentUserId,
             changeSink: entries.changeSink,
           ),
       photos =
           photos ??
           PhotoRepository(
             db,
             clock: entries.clock,
             currentUserId: entries.currentUserId,
             changeSink: entries.changeSink,
           ),
       documents =
           documents ??
           DocumentRepository(
             db,
             clock: entries.clock,
             currentUserId: entries.currentUserId,
             changeSink: entries.changeSink,
           );

  final AppDatabase db;
  final LogEntryRepository entries;
  final EntryFeatureRepository entryFeatures;
  final PhotoRepository photos;
  final DocumentRepository documents;
  final CensusSurveyRepository surveys;
  final HarvestRecordRepository harvests;
  final EntryDetailRepository details;
  final NestBoxCheckRepository boxChecks;

  /// Stores a new entry from [fields], then links it to [featureIds] and
  /// stores its [newPhotos] (with the captions and settings in
  /// [photoChanges]) and its answers ([detailChanges]), in one transaction.
  /// When any fails its checks ([LogEntryRepository.add],
  /// [EntryFeatureRepository.setFeatures], [PhotoRepository.addAll],
  /// [EntryDetailRepository.applyChanges]), it throws their error and
  /// nothing is written.
  ///
  /// [loggedPosition] is where the phone was, stored with the entry in the
  /// same transaction (S03-19 AC2).
  Future<LogEntry> add(
    EntryFields fields, {
    Iterable<String> featureIds = const [],
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
    LoggedFix? loggedPosition,
  }) => db.transaction(() async {
    final entry = loggedPosition == null
        ? await entries.add(fields)
        : await entries.addLogged(fields, loggedPosition);
    final ids = featureIds.toSet();
    if (ids.isNotEmpty) await entryFeatures.setFeatures(entry.id, ids);
    final List<PreparedPhoto> added = photoChanges.added;
    if (added.isNotEmpty) {
      await photos.addAll(
        added,
        entryId: entry.id,
        captions: photoChanges.captions,
        includeInReport: photoChanges.includeInReport,
      );
    }
    await documents.addAttached(
      documentChanges.added,
      propertyId: entry.propertyId,
      entryId: entry.id,
    );
    await details.applyChanges(entry.id, detailChanges);
    return entry;
  });

  /// Updates entry [id] from [fields], makes its live links exactly
  /// [featureIds], and applies [photoChanges], [documentChanges] and
  /// [detailChanges], in one transaction. Returns the entry and whether
  /// anything changed: its fields (it was stamped), its links, its photos,
  /// its documents or its answers. Links and answers are recorded in
  /// `changes` by their own rows; a change of those or of photos alone
  /// leaves the entry's `updated_at` as it was (S03-7 AC5, S03-16 AC4,
  /// S10-1, Q71).
  Future<EntryUpdate> update(
    String id,
    EntryFields fields, {
    required Iterable<String> featureIds,
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
  }) => db.transaction(() async {
    final before = await entries.getEntry(id);
    final entry = await entries.update(id, fields);
    final wanted = featureIds.toSet();
    final linked = (await entryFeatures.featureIdsFor(id)).toSet();
    final linksChanged =
        wanted.length != linked.length || !wanted.containsAll(linked);
    if (linksChanged) await entryFeatures.setFeatures(id, wanted);
    await photos.applyChanges(photoChanges, entryId: id);
    await documents.applyChanges(
      documentChanges,
      propertyId: entry.propertyId,
      entryId: id,
    );
    final detailsChanged = await details.applyChanges(id, detailChanges);
    final entryChanged =
        before == null || !entry.updatedAt.isAtSameMomentAs(before.updatedAt);
    return (
      entry: entry,
      changed:
          entryChanged ||
          linksChanged ||
          !photoChanges.isEmpty ||
          !documentChanges.isEmpty ||
          detailsChanged,
    );
  });

  /// Makes entry [id]'s amount [amount], and nothing else: "Update amount"
  /// on the Entry screen (S13-1). Its places and that its amount is them
  /// stay as they are. Refused as [LogEntryRepository.update] refuses.
  Future<LogEntry> updateAmount(String id, double amount) =>
      db.transaction(() async {
        final entry = await entries.getEntry(id);
        if (entry == null) throw StateError('No entry $id');
        return entries.update(id, EntryFields.of(entry, amount: amount));
      });

  /// Marks entry [id] deleted with its photos, receipts and documents, its
  /// details, and its census survey with its live lines, its harvest record
  /// or its nest box checks, all with the same `deleted_at`, in one
  /// transaction (S03-16 AC13, S07-4 AC6, S10-1, S17-1, Q63, D3). Their
  /// files stay (S03-15 AC10). Returns the delete, for [restore], or null
  /// when the entry is already deleted or doesn't exist.
  Future<EntryDeletion?> softDelete(String id) => db.transaction(() async {
    final deletion = await entries.softDelete(id);
    if (deletion != null) {
      await photos.softDeleteForEntry(id, deletion.deletedAt);
      await documents.softDeleteForEntry(id, deletion.deletedAt);
      await surveys.softDeleteForEntry(id, deletion.deletedAt);
      await harvests.softDeleteForEntry(id, deletion.deletedAt);
      await details.softDeleteForEntry(id, deletion.deletedAt);
      await boxChecks.softDeleteForEntry(id, deletion.deletedAt);
    }
    return deletion;
  });

  /// Undoes [deletion] ("Undo" after "Entry deleted"): the entry, and the
  /// rows deleted with it, come back (D3): exactly those that share its
  /// `deleted_at`, so a line undone earlier stays deleted (S07-4 AC6).
  /// Returns false, writing nothing, when the entry isn't deleted by that
  /// delete any more.
  Future<bool> restore(EntryDeletion deletion) => db.transaction(() async {
    final restored = await entries.restore(deletion);
    if (restored) {
      await photos.restoreDeletedWith(
        entryId: deletion.entryId,
        deletedAt: deletion.deletedAt,
      );
      await documents.restoreDeletedWith(deletion.entryId, deletion.deletedAt);
      await surveys.restoreDeletedWith(deletion.entryId, deletion.deletedAt);
      await harvests.restoreDeletedWith(deletion.entryId, deletion.deletedAt);
      await details.restoreDeletedWith(deletion.entryId, deletion.deletedAt);
      await boxChecks.restoreDeletedWith(deletion.entryId, deletion.deletedAt);
    }
    return restored;
  });
}
