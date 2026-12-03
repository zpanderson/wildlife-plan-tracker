// S03-5 AC7 on the host's own time zone. Run with
// `TZ=America/Chicago flutter test --plain-name "S03-5 AC7"`; skipped in
// other zones. The rule itself is tested in any zone in
// test/core/domain/reminders/wall_clock_instant_test.dart.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/platform/notification_scheduler.dart';

/// Whether the host is on US Central time.
final bool _central = Platform.environment['TZ'] == 'America/Chicago';

final String? _skip = _central ? null : 'Runs only with TZ=America/Chicago';

DateTime wall(int y, int m, int d, int h, [int min = 0]) =>
    DateTime.utc(y, m, d, h, min);

void main() {
  group('S03-5 AC7: the converter in Central time', () {
    test('S03-5 AC7: 08:00 on both sides of the 2027 DST changes', () {
      expect(wallClockToUtc(wall(2027, 3, 8, 8)), DateTime.utc(2027, 3, 8, 14));
      expect(
        wallClockToUtc(wall(2027, 3, 15, 8)),
        DateTime.utc(2027, 3, 15, 13),
      );
      expect(
        wallClockToUtc(wall(2027, 11, 1, 8)),
        DateTime.utc(2027, 11, 1, 13),
      );
      expect(
        wallClockToUtc(wall(2027, 11, 8, 8)),
        DateTime.utc(2027, 11, 8, 14),
      );
    }, skip: _skip);

    test('S03-5 AC7: zonedSchedule gets a TZDateTime in UTC', () {
      final date = scheduledDateOf(wall(2027, 3, 15, 8));
      expect(date.location.name, 'Etc/UTC');
      expect(date.isUtc, isTrue);
      expect(
        [date.year, date.month, date.day, date.hour, date.minute],
        [2027, 3, 15, 13, 0],
      );
    }, skip: _skip);

    test('S03-5 AC7: the same as the local DateTime(y, m, d, h, min) '
        '.toUtc() on every hour of 2027 but the skipped and repeated ones', () {
      var day = DateTime.utc(2027, 1, 1);
      while (day.year == 2027) {
        for (var hour = 0; hour < 24; hour++) {
          final changeDay =
              day == DateTime.utc(2027, 3, 14) ||
              day == DateTime.utc(2027, 11, 7);
          if (changeDay && (hour == 1 || hour == 2)) continue;
          final w = wall(day.year, day.month, day.day, hour, 30);
          expect(
            wallClockToUtc(w),
            DateTime(day.year, day.month, day.day, hour, 30).toUtc(),
            reason: '$w',
          );
        }
        day = DateTime.utc(day.year, day.month, day.day + 1);
      }
    }, skip: _skip);

    test('S03-5 AC7 (observation 89): 2:30 AM on 2027-03-14 fires at 3:30 '
        'AM CDT, and 1:30 AM on 2027-11-07 once, at 1:30 AM CDT', () {
      expect(
        wallClockToUtc(wall(2027, 3, 14, 2, 30)),
        DateTime.utc(2027, 3, 14, 8, 30),
      );
      expect(
        wallClockToUtc(wall(2027, 11, 7, 1, 30)),
        DateTime.utc(2027, 11, 7, 6, 30),
      );
    }, skip: _skip);
  });

  test('S03-5 AC7: in UTC, the wall-clock time is the instant', () {
    if (Platform.environment['TZ'] != 'UTC' &&
        DateTime(2027, 7, 1).timeZoneOffset != Duration.zero) {
      markTestSkipped('Runs only on a UTC host');
      return;
    }
    expect(
      wallClockToUtc(wall(2027, 3, 14, 2, 30)),
      DateTime.utc(2027, 3, 14, 2, 30),
    );
    expect(scheduledDateOf(wall(2026, 12, 1, 8)).hour, 8);
  });

  group('S03-5: LocalNotificationScheduler on the plugin', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late List<MethodCall> calls;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'initialize' => true,
              'pendingNotificationRequests' => [
                {'id': 7, 'title': 'T', 'body': 'B', 'payload': 'P'},
              ],
              'getNotificationAppLaunchDetails' => {
                'notificationLaunchedApp': true,
                'notificationResponse': {
                  'notificationId': 7,
                  'notificationResponseType': 0,
                  'payload': '{"route":"/home"}',
                },
              },
              'areNotificationsEnabled' => false,
              'requestNotificationsPermission' => true,
              _ => null,
            };
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
    });

    test('S03-5: schedules one inexact notification at the UTC instant, on '
        'its channel, with its payload', () async {
      final scheduler = LocalNotificationScheduler();
      final request = NotificationRequest(
        id: 42,
        key: 'P1|monthlyPlan|2030-12',
        channel: NotificationChannel.monthlyPlan,
        fireAt: DateTime.utc(2030, 12, 1, 8),
        title: 'December plan: Hilltop Ranch',
        body: 'In season: Prescribed burning\nOverdue: Water source checks',
        payload: notificationPayload(
          route: '/schedule?propertyId=P1&month=2030-12',
          fireAt: DateTime.utc(2030, 12, 1, 8),
        ),
      );
      await scheduler.schedule(request);
      expect(calls.first.method, 'initialize');
      final call = calls.singleWhere((c) => c.method == 'zonedSchedule');
      final args = (call.arguments as Map).cast<String, Object?>();
      expect(args['id'], 42);
      expect(args['title'], request.title);
      expect(args['body'], request.body);
      expect(args['payload'], request.payload);
      // timezone's UTC location; java.time reads it as UTC.
      expect(args['timeZoneName'], 'Etc/UTC');
      expect(
        DateTime.parse('${args['scheduledDateTime']}Z'),
        wallClockToUtc(request.fireAt),
      );
      expect(args.containsKey('matchDateTimeComponents'), isFalse);
      final specifics = (args['platformSpecifics']! as Map)
          .cast<String, Object?>();
      expect(specifics['scheduleMode'], 'inexactAllowWhileIdle');
      expect(specifics['channelId'], 'monthly_plan');
      expect(specifics['channelName'], 'Monthly plan');
      expect(specifics['icon'], 'ic_stat_notification');

      await scheduler.schedule(
        NotificationRequest(
          id: 43,
          key: 'P1|windowOpens|2030-12-01',
          channel: NotificationChannel.reminders,
          fireAt: DateTime.utc(2030, 12, 1, 8),
          title: 't',
          body: 'b',
          payload: 'p',
        ),
      );
      final second = calls.where((c) => c.method == 'zonedSchedule').last;
      expect(
        ((second.arguments as Map)['platformSpecifics'] as Map)['channelId'],
        'reminders',
      );
      expect(
        calls.where((c) => c.method == 'initialize'),
        hasLength(1),
        reason: 'initialized once',
      );
    });

    test('S03-5: reads pending, cancels by id, never cancels all', () async {
      final scheduler = LocalNotificationScheduler();
      final pending = await scheduler.pending();
      expect(pending.single.id, 7);
      expect(pending.single.payload, 'P');
      await scheduler.cancel(7);
      final cancel = calls.singleWhere((c) => c.method == 'cancel');
      expect((cancel.arguments as Map)['id'], 7);
      expect(calls.map((c) => c.method), isNot(contains('cancelAll')));
      expect(
        calls.map((c) => c.method),
        isNot(contains('cancelAllPendingNotifications')),
      );
    });

    test('S03-5: the launch payload is given once; permission and enabled '
        'are passed through', () async {
      final scheduler = LocalNotificationScheduler();
      expect(await scheduler.launchPayload(), '{"route":"/home"}');
      expect(await scheduler.launchPayload(), isNull);
      expect(await scheduler.areEnabled(), isFalse);
      expect(await scheduler.requestPermission(), isTrue);
    });
  });
}
