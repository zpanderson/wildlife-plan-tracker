import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

PlanVersionInfo version({
  String id = 'v1',
  int number = 1,
  PlanVersionStatus status = PlanVersionStatus.active,
  required int startYear,
  int? endYear,
  DateTime? from,
  DateTime? to,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: status,
  effectiveFrom: from ?? DateTime.utc(startYear),
  effectiveTo: to,
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo practice(
  String key,
  Activity activity, {
  double? target,
  PracticeUnit unit = PracticeUnit.acres,
  List<int> years = const [],
  String? description,
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description ?? key,
  unit: unit,
  targetAmount: target,
  years: years,
);

var _id = 0;

EntryInfo entry(
  DateTime date, {
  String? key,
  Activity activity = Activity.habitatControl,
  double? amount,
  PracticeUnit? unit = PracticeUnit.acres,
  DateTime? deletedAt,
}) => EntryInfo(
  id: 'e${_id++}',
  practiceKey: key,
  activity: activity,
  startDate: date,
  amount: amount,
  unit: unit,
  deletedAt: deletedAt,
);

PropertyPlans plansOf(
  List<PlanVersionInfo> versions,
  Map<String, List<PlannedPracticeInfo>> practices,
) => PropertyPlans(versions: versions, practicesByVersion: practices);

final today = DateTime.utc(2026, 11, 28);

void main() {
  group('the plan for a year', () {
    test('S01-10 AC10: a 2020–2024 plan viewed in 2026 has no plan in effect, '
        'though its version is', () {
      final v = version(startYear: 2020, endYear: 2024);
      final plans = plansOf(
        [v],
        {
          'v1': [practice('brush', Activity.habitatControl)],
        },
      );
      expect(versionForYear(plans.versions, 2026, today), v);
      expect(plans.forYear(2026, today), isNull);
      expect(plans.forYear(2024, today)!.practices.single.practiceKey, 'brush');

      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: plans.forYear(2026, today),
        entries: [entry(DateTime.utc(2026, 3, 1), key: 'brush', amount: 5)],
      );
      expect(dashboard.noPlanMessage, 'No plan in effect for 2026.');
      expect(dashboard.threeOfSeven, isNull);
      expect(dashboard.practices, isEmpty);
      expect(dashboard.unplanned, isEmpty);
    });

    test('S01-10 AC10: a plan that starts next year is not in effect this '
        'year', () {
      final plans = plansOf([version(startYear: 2027)], {});
      expect(plans.forYear(2026, today), isNull);
      expect(noPlanInEffectMessage(2026), 'No plan in effect for 2026.');
    });

    test('S01-10 AC6: only practices that apply in the year are in the '
        "year's plan", () {
      final plans = plansOf(
        [version(startYear: 2024, endYear: 2028)],
        {
          'v1': [
            practice('every-year', Activity.habitatControl),
            practice('only-2027', Activity.census, years: [2027]),
          ],
        },
      );
      expect(plans.forYear(2026, today)!.practices.map((p) => p.practiceKey), [
        'every-year',
      ]);
      expect(
        plans
            .forYear(2027, DateTime.utc(2027, 5, 1))!
            .practices
            .map((p) => p.practiceKey),
        ['every-year', 'only-2027'],
      );
    });

    test('S01-10: with v1 and v2 the year uses the version in effect today, '
        'or on Dec 31 for a past year', () {
      final v1 = version(
        status: PlanVersionStatus.superseded,
        startYear: 2024,
        to: DateTime.utc(2026, 6, 30),
      );
      final v2 = version(
        id: 'v2',
        number: 2,
        startYear: 2024,
        from: DateTime.utc(2026, 7, 1),
      );
      final plans = plansOf(
        [v1, v2],
        {
          'v1': [practice('old', Activity.census, description: 'Old name')],
          'v2': [
            practice('brush', Activity.habitatControl, description: 'New'),
          ],
        },
      );
      expect(plans.forYear(2025, today)!.version, v1);
      expect(plans.forYear(2026, today)!.version, v2);
      expect(plans.forYear(2026, DateTime.utc(2026, 3, 1))!.version, v1);
      expect(plans.hasActivePlan, isTrue);
      expect(plans.oldestStartYear, 2024);
      expect(plans.latestPractice('old')!.description, 'Old name');
      expect(plans.latestPractice('brush')!.description, 'New');
      expect(plans.latestPractice('none'), isNull);
    });

    test('S01-10 AC1: the oldest start year feeds the year selector', () {
      final plans = plansOf([version(startYear: 2024)], {});
      expect(selectableYears(plans.oldestStartYear, today), [2026, 2025, 2024]);
      expect(plansOf([], {}).oldestStartYear, isNull);
      expect(plansOf([], {}).hasActivePlan, isFalse);
    });
  });

  group('the dashboard', () {
    final brush = practice('brush', Activity.habitatControl, target: 60);
    final water = practice(
      'water',
      Activity.supplementalWater,
      unit: PracticeUnit.each,
    );
    final spotlight = practice(
      'spotlight',
      Activity.census,
      unit: PracticeUnit.each,
    );
    final hogs = practice(
      'hogs',
      Activity.predatorControl,
      unit: PracticeUnit.head,
      target: 10,
    );
    YearPlan planWith(List<PlannedPracticeInfo> practices, {int year = 2026}) =>
        YearPlan(
          year: year,
          version: version(startYear: 2025),
          practices: practices,
        );

    test('S01-10 AC2: two Met, one In progress, one Not started and three '
        'not in the plan', () {
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: planWith([spotlight, brush, hogs, water]),
        entries: [
          entry(DateTime.utc(2026, 2, 1), key: 'brush', amount: 60),
          entry(
            DateTime.utc(2026, 8, 1),
            key: 'spotlight',
            activity: Activity.census,
            unit: PracticeUnit.each,
          ),
        ],
        completions: [const CompletionInfo(practiceKey: 'water', year: 2026)],
      );
      final result = dashboard.threeOfSeven!;
      expect(result.metCount, 2);
      expect(result.statusLine, 'Not met yet, 1 more needed');
      expect(result.states, {
        Activity.habitatControl: ActivityState.met,
        Activity.erosionControl: ActivityState.notInPlan,
        Activity.predatorControl: ActivityState.notStarted,
        Activity.supplementalWater: ActivityState.met,
        Activity.supplementalFood: ActivityState.notInPlan,
        Activity.supplementalShelter: ActivityState.notInPlan,
        Activity.census: ActivityState.inProgress,
      });
      expect(dashboard.noPlanMessage, isNull);
      expect(dashboard.coveredActivities, {
        Activity.habitatControl,
        Activity.predatorControl,
        Activity.supplementalWater,
        Activity.census,
      });
    });

    test('S01-10 AC3: the same data in a past year is "Minimum not met"', () {
      final dashboard = buildYearDashboard(
        year: 2025,
        today: today,
        plan: planWith([brush, water], year: 2025),
        entries: [entry(DateTime.utc(2025, 2, 1), key: 'brush', amount: 60)],
        completions: [const CompletionInfo(practiceKey: 'water', year: 2025)],
      );
      expect(dashboard.threeOfSeven!.statusLine, 'Minimum not met');
    });

    test('S01-10 AC6: practices are grouped in enum order, plan order within '
        'each activity', () {
      final second = practice('second', Activity.habitatControl);
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: planWith([spotlight, brush, hogs, second]),
        entries: const [],
      );
      expect(
        [
          for (final group in dashboard.practiceGroups)
            [
              group.activity,
              [for (final p in group.items) p.practice.practiceKey],
            ],
        ],
        [
          [
            Activity.habitatControl,
            ['brush', 'second'],
          ],
          [
            Activity.predatorControl,
            ['hogs'],
          ],
          [
            Activity.census,
            ['spotlight'],
          ],
        ],
      );
    });

    test('S01-10 AC9: unplanned entries are grouped by activity and never '
        'count toward 3-of-7', () {
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: planWith([brush]),
        entries: [
          entry(
            DateTime.utc(2026, 4, 1),
            activity: Activity.census,
            unit: null,
          ),
          entry(
            DateTime.utc(2026, 5, 1),
            activity: Activity.census,
            unit: null,
          ),
          entry(DateTime.utc(2026, 5, 2), key: 'gone', amount: 99),
          entry(
            DateTime.utc(2026, 5, 3),
            activity: Activity.census,
            deletedAt: DateTime.utc(2026, 5, 4),
          ),
          entry(DateTime.utc(2025, 5, 1), activity: Activity.supplementalFood),
        ],
      );
      expect(
        [for (final g in dashboard.unplanned) (g.activity, g.entries.length)],
        [(Activity.habitatControl, 1), (Activity.census, 2)],
      );
      final result = dashboard.threeOfSeven!;
      expect(result.metCount, 0);
      expect(result.states[Activity.census], ActivityState.notInPlan);
      expect(result.states[Activity.habitatControl], ActivityState.notStarted);
      expect(dashboard.progressOf('brush')!.loggedTotal, 0);
    });

    test('S01-10 AC8: a done mark counts only in its own year', () {
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: planWith([water]),
        entries: const [],
        completions: [const CompletionInfo(practiceKey: 'water', year: 2025)],
      );
      final progress = dashboard.progressOf('water')!;
      expect(progress.status, PracticeStatus.notStarted);
      expect(progress.markedDone, isFalse);
      expect(progress.entryCountLabel, 'No entries');
    });
  });

  group('progress bar', () {
    PracticeProgress progressFor(double? target, List<double> amounts) =>
        evaluatePractice(
          practice: practice('p', Activity.habitatControl, target: target),
          year: 2026,
          entries: [
            for (final amount in amounts)
              entry(DateTime.utc(2026, 3, 1), key: 'p', amount: amount),
          ],
        );

    test('S01-10 AC7: 40 of 60 fills 40/60 of the bar; 75 of 60 fills it', () {
      expect(progressBarValue(progressFor(60, [40])), 40 / 60);
      expect(progressBarValue(progressFor(60, [75])), 1.0);
      expect(progressBarValue(progressFor(60, [])), 0);
    });

    test('S01-10 AC8: a practice without a target has no bar', () {
      expect(progressBarValue(progressFor(null, [5])), isNull);
      expect(progressBarValue(progressFor(0, [5])), isNull);
    });

    test('S01-10 AC7: a Done practice with a target of more than 2 decimals '
        'has a full bar', () {
      final progress = progressFor(60.004, [60]);
      expect(progress.status, PracticeStatus.done);
      expect(progress.fraction, lessThan(1));
      expect(progressBarValue(progress), 1.0);
      expect(progress.progressLabel, '60 of 60 acres');
    });

    test('S01-10 AC7: a negative total never gives a negative bar', () {
      final progress = progressFor(60, [-10]);
      expect(progress.fraction, lessThan(0));
      expect(progressBarValue(progress), 0);
    });
  });

  test('groupByActivity keeps order within groups and drops empty '
      'activities', () {
    final groups = groupByActivity(
      ['census-1', 'habitat-1', 'census-2'],
      (s) => s.startsWith('census') ? Activity.census : Activity.habitatControl,
    );
    expect(
      [
        for (final g in groups) [g.activity, g.items],
      ],
      [
        [
          Activity.habitatControl,
          ['habitat-1'],
        ],
        [
          Activity.census,
          ['census-1', 'census-2'],
        ],
      ],
    );
  });
}
