// QA round 2 for v0.4.0, S04-20 through ReminderSync: the 400 cap with the
// last notification (a stronger check than the round 8 test's "latest
// held", which now leaves the last notification out), and a later day's
// run that moves the last notification and nothing else.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_ids.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';

import '../../support/test_app.dart';

const _user = 'local:qa-user';

/// Hilltop Ranch with a plan; now 2026-11-29 10:00 on the wall clock.
class _Phone {
  final app = TestApp(now: DateTime.utc(2026, 11, 29, 16));
  late final scheduler = app.notifications;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  DateTime wallNow = DateTime.utc(2026, 11, 29, 10);
  late String propertyId;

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

  Future<void> seed() async {
    final property = await app.addProperty('Hilltop Ranch');
    propertyId = property.id;
    await app.addPlan(
      property.id,
      practices: [practiceFields('Water bars', Activity.erosionControl)],
    );
  }

  Future<void> dailyChore(String title, int time) => reminders.add(
    ReminderFields(
      propertyId: propertyId,
      ruleKind: ReminderRuleKind.weekly,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      timeOfDay: time,
      title: title,
    ),
  );
}

void main() {
  test(
    'QA S04-20 AC1: six daily chores: the phone holds the earliest 399 '
    'of them and the last notification, at 8:00 on the 399th\'s day',
    () async {
      final phone = _Phone();
      addTearDown(phone.app.db.close);
      await phone.seed();
      await ReminderSettings(
        monthly: false,
        windowOpens: false,
        windowMidpoint: false,
        windowClosing: false,
        reportDue: false,
      ).save(phone.app.settings);
      for (var i = 0; i < 6; i++) {
        await phone.dailyChore('Chore $i', 6 * 60 + i);
      }
      final planned = await phone.sync.plan();
      final others = sortNotifications([
        for (final n in planned)
          if (n.kind != ReminderKind.scheduleEnds) n,
      ]);
      expect(others.length, greaterThan(400));

      await phone.sync.run();
      final held = phone.scheduler.held;
      expect(held, hasLength(400));
      expect(
        {
          for (final n in held.values)
            if (n.key != scheduleEndsKey) n.key,
        },
        {for (final n in others.take(399)) n.key},
        reason: 'the earliest 399 others, none later',
      );
      final lastKept = others[398].fireAt;
      expect(
        held[scheduleEndsId]!.fireAt,
        DateTime.utc(lastKept.year, lastKept.month, lastKept.day, 8),
      );
      // The ids of the chores are their keys' hashes, as before S04-20.
      for (final n in held.values) {
        expect(n.id, notificationId(n.key));
      }
    },
  );

  test('QA S04-20 AC3: a run on the next day cancels and schedules only '
      'the last notification, one day later; nothing else changes', () async {
    final phone = _Phone();
    addTearDown(phone.app.db.close);
    await phone.seed();
    await phone.sync.run();
    final before = {...phone.scheduler.held};
    expect(before[scheduleEndsId]!.fireAt, DateTime.utc(2027, 2, 27, 8));

    // Nov 30 at 7:00: nothing has fired yet (the first reminder is on
    // Dec 1).
    phone.wallNow = DateTime.utc(2026, 11, 30, 7);
    phone.scheduler.clearCalls();
    await phone.sync.run();
    expect(phone.scheduler.canceled, [scheduleEndsId]);
    expect(phone.scheduler.scheduled.map((r) => r.id), [scheduleEndsId]);
    expect(
      phone.scheduler.held[scheduleEndsId]!.fireAt,
      DateTime.utc(2027, 2, 28, 8),
    );
    for (final MapEntry(:key, :value) in before.entries) {
      if (key == scheduleEndsId) continue;
      expect(phone.scheduler.held[key], value, reason: value.key);
    }
  });
}
