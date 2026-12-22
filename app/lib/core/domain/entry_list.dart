/// The Entries tab's rows and the picker's "Recent" practices (S01-11).
library;

import 'activity.dart';
import 'census/census_amount.dart';
import 'census/census_kinds.dart';
import 'dashboard.dart';
import 'entry_rules.dart';
import 'formatting.dart';
import 'plan_rules.dart';
import 'retired_practices.dart';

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
    this.isRetired = false,
    this.censusLine,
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

  /// For a practice retired during the year (S02-16 AC8): the chip
  /// "Retired" instead of "Unplanned" or "Outside plan years".
  final bool isRetired;

  /// Saved after its year had ended (LOG-8).
  final bool isLate;

  /// A census entry's line (S07-7 AC10; S07-3 AC16): "90 white-tailed deer:
  /// 14 bucks, …" or a harvest's "White-tailed deer · Buck · 3.5 years";
  /// null for a plain entry, or while it can't be read.
  final String? censusLine;

  Activity get activity => entry.activity;

  /// "Aug 12", or "Aug 12 – Aug 14" for a range (S09-5, E1): the list's
  /// month headers give the year. A date-only value, read by its fields,
  /// so it is the same in every zone (D2).
  String get shortDateLabel {
    final start = entry.startDate;
    final end = entry.endDate;
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    return sameDay
        ? formatMonthDay(start)
        : '${formatMonthDay(start)} – ${formatMonthDay(end)}';
  }

  /// The row's one gray line (S09-5): "Aug 12 · Census counts".
  String get detailLine => '$shortDateLabel · ${activity.label}';

  /// The month header the row sits under (S09-5): its start date's month,
  /// "August 2026".
  String get monthTitle =>
      formatMonthYear(entry.startDate.year, entry.startDate.month);
}

/// [rows] in their order, each month's under its header (S09-5, E1): a new
/// group starts wherever the month changes.
List<({String title, List<EntryRow> rows})> entryMonths(List<EntryRow> rows) {
  final months = <({String title, List<EntryRow> rows})>[];
  for (final row in rows) {
    final title = row.monthTitle;
    if (months.isEmpty || months.last.title != title) {
      months.add((title: title, rows: [row]));
    } else {
      months.last.rows.add(row);
    }
  }
  return months;
}

/// Rows for the [entries] of [year], in the given order (the repository's
/// newest-first order). Deleted entries and entries from other years are
/// left out.
///
/// An entry is retired when its `practiceKey` is one of the [retired]
/// practices and not of [plan] (S02-16 AC8). Otherwise it is outside the
/// plan's years when its `practiceKey` is a practice of [plans] but not of
/// [plan] (null when no plan is in effect), and unplanned when it has no
/// `practiceKey` or its key is in neither (S02-19 AC18). Its title is the
/// year's practice description, else the retired practice's, else the
/// newest description of that practice in [plans], else its "What was
/// done" text, else the activity label. It is late when its `createdAt`,
/// in local time, falls after its year. [localTime] turns a stored UTC
/// instant into local time (`(t) => t.toLocal()` in the app), so the domain
/// never reads the time zone (D2, S03-24 AC3). [censusLines] are the census
/// entries' lines by entry id (S07-7 AC10), read for the whole list at once;
/// [censusKinds] their kinds, so an amount in `each` reads "1 count", "2
/// observations" (S07-31 AC2).
List<EntryRow> entryRows({
  required int year,
  required YearPlan? plan,
  required PropertyPlans? plans,
  required Iterable<EntryInfo> entries,
  required DateTime Function(DateTime utc) localTime,
  Iterable<RetiredPractice> retired = const [],
  Map<String, String> censusLines = const {},
  Map<String, CensusKind> censusKinds = const {},
}) {
  final retiredByKey = {
    for (final practice in retired) practice.practiceKey: practice.practice,
  };
  return [
    for (final entry in entries)
      if (!entry.isDeleted && entry.year == year)
        _row(
          entry,
          plan: plan,
          plans: plans,
          retired: retiredByKey,
          localTime: localTime,
          censusLine: censusLines[entry.id],
          censusKind: censusKinds[entry.id],
        ),
  ];
}

EntryRow _row(
  EntryInfo entry, {
  required YearPlan? plan,
  required PropertyPlans? plans,
  required Map<String, PlannedPracticeInfo> retired,
  required DateTime Function(DateTime utc) localTime,
  String? censusLine,
  CensusKind? censusKind,
}) {
  final key = entry.practiceKey;
  final planned = key == null ? null : plan?.practice(key);
  final dropped = key == null || planned != null ? null : retired[key];
  final saved = key == null ? null : plans?.latestPractice(key);
  final named = planned ?? dropped ?? saved;
  final amount = entry.amount;
  final createdAt = entry.createdAt;
  return EntryRow(
    entry: entry,
    dateLabel: formatDateRange(entry.startDate, entry.endDate),
    title: named?.description ?? entry.description ?? entry.activity.label,
    amountLabel: amount == null
        ? null
        // S07-31's census word ("1 count"), else what the practice counts
        // ("2 boxes") or "2 done" (S08-9).
        : formatAmount(
            amount,
            entry.unit,
            unitWord: censusKind == null
                ? null
                : censusUnitWord(entry.unit, censusKind, amount),
            countWord: named?.countWord,
          ),
    isUnplanned: planned == null && dropped == null && saved == null,
    isOutsidePlanYears: planned == null && dropped == null && saved != null,
    isRetired: dropped != null,
    isLate: createdAt != null && isLate(entry.startDate, localTime(createdAt)),
    censusLine: censusLine,
  );
}

/// The most practices the picker's "Recent" section shows.
/// Three since S09-8 (L5), so "Recent" doesn't repeat most of the list.
const maxRecentPractices = 3;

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
