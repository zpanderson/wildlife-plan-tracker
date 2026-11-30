// S02-19 AC18 (and AC12's Home text): entries for a plan's practice in a
// year the plan doesn't include it are "Outside plan years", not unplanned,
// and never count toward progress or 3-of-7.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlannedPracticeInfo practice(
  String key,
  Activity activity, {
  List<int> years = const [],
  String? description,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description ?? key,
  unit: PracticeUnit.acres,
  targetAmount: 10,
  years: years,
);

EntryInfo entry(
  String id,
  Activity activity,
  DateTime date, {
  String? practiceKey,
  double amount = 10,
}) => EntryInfo(
  id: id,
  activity: activity,
  startDate: date,
  practiceKey: practiceKey,
  amount: amount,
  unit: PracticeUnit.acres,
);

void main() {
  // A 2024–2028 plan: brush every year, a census limited to 2027.
  final brush = practice(
    'brush',
    Activity.habitatControl,
    description: 'Brush management',
  );
  final census = practice(
    'census',
    Activity.census,
    years: [2027],
    description: 'Spotlight counts',
  );
  final version = PlanVersionInfo(
    id: 'v1',
    versionNumber: 1,
    status: PlanVersionStatus.active,
    effectiveFrom: DateTime.utc(2024),
    startYear: 2024,
    endYear: 2028,
  );
  final plans = PropertyPlans(
    versions: [version],
    practicesByVersion: {
      'v1': [brush, census],
    },
  );
  final y2026 = plans.forYear(2026, DateTime(2026, 11, 28))!;

  group('S02-19 AC18: classifyEntries', () {
    test('S02-19 AC18: a saved practice that doesn\'t apply in the year is outside the plan\'s years, not unplanned', () {
      final result = classifyEntries(
        year: 2026,
        practices: y2026.practices,
        entries: [
          entry(
            'a',
            Activity.census,
            DateTime.utc(2026, 9, 1),
            practiceKey: 'census',
          ),
          entry(
            'b',
            Activity.habitatControl,
            DateTime.utc(2026, 3, 1),
            practiceKey: 'brush',
          ),
          entry(
            'c',
            Activity.census,
            DateTime.utc(2026, 10, 1),
            practiceKey: 'census',
          ),
          entry('d', Activity.erosionControl, DateTime.utc(2026, 4, 1)),
          entry(
            'e',
            Activity.supplementalFood,
            DateTime.utc(2026, 5, 1),
            practiceKey: 'gone',
          ),
        ],
        savedPractice: plans.latestPractice,
      );
      expect([for (final e in result.forPractice('brush')) e.id], ['b']);
      expect(result.forPractice('census'), isEmpty);
      expect(result.outsidePlanYears, hasLength(1));
      final group = result.outsidePlanYears.single;
      expect(group.practice.practiceKey, 'census');
      expect(group.practice.description, 'Spotlight counts');
      expect([for (final e in group.entries) e.id], ['a', 'c']);
      // No practice key, or a key no saved plan has, is unplanned.
      expect([for (final e in result.unplannedEntries) e.id], ['d', 'e']);
    });

    test(
      'S02-19 AC18: without savedPractice, classifyEntries works as before',
      () {
        final result = classifyEntries(
          year: 2026,
          practices: y2026.practices,
          entries: [
            entry(
              'a',
              Activity.census,
              DateTime.utc(2026, 9, 1),
              practiceKey: 'census',
            ),
          ],
        );
        expect(result.outsidePlanYears, isEmpty);
        expect([for (final e in result.unplannedEntries) e.id], ['a']);
      },
    );

    test('S02-19 AC18: groups come by activity in enum order, then by their first entry', () {
      final water = practice(
        'water',
        Activity.supplementalWater,
        years: [2027],
      );
      final hogs = practice('hogs', Activity.predatorControl, years: [2027]);
      final burn = practice('burn', Activity.habitatControl, years: [2028]);
      final all = {
        for (final p in [water, hogs, burn]) p.practiceKey: p,
      };
      final result = classifyEntries(
        year: 2026,
        practices: const [],
        entries: [
          entry(
            'w',
            Activity.supplementalWater,
            DateTime.utc(2026, 6, 1),
            practiceKey: 'water',
          ),
          entry(
            'h',
            Activity.predatorControl,
            DateTime.utc(2026, 6, 1),
            practiceKey: 'hogs',
          ),
          entry(
            'b',
            Activity.habitatControl,
            DateTime.utc(2026, 6, 1),
            practiceKey: 'burn',
          ),
        ],
        savedPractice: (key) => all[key],
      );
      expect(
        [for (final g in result.outsidePlanYears) g.practice.practiceKey],
        ['burn', 'hogs', 'water'],
      );
    });
  });

  group('S02-19 AC18: the dashboard and the entry list', () {
    test('S02-19 AC18: work outside the plan\'s years never counts toward progress or 3-of-7', () {
      final dashboard = buildYearDashboard(
        year: 2026,
        today: DateTime(2026, 11, 28),
        plan: y2026,
        entries: [
          entry(
            'a',
            Activity.census,
            DateTime.utc(2026, 9, 1),
            practiceKey: 'census',
            amount: 500,
          ),
        ],
        savedPractice: plans.latestPractice,
      );
      expect(dashboard.outsidePlanYears.single.practice.practiceKey, 'census');
      expect(dashboard.unplanned, isEmpty);
      expect(dashboard.progressOf('brush')!.status, PracticeStatus.notStarted);
      expect(dashboard.progressOf('census'), isNull);
      expect(dashboard.threeOfSeven!.metCount, 0);
      expect(dashboard.coveredActivities, {
        Activity.habitatControl,
      }, reason: 'the census practice is not in the 2026 plan');
    });

    test('S02-19 AC18: an entry row is "Outside plan years" instead of "Unplanned"', () {
      final rows = entryRows(
        year: 2026,
        localTime: (t) => t.toLocal(),
        plan: y2026,
        plans: plans,
        entries: [
          entry(
            'a',
            Activity.census,
            DateTime.utc(2026, 9, 1),
            practiceKey: 'census',
          ),
          entry('b', Activity.erosionControl, DateTime.utc(2026, 4, 1)),
          entry(
            'c',
            Activity.habitatControl,
            DateTime.utc(2026, 3, 1),
            practiceKey: 'brush',
          ),
        ],
      );
      final [outside, unplanned, planned] = rows;
      expect(outside.isOutsidePlanYears, isTrue);
      expect(outside.isUnplanned, isFalse);
      expect(outside.title, 'Spotlight counts');
      expect(unplanned.isUnplanned, isTrue);
      expect(unplanned.isOutsidePlanYears, isFalse);
      expect(planned.isUnplanned, isFalse);
      expect(planned.isOutsidePlanYears, isFalse);
    });

    test('S02-19 AC12 AC18: Home\'s texts', () {
      expect(noPracticesMessage(2026), 'No practices in your plan for 2026.');
      expect(
        outsidePlanYearsText(2026),
        "Logged for practices your plan doesn't include in 2026. They don't "
        "count toward this year's targets or 3-of-7.",
      );
    });
  });
}
