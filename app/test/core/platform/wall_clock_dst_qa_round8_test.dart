// QA round 8, S03-5 AC7 and observation 89: the daylight-saving days of
// 2027 in Central time, end to end: the chore ReminderSync plans on those
// days, and the instant the scheduler passes to `zonedSchedule`.
//
// The pure checks run in any host zone, with Central's 2027 offsets. The
// "phone in Central time" checks run only with TZ=America/Chicago:
//   TZ=America/Chicago flutter test --plain-name "QA S03-5 AC7"
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/wall_clock_instant.dart';
import 'package:wildlife_plan_tracker/core/platform/notification_scheduler.dart';

import '../../support/test_app.dart';

/// Central time in 2027: CDT (-5) from 2027-03-14 08:00Z to 2027-11-07
/// 07:00Z, CST (-6) otherwise.
Duration central2027(DateTime utc) {
  final cdtStart = DateTime.utc(2027, 3, 14, 8);
  final cdtEnd = DateTime.utc(2027, 11, 7, 7);
  final cdt = !utc.isBefore(cdtStart) && utc.isBefore(cdtEnd);
  return Duration(hours: cdt ? -5 : -6);
}

final _isCentral = () {
  final jan = DateTime(2027, 1, 15).timeZoneOffset;
  final jul = DateTime(2027, 7, 15).timeZoneOffset;
  return jan == const Duration(hours: -6) && jul == const Duration(hours: -5);
}();

/// The wall-clock keys and times ReminderSync plans for one weekly chore
/// at [time] on [weekday], with the phone's date [wallNow].
Future<List<PlannedNotification>> _chorePlan({
  required DateTime wallNow,
  required int weekday,
  required int time,
}) async {
  final app = TestApp(now: wallNow.add(const Duration(hours: 6)));
  addTearDown(app.db.close);
  final property = await app.addProperty('Hilltop Ranch');
  final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:qa',
  );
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
      title: 'Check the blind',
    ),
  );
  final sync = ReminderSync(
    scheduler: app.notifications,
    properties: app.properties,
    plans: app.plans,
    entries: app.entries,
    completions: app.completions,
    reminders: reminders,
    settings: app.settings,
    currentUserId: () async => 'local:qa',
    now: () => wallNow,
    horizonDays: 14,
  );
  // The chores only: S04-20's last notification is planned beside them.
  return [
    for (final n in await sync.plan())
      if (n.kind == ReminderKind.chore) n,
  ];
}

void main() {
  group('QA S03-5 AC7 (any host zone, Central offsets)', () {
    test('QA S03-5 AC7: 2:30 AM on 2027-03-14 (skipped) fires once, at 3:30 '
        'AM CDT; 1:30 AM on 2027-11-07 (repeated) fires once, at 1:30 AM '
        'CDT; 8:00 AM on both days is 13:00Z and 14:00Z', () {
      expect(
        instantOfWallClock(DateTime.utc(2027, 3, 14, 2, 30), central2027),
        DateTime.utc(2027, 3, 14, 8, 30),
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 11, 7, 1, 30), central2027),
        DateTime.utc(2027, 11, 7, 6, 30),
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 3, 14, 8), central2027),
        DateTime.utc(2027, 3, 14, 13),
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 11, 7, 8), central2027),
        DateTime.utc(2027, 11, 7, 14),
      );
      // The edges of the gap and the fold.
      expect(
        instantOfWallClock(DateTime.utc(2027, 3, 14, 1, 59), central2027),
        DateTime.utc(2027, 3, 14, 7, 59),
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 3, 14, 2, 0), central2027),
        DateTime.utc(2027, 3, 14, 8, 0),
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 3, 14, 3, 0), central2027),
        DateTime.utc(2027, 3, 14, 8, 0),
        reason: '2:00 and 3:00 are the same instant on that day',
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 11, 7, 0, 59), central2027),
        DateTime.utc(2027, 11, 7, 5, 59),
      );
      expect(
        instantOfWallClock(DateTime.utc(2027, 11, 7, 2, 0), central2027),
        DateTime.utc(2027, 11, 7, 8, 0),
      );
    });

    test('QA S03-5 AC7: a Sunday 2:30 AM chore around 2027-03-14 and a '
        'Sunday 1:30 AM chore around 2027-11-07 are planned once a day, '
        'with stable keys', () async {
      final march = await _chorePlan(
        wallNow: DateTime.utc(2027, 3, 8, 12),
        weekday: DateTime.sunday,
        time: 2 * 60 + 30,
      );
      expect(
        [for (final n in march) n.key.split('|')[1]],
        ['2027-03-14', '2027-03-21'],
      );
      expect(march.first.fireAt, DateTime.utc(2027, 3, 14, 2, 30));
      final november = await _chorePlan(
        wallNow: DateTime.utc(2027, 11, 1, 12),
        weekday: DateTime.sunday,
        time: 90,
      );
      expect(
        [for (final n in november) n.key.split('|')[1]],
        ['2027-11-07', '2027-11-14'],
      );
    });

    test('QA S03-5 AC10: with the phone\'s date at 2027-03-13, a Monday 8:00 '
        'chore is planned for 08:00 on 2027-03-15, which is 13:00Z in '
        'Central time', () async {
      final plan = await _chorePlan(
        wallNow: DateTime.utc(2027, 3, 13, 9),
        weekday: DateTime.monday,
        time: 8 * 60,
      );
      expect(plan.first.key.split('|')[1], '2027-03-15');
      expect(plan.first.fireAt, DateTime.utc(2027, 3, 15, 8));
      expect(
        instantOfWallClock(plan.first.fireAt, central2027),
        DateTime.utc(2027, 3, 15, 13),
      );
    });
  });

  group('QA S03-5 AC7 (phone in Central time)', () {
    test('QA S03-5 AC7: the scheduler\'s instants on the DST days of 2027', () {
      expect(
        scheduledDateOf(DateTime.utc(2027, 3, 14, 2, 30)).toUtc(),
        DateTime.utc(2027, 3, 14, 8, 30),
      );
      expect(
        scheduledDateOf(DateTime.utc(2027, 3, 14, 2, 30)).location.name,
        'Etc/UTC',
      );
      expect(
        wallClockToUtc(DateTime.utc(2027, 11, 7, 1, 30)),
        DateTime.utc(2027, 11, 7, 6, 30),
      );
      expect(
        wallClockToUtc(DateTime.utc(2027, 3, 15, 8)),
        DateTime.utc(2027, 3, 15, 13),
      );
      expect(
        wallClockToUtc(DateTime.utc(2027, 3, 13, 8)),
        DateTime.utc(2027, 3, 13, 14),
      );
      // Every hour of both DST days matches the pure rule with Central's
      // offsets.
      for (final day in [
        DateTime.utc(2027, 3, 14),
        DateTime.utc(2027, 11, 7),
      ]) {
        for (var minute = 0; minute < 24 * 60; minute += 15) {
          final wall = day.add(Duration(minutes: minute));
          expect(
            wallClockToUtc(wall),
            instantOfWallClock(wall, central2027),
            reason: '$wall',
          );
        }
      }
    }, skip: _isCentral ? false : 'Run with TZ=America/Chicago');
  });
}
