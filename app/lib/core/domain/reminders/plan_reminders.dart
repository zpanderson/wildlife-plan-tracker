/// Every reminder to schedule (S03-3 AC14): S03-2's window and report
/// reminders, and S03-3's chore reminders and monthly plan notifications.
library;

import 'chore_reminders.dart';
import 'monthly_plan.dart';
import 'planned_notification.dart';
import 'reminder_settings.dart';
import 'report_reminders.dart';
import 'schedule_input.dart';
import 'window_reminders.dart';

/// The notifications to schedule for [properties] from [now] (a wall-clock
/// value, D2) through today + [horizonDays], merged and sorted by
/// `fireAt` and then key. With `onlyMonthly` on, only the monthly plan
/// notifications remain. The same inputs always give the same output.
///
/// Throws a [RangeError] when [horizonDays] is negative.
List<PlannedNotification> planReminders({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
  int horizonDays = defaultHorizonDays,
}) {
  final list = properties.toList();
  return sortNotifications([
    for (final plan in [
      planWindowReminders,
      planReportReminders,
      planChoreReminders,
      planMonthlyNotifications,
    ])
      ...plan(
        now: now,
        settings: settings,
        properties: list,
        horizonDays: horizonDays,
      ),
  ]);
}
