import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_ids.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/test_app.dart';

const _user = 'local:test-user';

/// The S03-2 AC4 fixture in a database: Hilltop Ranch with Harvest records
/// (Nov–Jan, no target) in v1 from 2026, Not started; now 2026-11-29 10:00.
class _Fixture {
  _Fixture() : app = TestApp(now: DateTime.utc(2026, 11, 29, 16));

  final TestApp app;
  late final scheduler = app.notifications;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  late Property property;
  late PlannedPractice harvest;

  /// Now, as a wall-clock value.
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

  Future<void> seed() async {
    property = await app.addProperty('Hilltop Ranch');
    final (_, practices) = await app.addPlan(
      property.id,
      practices: [
        PracticeFields(
          activity: Activity.census,
          description: 'Harvest records',
          unit: PracticeUnit.head,
          window: TimingWindow(11, 1),
        ),
      ],
    );
    harvest = practices.single;
  }

  String key(String kind, String date) => '${property.id}|$kind|$date';
  int id(String kind, String date) => notificationId(key(kind, date));
}

void main() {
  group('S03-5 AC5: ReminderSync.run on the Harvest records fixture', () {
    test('S03-5 AC5: the Dec 17 midpoint is scheduled; after a harvest '
        'entry its id is canceled; a third run makes no scheduler '
        'calls', () async {
      final f = _Fixture();
      await f.seed();

      await f.sync.run();
      final first = {for (final r in f.scheduler.scheduled) r.key: r};
      final midpoint = first[f.key('windowMidpoint', '2026-12-17')];
      expect(midpoint, isNotNull, reason: '${first.keys}');
      expect(midpoint!.fireAt, DateTime.utc(2026, 12, 17, 8));
      expect(midpoint.title, 'Not started yet: Harvest records');
      expect(
        midpoint.body,
        'Hilltop Ranch · Halfway through Nov–Jan, until Jan 31',
      );
      expect(midpoint.channel, NotificationChannel.reminders);
      expect(
        routeOfPayload(midpoint.payload),
        '/schedule?propertyId=${f.property.id}&month=2026-12',
      );
      // Default settings: the closing reminder and the monthly plans too,
      // and the last notification (S04-20).
      expect(first.keys.toSet(), {
        f.key('windowMidpoint', '2026-12-17'),
        f.key('windowClosing', '2027-01-17'),
        f.key('monthlyPlan', '2026-12'),
        f.key('monthlyPlan', '2027-01'),
        f.key('monthlyPlan', '2027-02'),
        scheduleEndsKey,
      });
      expect(f.scheduler.canceled, isEmpty);

      f.scheduler.clearCalls();
      await f.app.logWork(
        propertyId: f.property.id,
        practice: f.harvest,
        date: DateTime.utc(2026, 11, 29),
      );
      await f.sync.run();
      final midpointId = f.id('windowMidpoint', '2026-12-17');
      expect(f.scheduler.canceled, contains(midpointId));
      expect(f.scheduler.held.containsKey(midpointId), isFalse);
      expect(
        f.scheduler.scheduled.map((r) => r.id),
        isNot(contains(midpointId)),
      );
      // The only other change: December's plan notification, whose
      // "On track" line now counts Census (AC3 reschedules a changed
      // body). With the monthly notification off, nothing else changes
      // (the next test).
      final december = f.id('monthlyPlan', '2026-12');
      expect(f.scheduler.calls.first, 'pending');
      expect(f.scheduler.canceled, unorderedEquals([midpointId, december]));
      expect(f.scheduler.scheduled.map((r) => r.id), [december]);
      expect(f.scheduler.calls.last, 'schedule $december');
      expect(
        f.scheduler.held[december]!.body,
        contains('On track: 1 of 7 activities'),
      );

      f.scheduler.clearCalls();
      await f.sync.run();
      expect(f.scheduler.calls, isEmpty);
    });

    test('S03-5 AC5: with the monthly notification off, the entry cancels '
        'only the midpoint, and nothing else changes', () async {
      final f = _Fixture();
      await f.seed();
      await ReminderSettings(monthly: false).save(f.app.settings);

      await f.sync.run();
      expect(f.scheduler.scheduled.map((r) => r.key), [
        f.key('windowMidpoint', '2026-12-17'),
        f.key('windowClosing', '2027-01-17'),
        // S04-20: the last notification, on Feb 27 (today + 90 days).
        scheduleEndsKey,
      ]);

      f.scheduler.clearCalls();
      await f.app.logWork(
        propertyId: f.property.id,
        practice: f.harvest,
        date: DateTime.utc(2026, 11, 29),
      );
      await f.sync.run();
      expect(f.scheduler.calls, [
        'pending',
        'cancel ${f.id('windowMidpoint', '2026-12-17')}',
      ]);
      expect(f.scheduler.held.keys, [
        f.id('windowClosing', '2027-01-17'),
        scheduleEndsId,
      ]);

      f.scheduler.clearCalls();
      await f.sync.run();
      expect(f.scheduler.calls, isEmpty);
    });
  });

  group('S03-5: what ReminderSync schedules', () {
    test(
      'S03-5: only the current person\'s chores are scheduled (O5)',
      () async {
        final f = _Fixture();
        await f.seed();
        await ReminderSettings(
          monthly: false,
          windowOpens: false,
          windowMidpoint: false,
          windowClosing: false,
        ).save(f.app.settings);
        final mine = await f.reminders.add(
          ReminderFields(
            propertyId: f.property.id,
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [1],
            timeOfDay: 7 * 60,
            title: 'Fill feeders',
          ),
        );
        await f.reminders.add(
          ReminderFields(
            propertyId: f.property.id,
            ownerId: 'local:someone-else',
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [2],
            timeOfDay: 7 * 60,
            title: 'Their chore',
          ),
        );
        final deleted = await f.reminders.add(
          ReminderFields(
            propertyId: f.property.id,
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [3],
            timeOfDay: 7 * 60,
            title: 'Deleted chore',
          ),
        );
        await f.reminders.softDelete(deleted.id);

        await f.sync.run();
        final scheduled = f.scheduler.scheduled;
        expect(scheduled, isNotEmpty);
        expect(scheduled.map((r) => r.title).toSet(), {
          'Fill feeders',
          // S04-20: the last notification.
          scheduleEndsTitle,
        });
        expect(scheduled.first.key, '${mine.id}|2026-11-30');
        expect(scheduled.first.fireAt, DateTime.utc(2026, 11, 30, 7));
        expect(
          routeOfPayload(scheduled.first.payload),
          '/home?propertyId=${f.property.id}',
        );
      },
    );

    test('S03-5: a deleted property\'s notifications are canceled', () async {
      final f = _Fixture();
      await f.seed();
      await f.sync.run();
      final held = f.scheduler.held.keys.toSet();
      expect(held, isNotEmpty);

      await f.app.db
          .update(f.app.db.properties)
          .write(PropertiesCompanion(deletedAt: Value(DateTime.utc(2026))));
      f.scheduler.clearCalls();
      await f.sync.run();
      expect(f.scheduler.canceled.toSet(), held);
      expect(f.scheduler.held, isEmpty);
    });

    test('S03-5: a request the phone refuses is tried again on the next '
        'run', () async {
      final f = _Fixture();
      await f.seed();
      final failing = _FailingOnce(f.scheduler);
      final sync = ReminderSync(
        scheduler: failing,
        properties: f.app.properties,
        plans: f.app.plans,
        entries: f.app.entries,
        completions: f.app.completions,
        reminders: f.reminders,
        settings: f.app.settings,
        currentUserId: () async => _user,
        now: () => f.wallNow,
      );
      await sync.run();
      // Six planned (S04-20's last notification among them); one refused.
      expect(f.scheduler.held, hasLength(5));
      f.scheduler.clearCalls();
      await sync.run();
      expect(f.scheduler.held, hasLength(6));
      f.scheduler.clearCalls();
      await sync.run();
      expect(f.scheduler.calls, isEmpty);
    });

    test('S03-5: a fired notification drops out without a call', () async {
      final f = _Fixture();
      await f.seed();
      await f.sync.run();
      // Dec 1 08:00 has fired: the phone no longer holds it.
      f.scheduler.held.remove(f.id('monthlyPlan', '2026-12'));
      f.wallNow = DateTime.utc(2026, 12, 1, 9);
      f.scheduler.clearCalls();
      await f.sync.run();
      // Only the last notification moves, to the new horizon's end
      // (S04-20): nothing else is canceled.
      expect(f.scheduler.canceled, [scheduleEndsId]);
      expect(
        f.scheduler.scheduled.map((r) => r.key),
        isNot(contains(f.key('monthlyPlan', '2026-12'))),
      );
    });
  });
}

/// Fails the first [FakeNotificationScheduler.schedule], as the plugin does
/// for a time that has passed.
class _FailingOnce extends FakeNotificationScheduler {
  _FailingOnce(this.inner);

  final FakeNotificationScheduler inner;
  var _failed = false;

  @override
  Future<List<PendingNotification>> pending() => inner.pending();

  @override
  Future<void> cancel(int id) => inner.cancel(id);

  @override
  Future<void> schedule(NotificationRequest request) {
    if (!_failed) {
      _failed = true;
      throw ArgumentError('Must be a date in the future');
    }
    return inner.schedule(request);
  }
}
