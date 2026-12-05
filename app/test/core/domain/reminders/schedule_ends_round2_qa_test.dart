// QA round 2 for v0.4.0, S04-20: the last notification. The cap's edges,
// the year end, the developer's readings of AC2 (taken while the owner was
// away) and the names that must never change (D6).
import 'package:flutter_test/flutter_test.dart';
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

/// Now, as a wall-clock value: 2026-11-29 10:00.
final _now = at(2026, 11, 29, 10);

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

/// [count] chore-like notifications, six a day from 2026-11-30 at 6:00,
/// 6:01 and so on.
List<PlannedNotification> _many(int count) => [
  for (var i = 0; i < count; i++)
    PlannedNotification(
      key: 'c$i|${i ~/ 6}',
      kind: ReminderKind.chore,
      propertyId: 'P1',
      fireAt: at(2026, 11, 30 + i ~/ 6, 6, i % 6),
      title: 'Chore $i',
      body: 'Hilltop Ranch',
      route: '/home?propertyId=P1',
    ),
];

PlannedNotification? _last(Iterable<PlannedNotification> planned) =>
    planned.where((n) => n.kind == ReminderKind.scheduleEnds).singleOrNull;

List<PlannedNotification> _plan({
  DateTime? now,
  ReminderSettings? settings,
  required List<PropertyScheduleInput> properties,
}) {
  final when = now ?? _now;
  final rules = settings ?? ReminderSettings();
  return withScheduleEnds(
    now: when,
    settings: rules,
    properties: properties,
    others: planReminders(now: when, settings: rules, properties: properties),
  );
}

void main() {
  group('QA S04-20 AC1: the cap\'s edges', () {
    test('QA S04-20 AC1: exactly 400 others: the 400th is cut, 399 are '
        'kept, and it fires on the 399th\'s day', () {
      final others = _many(400);
      final planned = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(),
        properties: [hilltop(practices: s033Practices)],
        others: others,
      );
      final requests = notificationRequests(planned);
      expect(requests, hasLength(maxScheduledNotifications));
      expect(requests.map((r) => r.key), isNot(contains(others.last.key)));
      expect(
        [
          for (final r in requests)
            if (r.key != scheduleEndsKey) r.key,
        ],
        [for (final n in others.take(399)) n.key],
      );
      // The 399th: index 398, day 66 (2027-02-04) at 6:02.
      expect(_last(planned)!.fireAt, at(2027, 2, 4, 8));
    });

    test('QA S04-20 AC1: under the cap, the others\' requests are exactly '
        'what they were without it: same ids, keys, channels and payloads '
        '(D6)', () {
      final property = hilltop(
        practices: s033Practices,
        reportDue: MonthDay(1, 15),
        chores: [_chore],
      );
      final others = planReminders(
        now: _now,
        settings: ReminderSettings(),
        properties: [property],
      );
      final before = notificationRequests(others);
      final after = notificationRequests(
        withScheduleEnds(
          now: _now,
          settings: ReminderSettings(),
          properties: [property],
          others: others,
        ),
      );
      expect(before.length, lessThan(399));
      expect([
        for (final r in after)
          if (r.key != scheduleEndsKey) r,
      ], before);
      expect(after, hasLength(before.length + 1));
    });

    test('QA S04-20 AC1: capped, with the 399th today and the reminder time '
        'passed, it fires tomorrow at the reminder time', () {
      final today = [
        for (var i = 0; i < 450; i++)
          PlannedNotification(
            key: 'c$i|today',
            kind: ReminderKind.chore,
            propertyId: 'P1',
            fireAt: at(2026, 11, 29, 11 + i ~/ 60, i % 60),
            title: 'Chore $i',
            body: 'Hilltop Ranch',
            route: '/home?propertyId=P1',
          ),
      ];
      final planned = withScheduleEnds(
        now: _now,
        settings: ReminderSettings(),
        properties: [hilltop(practices: s033Practices)],
        others: today,
      );
      expect(_last(planned)!.fireAt, at(2026, 11, 30, 8));
      expect(_last(planned)!.fireAt.isAfter(_now), isTrue);
      expect(notificationRequests(planned), hasLength(400));
    });
  });

  group('QA S04-20 AC1: dates across the year end', () {
    test('QA S04-20 AC1: Dec 15 + 90 days is Mar 15 of the next year', () {
      final planned = _plan(
        now: at(2026, 12, 15, 9),
        properties: [hilltop(practices: s033Practices)],
      );
      expect(_last(planned)!.fireAt, at(2027, 3, 15, 8));
    });

    test('QA S04-20 AC1: a leap year: 2027-12-01 + 90 days is '
        '2028-02-29', () {
      final planned = _plan(
        now: at(2027, 12, 1, 9),
        properties: [hilltop(practices: s033Practices)],
      );
      expect(_last(planned)!.fireAt, at(2028, 2, 29, 8));
    });

    test('QA S04-20 AC1: opened on Dec 31 at 23:59, it is on Mar 31', () {
      final planned = _plan(
        now: at(2026, 12, 31, 23, 59),
        properties: [hilltop(practices: s033Practices)],
      );
      expect(_last(planned)!.fireAt, at(2027, 3, 31, 8));
    });
  });

  group('QA S04-20 AC2: the developer\'s readings', () {
    bool could(ReminderSettings settings, List<PropertyScheduleInput> p) =>
        remindersCouldCome(now: _now, settings: settings, properties: p);

    test('QA S04-20 AC2 (reading): a due date counts only when the report '
        'is required or unknown (reportDueOf)', () {
      final report = _allOff.copyWith(reportDue: true);
      final monthly = _allOff.copyWith(monthly: true);
      for (final settings in [report, monthly]) {
        expect(
          could(settings, [
            hilltop(
              reportDue: MonthDay(1, 15),
              reportRequirement: ReportRequirement.notRequired,
            ),
          ]),
          isFalse,
        );
        for (final requirement in [
          ReportRequirement.required,
          ReportRequirement.unknown,
        ]) {
          expect(
            could(settings, [
              hilltop(
                reportDue: MonthDay(1, 15),
                reportRequirement: requirement,
              ),
            ]),
            isTrue,
            reason: '$requirement',
          );
        }
      }
    });

    // Changed on 2026-12-04 (S04-41 AC1, AC6, O40): the owner chose that a
    // plan counts only when a saved version is in effect today or later in
    // a year it covers. This test recorded that a plan ended in 2020 still
    // counted and planned the last notification alone; it now plans
    // nothing.
    test('QA S04-20 AC2 (reading): a plan that ended years ago still '
        'counts as "a plan with practices"; it is planned though no '
        'window reminder can come (recorded); changed by S04-41 (O40): it '
        'no longer counts, and nothing is planned', () {
      final ended = hilltop(
        versions: [version(startYear: 2018, endYear: 2020)],
        practices: s033Practices,
      );
      expect(could(_allOff.copyWith(windowOpens: true), [ended]), isFalse);
      final planned = _plan(
        settings: _allOff.copyWith(windowOpens: true),
        properties: [ended],
      );
      expect(planned, isEmpty);
    });

    // Changed on 2026-12-04 (S04-41 AC2, AC6, O40): an enabled chore alone
    // no longer counts for the monthly notification, which has nothing to
    // say for it. This test recorded the last notification planned alone;
    // it now plans nothing.
    test('QA S04-20 AC2 (reading): the monthly notification on with only '
        'an enabled chore plans the last notification and nothing else '
        '(recorded); changed by S04-41 (O40): nothing is planned', () {
      final choreOnly = hilltop(chores: [_chore]);
      final settings = _allOff.copyWith(monthly: true);
      expect(could(settings, [choreOnly]), isFalse);
      final planned = _plan(settings: settings, properties: [choreOnly]);
      expect(planned, isEmpty);
    });

    test('QA S04-20 AC2: a disabled chore alone never counts', () {
      final disabled = hilltop(
        chores: [
          ChoreInfo(
            id: 'c2',
            title: 'Old chore',
            rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
            enabled: false,
          ),
        ],
      );
      expect(could(ReminderSettings(), [disabled]), isFalse);
    });

    test('QA S04-20 AC2: no property at all plans nothing', () {
      expect(could(ReminderSettings(), const []), isFalse);
      expect(_plan(properties: const []), isEmpty);
    });
  });

  group('QA S04-20 AC3: names that never change (D6)', () {
    test('QA S04-20 AC3: the earlier kinds keep their names; the new one '
        'is added', () {
      expect(ReminderKind.values.map((k) => k.name), [
        'windowOpens',
        'windowMidpoint',
        'windowClosing',
        'reportDue30',
        'reportDue7',
        'chore',
        'monthlyPlan',
        'scheduleEnds',
      ]);
    });

    test('QA S04-20 AC3: the channels and the earlier kinds\' channels are '
        'as before', () {
      expect(NotificationChannel.values.map((c) => c.name), [
        'reminders',
        'monthlyPlan',
      ]);
      for (final kind in ReminderKind.values) {
        expect(
          channelOf(kind),
          kind == ReminderKind.monthlyPlan
              ? NotificationChannel.monthlyPlan
              : NotificationChannel.reminders,
          reason: kind.name,
        );
      }
    });

    test('QA S04-20 AC3: the id is the hash of its fixed key, and the hash '
        'is unchanged for an earlier key', () {
      expect(scheduleEndsKey, 'scheduleEnds');
      expect(scheduleEndsId, notificationId('scheduleEnds'));
      expect(scheduleEndsId, 310706070);
      // FNV-1a of "a" masked to 31 bits: 0xe40c292c & 0x7fffffff.
      expect(notificationId('a'), 0x640c292c);
    });
  });
}
