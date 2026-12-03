import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_ids.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/plan_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import 'reminder_fixtures.dart';

PlannedNotification _planned(
  String key, {
  DateTime? fireAt,
  String title = 'Now in season: Prescribed burning',
  String body = 'Hilltop Ranch · Dec–Mar, until Mar 31',
  String route = '/schedule?propertyId=P1&month=2026-12',
  ReminderKind kind = ReminderKind.windowOpens,
}) => PlannedNotification(
  key: key,
  kind: kind,
  propertyId: 'P1',
  fireAt: fireAt ?? at(2026, 12, 1, 8),
  title: title,
  body: body,
  route: route,
);

PendingNotification _held(NotificationRequest request) => PendingNotification(
  id: request.id,
  title: request.title,
  body: request.body,
  payload: request.payload,
);

void main() {
  group('S03-5 AC2: notificationId is 31-bit FNV-1a of the key', () {
    test('S03-5 AC2: FNV-1a\'s published values, masked to 31 bits', () {
      // FNV-1a 32-bit: "" is the offset basis 0x811c9dc5, "a" 0xe40c292c,
      // "foobar" 0xbf9cf968; the top bit is masked off.
      expect(notificationId(''), 0x011c9dc5);
      expect(notificationId('a'), 0x640c292c);
      expect(notificationId('foobar'), 0x3f9cf968);
    });

    test('S03-5 AC2: the id of a fixed key is pinned, so it never changes '
        'between releases', () {
      expect(notificationId('P1|windowOpens|2026-12-01'), 479714355);
      expect(notificationId('P1|monthlyPlan|2026-12'), 1518825170);
      // UTF-8 bytes, not UTF-16 code units.
      expect(notificationId('Pâture|windowOpens|2026-12-01'), 243159561);
    });

    test('S03-5 AC2: ids are 0 to 2,147,483,647', () {
      for (var i = 0; i < 5000; i++) {
        final id = notificationId('key-$i');
        expect(id, inInclusiveRange(0, maxNotificationId));
      }
      expect(maxNotificationId, 2147483647);
    });

    test('S03-5 AC2: the fixture\'s keys don\'t collide', () {
      // Every reminder S03-2 and S03-3's fixture plans in a year, for two
      // properties, with chores and a report date.
      // Each property's chores have their own ids, as rows do.
      List<ChoreInfo> chores(String property) => [
        ChoreInfo(
          id: '6f1c2a4e-1b7d-4c55-9f0e-2d3b4a5c6d$property',
          rule: ChoreRule.weekly(const [1, 4], timeOfDay: 7 * 60),
          title: 'Fill feeders',
        ),
        ChoreInfo(
          id: 'b2d4f6a8-3c5e-4f70-8a9b-0c1d2e3f4a$property',
          rule: ChoreRule.weekly(const [1, 2, 3, 4, 5, 6, 7], timeOfDay: 360),
          practiceKey: 'feeders',
        ),
      ];
      final planned = planReminders(
        now: at(2026, 11, 29, 10),
        settings: ReminderSettings(),
        horizonDays: 366,
        properties: [
          for (final id in ['P1', 'P2'])
            hilltop(
              id: id,
              practices: s033Practices,
              chores: chores(id),
              reportRequirement: ReportRequirement.required,
              reportDue: MonthDay(1, 15),
            ),
        ],
      );
      expect(planned.length, greaterThan(1000));
      expect({for (final n in planned) n.key}, hasLength(planned.length));
      final ids = {for (final n in planned) notificationId(n.key)};
      expect(ids, hasLength(planned.length));
    });
  });

  group('S03-5 AC3: diffNotifications', () {
    final a = NotificationRequest.of(_planned('P1|windowOpens|2026-12-01'));
    final b = NotificationRequest.of(
      _planned('P1|windowMidpoint|2027-01-30', fireAt: at(2027, 1, 30, 8)),
    );

    test('S03-5 AC3: a pending id that isn\'t planned is cancelled', () {
      final diff = diffNotifications(
        pending: [_held(a), _held(b)],
        planned: [a],
      );
      expect(diff.cancel, [b.id]);
      expect(diff.schedule, isEmpty);
    });

    test('S03-5 AC3: a planned one that isn\'t pending is scheduled', () {
      final diff = diffNotifications(pending: [_held(a)], planned: [a, b]);
      expect(diff.cancel, isEmpty);
      expect(diff.schedule, [b]);
    });

    test('S03-5 AC3: a changed title, body or payload is cancelled and '
        'scheduled again', () {
      final key = 'P1|windowOpens|2026-12-01';
      for (final changed in [
        _planned(key, title: 'Now in season: 2 practices'),
        _planned(key, body: 'Hilltop Ranch · Prescribed burning and more'),
        _planned(key, route: '/schedule?propertyId=P1&month=2027-01'),
        // A new time of day changes only the payload's fireAt.
        _planned(key, fireAt: at(2026, 12, 1, 7, 30)),
      ]) {
        final request = NotificationRequest.of(changed);
        expect(request.id, a.id);
        final diff = diffNotifications(pending: [_held(a)], planned: [request]);
        expect(diff.cancel, [a.id], reason: '$changed');
        expect(diff.schedule, [request], reason: '$changed');
      }
    });

    test('S03-5 AC3: an identical one is left alone', () {
      final diff = diffNotifications(
        pending: [_held(a), _held(b)],
        planned: [a, b],
      );
      expect(diff.isEmpty, isTrue);
    });

    test('S03-5 AC3: the payload is JSON with the route and the wall-clock '
        'fireAt', () {
      expect(
        a.payload,
        '{"route":"/schedule?propertyId=P1&month=2026-12",'
        '"fireAt":"2026-12-01T08:00"}',
      );
      expect(jsonDecode(a.payload), {
        'route': '/schedule?propertyId=P1&month=2026-12',
        'fireAt': '2026-12-01T08:00',
      });
      expect(
        routeOfPayload(a.payload),
        '/schedule?propertyId=P1&month=2026-12',
      );
    });

    test('S03-5 AC3: a payload that can\'t be read gives no route', () {
      for (final payload in [
        null,
        '',
        'not json',
        '[]',
        '{"fireAt":"2026-12-01T08:00"}',
        '{"route":42}',
        '{"route":"https://example.com/"}',
        '{"route":"//example.com/home"}',
      ]) {
        expect(routeOfPayload(payload), isNull, reason: payload);
      }
    });

    test('S03-5 AC3: the channel follows the kind', () {
      expect(a.channel, NotificationChannel.reminders);
      expect(
        NotificationRequest.of(
          _planned('P1|monthlyPlan|2026-12', kind: ReminderKind.monthlyPlan),
        ).channel,
        NotificationChannel.monthlyPlan,
      );
      for (final kind in ReminderKind.values) {
        expect(
          channelOf(kind),
          kind == ReminderKind.monthlyPlan
              ? NotificationChannel.monthlyPlan
              : NotificationChannel.reminders,
        );
      }
    });
  });

  group('S03-5 AC4: at most 400 are scheduled', () {
    test('S03-5 AC4: of 450, the earliest 400 by fireAt, then key', () {
      // 450 notifications, 2 a day at 08:00 ('a' and 'b' keys), given in
      // reverse.
      final planned = [
        for (var day = 0; day < 225; day++)
          for (final suffix in ['b', 'a'])
            _planned(
              'P1|chore-$suffix|${isoDate(at(2026, 12, 1 + day))}',
              fireAt: at(2026, 12, 1 + day, 8),
            ),
      ].reversed.toList();
      expect(planned, hasLength(450));
      final requests = notificationRequests(planned);
      expect(requests, hasLength(maxScheduledNotifications));
      expect(maxScheduledNotifications, 400);
      expect(requests.first.key, 'P1|chore-a|2026-12-01');
      expect(requests[1].key, 'P1|chore-b|2026-12-01');
      expect(requests.last.key, 'P1|chore-b|${isoDate(at(2026, 12, 200))}');
      final sorted = sortNotifications([...planned]).take(400);
      expect(
        [for (final r in requests) r.key],
        [for (final n in sorted) n.key],
      );
    });

    test('S03-5 AC4: 400 or fewer are all scheduled, in order', () {
      final planned = [
        for (var day = 0; day < 400; day++)
          _planned('P1|chore|$day', fireAt: at(2026, 12, 1 + day, 8)),
      ];
      expect(notificationRequests(planned), hasLength(400));
      expect(notificationRequests(planned.take(3)), [
        for (final n in planned.take(3)) NotificationRequest.of(n),
      ]);
    });
  });
}
