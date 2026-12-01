import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/window_reminders.dart';

import 'reminder_fixtures.dart';

List<PlannedNotification> plan(
  DateTime now,
  List<PropertyScheduleInput> properties, {
  ReminderSettings? settings,
  int horizonDays = defaultHorizonDays,
}) => planWindowReminders(
  now: now,
  settings: settings ?? ReminderSettings(),
  properties: properties,
  horizonDays: horizonDays,
);

List<String> keys(List<PlannedNotification> notifications) => [
  for (final n in notifications) n.key,
];

void main() {
  group('S03-2 AC3: Prescribed burning from 2026-11-29', () {
    test('S03-2 AC3: opens on Dec 1 and is halfway on Jan 30; the closing '
        'reminder is past the horizon', () {
      final result = plan(at(2026, 11, 29, 10), [
        hilltop(practices: [burn]),
      ]);
      expect(result, [
        PlannedNotification(
          key: 'P1|windowOpens|2026-12-01',
          kind: ReminderKind.windowOpens,
          propertyId: 'P1',
          fireAt: at(2026, 12, 1, 8),
          title: 'Now in season: Prescribed burning',
          body: 'Hilltop Ranch · Dec–Mar, until Mar 31',
          route: '/schedule?propertyId=P1&month=2026-12',
        ),
        PlannedNotification(
          key: 'P1|windowMidpoint|2027-01-30',
          kind: ReminderKind.windowMidpoint,
          propertyId: 'P1',
          fireAt: at(2027, 1, 30, 8),
          title: 'Not started yet: Prescribed burning',
          body: 'Hilltop Ranch · Halfway through Dec–Mar, until Mar 31',
          route: '/schedule?propertyId=P1&month=2027-01',
        ),
      ]);
    });
  });

  group('S03-2 AC4: Harvest records (Nov–Jan) uses the year of each date '
      '(Q16)', () {
    test('S03-2 AC4: In progress in 2026 and Not started in 2027 gives no '
        'midpoint and a closing reminder', () {
      final result = plan(at(2026, 11, 29, 10), [
        hilltop(
          practices: [harvest],
          progressByYear: {
            2026: [progress(harvest, 2026, inProgress)],
            2027: [progress(harvest, 2027, notStarted)],
          },
        ),
      ]);
      expect(result, [
        PlannedNotification(
          key: 'P1|windowClosing|2027-01-17',
          kind: ReminderKind.windowClosing,
          propertyId: 'P1',
          fireAt: at(2027, 1, 17, 8),
          title: '2 weeks left: Harvest records',
          body: 'Hilltop Ranch · Not started · Window ends Jan 31',
          route: '/schedule?propertyId=P1&month=2027-01',
        ),
      ]);
    });

    test('S03-2 AC4: Not started in 2026 gives the Dec 17 midpoint', () {
      final result = plan(at(2026, 11, 29, 10), [
        hilltop(practices: [harvest]),
      ]);
      expect(keys(result), [
        'P1|windowMidpoint|2026-12-17',
        'P1|windowClosing|2027-01-17',
      ]);
      expect(result.first.title, 'Not started yet: Harvest records');
      expect(
        result.first.body,
        'Hilltop Ranch · Halfway through Nov–Jan, until Jan 31',
      );
    });

    test('S03-2 AC4: Done in 2026 still gets the closing reminder for 2027, '
        'and Done in 2027 drops it', () {
      final done2026 = plan(at(2026, 11, 29, 10), [
        hilltop(
          practices: [harvest],
          progressByYear: {
            2026: [progress(harvest, 2026, done)],
          },
        ),
      ]);
      expect(keys(done2026), ['P1|windowClosing|2027-01-17']);

      final done2027 = plan(at(2026, 11, 29, 10), [
        hilltop(
          practices: [harvest],
          progressByYear: {
            2027: [progress(harvest, 2027, done)],
          },
        ),
      ]);
      expect(keys(done2027), ['P1|windowMidpoint|2026-12-17']);
    });
  });

  test('S03-2 AC5: the closing reminder shows progress toward the target', () {
    final result = plan(at(2027, 2, 1, 9), [
      hilltop(
        practices: [brush],
        progressByYear: {
          2027: [progress(brush, 2027, inProgress, amount: 40)],
        },
      ),
    ]);
    final closing = result.singleWhere(
      (n) => n.kind == ReminderKind.windowClosing,
    );
    expect(closing.fireAt, at(2027, 2, 14, 8));
    expect(
      closing.body,
      'Hilltop Ranch · In progress, 40 of 60 acres · Window ends Feb 28',
    );
    expect(closing.title, '2 weeks left: Brush management');
  });

  test('S03-2 AC5: a Not started practice with a target shows 0 of it', () {
    final result = plan(at(2027, 2, 1, 9), [
      hilltop(practices: [brush]),
    ]);
    expect(
      result.single.body,
      'Hilltop Ranch · Not started, 0 of 60 acres · Window ends Feb 28',
    );
  });

  group('S03-2 AC6: status decides which reminders a practice gets (Q18)', () {
    final spring = practice('Spring disking', Activity.habitatControl, 3, 5);
    final now = at(2027, 2, 20, 9);

    test('S03-2 AC6: Not started gets all three', () {
      expect(
        keys(
          plan(now, [
            hilltop(practices: [spring]),
          ]),
        ),
        [
          'P1|windowOpens|2027-03-01',
          'P1|windowMidpoint|2027-04-16',
          'P1|windowClosing|2027-05-17',
        ],
      );
    });

    test('S03-2 AC6: Done gets none', () {
      final result = plan(now, [
        hilltop(
          practices: [spring],
          progressByYear: {
            2027: [progress(spring, 2027, done)],
          },
        ),
      ]);
      expect(result, isEmpty);
    });

    test('S03-2 AC6: In progress gets opens and closing, no midpoint', () {
      final result = plan(now, [
        hilltop(
          practices: [spring],
          progressByYear: {
            2027: [progress(spring, 2027, inProgress)],
          },
        ),
      ]);
      expect(keys(result), [
        'P1|windowOpens|2027-03-01',
        'P1|windowClosing|2027-05-17',
      ]);
      expect(
        result.last.body,
        'Hilltop Ranch · In progress · Window ends May 31',
      );
    });
  });

  group('S03-2 AC7: practices on the same day become one notification', () {
    test('S03-2 AC7: two practices that open on Dec 1', () {
      final piles = practice(
        'Winter brush piles',
        Activity.supplementalShelter,
        12,
        1,
      );
      final result = plan(at(2026, 11, 29, 10), [
        // Plan order puts the custom practice first; activity order wins.
        hilltop(practices: [piles, burn]),
      ]);
      final opens = result.singleWhere((n) => n.key.contains('windowOpens'));
      expect(opens.key, 'P1|windowOpens|2026-12-01');
      expect(opens.title, 'Now in season: 2 practices');
      expect(
        opens.body,
        'Hilltop Ranch · Prescribed burning and Winter brush piles',
      );
    });

    test('S03-2 AC7: five practices are capped at three names, in activity '
        'enum order and then plan order', () {
      PlannedPracticeInfo dec(String name, Activity activity) =>
          practice(name, activity, 12, 2);
      final result = plan(at(2026, 11, 29, 10), [
        hilltop(
          practices: [
            dec('E', Activity.census),
            dec('C', Activity.predatorControl),
            dec('A', Activity.habitatControl),
            dec('D', Activity.supplementalFood),
            dec('B', Activity.habitatControl),
          ],
        ),
      ]);
      final opens = result.first;
      expect(opens.title, 'Now in season: 5 practices');
      expect(opens.body, 'Hilltop Ranch · A, B, C and 2 more');
    });

    test('S03-2 AC7: the plural midpoint and closing texts', () {
      final disking = practice(
        'Winter disking',
        Activity.habitatControl,
        12,
        3,
      );
      final result = plan(at(2027, 1, 1, 9), [
        hilltop(practices: [burn, disking]),
      ]);
      expect(keys(result), [
        'P1|windowMidpoint|2027-01-30',
        'P1|windowClosing|2027-03-17',
      ]);
      expect(result[0].title, 'Not started yet: 2 practices');
      expect(
        result[0].body,
        'Hilltop Ranch · Halfway through their windows: Prescribed burning '
        'and Winter disking',
      );
      expect(result[1].title, '2 weeks left: 2 practices');
      expect(
        result[1].body,
        'Hilltop Ranch · Windows end soon: Prescribed burning and Winter '
        'disking',
      );
    });

    test('S03-2 AC7: year-round windows open together on Jan 1, as '
        '"Year-round" (Q18)', () {
      final traps = practice('Trapping', Activity.predatorControl, 2, 1);
      final both = plan(at(2026, 12, 20, 9), [
        hilltop(practices: [feeders, traps]),
      ]);
      expect(keys(both), ['P1|windowOpens|2027-01-01']);
      expect(both.single.title, 'Now in season: 2 practices');
      // Predator control comes before Supplemental food.
      expect(
        both.single.body,
        'Hilltop Ranch · Trapping and Feeders and mineral supplements',
      );
      final alone = plan(at(2026, 12, 20, 9), [
        hilltop(practices: [traps]),
      ]);
      expect(alone.single.title, 'Now in season: Trapping');
      expect(alone.single.body, 'Hilltop Ranch · Year-round, until Dec 31');
    });
  });

  test('S03-2 AC8: a practice limited to 2027 gets no 2026 "opens" but its '
      '2027 midpoint', () {
    final limited = practice(
      'Winter burn',
      Activity.habitatControl,
      12,
      2,
      years: [2027],
    );
    final result = plan(at(2026, 11, 29, 10), [
      hilltop(practices: [limited]),
    ]);
    expect(keys(result), [
      'P1|windowMidpoint|2027-01-15',
      'P1|windowClosing|2027-02-14',
    ]);
  });

  test('S03-2 AC9: the version in effect on each reminder\'s date decides', () {
    final v1 = version(
      status: PlanVersionStatus.superseded,
      to: at(2026, 12, 31),
    );
    final v2 = version(id: 'v2', number: 2, from: at(2027, 1, 1));
    final result = plan(at(2026, 11, 29, 10), [
      hilltop(
        versions: [v1, v2],
        practicesByVersion: {
          'v1': [burn],
          'v2': [feeders],
        },
      ),
    ]);
    expect(keys(result), [
      'P1|windowOpens|2026-12-01',
      // Feeders, year-round, opens on Jan 1 under v2.
      'P1|windowOpens|2027-01-01',
    ]);
    expect(result.first.title, 'Now in season: Prescribed burning');
  });

  group('S03-2 AC10: only times after now, through today + 90 days', () {
    test('S03-2 AC10: now 10:00 on Dec 1 leaves out that day\'s 08:00', () {
      final result = plan(at(2026, 12, 1, 10), [
        hilltop(practices: [burn]),
      ]);
      expect(keys(result), ['P1|windowMidpoint|2027-01-30']);
    });

    test('S03-2 AC10: now 07:59 on Dec 1 keeps it, and 08:00 does not', () {
      final kept = plan(at(2026, 12, 1, 7, 59), [
        hilltop(practices: [burn]),
      ]);
      expect(kept.first.key, 'P1|windowOpens|2026-12-01');
      final atEight = plan(at(2026, 12, 1, 8), [
        hilltop(practices: [burn]),
      ]);
      expect(keys(atEight), isNot(contains('P1|windowOpens|2026-12-01')));
    });

    test(
      'S03-2 AC10: today + 90 days is included and the day after is not',
      () {
        // 2026-09-02 + 90 days is 2026-12-01.
        final included = plan(at(2026, 9, 2, 9), [
          hilltop(practices: [burn]),
        ]);
        expect(keys(included), ['P1|windowOpens|2026-12-01']);
        final excluded = plan(at(2026, 9, 1, 9), [
          hilltop(practices: [burn]),
        ]);
        expect(excluded, isEmpty);
      },
    );

    test('S03-2 AC10: a shorter horizon is honoured', () {
      final result = plan(at(2026, 11, 29, 10), [
        hilltop(practices: [burn]),
      ], horizonDays: 2);
      expect(keys(result), ['P1|windowOpens|2026-12-01']);
      expect(
        () => plan(at(2026, 11, 29, 10), const [], horizonDays: -1),
        throwsRangeError,
      );
    });
  });

  group('S03-2 AC11: the settings choose the kinds', () {
    final now = at(2027, 2, 20, 9);
    final spring = practice('Spring disking', Activity.habitatControl, 3, 5);
    List<ReminderKind> kinds(ReminderSettings settings) => [
      for (final n in plan(now, [
        hilltop(practices: [spring]),
      ], settings: settings))
        n.kind,
    ];

    test('S03-2 AC11: each kind can be turned off', () {
      expect(kinds(ReminderSettings(windowOpens: false)), [
        ReminderKind.windowMidpoint,
        ReminderKind.windowClosing,
      ]);
      expect(kinds(ReminderSettings(windowMidpoint: false)), [
        ReminderKind.windowOpens,
        ReminderKind.windowClosing,
      ]);
      expect(kinds(ReminderSettings(windowClosing: false)), [
        ReminderKind.windowOpens,
        ReminderKind.windowMidpoint,
      ]);
    });

    test('S03-2 AC11: onlyMonthly gives no window reminders', () {
      expect(kinds(ReminderSettings(onlyMonthly: true)), isEmpty);
    });

    test('S03-2 AC11: the reminder time sets the time of day', () {
      final result = plan(now, [
        hilltop(practices: [spring]),
      ], settings: ReminderSettings(time: 18 * 60 + 30));
      expect(times(result), [
        '2027-03-01 18:30',
        '2027-04-16 18:30',
        '2027-05-17 18:30',
      ]);
    });
  });

  group('S03-2 AC12: nothing to remind about, and nothing throws', () {
    final now = at(2026, 11, 29, 10);

    test('S03-2 AC12: a version with no practices', () {
      expect(plan(now, [hilltop()]), isEmpty);
    });

    test('S03-2 AC12: a property with no saved version', () {
      expect(plan(now, [hilltop(versions: const [])]), isEmpty);
      expect(
        plan(now, [
          hilltop(
            versions: [version(status: PlanVersionStatus.draft)],
            practices: [burn],
          ),
        ]),
        isEmpty,
      );
    });

    test('S03-2 AC12: a version that does not apply in the year', () {
      expect(
        plan(now, [
          hilltop(
            versions: [version(startYear: 2028, from: at(2026, 1, 1))],
            practices: [burn],
          ),
        ]),
        isEmpty,
      );
      expect(
        plan(now, [
          hilltop(
            versions: [version(startYear: 2024, endYear: 2025)],
            practices: [burn],
          ),
        ]),
        isEmpty,
      );
    });

    test('S03-2 AC12: no properties', () {
      expect(plan(now, const []), isEmpty);
    });
  });

  group('S03-2 edge cases', () {
    test('S03-2 AC2: a Dec–Feb season closing on Feb 15 of a leap year '
        'ends Feb 29', () {
      final winter = practice('Winter feeding', Activity.habitatControl, 12, 2);
      final result = plan(at(2027, 11, 20, 9), [
        hilltop(practices: [winter]),
      ]);
      expect(keys(result), [
        'P1|windowOpens|2027-12-01',
        'P1|windowMidpoint|2028-01-15',
        'P1|windowClosing|2028-02-15',
      ]);
      expect(
        result.last.body,
        'Hilltop Ranch · Not started · Window ends Feb 29',
      );
      expect(result.first.body, 'Hilltop Ranch · Dec–Feb, until Feb 29');
    });

    test('S03-2 AC4: a season that wraps is judged by each date\'s year even '
        'after a plan limited to 2026 ends', () {
      final only2026 = practice(
        'Harvest 2026',
        Activity.census,
        11,
        1,
        years: [2026],
      );
      final result = plan(at(2026, 11, 29, 10), [
        hilltop(practices: [only2026]),
      ]);
      // The midpoint falls in 2026; the closing date in 2027, when it
      // doesn't apply.
      expect(keys(result), ['P1|windowMidpoint|2026-12-17']);
    });

    test('S03-2 AC9: a retired practice gets no reminders after it is '
        'dropped (S02-16)', () {
      final v1 = version(
        status: PlanVersionStatus.superseded,
        to: at(2027, 1, 20),
      );
      final v2 = version(id: 'v2', number: 2, from: at(2027, 1, 21));
      final result = plan(at(2027, 1, 1, 9), [
        hilltop(
          versions: [v1, v2],
          practicesByVersion: {
            'v1': [burn],
            'v2': const [],
          },
        ),
      ]);
      expect(result, isEmpty);
    });

    test('S03-2 AC9: a practice added after its window ended gets no window '
        'reminders that year (S02-23 AC9)', () {
      final v1 = version(
        status: PlanVersionStatus.superseded,
        to: at(2026, 10, 31),
      );
      final v2 = version(id: 'v2', number: 2, from: at(2026, 11, 1));
      final result = plan(at(2026, 11, 5, 9), [
        hilltop(
          versions: [v1, v2],
          practicesByVersion: {
            'v1': const [],
            'v2': [water],
          },
        ),
      ]);
      expect(result, isEmpty);
    });

    test('S03-2 AC16: the time of day stays 08:00 across daylight-saving '
        'changes', () {
      final spring = practice('Spring disking', Activity.habitatControl, 3, 5);
      final fall = practice('Fall disking', Activity.habitatControl, 10, 11);
      final march = plan(at(2027, 2, 20, 9), [
        hilltop(practices: [spring]),
      ]);
      final november = plan(at(2027, 9, 20, 9), [
        hilltop(practices: [fall]),
      ]);
      for (final n in [...march, ...november]) {
        expect((n.fireAt.hour, n.fireAt.minute), (8, 0), reason: n.key);
        expect(n.fireAt.isUtc, isTrue);
      }
      expect(times(november), [
        '2027-10-01 08:00',
        '2027-10-31 08:00',
        '2027-11-16 08:00',
      ]);
    });

    test(
      'S03-2 AC10: a local now and a UTC now with the same fields agree',
      () {
        final properties = [
          hilltop(practices: [burn]),
        ];
        expect(
          plan(DateTime(2026, 12, 1, 7, 59), properties),
          plan(at(2026, 12, 1, 7, 59), properties),
        );
      },
    );
  });

  group('S03-2 AC16: output', () {
    test('S03-2 AC16: sorted by fireAt, then key, across properties, and the '
        'same inputs give the same output', () {
      final properties = [
        hilltop(id: 'P2', name: 'Creek Place', practices: [burn, harvest]),
        hilltop(practices: [burn, harvest]),
      ];
      final first = plan(at(2026, 11, 29, 10), properties);
      expect(keys(first), [
        'P1|windowOpens|2026-12-01',
        'P2|windowOpens|2026-12-01',
        'P1|windowMidpoint|2026-12-17',
        'P2|windowMidpoint|2026-12-17',
        'P1|windowClosing|2027-01-17',
        'P2|windowClosing|2027-01-17',
        'P1|windowMidpoint|2027-01-30',
        'P2|windowMidpoint|2027-01-30',
      ]);
      expect(first[1].body, 'Creek Place · Dec–Mar, until Mar 31');
      expect(first[1].route, '/schedule?propertyId=P2&month=2026-12');
      expect(first[1].propertyId, 'P2');
      expect(plan(at(2026, 11, 29, 10), properties), first);
    });
  });
}
