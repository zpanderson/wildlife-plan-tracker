/// The Entries tab's rows and the picker's "Recent" practices (S01-11).
library;

import 'activity.dart';
import 'dashboard.dart';
import 'entry_rules.dart';
import 'formatting.dart';
import 'plan_rules.dart';

/// One row of the year's entry list (S01-11 AC12).
final class EntryRow {
  const EntryRow({
    required this.entry,
    required this.dateLabel,
    required this.title,
    required this.amountLabel,
    required this.isUnplanned,
    required this.isLate,
    this.isOutsidePlanYears = false,
  });

  final EntryInfo entry;

  /// "Mar 14, 2026" or "Mar 14, 2026 – Mar 16, 2026".
  final String dateLabel;

  /// The practice's description, or "What was done" for unplanned work.
  final String title;

  /// "12.5 acres", or null when no amount was logged.
  final String? amountLabel;

  /// Not for one of the year's practices, nor for another practice of the
  /// property's plans (PLN-11).
  final bool isUnplanned;

  /// For a practice of the property's plans that doesn't apply in the year
  /// (S02-19 AC18): the chip "Outside plan years" instead of "Unplanned".
  final bool isOutsidePlanYears;

  /// Saved after its year had ended (LOG-8).
  final bool isLate;

  Activity get activity => entry.activity;
}

/// Rows for the [entries] of [year], in the given order (the repository's
/// newest-first order). Deleted entries and entries from other years are
/// left out.
///
/// An entry is outside the plan's years when its `practiceKey` is a
/// practice of [plans] but not of [plan] (null when no plan is in effect),
/// and unplanned when it has no `practiceKey` or its key is in neither
/// (S02-19 AC18). Its title
/// is the year's practice description, else the newest description of that
/// practice in [plans], else its "What was done" text, else the activity
/// label. It is late when its `createdAt`, in local time, falls after its
/// year.
List<EntryRow> entryRows({
  required int year,
  required YearPlan? plan,
  required PropertyPlans? plans,
  required Iterable<EntryInfo> entries,
}) => [
  for (final entry in entries)
    if (!entry.isDeleted && entry.year == year)
      _row(entry, plan: plan, plans: plans),
];

EntryRow _row(
  EntryInfo entry, {
  required YearPlan? plan,
  required PropertyPlans? plans,
}) {
  final key = entry.practiceKey;
  final planned = key == null ? null : plan?.practice(key);
  final saved = key == null ? null : plans?.latestPractice(key);
  final named = planned ?? saved;
  final amount = entry.amount;
  final createdAt = entry.createdAt;
  return EntryRow(
    entry: entry,
    dateLabel: formatDateRange(entry.startDate, entry.endDate),
    title: named?.description ?? entry.description ?? entry.activity.label,
    amountLabel: amount == null ? null : formatAmount(amount, entry.unit),
    isUnplanned: planned == null && saved == null,
    isOutsidePlanYears: planned == null && saved != null,
    isLate: createdAt != null && isLate(entry.startDate, createdAt.toLocal()),
  );
}

/// The most practices the picker's "Recent" section shows.
const maxRecentPractices = 5;

/// The picker's "Recent" practices (S01-11 AC2): the practices of
/// [yearPractices] whose keys are in [keysNewestFirst] (practice keys by
/// their newest entry's `createdAt`, newest first), in that order, at most
/// [limit].
List<PlannedPracticeInfo> recentPractices(
  Iterable<String> keysNewestFirst,
  Iterable<PlannedPracticeInfo> yearPractices, {
  int limit = maxRecentPractices,
}) {
  final byKey = {for (final p in yearPractices) p.practiceKey: p};
  final recent = <PlannedPracticeInfo>[];
  for (final key in keysNewestFirst) {
    if (recent.length == limit) break;
    final practice = byKey.remove(key);
    if (practice != null) recent.add(practice);
  }
  return recent;
}
