import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlannedPracticeInfo practice(
  String key,
  Activity activity, {
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: 'Practice $key',
  unit: PracticeUnit.acres,
  years: years,
);

void main() {
  group('S03-9 AC2: the accuracy line and its warning', () {
    test('S03-9 AC2: 8 m reads "Accurate to about 26 ft", in whole feet', () {
      expect(accuracyLabel(8), 'Accurate to about 26 ft');
      expect(accuracyLabel(0.1), 'Accurate to about 0 ft');
      // 304.8 m is 1,000 ft, with the number format.
      expect(accuracyLabel(304.8), 'Accurate to about 1,000 ft');
    });

    test('S03-9 AC2: no warning at 100 ft (30.48 m) or better', () {
      expect(roughPositionWarning(5), isNull);
      expect(roughPositionWarning(30.48), isNull);
      expect(roughPositionMeters, 30.48);
    });

    test('S03-9 AC2: worse than 100 ft gives the warning with the feet', () {
      expect(
        roughPositionWarning(48.77),
        'Your position is only accurate to about 160 ft. Long-press the map '
        'to place the point exactly, or save it here anyway.',
      );
      expect(roughPositionWarning(30.49), contains('about 100 ft'));
    });
  });

  group('S03-9 AC5: the practices the form offers', () {
    final today = DateTime.utc(2026, 11, 28);
    // A draft: never in effect.
    const draft = PlanVersionInfo(
      id: 'd1',
      versionNumber: 1,
      status: PlanVersionStatus.draft,
      startYear: 2024,
    );

    PropertyPlans plans() => PropertyPlans(
      versions: [
        PlanVersionInfo(
          id: 'v1',
          versionNumber: 1,
          status: PlanVersionStatus.superseded,
          startYear: 2024,
          effectiveFrom: DateTime.utc(2024, 1, 1),
          effectiveTo: DateTime.utc(2026, 6, 30),
        ),
        PlanVersionInfo(
          id: 'v2',
          versionNumber: 2,
          status: PlanVersionStatus.active,
          startYear: 2024,
          effectiveFrom: DateTime.utc(2026, 7, 1),
        ),
      ],
      practicesByVersion: {
        'v1': [
          practice('burn', Activity.habitatControl),
          practice('old', Activity.habitatControl),
        ],
        'v2': [
          practice('brush', Activity.habitatControl),
          practice('feeders', Activity.supplementalFood),
          practice('burn', Activity.habitatControl),
          practice('later', Activity.habitatControl, years: [2027]),
          practice('plots', Activity.supplementalFood),
        ],
      },
    );

    test('S03-9 AC5: the version in effect today, under the activity, that '
        'apply this year, in plan order', () {
      expect(
        [
          for (final p in featurePracticeChoices(
            plans(),
            Activity.habitatControl,
            today,
          ))
            p.practiceKey,
        ],
        ['brush', 'burn'],
      );
      expect(
        [
          for (final p in featurePracticeChoices(
            plans(),
            Activity.supplementalFood,
            today,
          ))
            p.practiceKey,
        ],
        ['feeders', 'plots'],
      );
    });

    test('S03-9 AC5: before v2 took effect, v1 is the one in effect', () {
      expect(
        [
          for (final p in featurePracticeChoices(
            plans(),
            Activity.habitatControl,
            DateTime.utc(2026, 3, 1),
          ))
            p.practiceKey,
        ],
        ['burn', 'old'],
      );
    });

    test('S03-9 AC5 (O10): with "No activity" there are none', () {
      expect(featurePracticeChoices(plans(), null, today), isEmpty);
    });

    test('S03-9 AC5: an activity with no practices, or no plan in effect, '
        'gives none', () {
      expect(featurePracticeChoices(plans(), Activity.census, today), isEmpty);
      expect(
        featurePracticeChoices(
          PropertyPlans(versions: const [], practicesByVersion: const {}),
          Activity.habitatControl,
          today,
        ),
        isEmpty,
      );
      // A version not in effect today isn't offered.
      expect(
        featurePracticeChoices(
          PropertyPlans(
            versions: [draft],
            practicesByVersion: {
              'd1': [practice('burn', Activity.habitatControl)],
            },
          ),
          Activity.habitatControl,
          today,
        ),
        isEmpty,
      );
    });
  });

  group('S05-11 AC6: the route\'s year', () {
    final today = DateTime.utc(2026, 11, 28);

    test('S05-11 AC6: a past year reads as itself', () {
      expect(readFormYear('2023', today: today), 2023);
      expect(readFormYear('2025', today: today), 2025);
      expect(readFormYear('1000', today: today), 1000);
    });

    test('S05-11 AC6: a value that isn\'t a past year the map can show '
        'reads as none: today\'s form', () {
      for (final text in [
        null,
        '',
        '2026', // the current year is today's map for every change
        '2027',
        '9999',
        '0999',
        '999',
        '20233',
        '-2023',
        '+2023',
        '2023.0',
        ' 2023',
        '2023 ',
        '٢٠٢٣', // digits of another script
        'year',
        '0x7E7',
      ]) {
        expect(readFormYear(text, today: today), isNull, reason: '$text');
      }
    });

    test('S05-11 AC6: the year is read against today\'s: on Jan 1 last '
        'year is past', () {
      expect(readFormYear('2026', today: DateTime.utc(2027)), 2026);
      expect(readFormYear('2026', today: DateTime.utc(2026, 12, 31)), isNull);
    });
  });
}
