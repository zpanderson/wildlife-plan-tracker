// S08-10 (ux-review.md H1, Q284): Home's one practice list. Each practice
// once, by activity; in today's year the overdue and the due this month
// are flagged and first, and the groups with any first. Today is a local
// calendar date (D2), so these tests pass in UTC, Chicago and Sydney.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/home_practices.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

PlannedPracticeInfo _practice(
  String description,
  Activity activity,
  int startMonth,
  int endMonth, {
  double? target,
}) => PlannedPracticeInfo(
  practiceKey: description,
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  targetAmount: target,
  window: TimingWindow(startMonth, endMonth),
);

final _burning = _practice('Burning', Activity.habitatControl, 12, 3);
final _grazing = _practice('Grazing', Activity.habitatControl, 1, 12);
final _brush = _practice('Brush', Activity.habitatControl, 8, 2, target: 60);
final _gully = _practice('Gully', Activity.erosionControl, 1, 12);
final _water = _practice('Water', Activity.supplementalWater, 5, 9);
final _spring = _practice('Spring', Activity.supplementalWater, 3, 4);
final _harvest = _practice('Harvest', Activity.census, 11, 1);

final _all = [_grazing, _burning, _brush, _gully, _water, _spring, _harvest];

PropertyPlans _plans() => PropertyPlans(
  versions: [
    PlanVersionInfo(
      id: 'v1',
      versionNumber: 1,
      status: PlanVersionStatus.active,
      effectiveFrom: DateTime.utc(2026),
      startYear: 2026,
    ),
  ],
  practicesByVersion: {'v1': _all},
);

YearDashboard _dashboard(
  int year,
  DateTime today, {
  List<EntryInfo> entries = const [],
}) => buildYearDashboard(
  year: year,
  today: today,
  plan: _plans().forYear(year, today),
  entries: entries,
);

/// The list as lines: "habitatControl: Burning (dueNow), Grazing".
List<String> _shape(List<HomePracticeGroup> groups) => [
  for (final group in groups)
    '${group.activity.name}: ${[for (final row in group.rows) row.flag == null ? row.practiceKey : '${row.practiceKey} (${row.flag!.name})'].join(', ')}',
];

void main() {
  test('S08-10 H1: in December, overdue first (oldest window end first), '
      'then due now, then the rest, by group; groups with a flag first; '
      'year-round and Done practices are never flagged', () {
    final today = DateTime.utc(2026, 12, 10);
    final dashboard = _dashboard(
      2026,
      today,
      entries: [
        EntryInfo(
          id: 'e1',
          practiceKey: 'Brush',
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 11, 1),
          amount: 60,
          unit: PracticeUnit.acres,
        ),
      ],
    );
    final groups = homePracticeGroups(dashboard, today: today, plans: _plans());
    expect(_shape(groups), [
      'habitatControl: Burning (dueNow), Grazing, Brush',
      'supplementalWater: Spring (overdue), Water (overdue)',
      'census: Harvest (dueNow)',
      'erosionControl: Gully',
    ]);
    final spring = groups[1].rows.first;
    expect(spring.overdue?.windowEndedOn, DateTime.utc(2026, 4, 30));
    expect(groups[0].rows.first.overdue, isNull);
  });

  test('S08-10 H1: each practice shows once', () {
    final today = DateTime.utc(2026, 12, 10);
    final groups = homePracticeGroups(
      _dashboard(2026, today),
      today: today,
      plans: _plans(),
    );
    final keys = [
      for (final group in groups)
        for (final row in group.rows) row.practiceKey,
    ];
    expect(keys.toSet(), {for (final p in _all) p.practiceKey});
    expect(keys, hasLength(_all.length));
  });

  test('S08-10 (S02-18 AC10): with no today (a past year shown), nothing is '
      'flagged and the dashboard\'s order stays', () {
    final dashboard = _dashboard(2026, DateTime.utc(2026, 12, 10));
    final groups = homePracticeGroups(dashboard, plans: _plans());
    expect(
      groups.expand((g) => g.rows).every((row) => row.flag == null),
      isTrue,
    );
    expect(
      [for (final g in groups) g.activity],
      [for (final g in dashboard.practiceGroups) g.activity],
    );
    // A today in another year flags nothing either.
    final other = homePracticeGroups(
      dashboard,
      today: DateTime.utc(2027, 1, 5),
      plans: _plans(),
    );
    expect(
      other.expand((g) => g.rows).every((row) => row.flag == null),
      isTrue,
    );
  });

  test('S08-10 (D2): the local date decides the month: Apr 30 has Spring '
      'due, May 1 has it overdue and Water due', () {
    for (final (day, spring, water) in [
      (DateTime.utc(2026, 4, 30), HomePracticeFlag.dueNow, null),
      (
        DateTime.utc(2026, 5, 1),
        HomePracticeFlag.overdue,
        HomePracticeFlag.dueNow,
      ),
    ]) {
      final groups = homePracticeGroups(
        _dashboard(2026, day),
        today: day,
        plans: _plans(),
      );
      final flags = {
        for (final row in groups.expand((g) => g.rows))
          row.practiceKey: row.flag,
      };
      expect(flags['Spring'], spring, reason: '$day');
      expect(flags['Water'], water, reason: '$day');
    }
  });
}
