import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_form.dart';

import 'reminder_fixtures.dart';

void main() {
  group('S03-4 AC8: the editor\'s validations', () {
    test('S03-4 AC8: an empty name gives "Enter a name"', () {
      expect(choreNameError(''), 'Enter a name');
      expect(choreNameError('   '), 'Enter a name');
      expect(choreNameError('Fill feeders'), isNull);
    });

    test('S03-4 AC8: a name over 100 characters gives "Use 100 characters or fewer"', () {
      expect(choreNameError('a' * 100), isNull);
      expect(choreNameError('a' * 101), 'Use 100 characters or fewer');
      // Characters as the user sees them, after trimming (S02-7).
      expect(choreNameError('${'é' * 100}  '), isNull);
      expect(choreNameError('🦌' * 100), isNull);
      expect(choreNameError('🦌' * 101), 'Use 100 characters or fewer');
    });

    test('S03-4 AC8: weekly with no day gives "Choose at least one day"', () {
      expect(
        choreWeekdaysError(ReminderRuleKind.weekly, const []),
        'Choose at least one day',
      );
      expect(choreWeekdaysError(ReminderRuleKind.weekly, const [1]), isNull);
      expect(choreWeekdaysError(ReminderRuleKind.monthly, const []), isNull);
    });
  });

  group('S03-4 AC7: presets', () {
    test('S03-4 AC7: a Weekly practice presets Weekly and Monday', () {
      final preset = presetForFrequency(Frequency.weekly)!;
      expect(preset.kind, ReminderRuleKind.weekly);
      expect(preset.weekdays, [DateTime.monday]);
    });

    test('S03-4 AC7: a Monthly practice presets Monthly and day 1', () {
      final preset = presetForFrequency(Frequency.monthly)!;
      expect(preset.kind, ReminderRuleKind.monthly);
      expect(preset.dayOfMonth, 1);
    });

    test('S03-4 AC7: other frequencies preset nothing', () {
      for (final frequency in [
        Frequency.once,
        Frequency.times(3),
        Frequency.ongoing,
      ]) {
        expect(presetForFrequency(frequency), isNull, reason: '$frequency');
      }
    });
  });

  group('S03-4 AC7, AC10: the current plan and chore titles', () {
    final v1 = version(
      status: PlanVersionStatus.superseded,
      to: at(2026, 12, 31),
    );
    final v2 = version(id: 'v2', number: 2, from: at(2027, 1, 1));
    final water = practice(
      'Water source checks',
      Activity.supplementalWater,
      5,
      9,
      key: 'water',
    );
    final waterV1 = practice(
      'Water checks (old name)',
      Activity.supplementalWater,
      5,
      9,
      key: 'water',
    );
    final oldBurn = practice(
      'Prescribed burning',
      Activity.habitatControl,
      12,
      3,
      key: 'burn',
    );
    final plans = PropertyPlans(
      versions: [v1, v2],
      practicesByVersion: {
        'v1': [oldBurn, waterV1],
        'v2': [water, brush],
      },
    );

    // v2 is in effect (S03-32 AC1 reads the plan in effect today).
    final inV2 = at(2027, 1, 5);

    test(
      'S03-4 AC7: "For" lists the active version\'s practices in plan order',
      () {
        expect(currentPlanPractices(plans).map((p) => p.practiceKey), [
          'water',
          'brush',
        ]);
        expect(
          currentPlanPractices(
            PropertyPlans(versions: const [], practicesByVersion: const {}),
          ),
          isEmpty,
        );
      },
    );

    test('S03-4 AC9: a practice chore is titled with its description in the current version', () {
      expect(
        choreSubject(
          practiceKey: 'water',
          title: null,
          plans: plans,
          today: inV2,
        ),
        (title: 'Water source checks', notInCurrentPlan: false),
      );
    });

    test('S03-4 AC9: a custom chore is titled with its name', () {
      expect(
        choreSubject(
          practiceKey: null,
          title: 'Fill feeders',
          plans: plans,
          today: inV2,
        ),
        (title: 'Fill feeders', notInCurrentPlan: false),
      );
    });

    test('S03-4 AC10: a practice that left the plan is named from the latest version that has it, and flagged', () {
      expect(
        choreSubject(
          practiceKey: 'burn',
          title: null,
          plans: plans,
          today: inV2,
        ),
        (title: 'Prescribed burning', notInCurrentPlan: true),
      );
    });

    test(
      'S03-4 AC10: a practice in no saved version is flagged and keeps a title',
      () {
        expect(
          choreSubject(
            practiceKey: 'gone',
            title: 'Old',
            plans: plans,
            today: inV2,
          ),
          (title: 'Old', notInCurrentPlan: true),
        );
        expect(
          choreSubject(
            practiceKey: 'gone',
            title: null,
            plans: plans,
            today: inV2,
          ),
          (title: unknownPracticeTitle, notInCurrentPlan: true),
        );
      },
    );

    test('S03-4 AC10: with no active version, a practice chore is not in the current plan', () {
      final none = PropertyPlans(
        versions: [v1],
        practicesByVersion: {
          'v1': [oldBurn],
        },
      );
      expect(
        choreSubject(
          practiceKey: 'burn',
          title: null,
          plans: none,
          today: inV2,
        ),
        (title: 'Prescribed burning', notInCurrentPlan: true),
      );
    });

    test('S03-4 AC10: the advice is a caution Recommendation with no link', () {
      expect(notInCurrentPlanAdvice.text, 'Not in the current plan');
      expect(notInCurrentPlanAdvice.kind, AdviceKind.recommendation);
      expect(notInCurrentPlanAdvice.level, AdviceLevel.caution);
      expect(notInCurrentPlanAdvice.referenceId, isNull);
      expect(notInCurrentPlanAdvice.link, isNull);
    });
  });

  group('S03-4 AC9: a stored chore\'s rule', () {
    test(
      'S03-4 AC9: a valid row gives its rule, an invalid one gives null',
      () {
        expect(
          choreRuleOf(
            kind: ReminderRuleKind.weekly,
            weekdays: const [4, 1],
            dayOfMonth: null,
            timeOfDay: 7 * 60,
          )?.weekdays,
          [1, 4],
        );
        expect(
          choreRuleOf(
            kind: ReminderRuleKind.monthly,
            weekdays: const [],
            dayOfMonth: null,
            timeOfDay: 7 * 60,
          ),
          isNull,
        );
        expect(
          choreRuleOf(
            kind: ReminderRuleKind.weekly,
            weekdays: const [9],
            dayOfMonth: null,
            timeOfDay: 7 * 60,
          ),
          isNull,
        );
      },
    );
  });
}
