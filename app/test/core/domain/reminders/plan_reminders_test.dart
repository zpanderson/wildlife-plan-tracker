import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/chore_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/monthly_plan.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/plan_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/report_reminders.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_input.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/window_reminders.dart';

import 'reminder_fixtures.dart';

final cameras = ChoreInfo(
  id: 'c2',
  title: 'Check game cameras',
  rule: ChoreRule.weekly([6], timeOfDay: 9 * 60),
);

final waterChore = ChoreInfo(
  id: 'w1',
  practiceKey: water.practiceKey,
  rule: ChoreRule.weekly([1], timeOfDay: 6 * 60),
);

List<PropertyScheduleInput> properties() => [
  hilltop(
    practices: s033Practices,
    progressByYear: {
      2026: [progress(brush, 2026, inProgress)],
    },
    chores: [cameras, waterChore],
    reportDue: MonthDay(1, 15),
  ),
  hilltop(
    id: 'P2',
    name: 'Creek Place',
    practices: [burn, harvest],
    reportDue: MonthDay(2, 29),
    districtName: 'Llano Appraisal District',
  ),
];

void main() {
  group('S03-3 AC14: planReminders', () {
    final now = at(2026, 11, 29, 10);

    test('S03-3 AC14: merges S03-2 and S03-3, sorted by fireAt then key', () {
      final settings = ReminderSettings();
      final inputs = properties();
      final result = planReminders(
        now: now,
        settings: settings,
        properties: inputs,
        horizonDays: defaultHorizonDays,
      );
      final parts = [
        ...planWindowReminders(
          now: now,
          settings: settings,
          properties: inputs,
        ),
        ...planReportReminders(
          now: now,
          settings: settings,
          properties: inputs,
        ),
        ...planChoreReminders(now: now, settings: settings, properties: inputs),
        ...planMonthlyNotifications(
          now: now,
          settings: settings,
          properties: inputs,
        ),
      ];
      expect(result, unorderedEquals(parts));
      expect(result, hasLength(parts.length));
      for (var i = 1; i < result.length; i++) {
        final a = result[i - 1];
        final b = result[i];
        final order = a.fireAt.compareTo(b.fireAt);
        expect(
          order < 0 || (order == 0 && a.key.compareTo(b.key) < 0),
          isTrue,
          reason: '${a.key} before ${b.key}',
        );
      }
      // Every kind but the last notification, which S04-20 adds after the
      // cap (withScheduleEnds).
      expect({
        for (final n in result) n.kind,
      }, ReminderKind.values.toSet()..remove(ReminderKind.scheduleEnds));
      expect({for (final n in result) n.key}, hasLength(result.length));
      // Dec 1: P1's and P2's windows open and their monthly notifications
      // come at the same 08:00, ordered by key.
      expect(
        [for (final n in result.take(4)) n.key],
        [
          'P1|monthlyPlan|2026-12',
          'P1|windowOpens|2026-12-01',
          'P2|monthlyPlan|2026-12',
          'P2|windowOpens|2026-12-01',
        ],
      );
    });

    test('S03-3 AC14: with onlyMonthly on, only monthly plan notifications '
        'remain', () {
      final result = planReminders(
        now: now,
        settings: ReminderSettings(onlyMonthly: true),
        properties: properties(),
      );
      expect(result, hasLength(6));
      expect(result.every((n) => n.kind == ReminderKind.monthlyPlan), isTrue);
    });

    test('S03-3 AC14: the same inputs always give the same output', () {
      final first = planReminders(
        now: now,
        settings: ReminderSettings(),
        properties: properties(),
      );
      final second = planReminders(
        now: now,
        settings: ReminderSettings(),
        properties: properties().reversed,
      );
      expect(second, first);
    });

    test('S03-3 AC14: a negative horizon is refused', () {
      expect(
        () => planReminders(
          now: now,
          settings: ReminderSettings(),
          properties: properties(),
          horizonDays: -1,
        ),
        throwsRangeError,
      );
    });
  });

  group('S03-2 AC16: the routes match the app\'s routes', () {
    test('S03-2 AC16: window and monthly routes are AppRoutes.agenda', () {
      expect(
        agendaRoute('P1', at(2026, 12, 1)),
        AppRoutes.agenda('P1', (year: 2026, month: 12)),
      );
    });

    test('S03-3 AC4: a practice chore\'s route is AppRoutes.logPractice for '
        'today', () {
      final result = planChoreReminders(
        now: at(2027, 4, 20, 8),
        settings: ReminderSettings(),
        properties: properties().take(1),
      );
      final route = result
          .firstWhere((n) => n.title == water.description)
          .route;
      expect(
        route,
        AppRoutes.logPractice(
          water.practiceKey,
          dateToday: true,
          propertyId: 'P1',
        ),
      );
    });
  });

  group('S03-2: ReminderSettings has S03-4\'s defaults', () {
    test('S03-2: the defaults, and values out of range are refused', () {
      final settings = ReminderSettings();
      expect(settings.onlyMonthly, isFalse);
      expect(settings.monthly, isTrue);
      expect(settings.monthlyDay, 1);
      expect(settings.monthlyTime, 8 * 60);
      expect(settings.windowOpens, isTrue);
      expect(settings.windowMidpoint, isTrue);
      expect(settings.windowClosing, isTrue);
      expect(settings.time, 8 * 60);
      expect(settings.reportDue, isTrue);
      expect(settings.chores, isTrue);
      expect(settings, ReminderSettings());
      expect(() => ReminderSettings(monthlyDay: 29), throwsRangeError);
      expect(() => ReminderSettings(monthlyDay: 0), throwsRangeError);
      expect(() => ReminderSettings(time: 24 * 60), throwsRangeError);
      expect(() => ReminderSettings(monthlyTime: -1), throwsRangeError);
    });
  });
}
