// D03-100 (S03-5): a change of the phone's time zone reschedules, at the
// next run (a start or a resume), exactly the reminders whose instant
// moved. The phone's zone is the `timezone` package's local location,
// which the fake scheduler reads; the host's zone doesn't matter.
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';

import '../../support/test_app.dart';

const _user = 'local:test-user';

/// Moves the phone to the IANA zone [name].
void _moveTo(String name) => tz.setLocalLocation(tz.getLocation(name));

/// Hilltop Ranch with one weekly chore of the current user's, and every
/// other reminder off, on a phone whose zone is `tz.local`.
class _Phone {
  _Phone({required this.wallNow, this.horizonDays = 90})
    : app = TestApp(now: wallNow.add(const Duration(hours: 6))) {
    scheduler.offsetAt = (utc) =>
        tz.TZDateTime.from(utc, tz.local).timeZoneOffset;
  }

  final TestApp app;

  /// Now, as a wall-clock value.
  DateTime wallNow;
  final int horizonDays;
  late final FakeNotificationScheduler scheduler = app.notifications;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );

  /// A new ReminderSync on this phone's database: a new start of the app.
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

  Future<void> seed({required int weekday, required int time}) async {
    final property = await app.addProperty('Hilltop Ranch');
    await ReminderSettings(
      monthly: false,
      windowOpens: false,
      windowMidpoint: false,
      windowClosing: false,
      reportDue: false,
    ).save(app.settings);
    await reminders.add(
      ReminderFields(
        propertyId: property.id,
        ruleKind: ReminderRuleKind.weekly,
        weekdays: [weekday],
        timeOfDay: time,
        title: 'Fill feeders',
      ),
    );
  }

  /// The ids the phone holds, by the date in their key (`<choreId>|<date>`):
  /// the chore's, without S04-20's last notification.
  Map<String, int> get idsByDate => {
    for (final n in scheduler.held.values)
      if (n.key != scheduleEndsKey) n.key.split('|')[1]: n.id,
  };

  /// The instant the phone holds for the chore on [date].
  DateTime instantOn(String date) => scheduler.instants[idsByDate[date]]!;
}

void main() {
  setUpAll(tz_data.initializeTimeZones);
  tearDown(() => tz.setLocalLocation(tz.UTC));

  group('S03-5 D03-100: a change of time zone', () {
    test('S03-5 D03-100: a Monday 8:00 AM chore scheduled in '
        'America/Chicago is scheduled again at 8:00 AM Mountain time after '
        'a move to America/Denver; nothing is canceled', () async {
      _moveTo('America/Chicago');
      final phone = _Phone(wallNow: DateTime.utc(2026, 11, 29, 10));
      addTearDown(phone.app.db.close);
      await phone.seed(weekday: DateTime.monday, time: 8 * 60);
      await phone.sync.run();
      expect(phone.instantOn('2026-11-30'), DateTime.utc(2026, 11, 30, 14));
      final ids = phone.idsByDate;
      expect(ids, hasLength(13), reason: 'Mondays in the next 90 days');

      _moveTo('America/Denver');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, isEmpty);
      expect(phone.scheduler.calls, isNot(contains('cancelAll')));
      expect(
        phone.scheduler.scheduled.map((n) => n.id).toSet(),
        {...ids.values, scheduleEndsId},
        reason:
            'every Monday moved by an hour, and the last notification '
            '(S04-20, at 8:00 AM on the horizon\'s end)',
      );
      expect(phone.instantOn('2026-11-30'), DateTime.utc(2026, 11, 30, 15));
      for (final date in ids.keys) {
        final local = tz.TZDateTime.from(phone.instantOn(date), tz.local);
        expect((local.hour, local.minute), (8, 0), reason: date);
        expect(local.timeZoneName, 'MST', reason: date);
      }

      // Nothing changed in the same zone: no scheduler call.
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.calls, isEmpty);
    });

    test('S03-5 D03-100: a new start in the new zone also reschedules, '
        'from the instants kept in local_settings; a new start in the same '
        'zone reads the phone once and changes nothing', () async {
      _moveTo('America/Chicago');
      final phone = _Phone(wallNow: DateTime.utc(2026, 11, 29, 10));
      addTearDown(phone.app.db.close);
      await phone.seed(weekday: DateTime.monday, time: 8 * 60);
      await phone.start().run();
      final ids = phone.idsByDate;
      final stored = await phone.app.settings.getValue(
        ReminderSync.scheduledAtKey,
      );
      expect(stored, contains('"${ids['2026-11-30']}"'));
      expect(stored, contains('2026-11-30T14:00:00.000Z'));

      phone.scheduler.clearCalls();
      await phone.start().run();
      expect(phone.scheduler.calls, ['pending']);

      _moveTo('America/Denver');
      phone.scheduler.clearCalls();
      await phone.start().run();
      expect(phone.scheduler.canceled, isEmpty);
      expect(
        phone.scheduler.scheduled.map((n) => n.id).toSet(),
        // And the last notification (S04-20).
        {...ids.values, scheduleEndsId},
      );
      expect(phone.instantOn('2026-11-30'), DateTime.utc(2026, 11, 30, 15));
      expect(
        await phone.app.settings.getValue(ReminderSync.scheduledAtKey),
        contains('2026-11-30T15:00:00.000Z'),
      );

      phone.scheduler.clearCalls();
      await phone.start().run();
      expect(phone.scheduler.calls, ['pending']);
    });

    test('S03-5 D03-100: only the reminders whose instant moved are '
        'scheduled again (America/Denver to America/Phoenix, which has no '
        'daylight saving)', () async {
      _moveTo('America/Denver');
      final phone = _Phone(wallNow: DateTime.utc(2027, 2, 20, 10));
      addTearDown(phone.app.db.close);
      await phone.seed(weekday: DateTime.monday, time: 8 * 60);
      await phone.sync.run();
      final ids = phone.idsByDate;
      expect(ids.keys, containsAll(['2027-03-08', '2027-03-15']));

      _moveTo('America/Phoenix');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.canceled, isEmpty);
      // Denver's daylight saving starts on 2027-03-14; before it, both
      // zones are UTC-7.
      expect(phone.scheduler.scheduled.map((n) => n.id).toSet(), {
        for (final MapEntry(:key, :value) in ids.entries)
          if (key.compareTo('2027-03-14') > 0) value,
        // The last notification (S04-20), on 2027-05-21, after it too.
        scheduleEndsId,
      });
      expect(phone.instantOn('2027-03-08'), DateTime.utc(2027, 3, 8, 15));
      expect(phone.instantOn('2027-03-15'), DateTime.utc(2027, 3, 15, 15));
    });

    test('S03-5 D03-100: a zone with the same offsets (America/Chicago to '
        'America/Indiana/Knox) makes no scheduler call', () async {
      _moveTo('America/Chicago');
      final phone = _Phone(wallNow: DateTime.utc(2026, 11, 29, 10));
      addTearDown(phone.app.db.close);
      await phone.seed(weekday: DateTime.monday, time: 8 * 60);
      await phone.sync.run();

      _moveTo('America/Indiana/Knox');
      phone.scheduler.clearCalls();
      await phone.sync.run();
      expect(phone.scheduler.calls, isEmpty);
    });

    test('S03-5 D03-100: after a move from Chicago to Denver, daylight '
        "saving's rule holds: 2:30 AM on 2027-03-14 fires at 3:30 AM MDT, "
        '1:30 AM on 2027-11-07 fires once, at 1:30 AM MDT', () async {
      for (final (wallNow, date, central, mountain) in [
        (
          DateTime.utc(2027, 3, 8, 10),
          '2027-03-14',
          DateTime.utc(2027, 3, 14, 8, 30),
          DateTime.utc(2027, 3, 14, 9, 30),
        ),
        (
          DateTime.utc(2027, 11, 1, 10),
          '2027-11-07',
          DateTime.utc(2027, 11, 7, 6, 30),
          DateTime.utc(2027, 11, 7, 7, 30),
        ),
      ]) {
        _moveTo('America/Chicago');
        final phone = _Phone(wallNow: wallNow, horizonDays: 14);
        addTearDown(phone.app.db.close);
        final time = date == '2027-03-14' ? 2 * 60 + 30 : 60 + 30;
        await phone.seed(weekday: DateTime.sunday, time: time);
        await phone.sync.run();
        expect(phone.instantOn(date), central, reason: date);

        _moveTo('America/Denver');
        phone.scheduler.clearCalls();
        await phone.sync.run();
        expect(phone.scheduler.canceled, isEmpty);
        expect(phone.instantOn(date), mountain, reason: date);
        final local = tz.TZDateTime.from(mountain, tz.local);
        expect(local.timeZoneName, 'MDT', reason: date);
        expect(
          (local.hour, local.minute),
          date == '2027-03-14' ? (3, 30) : (1, 30),
          reason: date,
        );
      }
    });

    test('S03-5 D03-100: reminders the phone holds with no instant '
        'remembered (the previous release) or an unreadable one are '
        'scheduled again once, never canceled', () async {
      _moveTo('America/Chicago');
      final phone = _Phone(wallNow: DateTime.utc(2026, 11, 29, 10));
      addTearDown(phone.app.db.close);
      await phone.seed(weekday: DateTime.monday, time: 8 * 60);
      await phone.sync.run();
      // The chore's and the last notification's (S04-20).
      final ids = {...phone.idsByDate.values, scheduleEndsId};

      for (final stored in [null, 'not json', '[1, 2]', '{"x": 3}']) {
        if (stored == null) {
          await phone.app.settings.remove(ReminderSync.scheduledAtKey);
        } else {
          await phone.app.settings.setValue(
            ReminderSync.scheduledAtKey,
            stored,
          );
        }
        phone.scheduler.clearCalls();
        await phone.start().run();
        expect(phone.scheduler.canceled, isEmpty, reason: '$stored');
        expect(
          phone.scheduler.scheduled.map((n) => n.id).toSet(),
          ids,
          reason: '$stored',
        );
        phone.scheduler.clearCalls();
        await phone.start().run();
        expect(phone.scheduler.calls, ['pending'], reason: '$stored');
      }
    });
  });
}
