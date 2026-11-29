import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/coverage.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

Set<Activity> first(int n) => Activity.values.take(n).toSet();

void main() {
  test('S01-5 AC8: 4 or more activities give no coverage warning', () {
    for (final n in [4, 5, 6, 7]) {
      expect(coverageWarning(first(n)), isNull, reason: '$n activities');
    }
  });

  test('S01-5 AC9: exactly 3 activities give the caution warning', () {
    final warning = coverageWarning(first(3));
    expect(warning, isNotNull);
    expect(warning!.severity, CoverageSeverity.caution);
    expect(warning.activityCount, 3);
    expect(
      warning.message,
      'This plan covers 3 of the 7 activities. If any one of them is missed '
      'in a year, the property drops below the minimum of 3.',
    );
  });

  test('S01-5 AC10: 0, 1 or 2 activities give the error warning', () {
    for (final n in [0, 1, 2]) {
      final warning = coverageWarning(first(n));
      expect(warning, isNotNull);
      expect(warning!.severity, CoverageSeverity.error);
      expect(
        warning.message,
        "This plan covers $n of the 7 activities. It doesn't meet the "
        'minimum of 3.',
      );
    }
    expect(
      coverageWarning(first(2))!.message,
      "This plan covers 2 of the 7 activities. It doesn't meet the minimum "
      'of 3.',
    );
    expect(
      coverageWarning({})!.message,
      "This plan covers 0 of the 7 activities. It doesn't meet the minimum "
      'of 3.',
    );
  });

  test('S01-5 AC11: two habitat practices, erosion and census count 3 '
      'activities and give the caution warning', () {
    PlannedPracticeInfo practice(String key, Activity activity) =>
        PlannedPracticeInfo(
          practiceKey: key,
          activity: activity,
          description: key,
          unit: PracticeUnit.acres,
        );
    final practices = [
      practice('burn', Activity.habitatControl),
      practice('brush', Activity.habitatControl),
      practice('gully', Activity.erosionControl),
      practice('spotlight', Activity.census),
    ];
    final warning = coverageWarning({for (final p in practices) p.activity});
    expect(warning!.activityCount, 3);
    expect(warning.severity, CoverageSeverity.caution);
    expect(warning.message, startsWith('This plan covers 3 of the 7'));
  });
}
