import 'database.dart';
import 'repositories/entry_feature_repository.dart';
import 'repositories/log_entry_repository.dart';

/// What [EntryService.update] did.
typedef EntryUpdate = ({LogEntry entry, bool changed});

/// Saves a log entry with the map features it names (S03-10 AC8; O9, M1,
/// D19; D10: a service owns a write across repositories).
class EntryService {
  EntryService({
    required this.db,
    required this.entries,
    required this.entryFeatures,
  });

  final AppDatabase db;
  final LogEntryRepository entries;
  final EntryFeatureRepository entryFeatures;

  /// Stores a new entry from [fields], then links it to [featureIds], in one
  /// transaction. When either fails its checks ([LogEntryRepository.add],
  /// [EntryFeatureRepository.setFeatures]), it throws their error and
  /// nothing is written.
  Future<LogEntry> add(
    EntryFields fields, {
    Iterable<String> featureIds = const [],
  }) => db.transaction(() async {
    final entry = await entries.add(fields);
    final ids = featureIds.toSet();
    if (ids.isNotEmpty) await entryFeatures.setFeatures(entry.id, ids);
    return entry;
  });

  /// Updates entry [id] from [fields] and makes its live links exactly
  /// [featureIds], in one transaction. Returns the entry and whether
  /// anything changed: its fields (it was stamped) or its links. Links are
  /// recorded in `changes` by the link rows, and a change of links alone
  /// leaves the entry's `updated_at` as it was (S03-7 AC5).
  Future<EntryUpdate> update(
    String id,
    EntryFields fields, {
    required Iterable<String> featureIds,
  }) => db.transaction(() async {
    final before = await entries.getEntry(id);
    final entry = await entries.update(id, fields);
    final wanted = featureIds.toSet();
    final linked = (await entryFeatures.featureIdsFor(id)).toSet();
    final linksChanged =
        wanted.length != linked.length || !wanted.containsAll(linked);
    if (linksChanged) await entryFeatures.setFeatures(id, wanted);
    final entryChanged =
        before == null || !entry.updatedAt.isAtSameMomentAs(before.updatedAt);
    return (entry: entry, changed: entryChanged || linksChanged);
  });
}
