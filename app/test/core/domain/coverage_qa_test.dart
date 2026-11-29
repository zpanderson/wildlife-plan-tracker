import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/coverage.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

/// Every subset of the 7 activities (128 sets).
List<Set<Activity>> allSubsets() => [
  for (var mask = 0; mask < 1 << Activity.values.length; mask++)
    {
      for (var i = 0; i < Activity.values.length; i++)
        if (mask & (1 << i) != 0) Activity.values[i],
    },
];

const caution =
    'This plan covers 3 of the 7 activities. If any one of them is missed '
    'in a year, the property drops below the minimum of 3.';

String error(int n) =>
    "This plan covers $n of the 7 activities. It doesn't meet the minimum "
    'of 3.';

void main() {
  test('QA S01-5 AC8: every set of 4 to 7 activities gives no warning', () {
    final big = allSubsets().where((s) => s.length >= 4).toList();
    expect(big, hasLength(35 + 21 + 7 + 1));
    for (final set in big) {
      expect(coverageWarning(set), isNull, reason: '$set');
    }
  });

  test('QA S01-5 AC9: every set of exactly 3 activities gives the caution '
      'text', () {
    final threes = allSubsets().where((s) => s.length == 3).toList();
    expect(threes, hasLength(35));
    for (final set in threes) {
      final warning = coverageWarning(set)!;
      expect(warning.severity, CoverageSeverity.caution, reason: '$set');
      expect(warning.activityCount, 3);
      expect(warning.message, caution);
    }
  });

  test('QA S01-5 AC10: every set of 0, 1 or 2 activities gives the error '
      'text', () {
    final small = allSubsets().where((s) => s.length <= 2).toList();
    expect(small, hasLength(1 + 7 + 21));
    for (final set in small) {
      final warning = coverageWarning(set)!;
      expect(warning.severity, CoverageSeverity.error, reason: '$set');
      expect(warning.activityCount, set.length);
      expect(warning.message, error(set.length));
    }
    expect(
      coverageWarning({Activity.census})!.message,
      "This plan covers 1 of the 7 activities. It doesn't meet the minimum "
      'of 3.',
    );
  });

  group('AC11 with plan years', () {
    PlannedPracticeInfo practice(
      String key,
      Activity activity, {
      List<int> years = const [],
    }) => PlannedPracticeInfo(
      practiceKey: key,
      activity: activity,
      description: key,
      unit: PracticeUnit.acres,
      years: years,
    );

    test('QA S01-5 AC11: two habitat practices, erosion and census give the '
        'exact caution text', () {
      final practices = [
        practice('burn', Activity.habitatControl),
        practice('brush', Activity.habitatControl),
        practice('gully', Activity.erosionControl),
        practice('spotlight', Activity.census),
      ];
      final warning = coverageWarning({for (final p in practices) p.activity});
      expect(warning!.activityCount, 3);
      expect(warning.message, caution);
    });

    test('QA S01-5 AC11: a fourth activity limited to 2027 leaves 2026 with '
        'the caution warning', () {
      final plan = PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.active,
        effectiveFrom: DateTime.utc(2024, 1, 1),
        startYear: 2024,
        endYear: 2028,
      );
      final practices = [
        practice('burn', Activity.habitatControl),
        practice('brush', Activity.habitatControl),
        practice('gully', Activity.erosionControl),
        practice('spotlight', Activity.census),
        practice('trough', Activity.supplementalWater, years: [2027]),
      ];
      Set<Activity> covered(int year) => {
        for (final p in practicesForYear(plan, practices, year)) p.activity,
      };
      expect(
        coverageWarning(covered(2026))!.severity,
        CoverageSeverity.caution,
      );
      expect(coverageWarning(covered(2027)), isNull);
      expect(coverageWarning(covered(2030))!.message, error(0));
    });
  });
}
