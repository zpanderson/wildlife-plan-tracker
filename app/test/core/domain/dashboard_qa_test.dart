// QA probes for S01-10's dashboard rules (pure Dart): years with no plan,
// exactly 3 met, unplanned-only work, done marks across years, progress
// over 100% and targets with decimals.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/coverage.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

PlanVersionInfo version({
  String id = 'v1',
  required int startYear,
  int? endYear,
}) => PlanVersionInfo(
  id: id,
  versionNumber: 1,
  status: PlanVersionStatus.active,
  effectiveFrom: DateTime.utc(startYear),
  startYear: startYear,
  endYear: endYear,
);

PlannedPracticeInfo practice(
  String key,
  Activity activity, {
  double? target,
  PracticeUnit unit = PracticeUnit.acres,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: key,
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
}) => EntryInfo(
  id: 'qa-e${_id++}',
  practiceKey: key,
  activity: activity,
  startDate: date,
  amount: amount,
  unit: unit,
);

final today = DateTime.utc(2026, 11, 28);

void main() {
  group('years with no plan (AC1, AC10)', () {
    test('QA S01-10 AC1 AC10: a 2024–2025 plan viewed from 2026 offers 2026 '
        'to 2024, and only 2026 has no plan', () {
      final plans = PropertyPlans(
        versions: [version(startYear: 2024, endYear: 2025)],
        practicesByVersion: {
          'v1': [practice('brush', Activity.habitatControl)],
        },
      );
      expect(selectableYears(plans.oldestStartYear, today), [2026, 2025, 2024]);
      expect(plans.forYear(2026, today), isNull);
      expect(plans.forYear(2025, today)!.practices.single.practiceKey, 'brush');
      expect(plans.forYear(2024, today)!.practices.single.practiceKey, 'brush');
      // Before the plan's first year, nothing is in effect either.
      expect(plans.forYear(2023, today), isNull);
    });

    test('QA S01-10 AC10: a one-year plan (2024) leaves 2025 and 2026 '
        'without a plan, and the dashboard says so', () {
      final plans = PropertyPlans(
        versions: [version(startYear: 2024, endYear: 2024)],
        practicesByVersion: {
          'v1': [practice('brush', Activity.habitatControl, target: 10)],
        },
      );
      for (final year in [2025, 2026]) {
        final dashboard = buildYearDashboard(
          year: year,
          today: today,
          plan: plans.forYear(year, today),
          entries: [
            entry(DateTime.utc(year, 3, 1), key: 'brush', amount: 10),
            entry(DateTime.utc(year, 4, 1), activity: Activity.census),
          ],
        );
        expect(dashboard.noPlanMessage, 'No plan in effect for $year.');
        expect(dashboard.threeOfSeven, isNull, reason: '$year');
        expect(dashboard.practices, isEmpty, reason: '$year');
        expect(dashboard.unplanned, isEmpty, reason: '$year');
        expect(dashboard.coveredActivities, isEmpty, reason: '$year');
      }
      final y2024 = buildYearDashboard(
        year: 2024,
        today: today,
        plan: plans.forYear(2024, today),
        entries: [entry(DateTime.utc(2024, 3, 1), key: 'brush', amount: 10)],
      );
      expect(y2024.noPlanMessage, isNull);
      expect(y2024.practices.single.status, PracticeStatus.done);
      expect(y2024.threeOfSeven!.statusLine, 'Minimum not met');
    });

    test('QA S01-10 AC1 AC10: a plan that starts next year offers only the '
        'current year, with no plan in effect', () {
      final plans = PropertyPlans(
        versions: [version(startYear: 2027)],
        practicesByVersion: {
          'v1': [practice('brush', Activity.habitatControl)],
        },
      );
      expect(selectableYears(plans.oldestStartYear, today), [2026]);
      expect(plans.forYear(2026, today), isNull);
      expect(plans.hasActivePlan, isTrue);
    });
  });

  group('3-of-7 (AC2, AC3, AC5, AC9)', () {
    final brush = practice('brush', Activity.habitatControl, target: 60);
    final water = practice(
      'water',
      Activity.supplementalWater,
      unit: PracticeUnit.each,
    );
    final census = practice('census', Activity.census, unit: PracticeUnit.each);
    final hogs = practice(
      'hogs',
      Activity.predatorControl,
      unit: PracticeUnit.head,
      target: 10,
    );
    YearPlan planOf(List<PlannedPracticeInfo> practices, int year) => YearPlan(
      year: year,
      version: version(startYear: 2025),
      practices: practices,
    );

    test('QA S01-10 AC3 AC5: exactly 3 met in the current year is "Minimum '
        'met" and never warns, even from Oct 1', () {
      for (final day in [
        DateTime.utc(2026, 10, 1),
        DateTime.utc(2026, 11, 28),
        DateTime.utc(2026, 12, 31),
      ]) {
        final dashboard = buildYearDashboard(
          year: 2026,
          today: day,
          plan: planOf([brush, water, census, hogs], 2026),
          entries: [entry(DateTime.utc(2026, 2, 1), key: 'brush', amount: 60)],
          completions: const [
            CompletionInfo(practiceKey: 'water', year: 2026),
            CompletionInfo(practiceKey: 'census', year: 2026),
          ],
        );
        final result = dashboard.threeOfSeven!;
        expect(result.metCount, 3, reason: '$day');
        expect(result.minimumMet, isTrue);
        expect(result.statusLine, 'Minimum met');
        expect(result.showOnTrackWarning, isFalse, reason: '$day');
        expect(result.onTrackWarning, isNull);
        expect(
          result.states[Activity.predatorControl],
          ActivityState.notStarted,
        );
      }
    });

    test('QA S01-10 AC9: unplanned-only work leaves 0 met and every state '
        'unchanged, and from Oct 1 the warning counts 0 on track', () {
      final entries = [
        for (final activity in [
          Activity.habitatControl,
          Activity.supplementalFood,
          Activity.census,
          Activity.erosionControl,
        ])
          entry(DateTime.utc(2026, 5, 1), activity: activity, amount: 500),
        // A key that is no practice of the year is unplanned too.
        entry(DateTime.utc(2026, 5, 2), key: 'dropped', amount: 60),
      ];
      final dashboard = buildYearDashboard(
        year: 2026,
        today: DateTime.utc(2026, 10, 1),
        plan: planOf([brush, census], 2026),
        entries: entries,
      );
      final result = dashboard.threeOfSeven!;
      expect(result.metCount, 0);
      expect(result.onTrackCount, 0);
      expect(result.statusLine, 'Not met yet, 3 more needed');
      expect(result.states[Activity.habitatControl], ActivityState.notStarted);
      expect(result.states[Activity.census], ActivityState.notStarted);
      expect(result.states[Activity.supplementalFood], ActivityState.notInPlan);
      expect(result.states[Activity.erosionControl], ActivityState.notInPlan);
      expect(
        result.onTrackWarning,
        'On track: 0 of 7 activities, with 3 months left in 2026. At least 3 '
        'are needed.',
      );
      expect(dashboard.practices.map((p) => p.status), [
        PracticeStatus.notStarted,
        PracticeStatus.notStarted,
      ]);
      expect(dashboard.practices.first.loggedTotal, 0);
      expect(dashboard.unplanned.map((g) => g.activity), [
        Activity.habitatControl,
        Activity.erosionControl,
        Activity.supplementalFood,
        Activity.census,
      ]);
      expect(dashboard.unplanned.first.entries, hasLength(2));
    });

    test('QA S01-10 AC8: done marks count only in their own year, and an '
        'undone mark counts in none', () {
      final marks = [
        const CompletionInfo(practiceKey: 'water', year: 2025),
        CompletionInfo(
          practiceKey: 'water',
          year: 2026,
          deletedAt: DateTime.utc(2026, 6, 1),
        ),
      ];
      ThreeOfSeven resultFor(int year) => buildYearDashboard(
        year: year,
        today: today,
        plan: planOf([water], year),
        entries: const [],
        completions: marks,
      ).threeOfSeven!;
      expect(
        resultFor(2025).states[Activity.supplementalWater],
        ActivityState.met,
      );
      expect(resultFor(2025).metCount, 1);
      expect(
        resultFor(2026).states[Activity.supplementalWater],
        ActivityState.notStarted,
      );
      expect(resultFor(2026).metCount, 0);
    });

    test('QA S01-10 AC4: the coverage set is the activities of the practices '
        'that apply in the shown year', () {
      final plans = PropertyPlans(
        versions: [version(startYear: 2025)],
        practicesByVersion: {
          'v1': [
            brush,
            water,
            census,
            practice('hogs', Activity.predatorControl, years: [2025]),
          ],
        },
      );
      Set<Activity> coveredIn(int year) => buildYearDashboard(
        year: year,
        today: today,
        plan: plans.forYear(year, today),
        entries: const [],
      ).coveredActivities;
      expect(coveredIn(2025), hasLength(4));
      expect(coverageWarning(coveredIn(2025)), isNull);
      expect(coveredIn(2026), {
        Activity.habitatControl,
        Activity.supplementalWater,
        Activity.census,
      });
      expect(
        coverageWarning(coveredIn(2026))!.severity,
        CoverageSeverity.caution,
      );
    });
  });

  group('progress bar (AC7)', () {
    PracticeProgress progressOf(double target, List<double> amounts) =>
        evaluatePractice(
          practice: practice('p', Activity.habitatControl, target: target),
          year: 2026,
          entries: [
            for (final amount in amounts)
              entry(DateTime.utc(2026, 3, 1), key: 'p', amount: amount),
          ],
        );

    test('QA S01-10 AC7: far over the target the bar is full and the label '
        'shows the real total', () {
      final progress = progressOf(60, [600]);
      expect(progress.status, PracticeStatus.done);
      expect(progressBarValue(progress), 1.0);
      expect(progress.progressLabel, '600 of 60 acres');
      final huge = progressOf(0.01, [10000000]);
      expect(progressBarValue(huge), 1.0);
      expect(huge.progressLabel, '10,000,000 of 0.01 acres');
    });

    test('QA S01-10 AC7: targets and amounts with decimals', () {
      final half = progressOf(0.5, [0.25]);
      expect(half.status, PracticeStatus.inProgress);
      expect(progressBarValue(half), 0.5);
      expect(half.progressLabel, '0.25 of 0.5 acres');

      final exact = progressOf(12.75, [12.5, 0.25]);
      expect(exact.status, PracticeStatus.done);
      expect(progressBarValue(exact), 1.0);
      expect(exact.progressLabel, '12.75 of 12.75 acres');

      // Float sums just short of the target still reach it.
      final floats = progressOf(0.3, [0.1, 0.2]);
      expect(floats.status, PracticeStatus.done);
      expect(progressBarValue(floats), 1.0);

      final big = progressOf(1250.5, [1000]);
      expect(big.progressLabel, '1,000 of 1,250.5 acres');
      expect(progressBarValue(big), closeTo(1000 / 1250.5, 1e-12));

      final justShort = progressOf(60, [59.99]);
      expect(justShort.status, PracticeStatus.inProgress);
      expect(progressBarValue(justShort), lessThan(1.0));
      expect(justShort.progressLabel, '59.99 of 60 acres');
    });
  });
}
