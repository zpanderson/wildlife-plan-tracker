import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/monthly_plan.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import 'reminder_fixtures.dart';

List<PlannedNotification> plan(
  DateTime now,
  List<PropertyScheduleInput> properties, {
  ReminderSettings? settings,
}) => planMonthlyNotifications(
  now: now,
  settings: settings ?? ReminderSettings(),
  properties: properties,
);

final cameras = ChoreInfo(
  id: 'c2',
  title: 'Check game cameras',
  rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
);

/// AC8's statuses for 2026; [feedersStatus] changes Feeders (AC10).
List<PracticeProgress> statuses2026({
  PracticeStatus feedersStatus = inProgress,
}) => [
  progress(burn, 2026, notStarted),
  progress(brush, 2026, inProgress),
  progress(water, 2026, notStarted),
  progress(feeders, 2026, feedersStatus),
  progress(harvest, 2026, done),
  progress(spotlight, 2026, done),
];

/// The S03-3 fixture: v1's six practices, AC8's 2026 statuses, the custom
/// chore "Check game cameras" and a report due Jan 15.
PropertyScheduleInput fixture({
  String id = 'P1',
  String name = 'Hilltop Ranch',
  PracticeStatus feedersStatus = inProgress,
  List<ChoreInfo>? chores,
  MonthDay? reportDue,
  ReportRequirement reportRequirement = ReportRequirement.unknown,
}) => hilltop(
  id: id,
  name: name,
  practices: s033Practices,
  progressByYear: {2026: statuses2026(feedersStatus: feedersStatus)},
  chores: chores ?? [cameras],
  reportDue: reportDue ?? MonthDay(1, 15),
  reportRequirement: reportRequirement,
);

void main() {
  group('S03-3 AC7: when the monthly notification fires', () {
    test('S03-3 AC7: day 1 at 08:00 from 2026-11-29', () {
      expect(times(plan(at(2026, 11, 29, 10), [fixture()])), [
        '2026-12-01 08:00',
        '2027-01-01 08:00',
        '2027-02-01 08:00',
      ]);
    });

    test('S03-3 AC7: day 15', () {
      expect(
        times(
          plan(at(2026, 11, 29, 10), [
            fixture(),
          ], settings: ReminderSettings(monthlyDay: 15)),
        ),
        ['2026-12-15 08:00', '2027-01-15 08:00', '2027-02-15 08:00'],
      );
    });

    test('S03-3 AC7: from 2026-12-01 09:00, December\'s has passed', () {
      expect(times(plan(at(2026, 12, 1, 9), [fixture()])), [
        '2027-01-01 08:00',
        '2027-02-01 08:00',
        '2027-03-01 08:00',
      ]);
    });

    test('S03-3 AC7: the monthly time, and day 28 in February', () {
      expect(
        times(
          plan(at(2027, 1, 1, 0), [
            fixture(),
          ], settings: ReminderSettings(monthlyDay: 28, monthlyTime: 19 * 60)),
        ),
        ['2027-01-28 19:00', '2027-02-28 19:00', '2027-03-28 19:00'],
      );
    });
  });

  group('S03-3 AC8 to AC10: the body', () {
    test('S03-3 AC8: the December 2026 notification', () {
      final december = plan(at(2026, 11, 29, 10), [fixture()]).first;
      expect(december.title, 'December plan: Hilltop Ranch');
      expect(
        december.body,
        'In season: Prescribed burning, Brush management and Feeders and '
        'mineral supplements\n'
        'Overdue: Water source checks\n'
        'Chores: Feeders and mineral supplements and Check game cameras\n'
        '3-of-7: 1 of 7 met. Not met yet, 2 more needed.\n'
        'Annual report due Jan 15, 2027',
      );
    });

    test('S03-3 AC9: the January 2027 notification uses 2027\'s statuses', () {
      final january = plan(at(2026, 11, 29, 10), [fixture()])[1];
      expect(january.title, 'January plan: Hilltop Ranch');
      expect(
        january.body,
        'In season: Prescribed burning, Brush management, Feeders and mineral '
        'supplements and 1 more\n'
        'Chores: Feeders and mineral supplements and Check game cameras\n'
        '3-of-7: 0 of 7 met. Not met yet, 3 more needed.\n'
        'Annual report due Jan 15, 2027',
      );
    });

    test('S03-3 AC9: the February 2027 notification has no report line', () {
      final february = plan(at(2026, 11, 29, 10), [fixture()])[2];
      expect(february.title, 'February plan: Hilltop Ranch');
      expect(
        february.body,
        'In season: Prescribed burning, Brush management and Feeders and '
        'mineral supplements\n'
        'Chores: Feeders and mineral supplements and Check game cameras\n'
        '3-of-7: 0 of 7 met. Not met yet, 3 more needed.',
      );
    });

    test('S03-3 AC10: the on-track warning follows the 3-of-7 line', () {
      final december = plan(at(2026, 11, 29, 10), [
        fixture(feedersStatus: notStarted),
      ]).first;
      expect(december.body.split('\n'), [
        'In season: Prescribed burning, Brush management and Feeders and '
            'mineral supplements',
        'Overdue: Water source checks',
        'Chores: Feeders and mineral supplements and Check game cameras',
        '3-of-7: 1 of 7 met. Not met yet, 2 more needed.',
        'On track: 2 of 7 activities, with 1 month left in 2026. At least 3 '
            'are needed.',
        'Annual report due Jan 15, 2027',
      ]);
    });

    test('S03-3 AC8: "Minimum met" when three activities are met', () {
      final body = monthlyPlanBody(
        hilltop(
          practices: s033Practices,
          progressByYear: {
            2026: [
              progress(burn, 2026, done),
              progress(water, 2026, done),
              progress(harvest, 2026, done),
            ],
          },
        ),
        at(2026, 12, 1),
      );
      expect(body, contains('3-of-7: 3 of 7 met. Minimum met.'));
    });

    test(
      'S03-3 AC8: disabled and practice chores are not in the Chores line',
      () {
        final body = monthlyPlanBody(
          fixture(
            chores: [
              ChoreInfo(
                id: 'off',
                title: 'Old chore',
                rule: ChoreRule.weekly([1], timeOfDay: 0),
                enabled: false,
              ),
              ChoreInfo(
                id: 'p',
                practiceKey: burn.practiceKey,
                rule: ChoreRule.weekly([1], timeOfDay: 0),
              ),
            ],
          ),
          at(2026, 12, 1),
        )!;
        expect(
          body.split('\n'),
          contains('Chores: Feeders and mineral supplements'),
        );
      },
    );

    test(
      'S03-3 AC8: a Feb 29 due date is named Feb 28 in a year without it',
      () {
        final body = monthlyPlanBody(
          fixture(reportDue: MonthDay(2, 29)),
          at(2027, 1, 1),
        )!;
        expect(body.split('\n').last, 'Annual report due Feb 28, 2027');
        final leap = monthlyPlanBody(
          fixture(reportDue: MonthDay(2, 29)),
          at(2028, 2, 1),
        )!;
        expect(leap.split('\n').last, 'Annual report due Feb 29, 2028');
      },
    );

    test('S03-3 AC8: the report line ignores the reportDue setting but not '
        '"Report required" No', () {
      final result = plan(at(2026, 11, 29, 10), [
        fixture(),
      ], settings: ReminderSettings(reportDue: false));
      expect(result.first.body, endsWith('Annual report due Jan 15, 2027'));
      final notRequired = plan(at(2026, 11, 29, 10), [
        fixture(reportRequirement: ReportRequirement.notRequired),
      ]);
      expect(notRequired.first.body, isNot(contains('Annual report')));
    });

    test('S03-3 AC8: a practice added after its window ended is overdue '
        '(S02-23 AC9)', () {
      final v1 = version(
        status: PlanVersionStatus.superseded,
        to: at(2026, 10, 31),
      );
      final v2 = version(id: 'v2', number: 2, from: at(2026, 11, 1));
      final body = monthlyPlanBody(
        hilltop(
          versions: [v1, v2],
          practicesByVersion: {
            'v1': [burn],
            'v2': [burn, water],
          },
        ),
        at(2026, 12, 1),
      )!;
      expect(body.split('\n'), contains('Overdue: Water source checks'));
    });

    test('S03-3 AC8: a retired practice is not listed (S02-16)', () {
      final v1 = version(
        status: PlanVersionStatus.superseded,
        to: at(2026, 11, 30),
      );
      final v2 = version(id: 'v2', number: 2, from: at(2026, 12, 1));
      final body = monthlyPlanBody(
        hilltop(
          versions: [v1, v2],
          practicesByVersion: {
            'v1': [burn, water, feeders],
            'v2': [feeders],
          },
        ),
        at(2026, 12, 1),
      )!;
      expect(body, isNot(contains('Prescribed burning')));
      expect(body, isNot(contains('Water source checks')));
      expect(
        body.split('\n').first,
        'In season: Feeders and mineral supplements',
      );
    });

    test('S03-3 AC8: a practice limited to other years is not listed', () {
      final burn2027 = practice(
        'Prescribed burning',
        burn.activity,
        12,
        3,
        key: burn.practiceKey,
        years: [2027],
      );
      final body = monthlyPlanBody(
        hilltop(practices: [burn2027, feeders]),
        at(2026, 12, 1),
      )!;
      expect(
        body.split('\n').first,
        'In season: Feeders and mineral supplements',
      );
    });
  });

  test('S03-3 AC11: kind, key and route', () {
    final result = plan(at(2026, 11, 29, 10), [fixture()]);
    expect(
      [for (final n in result) n.kind],
      [for (var i = 0; i < 3; i++) ReminderKind.monthlyPlan],
    );
    expect(
      [for (final n in result) n.key],
      [
        'P1|monthlyPlan|2026-12',
        'P1|monthlyPlan|2027-01',
        'P1|monthlyPlan|2027-02',
      ],
    );
    expect(
      [for (final n in result) n.route],
      [
        '/schedule?propertyId=P1&month=2026-12',
        '/schedule?propertyId=P1&month=2027-01',
        '/schedule?propertyId=P1&month=2027-02',
      ],
    );
    expect(result.first.propertyId, 'P1');
  });

  group('S03-3 AC12: properties and settings', () {
    final now = at(2026, 11, 29, 10);

    test('S03-3 AC12: one notification per property each month', () {
      final result = plan(now, [
        fixture(id: 'P2', name: 'Creek Place'),
        fixture(),
      ]);
      expect(
        [for (final n in result) n.key],
        [
          'P1|monthlyPlan|2026-12',
          'P2|monthlyPlan|2026-12',
          'P1|monthlyPlan|2027-01',
          'P2|monthlyPlan|2027-01',
          'P1|monthlyPlan|2027-02',
          'P2|monthlyPlan|2027-02',
        ],
      );
      expect(result[1].title, 'December plan: Creek Place');
      expect(result[1].route, '/schedule?propertyId=P2&month=2026-12');
    });

    test('S03-3 AC12: monthly off gives none', () {
      expect(
        plan(now, [fixture()], settings: ReminderSettings(monthly: false)),
        isEmpty,
      );
    });

    test('S03-3 AC12: onlyMonthly on still gives them, even with monthly '
        'off', () {
      expect(
        plan(now, [fixture()], settings: ReminderSettings(onlyMonthly: true)),
        hasLength(3),
      );
      expect(
        plan(now, [
          fixture(),
        ], settings: ReminderSettings(onlyMonthly: true, monthly: false)),
        hasLength(3),
      );
    });
  });

  group('S03-3 AC13: nothing in the plan', () {
    final now = at(2026, 11, 29, 10);

    test('S03-3 AC13: no version in effect gives none', () {
      expect(plan(now, [hilltop(versions: const [])]), isEmpty);
      expect(
        plan(now, [
          hilltop(
            versions: [version(from: at(2027, 6, 1))],
            practices: s033Practices,
          ),
        ]),
        isEmpty,
      );
    });

    test('S03-3 AC13: a version with no practices, or none applying in the '
        'year, gives none', () {
      expect(
        plan(now, [
          hilltop(chores: [cameras]),
        ]),
        isEmpty,
      );
      expect(
        plan(now, [
          hilltop(
            practices: [
              practice('Late burn', burn.activity, 12, 3, years: [2030]),
            ],
          ),
        ]),
        isEmpty,
      );
      expect(
        plan(now, [
          hilltop(versions: [version(startYear: 2028, from: at(2026, 1, 1))]),
        ]),
        isEmpty,
      );
    });

    test('S03-3 AC13: with a report line, the body is only that line', () {
      final result = plan(now, [
        hilltop(chores: [cameras], reportDue: MonthDay(1, 15)),
      ]);
      expect(
        [for (final n in result) n.key],
        ['P1|monthlyPlan|2026-12', 'P1|monthlyPlan|2027-01'],
      );
      for (final n in result) {
        expect(n.body, 'Annual report due Jan 15, 2027');
      }
      final noVersion = plan(now, [
        hilltop(versions: const [], reportDue: MonthDay(1, 15)),
      ]);
      expect(noVersion.first.body, 'Annual report due Jan 15, 2027');
    });
  });
}
