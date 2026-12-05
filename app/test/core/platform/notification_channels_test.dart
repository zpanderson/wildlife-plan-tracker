// S04-35 AC7 (v0.4.0 observation 9): the "Reminders" channel's description
// names the last notification on it (S04-20 AC3); its id and name stay
// (D6), and the app creates the channels again so phones that have them
// already get the new wording.
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/platform/notification_scheduler.dart';

void main() {
  test('S04-35 AC7: the "Reminders" channel reads "Practice windows, the '
      'annual report, repeating chores and when reminders stop"; its id and '
      'name are unchanged, and so is the monthly plan\'s channel', () {
    final reminders = notificationChannels[NotificationChannel.reminders]!;
    expect(reminders.id, 'reminders');
    expect(reminders.name, 'Reminders');
    expect(
      reminders.description,
      'Practice windows, the annual report, repeating chores and when '
      'reminders stop',
    );
    final monthly = notificationChannels[NotificationChannel.monthlyPlan]!;
    expect(monthly.id, 'monthly_plan');
    expect(monthly.name, 'Monthly plan');
    expect(
      monthly.description,
      "The month's plan: what is in season, overdue and due",
    );
    expect(notificationChannels.keys, NotificationChannel.values);
  });

  group('S04-35 AC7: the channels are created again at start', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    late List<MethodCall> calls;
    var failCreate = false;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      calls = [];
      failCreate = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            if (call.method == 'createNotificationChannel' && failCreate) {
              throw PlatformException(code: 'failed');
            }
            return switch (call.method) {
              'initialize' => true,
              'pendingNotificationRequests' => <Object>[],
              _ => null,
            };
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
    });

    Map<String, Object?> created(String id) => (calls
        .where((c) => c.method == 'createNotificationChannel')
        .map((c) => (c.arguments as Map).cast<String, Object?>())
        .singleWhere((args) => args['id'] == id));

    test('S04-35 AC7: once, after initialize, each channel with its id, name '
        'and description, at the importance its notifications use', () async {
      final scheduler = LocalNotificationScheduler();
      await scheduler.pending();
      await scheduler.pending();
      expect(calls.first.method, 'initialize');
      expect(
        calls.where((c) => c.method == 'createNotificationChannel'),
        hasLength(notificationChannels.length),
      );
      for (final c in notificationChannels.values) {
        final args = created(c.id);
        expect(args['name'], c.name);
        expect(args['description'], c.description);
        expect(
          args['importance'],
          const AndroidNotificationDetails('x', 'y').importance.value,
        );
      }
    });

    test('S04-35 AC7: a channel that can\'t be created doesn\'t stop '
        'notifications from being scheduled', () async {
      failCreate = true;
      final scheduler = LocalNotificationScheduler();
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
      final schedule = calls.singleWhere((c) => c.method == 'zonedSchedule');
      final specifics =
          ((schedule.arguments as Map)['platformSpecifics']! as Map)
              .cast<String, Object?>();
      expect(specifics['channelId'], 'reminders');
      expect(specifics['channelName'], 'Reminders');
      expect(
        specifics['channelDescription'],
        notificationChannels[NotificationChannel.reminders]!.description,
      );
    });
  });
}
