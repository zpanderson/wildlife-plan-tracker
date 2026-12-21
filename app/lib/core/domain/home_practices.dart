import 'activity.dart';
import 'agenda.dart';
import 'dashboard.dart';
import 'practice_progress.dart';
import 'schedule.dart';

/// What a practice on Home's one list is marked with (S08-10; ux-review.md
/// H1, Q284).
enum HomePracticeFlag {
  /// Its window ended this year and it isn't done (S02-18 AC9's overdue).
  overdue('Overdue'),

  /// Its window is open this month and it isn't done. A year-round
  /// practice is never marked: every month is its month (H7).
  dueNow('Due now');

  const HomePracticeFlag(this.label);

  /// The chip's word.
  final String label;
}

/// One practice on Home's list: its progress, its flag when it has one,
/// and, when overdue, what the agenda says of it ("Window ended Sep 30").
final class HomePracticeRow {
  const HomePracticeRow({required this.progress, this.flag, this.overdue});

  final PracticeProgress progress;
  final HomePracticeFlag? flag;
  final OverduePractice? overdue;

  String get practiceKey => progress.practice.practiceKey;
}

/// One activity's practices on Home's list.
final class HomePracticeGroup {
  HomePracticeGroup(this.activity, Iterable<HomePracticeRow> rows)
    : rows = List.unmodifiable(rows);

  final Activity activity;
  final List<HomePracticeRow> rows;

  /// Whether any of its practices is overdue or due now.
  bool get hasFlag => rows.any((row) => row.flag != null);
}

/// Home's one practice list (S08-10; H1, Q284): each practice of the year
/// once, grouped by activity. In today's year ([today], a local calendar
/// date, set only when the dashboard is today's year), overdue practices
/// and practices due this month are flagged and come first in their
/// group, overdue first (oldest window end first, as the agenda lists
/// them), and the groups that have any come first; the rest
/// keep the dashboard's order (activities in enum order, practices in plan
/// order). [plans] is the property's saved plans, for the overdue rows'
/// "added after its window" (S02-23 AC10).
List<HomePracticeGroup> homePracticeGroups(
  YearDashboard dashboard, {
  DateTime? today,
  PropertyPlans? plans,
}) {
  final flags = <String, HomePracticeFlag>{};
  final overdueByKey = <String, OverduePractice>{};
  // The overdue in [overduePracticesOf]'s order: oldest window end first.
  final overdueOrder = <String, int>{};
  if (today != null && plans != null && today.year == dashboard.year) {
    for (final item in scheduledThisMonthOf(dashboard, today)) {
      if (item.practice.window.coversWholeYear) continue;
      flags[item.practice.practiceKey] = HomePracticeFlag.dueNow;
    }
    for (final overdue in overduePracticesOf(dashboard, today, plans: plans)) {
      flags[overdue.practice.practiceKey] = HomePracticeFlag.overdue;
      overdueOrder[overdue.practice.practiceKey] = overdueOrder.length;
      overdueByKey[overdue.practice.practiceKey] = overdue;
    }
  }
  // Overdue first, oldest window end first; then due now; then the rest.
  int rank(HomePracticeRow row) => switch (row.flag) {
    HomePracticeFlag.overdue => overdueOrder[row.practiceKey]!,
    HomePracticeFlag.dueNow => overdueOrder.length,
    null => overdueOrder.length + 1,
  };
  final groups = [
    for (final group in dashboard.practiceGroups)
      HomePracticeGroup(
        group.activity,
        _stableSorted([
          for (final progress in group.items)
            HomePracticeRow(
              progress: progress,
              flag: flags[progress.practice.practiceKey],
              overdue: overdueByKey[progress.practice.practiceKey],
            ),
        ], rank),
      ),
  ];
  return _stableSorted(groups, (group) => group.hasFlag ? 0 : 1);
}

/// [items] by [rank], keeping their order within a rank.
List<T> _stableSorted<T>(List<T> items, int Function(T item) rank) {
  final indexed = [for (final (i, item) in items.indexed) (i, item)];
  indexed.sort((a, b) {
    final byRank = rank(a.$2).compareTo(rank(b.$2));
    return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
  });
  return [for (final (_, item) in indexed) item];
}
