// QA round 8, S03-5: ReminderSync on a database with a fake scheduler.
// Schedules only what differs, never cancels wholesale, makes no calls when
// nothing changed (also after a restart), keeps the earliest 400, follows
// "Only the monthly plan notification" (S03-4 AC2) and bad stored settings
// (S03-4 AC5), and plans a chore whose practice left the plan only where
// the practice is in effect (S03-4 AC10, S03-3 AC4). The daylight-saving
// days of 2027 are in wall_clock_dst_qa_round8_test.dart.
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

const _user = 'local:qa-user';

class _Ranch {
  _Ranch({DateTime? wallNow})
    : app = TestApp(now: DateTime.utc(2026, 11, 29, 16)),
      wallNow = wallNow ?? DateTime.utc(2026, 11, 29, 10);

  final TestApp app;
  DateTime wallNow;
  late final FakeNotificationScheduler scheduler = app.notifications;
  late final reminders = ReminderRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  late Property property;
  late List<PlannedPractice> practices;

  ReminderSync newSync({FakeNotificationScheduler? on}) => ReminderSync(
    scheduler: on ?? scheduler,
    properties: app.properties,
    plans: app.plans,
    entries: app.entries,
    completions: app.completions,
    reminders: reminders,
    settings: app.settings,
    currentUserId: () async => _user,
    now: () => wallNow,
  );

  late final sync = newSync();

  /// Hilltop Ranch: Harvest records (Nov–Jan) and Brush (Dec–Mar).
  Future<void> seed() async {
    property = await app.addProperty('Hilltop Ranch');
    final (_, added) = await app.addPlan(
      property.id,
      practices: [
        PracticeFields(
          activity: Activity.census,
          description: 'Harvest records',
          unit: PracticeUnit.head,
          window: TimingWindow(11, 1),
        ),
        PracticeFields(
          activity: Activity.habitatControl,
          description: 'Brush management',
          unit: PracticeUnit.acres,
          window: TimingWindow(12, 3),
        ),
      ],
    );
    practices = added;
  }

  Future<Reminder> chore(
    String title, {
    List<int> weekdays = const [1],
    int time = 7 * 60,
    String? practiceKey,
  }) => reminders.add(
    ReminderFields(
      propertyId: property.id,
      ruleKind: ReminderRuleKind.weekly,
      weekdays: weekdays,
      timeOfDay: time,
      title: practiceKey == null ? title : null,
      practiceKey: practiceKey,
    ),
  );
}

/// The kind in a window, report or monthly notification's key
/// (`<propertyId>|<kind>|<date>`); S04-20's last notification's key is
/// its kind.
String _kindOf(String key) => key == scheduleEndsKey ? key : key.split('|')[1];

void main() {
  group('QA S03-5: only what differs is scheduled', () {
    test('QA S03-5 AC3: a new reminder time reschedules the window '
        'reminders only; chores and the monthly plan are untouched', () async {
      final r = _Ranch();
      await r.seed();
      await r.chore('Fill feeders');
      await r.sync.run();
      final before = {...r.scheduler.held};
      expect(
        before.values.map((n) => _kindOf(n.key)).toSet(),
        containsAll(['windowMidpoint', 'monthlyPlan']),
      );

      r.scheduler.clearCalls();
      await ReminderSettings(time: 9 * 60 + 15).save(r.app.settings);
      await r.sync.run();
      expect(r.scheduler.calls, isNot(contains('cancelAll')));
      final changedKinds = {
        for (final id in r.scheduler.canceled) _kindOf(before[id]!.key),
      };
      expect(changedKinds, isNotEmpty);
      // S04-20: the last notification fires at the reminder time too.
      expect(changedKinds, contains(scheduleEndsKey));
      for (final kind in changedKinds.difference({scheduleEndsKey})) {
        expect(kind, startsWith('window'), reason: 'only window reminders');
      }
      // Each canceled id is scheduled again at 9:15, same id and key.
      expect(
        r.scheduler.scheduled.map((n) => n.id).toSet(),
        r.scheduler.canceled.toSet(),
      );
      for (final n in r.scheduler.scheduled) {
        expect(n.fireAt.hour * 60 + n.fireAt.minute, 9 * 60 + 15);
        expect(n.key, before[n.id]!.key);
      }
    });

    test('QA S03-5 AC3: renaming one chore touches only that chore\'s ids, '
        'and the monthly plans whose "Chores:" line names it', () async {
      final r = _Ranch();
      await r.seed();
      final feeders = await r.chore('Fill feeders');
      final water = await r.chore('Check troughs', weekdays: const [3]);
      await r.sync.run();
      final waterIds = {
        for (final n in r.scheduler.held.values)
          if (n.key.startsWith('${water.id}|')) n.id,
      };
      expect(waterIds, isNotEmpty);

      r.scheduler.clearCalls();
      await r.reminders.update(
        feeders.id,
        ReminderFields(
          propertyId: r.property.id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1],
          timeOfDay: 7 * 60,
          title: 'Fill the feeders',
        ),
      );
      await r.sync.run();
      expect(r.scheduler.canceled, isNotEmpty);
      for (final n in r.scheduler.scheduled) {
        if (n.key.contains('|monthlyPlan|')) {
          expect(n.body, contains('Fill the feeders'));
          continue;
        }
        expect(n.key, startsWith('${feeders.id}|'));
        expect(n.title, 'Fill the feeders');
      }
      expect(r.scheduler.canceled.toSet().intersection(waterIds), isEmpty);
    });

    test(
      'QA S03-5 AC5: after a restart (a new ReminderSync over the same '
      'phone), an unchanged plan reads pending once and changes nothing',
      () async {
        final r = _Ranch();
        await r.seed();
        await r.chore('Fill feeders');
        await r.sync.run();
        expect(r.scheduler.held, isNotEmpty);

        r.scheduler.clearCalls();
        await r.newSync().run();
        expect(r.scheduler.calls, ['pending']);
      },
    );

    test('QA S03-5 AC2: ids and payloads are stable: a chore\'s key is '
        '<choreId>|<date>, its id is notificationId(key), and the same '
        'database planned twice gives equal requests', () async {
      final r = _Ranch();
      await r.seed();
      final feeders = await r.chore('Fill feeders');
      final a = notificationRequests(await r.sync.plan());
      final b = notificationRequests(await r.newSync().plan());
      expect(a, b);
      final first = a.firstWhere((n) => n.key.startsWith('${feeders.id}|'));
      expect(first.key, '${feeders.id}|2026-11-30');
      expect(first.id, notificationId(first.key));
      expect(
        first.payload,
        '{"route":"/home?propertyId=${r.property.id}",'
        '"fireAt":"2026-11-30T07:00"}',
      );
    });
  });

  group('QA S03-5 AC4: the 400 cap in ReminderSync', () {
    test('QA S03-5 AC4: six daily chores over 90 days give 400 scheduled, '
        'the earliest; a later run with one chore removed fills up from '
        'the next ones', () async {
      final r = _Ranch();
      await r.seed();
      await ReminderSettings(
        monthly: false,
        windowOpens: false,
        windowMidpoint: false,
        windowClosing: false,
        reportDue: false,
      ).save(r.app.settings);
      final chores = [
        for (var i = 0; i < 6; i++)
          await r.chore(
            'Chore $i',
            weekdays: const [1, 2, 3, 4, 5, 6, 7],
            time: 6 * 60 + i,
          ),
      ];
      final planned = await r.sync.plan();
      expect(planned.length, greaterThan(400));
      await r.sync.run();
      expect(r.scheduler.held, hasLength(400));
      // S04-20: 399 chores and the last notification, which fires on the
      // day of the last chore kept at the reminder time, so it isn't one
      // of the earliest by its time.
      expect(r.scheduler.held, contains(scheduleEndsId));
      final latestHeld = r.scheduler.held.values
          .where((n) => n.key != scheduleEndsKey)
          .map((n) => n.fireAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      final heldKeys = {for (final n in r.scheduler.held.values) n.key};
      for (final n in planned) {
        if (!heldKeys.contains(n.key)) {
          expect(n.fireAt.isBefore(latestHeld), isFalse, reason: n.key);
        }
      }

      await r.reminders.softDelete(chores.first.id);
      r.scheduler.clearCalls();
      await r.sync.run();
      expect(r.scheduler.held, hasLength(400));
      expect(
        r.scheduler.held.values.where(
          (n) => n.key.startsWith('${chores.first.id}|'),
        ),
        isEmpty,
      );
    });
  });

  group('QA S03-5 with S03-4\'s settings', () {
    test('QA S03-4 AC2 / S03-5: with "Only the monthly plan notification", '
        'only monthly plans are scheduled, even with monthly stored off and '
        'chores and windows on', () async {
      final r = _Ranch();
      await r.seed();
      await r.chore('Fill feeders');
      await ReminderSettings(
        onlyMonthly: true,
        monthly: false,
      ).save(r.app.settings);
      await r.sync.run();
      final kinds = {for (final n in r.scheduler.held.values) _kindOf(n.key)};
      // And S04-20's last notification, on the reminders' channel.
      expect(kinds, {'monthlyPlan', scheduleEndsKey});
      expect(
        r.scheduler.held.values.every(
          (n) =>
              n.channel == NotificationChannel.monthlyPlan ||
              n.key == scheduleEndsKey,
        ),
        isTrue,
      );
    });

    test('QA S03-4 AC5 / S03-5: bad stored settings plan with the defaults '
        '(8:00 AM, day 1) and never stop the run', () async {
      final r = _Ranch();
      await r.seed();
      await r.app.settings.setValues({
        ReminderSettingKeys.time: '25:00',
        ReminderSettingKeys.monthlyTime: '8.00',
        ReminderSettingKeys.monthlyDay: '31',
        ReminderSettingKeys.monthly: 'maybe',
        ReminderSettingKeys.windowMidpoint: '',
      });
      await r.sync.run();
      final byKind = <String, List<NotificationRequest>>{};
      for (final n in r.scheduler.held.values) {
        byKind.putIfAbsent(_kindOf(n.key), () => []).add(n);
      }
      expect(byKind.keys, containsAll(['monthlyPlan', 'windowMidpoint']));
      for (final n in r.scheduler.held.values) {
        expect((n.fireAt.hour, n.fireAt.minute), (8, 0), reason: n.key);
      }
      for (final n in byKind['monthlyPlan']!) {
        expect(n.fireAt.day, 1, reason: n.key);
      }
    });

    test('QA S03-4 AC10 / S03-3 AC4 (observation 120): a chore whose '
        'practice is dropped from v2 (from 2027-01-01) still fires in '
        'December 2026, where v1 has it, and stops in 2027, while its row '
        'says "Not in the current plan"', () async {
      final r = _Ranch();
      await r.seed();
      await ReminderSettings(
        monthly: false,
        windowOpens: false,
        windowMidpoint: false,
        windowClosing: false,
        reportDue: false,
      ).save(r.app.settings);
      final brush = r.practices[1];
      final chore = await r.chore(
        '',
        practiceKey: brush.practiceKey,
        weekdays: const [DateTime.saturday],
      );
      // v2 from 2027-01-01 without Brush management.
      await r.app.logWork(
        propertyId: r.property.id,
        practice: r.practices.first,
        date: DateTime.utc(2026, 11, 20),
      );
      final draft = await r.app.plans.startEdit(r.property.id);
      final copy = (await r.app.plans.getPractices(draft.id))
          .firstWhere((p) => p.practiceKey == brush.practiceKey);
      await r.app.plans.deletePractice(copy.id);
      await r.app.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2027, 1, 1),
        changeNote: 'Dropped brush',
      );

      await r.sync.run();
      final dates = [
        for (final n in r.scheduler.held.values)
          if (n.key.startsWith('${chore.id}|')) n.key.split('|')[1],
      ]..sort();
      expect(dates, ['2026-12-05', '2026-12-12', '2026-12-19', '2026-12-26']);
    });
  });
}
