import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';

import 'reminder_fixtures.dart';

List<PlannedNotification> plan(
  DateTime now,
  List<PropertyScheduleInput> properties, {
  ReminderSettings? settings,
}) => planChoreReminders(
  now: now,
  settings: settings ?? ReminderSettings(),
  properties: properties,
);

ChoreInfo fillFeeders({bool enabled = true}) => ChoreInfo(
  id: 'c1',
  title: 'Fill feeders',
  rule: ChoreRule.weekly([4, 1], timeOfDay: 7 * 60),
  enabled: enabled,
);

ChoreInfo monthlyChore(int day, {int timeOfDay = 18 * 60}) => ChoreInfo(
  id: 'm1',
  title: 'Check fences',
  rule: ChoreRule.monthly(day, timeOfDay: timeOfDay),
);

ChoreInfo waterChore() => ChoreInfo(
  id: 'w1',
  practiceKey: water.practiceKey,
  rule: ChoreRule.weekly([1], timeOfDay: 6 * 60),
);

void main() {
  group('S03-3 AC1: choreRuleLabel', () {
    test('S03-3 AC1: weekly on one day, two days (Monday first) and every '
        'day', () {
      expect(
        choreRuleLabel(ChoreRule.weekly([1], timeOfDay: 7 * 60)),
        'Every Monday at 7:00 AM',
      );
      expect(
        choreRuleLabel(ChoreRule.weekly([4, 1], timeOfDay: 7 * 60)),
        'Every Monday and Thursday at 7:00 AM',
      );
      expect(
        choreRuleLabel(
          ChoreRule.weekly([7, 6, 5, 4, 3, 2, 1], timeOfDay: 7 * 60),
        ),
        'Every day at 7:00 AM',
      );
    });

    test('S03-3 AC1: monthly', () {
      expect(
        choreRuleLabel(ChoreRule.monthly(15, timeOfDay: 18 * 60 + 30)),
        'Monthly on day 15 at 6:30 PM',
      );
    });

    test('S03-3 AC1: three to six days are all named, Sunday last', () {
      expect(
        choreRuleLabel(ChoreRule.weekly([5, 1, 3], timeOfDay: 0)),
        'Every Monday, Wednesday and Friday at 12:00 AM',
      );
      expect(
        choreRuleLabel(ChoreRule.weekly([7, 1, 2, 3, 4, 5], timeOfDay: 720)),
        'Every Monday, Tuesday, Wednesday, Thursday, Friday and Sunday at '
        '12:00 PM',
      );
      expect(
        choreRuleLabel(ChoreRule.weekly([1, 1], timeOfDay: 7 * 60)),
        'Every Monday at 7:00 AM',
      );
    });

    test('S03-3 AC1: times of day', () {
      expect(formatTimeOfDay(0), '12:00 AM');
      expect(formatTimeOfDay(7 * 60), '7:00 AM');
      expect(formatTimeOfDay(12 * 60), '12:00 PM');
      expect(formatTimeOfDay(18 * 60 + 30), '6:30 PM');
      expect(formatTimeOfDay(lastMinuteOfDay), '11:59 PM');
      expect(() => formatTimeOfDay(24 * 60), throwsRangeError);
      expect(() => formatTimeOfDay(-1), throwsRangeError);
    });

    test('S03-3 AC1: a rule that can\'t fire is refused', () {
      expect(() => ChoreRule.weekly([], timeOfDay: 0), throwsArgumentError);
      expect(() => ChoreRule.weekly([8], timeOfDay: 0), throwsRangeError);
      expect(() => ChoreRule.monthly(0, timeOfDay: 0), throwsRangeError);
      expect(() => ChoreRule.monthly(32, timeOfDay: 0), throwsRangeError);
      expect(
        () => ChoreRule.monthly(1, timeOfDay: lastMinuteOfDay + 1),
        throwsRangeError,
      );
      expect(
        () => ChoreInfo(id: 'x', rule: ChoreRule.monthly(1, timeOfDay: 0)),
        throwsArgumentError,
      );
    });
  });

  test('S03-3 AC2: "Fill feeders" on Mondays and Thursdays from Sunday '
      '2026-11-29', () {
    final result = plan(at(2026, 11, 29, 10), [
      hilltop(chores: [fillFeeders()]),
    ]);
    expect(result, hasLength(26));
    expect(result.first.fireAt, at(2026, 11, 30, 7));
    expect(result.last.fireAt, at(2027, 2, 25, 7));
    for (final n in result) {
      expect(n.title, 'Fill feeders');
      expect(n.body, 'Hilltop Ranch · Every Monday and Thursday at 7:00 AM');
      expect(n.route, '/home?propertyId=P1');
      expect(n.kind, ReminderKind.chore);
      expect(n.propertyId, 'P1');
      expect(n.key, 'c1|${isoDate(n.fireAt)}');
      expect(n.fireAt.weekday, anyOf(DateTime.monday, DateTime.thursday));
    }
    expect(result.first.key, 'c1|2026-11-30');
  });

  group('S03-3 AC3: a monthly chore in shorter months', () {
    test('S03-3 AC3: day 31 from 2027-01-15', () {
      expect(
        times(
          plan(at(2027, 1, 15, 9), [
            hilltop(chores: [monthlyChore(31)]),
          ]),
        ),
        ['2027-01-31 18:00', '2027-02-28 18:00', '2027-03-31 18:00'],
      );
    });

    test('S03-3 AC3: day 31 from 2028-01-15, a leap year', () {
      expect(
        times(
          plan(at(2028, 1, 15, 9), [
            hilltop(chores: [monthlyChore(31)]),
          ]),
        ),
        ['2028-01-31 18:00', '2028-02-29 18:00', '2028-03-31 18:00'],
      );
    });

    test('S03-3 AC3: day 30 from 2027-01-15', () {
      expect(
        times(
          plan(at(2027, 1, 15, 9), [
            hilltop(chores: [monthlyChore(30)]),
          ]),
        ),
        ['2027-01-30 18:00', '2027-02-28 18:00', '2027-03-30 18:00'],
      );
    });

    test('S03-3 AC3: day 31 in a 30-day month comes on the 30th', () {
      expect(
        times(
          plan(at(2027, 4, 1, 9), [
            hilltop(chores: [monthlyChore(31)]),
          ]),
        ),
        ['2027-04-30 18:00', '2027-05-31 18:00', '2027-06-30 18:00'],
      );
    });

    test('S03-3 AC3: day 1 crosses the year end on Jan 1', () {
      expect(
        times(
          plan(at(2026, 12, 31, 20), [
            hilltop(chores: [monthlyChore(1)]),
          ]),
        ),
        ['2027-01-01 18:00', '2027-02-01 18:00', '2027-03-01 18:00'],
      );
    });
  });

  group('S03-3 AC4: a chore linked to Water source checks', () {
    test('S03-3 AC4: none in April; Mondays from May 3, titled with the '
        'practice and opening its log form', () {
      final result = plan(at(2027, 4, 20, 8), [
        hilltop(practices: s033Practices, chores: [waterChore()]),
      ]);
      expect(result, isNotEmpty);
      expect(result.first.fireAt, at(2027, 5, 3, 6));
      for (final n in result) {
        expect(n.fireAt.isBefore(at(2027, 5, 1)), isFalse);
        expect(n.fireAt.isAfter(at(2027, 9, 30, 23, 59)), isFalse);
        expect(n.fireAt.weekday, DateTime.monday);
        expect(n.title, 'Water source checks');
        expect(n.body, 'Hilltop Ranch · Every Monday at 6:00 AM');
        expect(n.route, '/log/new?propertyId=P1&practiceKey=water&date=today');
      }
      // Apr 20 + 90 days is Jul 19: May 3 to Jul 19, 12 Mondays.
      expect(result.last.fireAt, at(2027, 7, 19, 6));
      expect(result, hasLength(12));
    });

    test('S03-3 AC4: none on or after the date v2 drops the practice', () {
      final v1 = version(
        status: PlanVersionStatus.superseded,
        to: at(2027, 5, 31),
      );
      final v2 = version(id: 'v2', number: 2, from: at(2027, 6, 1));
      final result = plan(at(2027, 4, 20, 8), [
        hilltop(
          versions: [v1, v2],
          practicesByVersion: {
            'v1': s033Practices,
            'v2': [burn, brush, feeders],
          },
          chores: [waterChore()],
        ),
      ]);
      expect(times(result), [
        '2027-05-03 06:00',
        '2027-05-10 06:00',
        '2027-05-17 06:00',
        '2027-05-24 06:00',
        '2027-05-31 06:00',
      ]);
    });

    test('S03-3 AC4: a practice limited to other years gives none', () {
      final water2026 = practice(
        'Water source checks',
        water.activity,
        5,
        9,
        key: water.practiceKey,
        years: [2026, 2028],
      );
      final result = plan(at(2027, 4, 20, 8), [
        hilltop(practices: [water2026], chores: [waterChore()]),
      ]);
      expect(result, isEmpty);
    });

    test('S03-3 AC4: no plan in effect, or a version with no practices, gives '
        'none for a practice chore, while a custom chore still comes', () {
      final custom = fillFeeders();
      final none = plan(at(2027, 4, 20, 8), [
        hilltop(versions: const [], chores: [waterChore(), custom]),
      ]);
      expect({for (final n in none) n.title}, {'Fill feeders'});
      final empty = plan(at(2027, 4, 20, 8), [
        hilltop(chores: [waterChore()]),
      ]);
      expect(empty, isEmpty);
    });
  });

  group('S03-3 AC5: the wall-clock time holds across daylight-saving '
      'changes', () {
    final mondays = ChoreInfo(
      id: 'mon',
      title: 'Check traps',
      rule: ChoreRule.weekly([1], timeOfDay: 8 * 60),
    );

    test('S03-3 AC5: DST starts 2027-03-14', () {
      final result = plan(at(2027, 3, 1, 6), [
        hilltop(chores: [mondays]),
      ]);
      expect(times(result.take(4)), [
        '2027-03-01 08:00',
        '2027-03-08 08:00',
        '2027-03-15 08:00',
        '2027-03-22 08:00',
      ]);
    });

    test('S03-3 AC5: DST ends 2027-11-07', () {
      final result = plan(at(2027, 10, 25, 6), [
        hilltop(chores: [mondays]),
      ]);
      expect(times(result.take(3)), [
        '2027-10-25 08:00',
        '2027-11-01 08:00',
        '2027-11-08 08:00',
      ]);
      for (final n in result) {
        expect((n.fireAt.hour, n.fireAt.minute), (8, 0));
      }
    });
  });

  group('S03-3 AC6: when chore reminders are planned', () {
    final now = at(2026, 11, 29, 10);

    test('S03-3 AC6: a disabled chore gives none', () {
      expect(
        plan(now, [
          hilltop(chores: [fillFeeders(enabled: false)]),
        ]),
        isEmpty,
      );
    });

    test('S03-3 AC6: chores off gives none', () {
      expect(
        plan(now, [
          hilltop(chores: [fillFeeders()]),
        ], settings: ReminderSettings(chores: false)),
        isEmpty,
      );
    });

    test('S03-3 AC6: onlyMonthly on gives none', () {
      expect(
        plan(now, [
          hilltop(chores: [fillFeeders()]),
        ], settings: ReminderSettings(onlyMonthly: true)),
        isEmpty,
      );
    });

    test('S03-3 AC6: a chore at 10:00 today is left out at 10:00 and kept at '
        '09:59', () {
      final sundays = ChoreInfo(
        id: 'sun',
        title: 'Sunday check',
        rule: ChoreRule.weekly([7], timeOfDay: 10 * 60),
      );
      expect(
        plan(now, [
          hilltop(chores: [sundays]),
        ]).first.fireAt,
        at(2026, 12, 6, 10),
      );
      expect(
        plan(at(2026, 11, 29, 9, 59), [
          hilltop(chores: [sundays]),
        ]).first.fireAt,
        at(2026, 11, 29, 10),
      );
    });
  });
}
