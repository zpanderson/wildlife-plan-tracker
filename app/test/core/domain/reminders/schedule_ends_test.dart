// S04-20: the last notification before the scheduled reminders run out
// (O22, Q180): when it fires, whether it is planned, what it is, and how a
// plan without it cancels it.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_ids.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/plan_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import 'reminder_fixtures.dart';

/// Now, as a wall-clock value: 2026-11-29 10:00. Today + 90 days is
/// 2027-02-27.
final _now = at(2026, 11, 29, 10);

/// Every reminder kind off.
final _allOff = ReminderSettings(
  monthly: false,
  windowOpens: false,
  windowMidpoint: false,
  windowClosing: false,
  reportDue: false,
  chores: false,
);

final _chore = ChoreInfo(
  id: 'c1',
  title: 'Check game cameras',
  rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
);

final _disabledChore = ChoreInfo(
  id: 'c2',
  title: 'Old chore',
  rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
  enabled: false,
);

/// A property with a plan with practices.
PropertyScheduleInput _withPlan() => hilltop(practices: s033Practices);

/// A property with nothing to remind of: a plan with no practices, no
/// chore and no due date.
PropertyScheduleInput _empty() => hilltop();

/// [count] chore-like notifications, [perDay] a day from 2026-11-30, at
/// 6:00, 6:01 and so on.
List<PlannedNotification> _many(int count, {int perDay = 6}) => [
  for (var i = 0; i < count; i++)
    PlannedNotification(
      key: 'c$i|${i ~/ perDay}',
      kind: ReminderKind.chore,
      propertyId: 'P1',
      fireAt: at(2026, 11, 30 + i ~/ perDay, 6, i % perDay),
      title: 'Chore $i',
      body: 'Hilltop Ranch',
      route: '/home?propertyId=P1',
    ),
];

/// The last notification in [planned], or null.
PlannedNotification? _last(Iterable<PlannedNotification> planned) =>
    planned.where((n) => n.kind == ReminderKind.scheduleEnds).singleOrNull;

/// What a run plans from [now] with [settings] for [properties]: S03-3's
/// reminders with the last notification.
List<PlannedNotification> _plan({
  DateTime? now,
  ReminderSettings? settings,
  List<PropertyScheduleInput>? properties,
  int horizonDays = defaultHorizonDays,
}) {
  final when = now ?? _now;
  final rules = settings ?? ReminderSettings();
  final inputs = properties ?? [_withPlan()];
  return withScheduleEnds(
    now: when,
    settings: rules,
    properties: inputs,
    others: planReminders(
      now: when,
      settings: rules,
      properties: inputs,
      horizonDays: horizonDays,
    ),
    horizonDays: horizonDays,
  );
}

void main() {
  group('S04-20 AC1: when the last notification fires', () {
    test('S04-20 AC1: under the cap, on horizonEnd(now, 90) at the reminder '
        'time', () {
      final planned = _plan(settings: ReminderSettings(time: 7 * 60 + 30));
      final last = _last(planned)!;
      expect(horizonEnd(_now, 90), at(2027, 2, 27));
      expect(last.fireAt, at(2027, 2, 27, 7, 30));
      final requests = notificationRequests(planned);
      expect(requests.length, lessThanOrEqualTo(maxScheduledNotifications));
      expect(requests.map((r) => r.key), contains(scheduleEndsKey));
      expect(requests, hasLength(planned.length), reason: 'nothing cut');
    });

    test('S04-20 AC1: 399 others are under the cap: it fires on the '
        'horizon\'s end, and the total is 400', () {
      final planned = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(),
        properties: [_withPlan()],
        others: _many(399),
      );
      expect(_last(planned)!.fireAt, at(2027, 2, 27, 8));
      final requests = notificationRequests(planned);
      expect(requests, hasLength(maxScheduledNotifications));
      expect(requests.last.key, scheduleEndsKey);
    });

    test('S04-20 AC1: more than 399 others are capped at 399, and it fires '
        'on the day of the last one kept, at the reminder time; the total '
        'is 400', () {
      final others = _many(500);
      final planned = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(),
        properties: [_withPlan()],
        others: others,
      );
      expect(planned, hasLength(501), reason: 'the cap is applied later');
      final requests = notificationRequests(planned);
      expect(requests, hasLength(maxScheduledNotifications));
      final kept = [
        for (final r in requests)
          if (r.key != scheduleEndsKey) r.key,
      ];
      // The earliest 399 others: 66 days of six, and three of the 67th.
      expect(kept, [for (final n in others.take(399)) n.key]);
      expect(others[398].fireAt, at(2027, 2, 4, 6, 2));
      expect(_last(planned)!.fireAt, at(2027, 2, 4, 8));
      expect(requests.map((r) => r.key), contains(scheduleEndsKey));
    });

    test('S04-20 AC1: capped, with the reminder time before the last kept '
        'one\'s, it still fires on that day', () {
      final planned = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(time: 5 * 60),
        properties: [_withPlan()],
        others: _many(500),
      );
      expect(_last(planned)!.fireAt, at(2027, 2, 4, 5));
      final requests = notificationRequests(planned);
      expect(requests, hasLength(maxScheduledNotifications));
      expect(requests.first.key, isNot(scheduleEndsKey));
      expect(
        [for (final r in requests) r.key].where((k) => k == scheduleEndsKey),
        hasLength(1),
      );
    });

    test('S04-20 AC1: the cap counts ids, as notificationRequests does: '
        'duplicates don\'t take a place', () {
      final others = [..._many(450), ..._many(10)];
      final planned = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(),
        properties: [_withPlan()],
        others: others,
      );
      expect(_last(planned)!.fireAt, at(2027, 2, 4, 8));
      expect(notificationRequests(planned), hasLength(400));
    });

    test('S04-20 AC1: an instant that isn\'t after now moves to the next '
        'day at the reminder time, never into the past', () {
      // The horizon's end is today, and 8:00 has passed.
      final today = _plan(horizonDays: 0);
      expect(_last(today)!.fireAt, at(2026, 11, 30, 8));
      // The cap cut the list on today: the last one kept fires at 11:00.
      final capped = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(),
        properties: [_withPlan()],
        others: [
          for (var i = 0; i < 5; i++)
            PlannedNotification(
              key: 'c$i|today',
              kind: ReminderKind.chore,
              propertyId: 'P1',
              fireAt: at(2026, 11, 29, 11, i),
              title: 'Chore $i',
              body: 'Hilltop Ranch',
              route: '/home?propertyId=P1',
            ),
        ],
        limit: 3,
      );
      expect(_last(capped)!.fireAt, at(2026, 11, 30, 8));
      expect(notificationRequests(capped, limit: 3), hasLength(3));
      // Exactly now isn't after now.
      expect(
        scheduleEndsAt(now: _now, day: at(2026, 11, 29), timeOfDay: 10 * 60),
        at(2026, 11, 30, 10),
      );
      expect(
        scheduleEndsAt(
          now: _now,
          day: at(2026, 11, 29),
          timeOfDay: 10 * 60 + 1,
        ),
        at(2026, 11, 29, 10, 1),
      );
    });

    test('S04-20 AC1: the day is built from calendar fields, so daylight '
        'saving and month ends don\'t shift it', () {
      // 2027-01-10 + 90 days crosses March 14's change: 2027-04-10.
      final planned = _plan(now: at(2027, 1, 10, 9));
      expect(_last(planned)!.fireAt, at(2027, 4, 10, 8));
      // 2026-12-01 + 90 days crosses a 28-day February: 2027-03-01.
      expect(_last(_plan(now: at(2026, 12, 1, 9)))!.fireAt, at(2027, 3, 1, 8));
    });

    test('S04-20 AC1: a limit below 2 is refused', () {
      expect(
        () => withScheduleEnds(
          now: _now,
          settings: ReminderSettings(),
          properties: [_withPlan()],
          others: const [],
          limit: 1,
        ),
        throwsRangeError,
      );
    });
  });

  group('S04-20 AC2: planned only when a reminder could ever come', () {
    bool could(ReminderSettings settings, List<PropertyScheduleInput> p) =>
        remindersCouldCome(now: _now, settings: settings, properties: p);

    test('S04-20 AC2: a window kind on, with a plan with practices', () {
      for (final settings in [
        _allOff.copyWith(windowOpens: true),
        _allOff.copyWith(windowMidpoint: true),
        _allOff.copyWith(windowClosing: true),
      ]) {
        expect(could(settings, [_withPlan()]), isTrue, reason: '$settings');
        expect(
          could(settings, [
            hilltop(reportDue: MonthDay(1, 15), chores: [_chore]),
          ]),
          isFalse,
          reason: 'no practices: $settings',
        );
      }
    });

    // Changed on 2026-12-04 (S04-41 AC2, AC6, O40): an enabled chore alone
    // no longer counts for the monthly notification, whose body lists
    // chores only beside a plan in effect. It counted before.
    test('S04-20 AC2: the monthly notification on, with a plan with '
        'practices or a report due date; an enabled chore alone no longer '
        'counts (S04-41)', () {
      final monthly = _allOff.copyWith(monthly: true);
      expect(could(monthly, [_withPlan()]), isTrue);
      expect(
        could(monthly, [
          hilltop(chores: [_chore]),
        ]),
        isFalse,
      );
      expect(could(monthly, [hilltop(reportDue: MonthDay(1, 15))]), isTrue);
      expect(
        could(monthly, [
          hilltop(chores: [_disabledChore]),
        ]),
        isFalse,
      );
      expect(could(monthly, [_empty()]), isFalse);
    });

    test('S04-20 AC2: report reminders on, with a report due date', () {
      final report = _allOff.copyWith(reportDue: true);
      expect(could(report, [hilltop(reportDue: MonthDay(1, 15))]), isTrue);
      expect(could(report, [_withPlan()]), isFalse);
      // Marked not required: the report reminders never come for it.
      expect(
        could(report, [
          hilltop(
            reportDue: MonthDay(1, 15),
            reportRequirement: ReportRequirement.notRequired,
          ),
        ]),
        isFalse,
      );
      expect(
        could(report, [
          hilltop(
            reportDue: MonthDay(1, 15),
            reportRequirement: ReportRequirement.required,
          ),
        ]),
        isTrue,
      );
    });

    test('S04-20 AC2: chore reminders on, with an enabled chore', () {
      final chores = _allOff.copyWith(chores: true);
      expect(
        could(chores, [
          hilltop(chores: [_chore]),
        ]),
        isTrue,
      );
      expect(
        could(chores, [
          hilltop(chores: [_disabledChore]),
        ]),
        isFalse,
      );
      expect(could(chores, [_withPlan()]), isFalse);
    });

    test('S04-20 AC2: any property may give the reason', () {
      expect(
        could(_allOff.copyWith(chores: true), [
          _empty(),
          hilltop(id: 'P2', name: 'Creek Place', chores: [_chore]),
        ]),
        isTrue,
      );
    });

    // Changed on 2026-12-04 (S04-41 AC2, AC6, O40): under "Only the monthly
    // plan notification", an enabled chore alone no longer counts.
    test('S04-20 AC2: "Only the monthly plan notification" turns the other '
        'kinds off, and the monthly one on', () {
      final only = ReminderSettings(onlyMonthly: true, monthly: false);
      // Monthly is on: a plan with practices or a due date counts.
      expect(could(only, [_withPlan()]), isTrue);
      expect(could(only, [hilltop(reportDue: MonthDay(1, 15))]), isTrue);
      // A chore alone: the monthly notification has nothing to say, and
      // the chore reminders are off (S04-41 AC2).
      expect(
        could(only, [
          hilltop(chores: [_chore]),
        ]),
        isFalse,
      );
      // With monthly's reasons gone, the other kinds' switches don't count.
      expect(could(only, [_empty()]), isFalse);
      // A plan version with no practices, and a disabled chore: nothing.
      expect(
        could(only, [
          hilltop(chores: [_disabledChore]),
        ]),
        isFalse,
      );
    });

    test('S04-20 AC2: with every kind off, or with no plan, chore or due '
        'date, it isn\'t planned', () {
      final full = [
        hilltop(
          practices: s033Practices,
          chores: [_chore],
          reportDue: MonthDay(1, 15),
        ),
      ];
      expect(could(_allOff, full), isFalse);
      expect(_last(_plan(settings: _allOff, properties: full)), isNull);
      expect(could(ReminderSettings(), [_empty()]), isFalse);
      expect(could(ReminderSettings(), const []), isFalse);
      expect(_last(_plan(properties: [_empty()])), isNull);
      expect(_plan(properties: const []), isEmpty);
    });

    test('S04-20 AC2 (Q180): with reminders on and the next window five '
        'months away, nothing else falls inside the 90 days, and it is '
        'planned on the 90th day', () {
      final planned = _plan(
        settings: _allOff.copyWith(windowOpens: true),
        properties: [
          hilltop(
            practices: [
              practice('Spring planting', Activity.habitatControl, 5, 6),
            ],
          ),
        ],
      );
      expect(planned, hasLength(1));
      expect(planned.single.kind, ReminderKind.scheduleEnds);
      expect(planned.single.fireAt, at(2027, 2, 27, 8));
    });

    test('S04-20 AC2: when it isn\'t planned, one pending from an earlier '
        'run is canceled', () {
      final earlier = notificationRequests(_plan());
      expect(earlier.map((r) => r.id), contains(scheduleEndsId));
      final now = notificationRequests(_plan(settings: _allOff));
      expect(now, isEmpty);
      final diff = diffNotifications(
        pending: [
          for (final r in earlier)
            PendingNotification(
              id: r.id,
              title: r.title,
              body: r.body,
              payload: r.payload,
            ),
        ],
        planned: now,
      );
      expect(diff.cancel, contains(scheduleEndsId));
      expect(diff.schedule, isEmpty);
    });

    test('S04-20 AC2: the rule is pure: the same inputs give the same '
        'answer and the same plan', () {
      expect(_plan(), _plan());
      expect(
        could(ReminderSettings(), [_withPlan()]),
        could(ReminderSettings(), [_withPlan()]),
      );
    });
  });

  group('S04-20 AC3: what the last notification is', () {
    test('S04-20 AC3: a new kind, scheduleEnds, with one fixed key; it names '
        'no property and opens /home', () {
      final last = _last(_plan())!;
      expect(ReminderKind.scheduleEnds.name, 'scheduleEnds');
      expect(last.kind, ReminderKind.scheduleEnds);
      expect(last.key, 'scheduleEnds');
      expect(scheduleEndsKey, 'scheduleEnds');
      expect(last.propertyId, isNull);
      expect(last.route, AppRoutes.home);
      expect(last.route, '/home');
      final request = NotificationRequest.of(last);
      expect(request.id, notificationId('scheduleEnds'));
      expect(request.id, scheduleEndsId);
      // A stored name (D6): the id a phone already holds never changes.
      expect(scheduleEndsId, 310706070);
      expect(routeOfPayload(request.payload), '/home');
    });

    test('S04-20 AC3: it goes to the window reminders\' channel', () {
      expect(
        channelOf(ReminderKind.scheduleEnds),
        channelOf(ReminderKind.windowOpens),
      );
      expect(
        channelOf(ReminderKind.scheduleEnds),
        NotificationChannel.reminders,
      );
      expect(
        NotificationRequest.of(_last(_plan())!).channel,
        NotificationChannel.reminders,
      );
      // The channels' names are stored (D6): unchanged.
      expect(NotificationChannel.reminders.name, 'reminders');
      expect(NotificationChannel.monthlyPlan.name, 'monthlyPlan');
    });

    test('S04-20 AC3: its title and text', () {
      final last = _last(_plan())!;
      expect(last.title, 'Your reminders stop after today');
      expect(
        last.body,
        'Open Wildlife Plan Tracker to keep your reminders coming.',
      );
    });

    test('S04-20 AC3: every run plans the same id; a later run moves it and '
        'never adds a second', () {
      final first = notificationRequests(_plan());
      final later = notificationRequests(_plan(now: at(2026, 12, 20, 9)));
      expect(first.where((r) => r.id == scheduleEndsId), hasLength(1));
      expect(later.where((r) => r.id == scheduleEndsId), hasLength(1));
      final moved = later.singleWhere((r) => r.id == scheduleEndsId);
      expect(moved.fireAt, at(2027, 3, 20, 8));
      final diff = diffNotifications(
        pending: [
          for (final r in first)
            PendingNotification(
              id: r.id,
              title: r.title,
              body: r.body,
              payload: r.payload,
            ),
        ],
        planned: later,
      );
      expect(diff.cancel, contains(scheduleEndsId));
      expect(diff.schedule.where((r) => r.id == scheduleEndsId), [moved]);
      // A planned list that already has one gets it replaced, not doubled.
      final again = withScheduleEnds(
        now: at(2026, 12, 20, 9),
        settings: ReminderSettings(),
        properties: [_withPlan()],
        others: _plan(),
      );
      expect(
        again.where((n) => n.kind == ReminderKind.scheduleEnds),
        hasLength(1),
      );
    });
  });

  group('S04-20 AC5: a later plan without it', () {
    test('S04-20 AC5: diffNotifications cancels the pending one with no '
        'extra step', () {
      final withIt = notificationRequests(_plan());
      final withoutIt = notificationRequests(
        planReminders(
          now: _now,
          settings: ReminderSettings(),
          properties: [_withPlan()],
        ),
      );
      expect(withoutIt.map((r) => r.id), isNot(contains(scheduleEndsId)));
      final diff = diffNotifications(
        pending: [
          for (final r in withIt)
            PendingNotification(
              id: r.id,
              title: r.title,
              body: r.body,
              payload: r.payload,
            ),
        ],
        planned: withoutIt,
      );
      expect(diff.cancel, [scheduleEndsId]);
      expect(diff.schedule, isEmpty);
    });
  });
}
