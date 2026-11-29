import 'activity.dart';
import 'plan_rules.dart';
import 'practice_unit.dart';

/// The parts of a log entry the year, late and progress rules need.
final class EntryInfo {
  EntryInfo({
    required this.id,
    required this.activity,
    required this.startDate,
    DateTime? endDate,
    this.practiceKey,
    this.amount,
    this.unit,
    this.description,
    this.createdAt,
    this.deletedAt,
  }) : endDate = endDate ?? startDate;

  final String id;

  /// The planned practice the work was for, or null for unplanned work.
  final String? practiceKey;
  final Activity activity;

  /// First day of the work, a date-only UTC value.
  final DateTime startDate;

  /// Last day of the work; equal to [startDate] for a single day.
  final DateTime endDate;
  final double? amount;
  final PracticeUnit? unit;

  /// "What was done", for unplanned work (Q11).
  final String? description;

  /// When the entry was saved, for the late flag (LOG-8). Null when unknown.
  final DateTime? createdAt;

  /// Set when the entry was deleted (soft delete).
  final DateTime? deletedAt;

  /// The year the entry counts toward: the year of its start date.
  int get year => startDate.year;

  bool get isDeleted => deletedAt != null;

  @override
  String toString() =>
      'EntryInfo($id, ${activity.name}, $practiceKey, $startDate)';
}

/// Whether an entry is flagged late (LOG-8): it was saved after the year of
/// its start date had ended.
///
/// [createdAtLocal] is the entry's creation time already converted to local
/// time (`createdAt.toLocal()`), so the year boundary is the user's
/// midnight. Late entries still count toward that year's progress (Q3).
bool isLate(DateTime entryStartDate, DateTime createdAtLocal) =>
    createdAtLocal.year > entryStartDate.year;

/// Unplanned entries under one activity.
final class UnplannedGroup {
  UnplannedGroup(this.activity, List<EntryInfo> entries)
    : entries = List.unmodifiable(entries);

  final Activity activity;
  final List<EntryInfo> entries;

  @override
  String toString() => 'UnplannedGroup(${activity.name}, ${entries.length})';
}

/// A year's entries sorted into the year's practices and unplanned work.
final class EntryClassification {
  EntryClassification._(this._byPracticeKey, this.unplanned);

  final Map<String, List<EntryInfo>> _byPracticeKey;

  /// Unplanned work, one group per activity that has any, in enum order.
  final List<UnplannedGroup> unplanned;

  /// The entries logged against the practice with [practiceKey]; empty when
  /// it has none or is not one of the year's practices.
  List<EntryInfo> forPractice(String practiceKey) =>
      _byPracticeKey[practiceKey] ?? const [];

  /// All unplanned entries, in group order.
  List<EntryInfo> get unplannedEntries => [
    for (final group in unplanned) ...group.entries,
  ];
}

/// Sorts the [entries] of [year] by the [practices] that apply in that year
/// (PLN-11).
///
/// An entry whose `practiceKey` is one of those practices is grouped under
/// it. An entry with no `practiceKey`, or one that matches none of the
/// year's practices, is unplanned for that year; unplanned entries are
/// grouped by their activity in enum order. Entries from other years and
/// deleted entries are left out. Entries keep their given order in each
/// group.
EntryClassification classifyEntries({
  required int year,
  required Iterable<PlannedPracticeInfo> practices,
  required Iterable<EntryInfo> entries,
}) {
  final byPracticeKey = <String, List<EntryInfo>>{
    for (final practice in practices) practice.practiceKey: <EntryInfo>[],
  };
  final unplannedByActivity = <Activity, List<EntryInfo>>{};
  for (final entry in entries) {
    if (entry.isDeleted || entry.year != year) continue;
    final group = byPracticeKey[entry.practiceKey];
    if (group != null) {
      group.add(entry);
    } else {
      unplannedByActivity.putIfAbsent(entry.activity, () => []).add(entry);
    }
  }
  return EntryClassification._(byPracticeKey, [
    for (final activity in Activity.values)
      if (unplannedByActivity[activity] case final entries?)
        UnplannedGroup(activity, entries),
  ]);
}
