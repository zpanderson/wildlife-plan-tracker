// QA round 10a, S03-5 D03-100 re-check: a change of the phone's time zone
// reschedules exactly the reminders whose instant moved, once each, with
// nothing canceled or dropped: while the app runs (resume, through
// AppStartUp), after a new start (through the providers), across
// daylight-saving edges in March and November, and back to the original
// zone. The phone's zone is the `timezone` package's location, which the
// fake scheduler reads; the host's zone doesn't matter.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/test_app.dart';

const _user = 'local:qa-user';

void _moveTo(String name) => tz.setLocalLocation(tz.getLocation(name));

Duration _phoneOffset(DateTime utc) =>
    tz.TZDateTime.from(utc, tz.local).timeZoneOffset;

/// A scheduler that refuses each id in [refuse] once.
class _Refusing extends FakeNotificationScheduler {
  final refuse = <int>{};

  @override
  Future<void> schedule(NotificationRequest request) async {
    if (refuse.remove(request.id)) {
      calls.add('refused ${request.id}');
      throw StateError('refused');
    }
    return super.schedule(request);
  }
}

/// One property with one chore of the current user's, every other reminder
/// off, on a phone whose zone is `tz.local`.
class _Phone {
  _Phone({
    required this.wallNow,
    this.horizonDays = 14,
    FakeNotificationScheduler? scheduler,
  }) : app = TestApp(now: wallNow.add(const Duration(hours: 6))),
       scheduler = scheduler ?? FakeNotificationScheduler() {
    this.scheduler.offsetAt = _phoneOffset;
  }

  final TestApp app;
  DateTime wallNow;
  final int horizonDays;
  final FakeNotificationScheduler scheduler;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  late Reminder chore;
  late String propertyId;

  ReminderSync start() => ReminderSync(
    scheduler: scheduler,
    properties: app.properties,
    plans: app.plans,
    entries: app.entries,
    completions: app.completions,
    reminders: reminders,
    settings: app.settings,
    currentUserId: () async => _user,
    now: () => wallNow,
    horizonDays: horizonDays,
  );

  late final sync = start();

  ReminderFields fields({required int time, List<int>? weekdays}) =>
      ReminderFields(
        propertyId: propertyId,
        ruleKind: ReminderRuleKind.weekly,
        weekdays: weekdays ?? const [1, 2, 3, 4, 5, 6, 7],
        timeOfDay: time,
        title: 'Fill feeders',
      );

  Future<void> seed({required int time, List<int>? weekdays}) async {
    propertyId = (await app.addProperty('Hilltop Ranch')).id;
    await ReminderSettings(
      monthly: false,
      windowOpens: false,
      windowMidpoint: false,
      windowClosing: false,
      reportDue: false,
    ).save(app.settings);
    chore = await reminders.add(fields(time: time, weekdays: weekdays));
  }

  /// The chore's ids the phone holds, by the date in their key; S04-20's
  /// last notification left out.
  Map<String, int> get idsByDate => {
    for (final n in scheduler.held.values)
      if (n.key != scheduleEndsKey) n.key.split('|')[1]: n.id,
  };

  DateTime instantOn(String date) => scheduler.instants[idsByDate[date]]!;

  /// The instants kept in local_settings.
  Future<Map<int, DateTime>> stored() async {
    final text = await app.settings.getValue(ReminderSync.scheduledAtKey);
    if (text == null) return {};
    return {
      for (final MapEntry(:key, :value)
          in (jsonDecode(text) as Map<String, Object?>).entries)
        int.parse(key): DateTime.parse(value! as String),
    };
  }

  /// Every request planned now, by id.
  Future<Set<int>> plannedIds() async => {
    for (final r in notificationRequests(await sync.plan())) r.id,
  };

  /// Checks the phone holds each planned request once, at the instant its
  /// wall-clock time has in the phone's zone, and that local_settings
  /// agrees: nothing duplicated or dropped.
  Future<void> expectConsistent(String reason) async {
    final planned = await plannedIds();
    expect(scheduler.held.keys.toSet(), planned, reason: '$reason: held');
    final keys = scheduler.held.values.map((n) => n.key).toList();
    expect(keys.toSet(), hasLength(keys.length), reason: '$reason: keys');
    for (final n in scheduler.held.values) {
      expect(
        scheduler.instants[n.id],
        scheduler.instantOf(n.fireAt),
        reason: '$reason: ${n.key}',
      );
    }
    expect(await stored(), scheduler.instants, reason: '$reason: stored');
  }

  /// The ids scheduled in the calls so far, checking none was scheduled
  /// twice.
  Set<int> scheduledOnce(String reason) {
    final ids = scheduler.scheduled.map((n) => n.id).toList();
    expect(ids.toSet(), hasLength(ids.length), reason: '$reason: twice');
    return ids.toSet();
  }
}

void main() {
  setUpAll(tz_data.initializeTimeZones);
  tearDown(() => tz.setLocalLocation(tz.UTC));

  group('QA S03-5 D03-100 (round 10a)', () {
    testWidgets('QA S03-5 D03-100: a zone change while the app runs is caught '
        'on resume through AppStartUp: every reminder moves once, nothing is '
        'canceled, and the local_settings write that follows makes no call', (
      tester,
    ) async {
      _moveTo('America/Chicago');
      final app = TestApp();
      app.notifications.offsetAt = _phoneOffset;
      final property = await app.addProperty('Hilltop Ranch');
      await app.addPlan(
        property.id,
        practices: [practiceFields('Water bars', Activity.erosionControl)],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: const AppStartUp(child: WildlifePlanTrackerApp()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      final before = {...app.notifications.instants};
      expect(before, isNotEmpty);
      final heldBefore = app.notifications.held.keys.toSet();

      _moveTo('America/Denver');
      app.notifications.clearCalls();
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.notifications.canceled, isEmpty);
      final ids = app.notifications.scheduled.map((n) => n.id).toList();
      expect(ids.toSet(), hasLength(ids.length), reason: 'once each');
      expect(ids.toSet(), heldBefore, reason: 'every one moved an hour');
      expect(app.notifications.held.keys.toSet(), heldBefore);
      for (final MapEntry(:key, :value) in app.notifications.instants.entries) {
        expect(value, before[key]!.add(const Duration(hours: 1)));
        final local = tz.TZDateTime.from(value, tz.local);
        expect(
          (local.hour, local.minute),
          (
            app.notifications.held[key]!.fireAt.hour,
            app.notifications.held[key]!.fireAt.minute,
          ),
        );
      }

      // The run wrote reminders.scheduledAt: a local_settings write, so one
      // more debounced run, which changes nothing.
      app.notifications.clearCalls();
      await tester.pump(const Duration(seconds: 3));
      expect(app.notifications.calls, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      await app.db.close();
    });

    test('QA S03-5 D03-100: a zone change while the app was closed is caught '
        'by the next start through the providers (a new ProviderContainer on '
        'the same database and phone)', () async {
      _moveTo('America/Chicago');
      final app = TestApp();
      addTearDown(app.db.close);
      app.notifications.offsetAt = _phoneOffset;
      final property = await app.addProperty('Hilltop Ranch');
      await app.addPlan(
        property.id,
        practices: [practiceFields('Water bars', Activity.erosionControl)],
      );
      var container = ProviderContainer(overrides: app.overrides);
      await container.read(reminderSyncProvider).run();
      container.dispose();
      final before = {...app.notifications.instants};
      expect(before, isNotEmpty);

      // Closed; the phone moves to Denver; a new start.
      _moveTo('America/Denver');
      app.notifications.clearCalls();
      container = ProviderContainer(overrides: app.overrides);
      await container.read(reminderSyncProvider).run();
      expect(app.notifications.canceled, isEmpty);
      expect(
        app.notifications.scheduled.map((n) => n.id).toList()..sort(),
        before.keys.toList()..sort(),
      );
      for (final MapEntry(:key, :value) in app.notifications.instants.entries) {
        expect(value, before[key]!.add(const Duration(hours: 1)));
      }
      container.dispose();

      // Another start in the same zone: one read, nothing else.
      app.notifications.clearCalls();
      container = ProviderContainer(overrides: app.overrides);
      await container.read(reminderSyncProvider).run();
      expect(app.notifications.calls, ['pending']);
      container.dispose();
    });

    test('QA S03-5 D03-100: Phoenix to Chicago across March\'s edge '
        '(2027-03-14): days before it move one hour, days after it two, '
        'each once; back to Phoenix restores the first instants', () async {
      _moveTo('America/Phoenix');
      final phone = _Phone(wallNow: DateTime.utc(2027, 3, 10, 10));
      addTearDown(phone.app.db.close);
      await phone.seed(time: 8 * 60);
      await phone.sync.run();
      await phone.expectConsistent('Phoenix');
      final first = {...phone.scheduler.instants};
      final ids = phone.idsByDate;
      expect(ids.keys, containsAll(['2027-03-13', '2027-03-14', '2027-03-15']));
      expect(phone.instantOn('2027-03-13'), DateTime.utc(2027, 3, 13, 15));
      expect(phone.instantOn('2027-03-15'), DateTime.utc(2027, 3, 15, 15));

      _moveTo('America/Chicago');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, isEmpty);
      // And the last notification (S04-20), on 2027-06-08, moves too.
      expect(phone.scheduledOnce('Chicago'), {...ids.values, scheduleEndsId});
      expect(phone.instantOn('2027-03-13'), DateTime.utc(2027, 3, 13, 14));
      expect(phone.instantOn('2027-03-14'), DateTime.utc(2027, 3, 14, 13));
      expect(phone.instantOn('2027-03-15'), DateTime.utc(2027, 3, 15, 13));
      await phone.expectConsistent('Chicago');

      _moveTo('America/Phoenix');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, isEmpty);
      expect(phone.scheduledOnce('back'), {...ids.values, scheduleEndsId});
      expect(phone.scheduler.instants, first);
      await phone.expectConsistent('back');

      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.calls, isEmpty);
    });

    test(
      'QA S03-5 D03-100: Phoenix to Denver across November\'s edge '
      '(2027-11-07): only the days before it move; there and back again',
      () async {
        _moveTo('America/Phoenix');
        final phone = _Phone(wallNow: DateTime.utc(2027, 11, 3, 6));
        addTearDown(phone.app.db.close);
        await phone.seed(time: 8 * 60);
        await phone.sync.run();
        final ids = phone.idsByDate;
        final early = {
          for (final MapEntry(:key, :value) in ids.entries)
            if (key.compareTo('2027-11-07') < 0) value,
        };
        expect(early, hasLength(4), reason: 'Nov 3 to 6');

        for (final zone in ['America/Denver', 'America/Phoenix']) {
          _moveTo(zone);
          phone.scheduler.clearCalls();
          await phone.sync.run();
          expect(phone.scheduler.canceled, isEmpty, reason: zone);
          expect(phone.scheduledOnce(zone), early, reason: zone);
          await phone.expectConsistent(zone);
        }
        expect(phone.instantOn('2027-11-06'), DateTime.utc(2027, 11, 6, 15));
        expect(phone.instantOn('2027-11-08'), DateTime.utc(2027, 11, 8, 15));
      },
    );

    test(
      'QA S03-5 D03-100: the same zone (Chicago) while time passes over '
      'March\'s and November\'s edges reschedules nothing that is held',
      () async {
        for (final (from, to) in [
          (DateTime.utc(2027, 3, 12, 10), DateTime.utc(2027, 3, 15, 10)),
          (DateTime.utc(2027, 11, 5, 10), DateTime.utc(2027, 11, 8, 10)),
        ]) {
          _moveTo('America/Chicago');
          final phone = _Phone(wallNow: from);
          addTearDown(phone.app.db.close);
          await phone.seed(time: 8 * 60);
          await phone.sync.run();
          final heldBefore = phone.scheduler.held.keys.toSet();

          // Time passes: what fired leaves the phone.
          phone.wallNow = to;
          final nowUtc = phone.scheduler.instantOf(to);
          for (final MapEntry(:key, :value) in {
            ...phone.scheduler.instants,
          }.entries) {
            if (!value.isAfter(nowUtc)) {
              phone.scheduler.held.remove(key);
              phone.scheduler.instants.remove(key);
            }
          }
          phone.scheduler.clearCalls();
          await phone.sync.run();
          // Only S04-20's last notification is canceled: it moves to the
          // new horizon's end.
          expect(phone.scheduler.canceled, [scheduleEndsId], reason: '$from');
          final scheduled = phone.scheduledOnce('$from');
          expect(scheduled, contains(scheduleEndsId), reason: '$from');
          final chores = scheduled.difference({scheduleEndsId});
          expect(
            chores.intersection(heldBefore),
            isEmpty,
            reason: '$from: only the new days at the horizon',
          );
          expect(chores, hasLength(3), reason: '$from: three new days');
          await phone.expectConsistent('$from');
        }
      },
    );

    test('QA S03-5 D03-100: a move and back before any run makes no call; a '
        'move, a run and back restores the first instants', () async {
      _moveTo('America/Chicago');
      final phone = _Phone(
        wallNow: DateTime.utc(2026, 11, 29, 10),
        horizonDays: 90,
      );
      addTearDown(phone.app.db.close);
      await phone.seed(time: 8 * 60, weekdays: [DateTime.monday]);
      await phone.sync.run();
      final first = {...phone.scheduler.instants};
      final firstStored = await phone.app.settings.getValue(
        ReminderSync.scheduledAtKey,
      );

      _moveTo('America/Denver');
      _moveTo('America/Chicago');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.calls, isEmpty);

      _moveTo('America/Denver');
      await phone.sync.run();
      _moveTo('America/Chicago');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, isEmpty);
      expect(phone.scheduledOnce('back'), first.keys.toSet());
      expect(phone.scheduler.instants, first);
      expect(
        jsonDecode(
          (await phone.app.settings.getValue(ReminderSync.scheduledAtKey))!,
        ),
        jsonDecode(firstStored!),
      );
      await phone.expectConsistent('back');
    });

    test(
      'QA S03-5 D03-100: a zone change with a change of the chore\'s time '
      'in the same run schedules each id once; with the chore deleted, its '
      'ids are canceled and not scheduled, and the stored instants empty',
      () async {
        _moveTo('America/Chicago');
        final phone = _Phone(wallNow: DateTime.utc(2026, 11, 29, 10));
        addTearDown(phone.app.db.close);
        await phone.seed(time: 8 * 60);
        await phone.sync.run();
        final ids = phone.idsByDate.values.toSet();
        final last = phone.scheduler.held[scheduleEndsId]!;

        _moveTo('America/Denver');
        await phone.reminders.update(
          phone.chore.id,
          phone.fields(time: 9 * 60),
        );
        phone.scheduler.clearCalls();
        await phone.sync.run();
        // AC3: the payload's fireAt changed, so each is canceled and
        // scheduled again, once (not a second time as "moved").
        final canceled = phone.scheduler.canceled.toList();
        expect(canceled.toSet(), ids);
        expect(canceled, hasLength(ids.length));
        // S04-20's last notification is unchanged, at the reminder time
        // (8:00 AM), but its instant moved: scheduled again, not canceled.
        expect(phone.scheduledOnce('time'), {...ids, scheduleEndsId});
        final calls = phone.scheduler.calls;
        for (final id in ids) {
          expect(
            calls.indexOf('cancel $id'),
            lessThan(calls.indexOf('schedule $id')),
            reason: 'cancel before schedule',
          );
        }
        for (final n in phone.scheduler.held.values) {
          final local = tz.TZDateTime.from(
            phone.scheduler.instants[n.id]!,
            tz.local,
          );
          expect(
            (local.hour, local.minute),
            n.id == scheduleEndsId ? (8, 0) : (9, 0),
            reason: n.key,
          );
        }
        expect(phone.scheduler.held[scheduleEndsId], last);
        await phone.expectConsistent('time');

        _moveTo('America/Phoenix');
        await phone.reminders.softDelete(phone.chore.id);
        phone.scheduler.clearCalls();
        await phone.sync.run();
        expect(phone.scheduler.scheduled, isEmpty);
        // No reminder can come now, so the last notification goes too
        // (S04-20 AC2).
        expect(phone.scheduler.canceled.toSet(), {...ids, scheduleEndsId});
        expect(phone.scheduler.held, isEmpty);
        expect(await phone.stored(), isEmpty);
      },
    );

    test('QA S03-5 D03-100: a reminder the phone refuses during a zone-change '
        'run is tried again on the next run, alone', () async {
      _moveTo('America/Chicago');
      final phone = _Phone(
        wallNow: DateTime.utc(2026, 11, 29, 10),
        scheduler: _Refusing(),
      );
      addTearDown(phone.app.db.close);
      await phone.seed(time: 8 * 60);
      await phone.sync.run();
      final ids = phone.idsByDate;
      final refused = ids['2026-12-02']!;
      final oldInstant = phone.scheduler.instants[refused];

      _moveTo('America/Denver');
      (phone.scheduler as _Refusing).refuse.add(refused);
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.calls, contains('refused $refused'));
      expect(
        phone.scheduler.instants[refused],
        oldInstant,
        reason: 'still at the old instant on the phone',
      );
      expect(
        (await phone.stored()).containsKey(refused),
        isFalse,
        reason: 'not known, so the next run schedules it',
      );

      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, isEmpty);
      expect(phone.scheduledOnce('retry'), {refused});
      await phone.expectConsistent('retry');

      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.calls, isEmpty);
    });
  });
}
