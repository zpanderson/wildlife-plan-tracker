import 'activity.dart';
import 'plan_rules.dart';
import 'practice_unit.dart';
import 'retired_practices.dart';

/// What an entry whose amount is its places adds to its year's amount
/// (S13-1, D91; `countedOnce`): [adds] is what its places measure that no
/// earlier entry counted, and [again] whether one of them had counted.
typedef CountedAmount = ({double adds, bool again});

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
    this.counted,
  }) : endDate = endDate ?? startDate;

  final String id;

  /// The planned practice the work was for, or null for unplanned work.
  final String? practiceKey;
  final Activity activity;

  /// First day of the work, a date-only UTC value.
  final DateTime startDate;

  /// Last day of the work; equal to [startDate] for a single day.
  final DateTime endDate;

  /// The amount as logged: what the entry's own line shows. A year's total
  /// adds up [yearAmount].
  final double? amount;
  final PracticeUnit? unit;

  /// "What was done", for unplanned work (Q11).
  final String? description;

  /// When the entry was saved, for the late flag (LOG-8). Null when unknown.
  final DateTime? createdAt;

  /// Set when the entry was deleted (soft delete).
  final DateTime? deletedAt;

  /// What it adds to its year when that isn't its [amount]: set by
  /// `countedOnce` for an entry whose amount is its places, else null.
  final CountedAmount? counted;

  /// What it adds to its year's amount, in [unit].
  double? get yearAmount => counted?.adds ?? amount;

  /// This entry, counted toward its year as [counted].
  EntryInfo countedAs(CountedAmount counted) => EntryInfo(
    id: id,
    activity: activity,
    startDate: startDate,
    endDate: endDate,
    practiceKey: practiceKey,
    amount: amount,
    unit: unit,
    description: description,
    createdAt: createdAt,
    deletedAt: deletedAt,
    counted: counted,
  );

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

/// Entries for a practice of the property's saved plans that doesn't apply
/// in the year (S02-19 AC18, Q87): "Outside plan years". They never count
/// toward the practice's progress or 3-of-7.
final class OutsidePlanYearsGroup {
  OutsidePlanYearsGroup(this.practice, List<EntryInfo> entries)
    : entries = List.unmodifiable(entries);

  /// The practice, as the newest saved version that has it describes it.
  final PlannedPracticeInfo practice;
  final List<EntryInfo> entries;

  @override
  String toString() =>
      'OutsidePlanYearsGroup(${practice.practiceKey}, ${entries.length})';
}

/// The entries of a practice retired during the year (S02-16 AC5). They
/// never count toward the year's targets or 3-of-7 (Q24).
final class RetiredGroup {
  RetiredGroup(this.retired, List<EntryInfo> entries)
    : entries = List.unmodifiable(entries);

  final RetiredPractice retired;
  final List<EntryInfo> entries;

  PlannedPracticeInfo get practice => retired.practice;

  @override
  String toString() =>
      'RetiredGroup(${retired.practiceKey}, ${entries.length})';
}

/// A year's entries sorted into the year's practices, practices retired
/// during the year, the plans' practices that don't apply in the year, and
/// unplanned work.
final class EntryClassification {
  EntryClassification._(
    this._byPracticeKey,
    this.unplanned,
    this.outsidePlanYears,
    this.retired,
  );

  final Map<String, List<EntryInfo>> _byPracticeKey;

  /// Unplanned work, one group per activity that has any, in enum order.
  final List<UnplannedGroup> unplanned;

  /// Work for practices of the property's plans that don't apply in the
  /// year, one group per practice: by activity in enum order, then in the
  /// order their first entry comes.
  final List<OutsidePlanYearsGroup> outsidePlanYears;

  /// One group per retired practice given to [classifyEntries], in its
  /// order, with the year's entries for it (possibly none) (S02-16 AC5).
  final List<RetiredGroup> retired;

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
/// it. An entry whose `practiceKey` is a practice [retired] during the year
/// goes to that practice's retired group (S02-16 AC5); retired is checked
/// before outside the plan's years. An entry whose `practiceKey` is another
/// practice of the property's saved plans ([savedPractice] finds it) is
/// outside the plan's years for that year (S02-19 AC18). Any other entry is unplanned for that year;
/// unplanned entries are grouped by their activity in enum order. Entries
/// from other years and deleted entries are left out. Entries keep their
/// given order in each group.
EntryClassification classifyEntries({
  required int year,
  required Iterable<PlannedPracticeInfo> practices,
  required Iterable<EntryInfo> entries,
  PlannedPracticeInfo? Function(String practiceKey)? savedPractice,
  Iterable<RetiredPractice> retired = const [],
}) {
  final byPracticeKey = <String, List<EntryInfo>>{
    for (final practice in practices) practice.practiceKey: <EntryInfo>[],
  };
  final retiredByKey = <String, List<EntryInfo>>{
    for (final practice in retired)
      if (!byPracticeKey.containsKey(practice.practiceKey))
        practice.practiceKey: <EntryInfo>[],
  };
  final unplannedByActivity = <Activity, List<EntryInfo>>{};
  final outside = <String, (PlannedPracticeInfo, List<EntryInfo>)>{};
  for (final entry in entries) {
    if (entry.isDeleted || entry.year != year) continue;
    final key = entry.practiceKey;
    final group = byPracticeKey[key];
    final retiredGroup = group == null ? retiredByKey[key] : null;
    final saved = group == null && retiredGroup == null && key != null
        ? savedPractice?.call(key)
        : null;
    if (group != null) {
      group.add(entry);
    } else if (retiredGroup != null) {
      retiredGroup.add(entry);
    } else if (saved != null) {
      outside.putIfAbsent(key!, () => (saved, [])).$2.add(entry);
    } else {
      unplannedByActivity.putIfAbsent(entry.activity, () => []).add(entry);
    }
  }
  return EntryClassification._(
    byPracticeKey,
    [
      for (final activity in Activity.values)
        if (unplannedByActivity[activity] case final entries?)
          UnplannedGroup(activity, entries),
    ],
    [
      for (final activity in Activity.values)
        for (final (practice, entries) in outside.values)
          if (practice.activity == activity)
            OutsidePlanYearsGroup(practice, entries),
    ],
    [
      for (final practice in retired)
        if (retiredByKey[practice.practiceKey] case final entries?)
          RetiredGroup(practice, entries),
    ],
  );
}
