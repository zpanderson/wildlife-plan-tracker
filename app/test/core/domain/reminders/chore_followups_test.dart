// S03-32 AC1 (a chore's practice and the plan in effect today) and AC9 (a
// practice's preset applies only while no day is chosen).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_form.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';

import 'reminder_fixtures.dart';

/// Version 1 has Brush management, in effect from 2026-01-01; version 2,
/// saved on 2026-11-20 to take effect on 2027-01-01, drops it and adds
/// Water source checks. Both practices are year-round, so a chore reminder
/// comes on any day the practice is in the plan in effect.
final v1 = version(status: PlanVersionStatus.superseded, to: at(2026, 12, 31));
final v2 = version(id: 'v2', number: 2, from: at(2027, 1, 1));
final brushYearRound = practice(
  'Brush management',
  Activity.habitatControl,
  1,
  12,
  key: 'brush',
);
final waterYearRound = practice(
  'Water source checks',
  Activity.supplementalWater,
  1,
  12,
  key: 'water',
);
final feedersV1 = practice(
  'Feeders',
  Activity.supplementalFood,
  1,
  12,
  key: 'feeders',
);
final plans = PropertyPlans(
  versions: [v1, v2],
  practicesByVersion: {
    'v1': [brushYearRound, feedersV1],
    'v2': [waterYearRound, feedersV1],
  },
);

bool flagged(String? key, DateTime today, {PropertyPlans? on}) => choreSubject(
  practiceKey: key,
  title: key == null ? 'Fill feeders' : null,
  plans: on ?? plans,
  today: today,
).notInCurrentPlan;

/// Whether S03-3 AC4's chore reminders give a daily chore for [key] one on
/// [day].
bool remindedOn(String key, DateTime day, {PropertyPlans? on}) =>
    planChoreReminders(
      now: day,
      horizonDays: 0,
      settings: ReminderSettings(),
      properties: [
        PropertyScheduleInput(
          id: 'P1',
          name: 'Hilltop Ranch',
          plans: on ?? plans,
          chores: [
            ChoreInfo(
              id: 'c1',
              practiceKey: key,
              rule: ChoreRule.weekly(const [
                1,
                2,
                3,
                4,
                5,
                6,
                7,
              ], timeOfDay: 420),
            ),
          ],
        ),
      ],
    ).isNotEmpty;

void main() {
  group('S03-32 AC1: "Not in the current plan" reads the plan in effect '
      'today', () {
    test('S03-32 AC1: on 2026-11-29 Brush management (v1) is not flagged and '
        'Water source checks (v2, from 2027) is', () {
      final today = at(2026, 11, 29);
      expect(flagged('brush', today), isFalse);
      expect(flagged('water', today), isTrue);
      expect(
        choreSubject(
          practiceKey: 'brush',
          title: null,
          plans: plans,
          today: today,
        ).title,
        'Brush management',
      );
    });

    test('S03-32 AC1: on 2027-01-01 Brush management is flagged and Water '
        "source checks isn't", () {
      final today = at(2027, 1, 1);
      expect(flagged('brush', today), isTrue);
      expect(flagged('water', today), isFalse);
      // Named from the latest version that has it.
      expect(
        choreSubject(
          practiceKey: 'brush',
          title: null,
          plans: plans,
          today: today,
        ).title,
        'Brush management',
      );
    });

    test('S03-32 AC1: a practice of the version in effect that is limited to '
        'other years is flagged', () {
      final limited = practice(
        'Brush management',
        Activity.habitatControl,
        1,
        12,
        key: 'brush',
        years: const [2027],
      );
      final only2027 = PropertyPlans(
        versions: [version()],
        practicesByVersion: {
          'v1': [limited],
        },
      );
      expect(flagged('brush', at(2026, 11, 29), on: only2027), isTrue);
      expect(flagged('brush', at(2027, 3, 1), on: only2027), isFalse);
    });

    test('S03-32 AC1: with no version in effect today, every practice chore '
        'is flagged', () {
      final before = at(2025, 6, 1);
      expect(flagged('brush', before), isTrue);
      expect(flagged('feeders', before), isTrue);
      final none = PropertyPlans(
        versions: const [],
        practicesByVersion: const {},
      );
      expect(flagged('brush', at(2026, 11, 29), on: none), isTrue);
    });

    test('S03-32 AC1: a custom chore ("Something else") is never flagged', () {
      for (final today in [at(2025, 6, 1), at(2026, 11, 29), at(2027, 1, 1)]) {
        expect(flagged(null, today), isFalse);
      }
    });

    test('S03-32 AC1: a chore is flagged exactly when S03-3 AC4 gives its '
        'year-round practice no reminder on today', () {
      final limited = PropertyPlans(
        versions: [v1, v2],
        practicesByVersion: {
          'v1': [
            brushYearRound,
            practice(
              'Feeders',
              Activity.supplementalFood,
              1,
              12,
              key: 'feeders',
              years: const [2026],
            ),
          ],
          'v2': [waterYearRound],
        },
      );
      for (final day in [
        at(2025, 12, 31),
        at(2026, 1, 1),
        at(2026, 11, 29),
        at(2026, 12, 31),
        at(2027, 1, 1),
        at(2027, 6, 15),
      ]) {
        for (final key in ['brush', 'water', 'feeders']) {
          expect(
            flagged(key, day, on: limited),
            !remindedOn(key, day, on: limited),
            reason: '$key on $day',
          );
        }
      }
    });

    test('S03-32 AC1: "For" still lists the active version (v2), so a '
        'practice that takes effect later can be picked', () {
      expect(currentPlanPractices(plans).map((p) => p.practiceKey), [
        'water',
        'feeders',
      ]);
    });

    test('S03-32 AC1: PropertyPlans.planOn is what the reminders read', () {
      final input = PropertyScheduleInput(
        id: 'P1',
        name: 'Hilltop Ranch',
        plans: plans,
      );
      for (final day in [at(2025, 1, 1), at(2026, 11, 29), at(2027, 1, 1)]) {
        expect(input.planOn(day)?.version, plans.planOn(day)?.version);
        expect(input.planOn(day)?.practices, plans.planOn(day)?.practices);
      }
      expect(plans.planOn(at(2026, 11, 29))!.version.id, 'v1');
      expect(plans.planOn(at(2027, 1, 1))!.version.id, 'v2');
      expect(plans.planOn(at(2025, 1, 1)), isNull);
    });
  });

  // Changed on 2026-12-04 by S04-29 AC4 (carried-over item 26,
  // observation 294): the preset applies only while no day is chosen under
  // either kind, so `presetApplies` no longer takes the kind shown. Before,
  // Weekly shown with a day of the month chosen, and Monthly shown with a
  // weekday chosen, let the preset apply.
  group('S03-32 AC9: presetApplies', () {
    test('S03-32 AC9: no weekday and no day of the month chosen: the '
        'preset applies; with a weekday chosen, it does not', () {
      expect(
        presetApplies(weekdays: const [], dayOfMonthChosen: false),
        isTrue,
      );
      expect(
        presetApplies(weekdays: const [3, 5], dayOfMonthChosen: false),
        isFalse,
      );
    });

    test('S03-32 AC9: with a day of the month chosen, it does not', () {
      expect(
        presetApplies(weekdays: const [], dayOfMonthChosen: true),
        isFalse,
      );
    });
  });

  group('S04-29 AC4: a day chosen under either kind', () {
    test('S04-29 AC4: a saved "Every Saturday" chore switched to Monthly, '
        'with no day of the month chosen: Saturday is still chosen under '
        'Weekly, so the preset does not apply', () {
      expect(
        presetApplies(
          weekdays: const [DateTime.saturday],
          dayOfMonthChosen: false,
        ),
        isFalse,
      );
    });

    test('S04-29 AC4: a day of the month chosen, then Weekly shown with no '
        'weekday: the preset does not apply', () {
      expect(
        presetApplies(weekdays: const [], dayOfMonthChosen: true),
        isFalse,
      );
      expect(
        presetApplies(weekdays: const [6], dayOfMonthChosen: true),
        isFalse,
      );
    });
  });
}
