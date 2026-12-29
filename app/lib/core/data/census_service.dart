import '../domain/activity.dart';
import '../domain/census/nest_box_check.dart' show BoxCheck, BoxFinding;
import '../domain/map/logged_site.dart' show LoggedFix;
import '../domain/write_refusal.dart';
import 'census_fields.dart';
import 'database.dart';
import 'entry_service.dart';
import 'repositories/census_count_repository.dart';
import 'repositories/census_survey_repository.dart';
import 'repositories/harvest_record_repository.dart';
import 'repositories/log_entry_repository.dart';

export 'census_fields.dart'
    show CensusDetailFields, HarvestFields, SurveyFields;
export 'repositories/census_count_repository.dart' show CountKey;

/// A saved census record: its entry and its detail row's id (D57).
typedef CensusRecord = ({LogEntry entry, String detailId});

/// What a census form shows, as it opened or as it is now (D41): the
/// entry's fields, its survey's or harvest record's, the features linked
/// to it, and the counts table's numbers by species and class (a pair not
/// in it is 0).
final class CensusFormValues {
  const CensusFormValues({
    required this.entry,
    this.detail,
    this.featureIds = const {},
    this.counts = const {},
  });

  final EntryFields entry;

  /// Null: the form shows no detail row's fields.
  final CensusDetailFields? detail;
  final Set<String> featureIds;
  final Map<CountKey, int> counts;
}

/// Saves a census record (S07-4; CEN-8, D57, D58; census design 6.4): its
/// entry, through the same entry write as any entry's ([EntryService]),
/// its survey or harvest record, its links, its count lines, its photos,
/// its documents and the answers about the job, in one transaction (D10: a
/// service owns a write across repositories). It writes the tally's taps,
/// too (D62).
///
/// Every refused write is a [WriteRefused] (D45): `invalid` for a value
/// out of shape (the entry's rules and S07-3 AC12's, run again here and in
/// the repositories, D11), `gone` for a record deleted meanwhile; nothing
/// is written then. Deleting and restoring a census record is
/// [EntryService.softDelete] and [EntryService.restore].
class CensusService {
  /// [counts] defaults to a repository on [db] that stamps as the entry
  /// service's entries do and reports to the same change sink.
  CensusService({
    required this.db,
    required this.entryService,
    CensusCountRepository? counts,
  }) : counts =
           counts ??
           CensusCountRepository(
             db,
             clock: entryService.entries.clock,
             currentUserId: entryService.entries.currentUserId,
             changeSink: entryService.entries.changeSink,
           );

  final AppDatabase db;
  final EntryService entryService;
  final CensusCountRepository counts;

  LogEntryRepository get _entries => entryService.entries;
  CensusSurveyRepository get surveys => entryService.surveys;
  HarvestRecordRepository get harvests => entryService.harvests;

  /// Stores a new census record (AC1): the entry from [entry] through
  /// [EntryService.add] (its activity `census`, its logged position and
  /// time as any entry's, LOG-14), linked to [featureIds], with its photos
  /// and documents; the detail row from [detail], with the id derived from
  /// the entry's and the entry's `property_id`; and for a survey, a line
  /// for each of [counts] above zero, each a UUID v4. [detailChanges] are
  /// the answers to what Log work asks about the job (D84), stored with the
  /// entry; they are apart from the [detail] row. All in one
  /// transaction: when any write is refused or throws, nothing is written.
  Future<CensusRecord> add(
    EntryFields entry,
    CensusDetailFields detail, {
    Iterable<String> featureIds = const [],
    Map<CountKey, int> counts = const {},
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
    LoggedFix? loggedPosition,
  }) async {
    _checkCounts(detail, counts);
    _checkCensus(entry.activity);
    _validateEntry(entry);
    refuseInvalid(detail.errors());
    return db.transaction(() async {
      final saved = await entryService.add(
        entry,
        featureIds: featureIds,
        photoChanges: photoChanges,
        documentChanges: documentChanges,
        detailChanges: detailChanges,
        loggedPosition: loggedPosition,
      );
      final detailId = await _addDetail(saved.id, detail, counts);
      return (entry: saved, detailId: detailId);
    });
  }

  /// The tally's "Start" (AC5, D62): [add] with [survey], which holds its
  /// start minute. Throws an [ArgumentError] when [survey] has no start
  /// minute (a caller's mistake). "Start counting" on a new count's form
  /// (S07-9 AC1) saves what the form holds with it: the counts already
  /// typed into its table, its photos and documents.
  Future<CensusRecord> start(
    EntryFields entry,
    SurveyFields survey, {
    Iterable<String> featureIds = const [],
    Map<CountKey, int> counts = const {},
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
    LoggedFix? loggedPosition,
  }) async {
    if (survey.startMinute == null) {
      throw ArgumentError.value(survey, 'survey', 'has no start minute');
    }
    return add(
      entry,
      survey,
      featureIds: featureIds,
      counts: counts,
      photoChanges: photoChanges,
      documentChanges: documentChanges,
      detailChanges: detailChanges,
      loggedPosition: loggedPosition,
    );
  }

  /// "Add counts or a harvest record" on a saved plain entry (AC2; design
  /// 6.4): writes the detail row from [detail], with the id derived from
  /// the entry's, and for a survey the lines of [counts]; no entry field
  /// changes. Returns the detail row's id.
  ///
  /// A row with that id already (another phone's) is read and updated,
  /// never doubled. Refused with [WriteRefused]: `gone` without a live
  /// entry; `invalid` when the entry's activity isn't `census`, it has a
  /// detail row of the other kind, or a value is out of shape.
  Future<String> addDetail(
    String entryId,
    CensusDetailFields detail, {
    Map<CountKey, int> counts = const {},
  }) async {
    _checkCounts(detail, counts);
    return db.transaction(() => _addDetail(entryId, detail, counts));
  }

  Future<String> _addDetail(
    String entryId,
    CensusDetailFields detail,
    Map<CountKey, int> counts,
  ) async {
    final id = switch (detail) {
      SurveyFields() => (await surveys.addForEntry(entryId, detail)).id,
      HarvestFields() => (await harvests.addForEntry(entryId, detail)).id,
    };
    if (counts.isNotEmpty) await this.counts.addCounts(id, counts);
    return id;
  }

  /// Saves a census form (AC3, D41): [opened] is what it opened with and
  /// [now] what it shows. Only what differs is written, so a field another
  /// writer changed meanwhile survives a Save of another field:
  ///
  /// - the entry's fields that differ, over the entry as stored, through
  ///   [LogEntryRepository.update]; none differ, no entry write;
  /// - the links added and removed, the entry's other features untouched;
  /// - [photoChanges], [documentChanges] and the answers about the job that
  ///   changed ([detailChanges], D84);
  /// - the detail row's fields that differ; with none when the form opened
  ///   (the row "Add counts or a harvest record" on a saved plain entry),
  ///   the detail row as [addDetail] adds it, after the entry's fields;
  /// - each species and class whose number differs, as S07-3 AC11's
  ///   differences against the lines as stored at the moment of the write
  ///   ([CensusCountRepository.applyChange]), so lines another phone added
  ///   are kept and add to the total.
  ///
  /// The amount is written only when the form changed it (D57). All in
  /// one transaction. Returns the entry and whether the Save changed
  /// anything. Refused with [WriteRefused]: `gone` when the entry or its
  /// detail row is deleted or missing, `invalid` for a changed value out
  /// of shape.
  Future<EntryUpdate> update(
    String entryId, {
    required CensusFormValues opened,
    required CensusFormValues now,
    PhotoChanges photoChanges = PhotoChanges.none,
    DocumentChanges documentChanges = DocumentChanges.none,
    DetailChanges detailChanges = DetailChanges.none,
  }) => db.transaction(() async {
    final stored = await _entries.getEntry(entryId);
    if (stored == null) {
      throw WriteRefused(WriteRefusalReason.gone, 'no live entry $entryId');
    }
    var entry = stored;
    final entryColumns = _changedColumns(opened.entry, now.entry);
    if (entryColumns.isNotEmpty) {
      final merged = _merge(stored, opened.entry, now.entry);
      _checkCensus(merged.activity);
      _validateEntry(merged, changed: entryColumns);
      entry = await _entries.update(entryId, merged);
    }
    final linksChanged = await _applyLinks(entryId, opened, now);
    await entryService.photos.applyChanges(photoChanges, entryId: entryId);
    await entryService.documents.applyChanges(
      documentChanges,
      propertyId: entry.propertyId,
      entryId: entryId,
    );
    final answersChanged = await entryService.details.applyChanges(
      entryId,
      detailChanges,
    );
    final detailChanged = await _applyDetail(entryId, opened, now);
    final countsChanged = await _applyCounts(entryId, opened, now);
    return (
      entry: entry,
      changed:
          !entry.updatedAt.isAtSameMomentAs(stored.updatedAt) ||
          linksChanged ||
          !photoChanges.isEmpty ||
          !documentChanges.isEmpty ||
          answersChanged ||
          detailChanged ||
          countsChanged,
    );
  });

  Future<bool> _applyLinks(
    String entryId,
    CensusFormValues opened,
    CensusFormValues now,
  ) async {
    final added = now.featureIds.difference(opened.featureIds);
    final removed = opened.featureIds.difference(now.featureIds);
    if (added.isEmpty && removed.isEmpty) return false;
    final links = entryService.entryFeatures;
    final linked = (await links.featureIdsFor(entryId)).toSet();
    final wanted = {...linked, ...added}..removeAll(removed);
    if (wanted.length == linked.length && wanted.containsAll(linked)) {
      return false;
    }
    await links.setFeatures(entryId, wanted);
    return true;
  }

  Future<bool> _applyDetail(
    String entryId,
    CensusFormValues opened,
    CensusFormValues now,
  ) async {
    switch ((opened.detail, now.detail)) {
      case (null, null):
        return false;
      // "Add counts or a harvest record" on a saved plain entry, saved with
      // the entry's own fields (S07-7 AC4): the detail row as [addDetail]
      // writes it, after the entry, in the same transaction; its counts
      // follow as the differences from none.
      case (null, final CensusDetailFields added):
        await _addDetail(entryId, added, const {});
        return true;
      case (final SurveyFields was, final SurveyFields next):
        final survey = await surveys.surveyFor(entryId);
        if (survey == null) {
          throw WriteRefused(WriteRefusalReason.gone, 'no survey $entryId');
        }
        await surveys.update(survey.id, opened: was, now: next);
        return next.changesFrom(was).toColumns(false).isNotEmpty;
      case (final HarvestFields was, final HarvestFields next):
        final record = await harvests.recordFor(entryId);
        if (record == null) {
          throw WriteRefused(WriteRefusalReason.gone, 'no harvest $entryId');
        }
        await harvests.update(record.id, opened: was, now: next);
        return next.changesFrom(was).toColumns(false).isNotEmpty ||
            next.measuresChangedFrom(was).isNotEmpty;
      default:
        throw ArgumentError.value(
          now.detail,
          'now.detail',
          'is not the kind the form opened with (${opened.detail})',
        );
    }
  }

  Future<bool> _applyCounts(
    String entryId,
    CensusFormValues opened,
    CensusFormValues now,
  ) async {
    final changed = {
      for (final key in {...opened.counts.keys, ...now.counts.keys})
        if ((opened.counts[key] ?? 0) != (now.counts[key] ?? 0)) key,
    };
    if (changed.isEmpty) return false;
    final survey = await surveys.surveyFor(entryId);
    if (survey == null) {
      throw WriteRefused(WriteRefusalReason.gone, 'no survey $entryId');
    }
    for (final key in changed) {
      await counts.applyChange(
        survey.id,
        key,
        from: opened.counts[key] ?? 0,
        to: now.counts[key] ?? 0,
      );
    }
    return true;
  }

  // -------------------------------------------------------------------------
  // A round of the boxes (S17-6; D83)

  /// The first box of a round started from the map: stores [round], then
  /// what was found in box [featureId], in one transaction, so leaving
  /// before a box is saved leaves no entry. [loggedPosition] is where the
  /// phone was. Refused as [EntryService.add] and
  /// `NestBoxCheckRepository.save` are, writing nothing.
  Future<BoxCheck> startRound(
    EntryFields round,
    String featureId,
    BoxFinding finding, {
    LoggedFix? loggedPosition,
  }) async {
    _checkCensus(round.activity);
    _validateEntry(round);
    return db.transaction(() async {
      final entry = await entryService.add(
        round,
        loggedPosition: loggedPosition,
      );
      return entryService.boxChecks.save(entry.id, featureId, finding);
    });
  }

  // -------------------------------------------------------------------------
  // The tally (AC5, D62)

  /// A tap: one line of 1 for [key] in survey [surveyId], with the id
  /// [lineId] when given, and its id once committed
  /// ([CensusCountRepository.addTap]).
  Future<String> addTap(String surveyId, CountKey key, {String? lineId}) =>
      counts.addTap(surveyId, key, lineId: lineId);

  /// "Undo": soft-deletes line [lineId] ([CensusCountRepository.undoTap]).
  Future<void> undoTap(String lineId) => counts.undoTap(lineId);

  /// "Set the count": brings [key] to [count] by S07-3 AC11's differences
  /// ([CensusCountRepository.setCount]).
  Future<void> setCount(String surveyId, CountKey key, int count) =>
      counts.setCount(surveyId, key, count);

  /// "Finish": writes survey [surveyId]'s end minute only
  /// ([CensusSurveyRepository.finish]).
  Future<void> finish(String surveyId, int endMinute) =>
      surveys.finish(surveyId, endMinute);

  // -------------------------------------------------------------------------
  // Checks

  static void _checkCounts(
    CensusDetailFields detail,
    Map<CountKey, int> counts,
  ) {
    if (counts.isNotEmpty && detail is! SurveyFields) {
      throw ArgumentError.value(counts, 'counts', 'only a survey has counts');
    }
  }

  static void _checkCensus(Activity activity) {
    if (activity != Activity.census) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        "a census record's activity is census, not ${activity.name}",
      );
    }
  }

  /// The entry's blocking rules ([EntryFields.validate], today being the
  /// clock's local date), refused as [WriteRefused] `invalid` (D45):
  /// census writes are new, so they refuse with it from the start.
  void _validateEntry(EntryFields fields, {Set<String>? changed}) {
    try {
      fields.validate(today: _entries.today(), changed: changed);
    } on ArgumentError catch (error) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        '${error.name}: ${error.message}',
      );
    }
  }

  /// The `log_entries` columns whose value [now] changed from [opened].
  static Set<String> _changedColumns(EntryFields opened, EntryFields now) => {
    if (now.practiceKey != opened.practiceKey) 'practice_key',
    if (now.activity != opened.activity) 'activity',
    if (now.startDate != opened.startDate) 'start_date',
    if (now.endDate != opened.endDate) 'end_date',
    if (now.amount != opened.amount) 'amount',
    if (now.unit != opened.unit) 'unit',
    if (now.description != opened.description) 'description',
    if (now.hours != opened.hours) 'hours',
    if (now.costCents != opened.costCents) 'cost_cents',
    if (now.performedBy != opened.performedBy) 'performed_by',
    if (now.notes != opened.notes) 'notes',
  };

  /// The entry as [stored], with each field [now] changed from [opened]
  /// (D41).
  static EntryFields _merge(
    LogEntry stored,
    EntryFields opened,
    EntryFields now,
  ) {
    T pick<T>(T next, T was, T kept) => next == was ? kept : next;
    return EntryFields(
      propertyId: now.propertyId,
      practiceKey: pick(
        now.practiceKey,
        opened.practiceKey,
        stored.practiceKey,
      ),
      activity: pick(now.activity, opened.activity, stored.activity),
      startDate: pick(now.startDate, opened.startDate, stored.startDate),
      endDate: pick(now.endDate, opened.endDate, stored.endDate),
      amount: pick(now.amount, opened.amount, stored.amount),
      unit: pick(now.unit, opened.unit, stored.unit),
      description: pick(
        now.description,
        opened.description,
        stored.description,
      ),
      hours: pick(now.hours, opened.hours, stored.hours),
      costCents: pick(now.costCents, opened.costCents, stored.costCents),
      performedBy: pick(
        now.performedBy,
        opened.performedBy,
        stored.performedBy,
      ),
      notes: pick(now.notes, opened.notes, stored.notes),
    );
  }
}
