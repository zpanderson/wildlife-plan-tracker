// S04-20 through ReminderSync: the last notification is scheduled with the
// reminders, moves when a later run plans it again, and goes when no
// reminder could come.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';

import '../../support/test_app.dart';

const _user = 'local:test-user';

/// Hilltop Ranch with a plan (Water bars, year-round); now 2026-11-29
/// 10:00 on the wall clock.
class _Phone {
  final app = TestApp(now: DateTime.utc(2026, 11, 29, 16));
  late final scheduler = app.notifications;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  DateTime wallNow = DateTime.utc(2026, 11, 29, 10);

  late final sync = ReminderSync(
    scheduler: scheduler,
    properties: app.properties,
    plans: app.plans,
    entries: app.entries,
    completions: app.completions,
    reminders: reminders,
    settings: app.settings,
    currentUserId: () async => _user,
    now: () => wallNow,
  );

  Future<String> seed({bool plan = true}) async {
    final property = await app.addProperty('Hilltop Ranch');
    if (plan) {
      await app.addPlan(
        property.id,
        practices: [practiceFields('Water bars', Activity.erosionControl)],
      );
    }
    return property.id;
  }

  NotificationRequest? get last => scheduler.held[scheduleEndsId];
}

void main() {
  group('S04-20 through ReminderSync', () {
    test('S04-20 AC1, AC3: a run schedules it on today + 90 days at the '
        'reminder time, on the reminders channel, opening /home', () async {
      final phone = _Phone();
      addTearDown(phone.app.db.close);
      await phone.seed();
      await ReminderSettings(time: 7 * 60 + 30).save(phone.app.settings);
      await phone.sync.run();

      final last = phone.last!;
      expect(last.key, scheduleEndsKey);
      expect(last.fireAt, DateTime.utc(2027, 2, 27, 7, 30));
      expect(last.channel, NotificationChannel.reminders);
      expect(last.title, 'Your reminders stop after today');
      expect(
        last.body,
        'Open Wildlife Plan Tracker to keep your reminders coming.',
      );
      expect(routeOfPayload(last.payload), '/home');
      expect(
        phone.scheduler.held.values.where((r) => r.key == scheduleEndsKey),
        hasLength(1),
      );
      expect(
        (await phone.sync.plan()).where((n) => n.key == scheduleEndsKey),
        hasLength(1),
      );
    });

    test('S04-20 AC3: a later run moves it and never adds a second; a run '
        'on the same day changes nothing', () async {
      final phone = _Phone();
      addTearDown(phone.app.db.close);
      await phone.seed();
      await phone.sync.run();
      expect(phone.last!.fireAt, DateTime.utc(2027, 2, 27, 8));

      phone.scheduler.clearCalls();
      phone.wallNow = DateTime.utc(2026, 11, 29, 18);
      await phone.sync.run();
      expect(phone.scheduler.calls, isEmpty, reason: 'same day');

      phone.wallNow = DateTime.utc(2026, 12, 5, 9);
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, contains(scheduleEndsId));
      expect(
        phone.scheduler.scheduled.where((r) => r.id == scheduleEndsId),
        hasLength(1),
      );
      expect(phone.last!.fireAt, DateTime.utc(2027, 3, 5, 8));
      expect(
        phone.scheduler.held.values.where((r) => r.key == scheduleEndsKey),
        hasLength(1),
      );
    });

    test('S04-20 AC2: with every kind turned off, the pending one is '
        'canceled; turned on again, it comes back', () async {
      final phone = _Phone();
      addTearDown(phone.app.db.close);
      await phone.seed();
      await phone.sync.run();
      expect(phone.last, isNotNull);

      await ReminderSettings(
        monthly: false,
        windowOpens: false,
        windowMidpoint: false,
        windowClosing: false,
        reportDue: false,
        chores: false,
      ).save(phone.app.settings);
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, contains(scheduleEndsId));
      expect(phone.scheduler.held, isEmpty);

      await ReminderSettings().save(phone.app.settings);
      await phone.sync.run();
      expect(phone.last!.fireAt, DateTime.utc(2027, 2, 27, 8));
    });

    test('S04-20 AC2: a property with no plan, chore or due date plans '
        'nothing; an enabled chore of this person\'s is enough', () async {
      final phone = _Phone();
      addTearDown(phone.app.db.close);
      final id = await phone.seed(plan: false);
      await phone.sync.run();
      expect(phone.scheduler.held, isEmpty);
      expect(await phone.sync.plan(), isEmpty);

      final chore = await phone.reminders.add(
        ReminderFields(
          propertyId: id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1],
          timeOfDay: 7 * 60,
          title: 'Fill feeders',
        ),
      );
      await phone.sync.run();
      expect(phone.last, isNotNull);

      // Turned off: no reminder can come, and the last one goes.
      await phone.reminders.update(
        chore.id,
        ReminderFields(
          propertyId: id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1],
          timeOfDay: 7 * 60,
          title: 'Fill feeders',
          enabled: false,
        ),
      );
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, contains(scheduleEndsId));
      expect(phone.scheduler.held, isEmpty);
    });
  });
}
