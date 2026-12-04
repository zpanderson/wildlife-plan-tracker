/// The last notification before the scheduled reminders run out (S04-20,
/// O22, SCH-6). Reminders are scheduled [defaultHorizonDays] days ahead and
/// planned again only when the app opens or a notification is tapped, so
/// one more notification, on the last day the schedule covers, asks the
/// user to open the app. Background rescheduling (with sync) replaces it:
/// a plan without it lets `diffNotifications` cancel the one pending.
library;

import 'notification_ids.dart';
import 'notification_requests.dart';
import 'planned_notification.dart';
import 'reminder_settings.dart';
import 'report_reminders.dart';
import 'schedule_input.dart';

/// The last notification's key: fixed, so every run plans the same id and
/// a later run moves it rather than adding a second (S04-20 AC3). It is a
/// stored name (D6): never change it.
const scheduleEndsKey = 'scheduleEnds';

/// The last notification's id: [notificationId] of [scheduleEndsKey].
final scheduleEndsId = notificationId(scheduleEndsKey);

/// The last notification's title (S04-20 AC3).
const scheduleEndsTitle = 'Your reminders stop after today';

/// The last notification's text (S04-20 AC3; O22's words).
const scheduleEndsBody =
    'Open Wildlife Plan Tracker to keep your reminders coming.';

/// The route the last notification opens: Home (`AppRoutes.home`, which
/// the domain can't import).
const scheduleEndsRoute = '/home';

/// Whether a reminder could ever come to this phone (S04-20 AC2), from its
/// [settings] and what the data layer loads for [properties]. True when
/// any of these holds:
///
/// - a window reminder kind is on, and some property has a plan with
///   practices;
/// - the monthly notification is on, and some property has a plan with
///   practices, an enabled chore or a report due date;
/// - report reminders are on, and some property has a report due date;
/// - chore reminders are on, and some enabled chore exists.
///
/// "Only the monthly plan notification" turns the other kinds off, as the
/// rules do ([ReminderSettings.windowOpensOn] and the others). A report
/// due date is the one the report reminders use ([reportDueOf]): none when
/// the report is marked not required. It doesn't look at dates, so it holds
/// when nothing falls inside the horizon (Q180).
bool remindersCouldCome({
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
}) {
  final windowsOn =
      settings.windowOpensOn ||
      settings.windowMidpointOn ||
      settings.windowClosingOn;
  for (final property in properties) {
    final hasPractices = property.plans.versions.any(
      (version) => property.plans.practicesOf(version.id).isNotEmpty,
    );
    final hasChore = property.chores.any((chore) => chore.enabled);
    final hasReportDue = reportDueOf(property) != null;
    if (windowsOn && hasPractices) return true;
    if (settings.monthlyOn && (hasPractices || hasChore || hasReportDue)) {
      return true;
    }
    if (settings.reportDueOn && hasReportDue) return true;
    if (settings.choresOn && hasChore) return true;
  }
  return false;
}

/// When the last notification fires (S04-20 AC1), as a wall-clock value:
/// on the calendar date [day] at [timeOfDay] (minutes after midnight, the
/// reminder time). If that isn't after [now] (a wall-clock value), on the
/// day after [now]'s date at [timeOfDay] instead, so it is never in the
/// past.
DateTime scheduleEndsAt({
  required DateTime now,
  required DateTime day,
  required int timeOfDay,
}) {
  final at = atTimeOfDay(day, timeOfDay);
  if (at.isAfter(wallClock(now))) return at;
  return atTimeOfDay(DateTime.utc(now.year, now.month, now.day + 1), timeOfDay);
}

/// The last notification, firing at [fireAt] (S04-20 AC3): it names no
/// property and opens Home.
PlannedNotification scheduleEndsNotification(DateTime fireAt) =>
    PlannedNotification(
      key: scheduleEndsKey,
      kind: ReminderKind.scheduleEnds,
      propertyId: null,
      fireAt: fireAt,
      title: scheduleEndsTitle,
      body: scheduleEndsBody,
      route: scheduleEndsRoute,
    );

/// [others] (the reminders `planReminders` plans from [now] for
/// [horizonDays]) with the last notification, sorted (S04-20 AC1, AC2).
///
/// When [remindersCouldCome] is false, it is [others] alone. Otherwise the
/// last notification is added. It fires at the reminder time
/// ([ReminderSettings.time]) on [horizonEnd] when [notificationRequests]
/// keeps every other one, or, when its cap of [limit] cuts them, on the day
/// of the last one it keeps (the others are capped at `limit - 1`, as the
/// last notification takes a place); never in the past
/// ([scheduleEndsAt]). Any [ReminderKind.scheduleEnds] notification in
/// [others] is replaced. Nothing is dropped here: [notificationRequests]
/// applies the cap.
///
/// Throws a [RangeError] when [limit] is less than 2.
List<PlannedNotification> withScheduleEnds({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
  required Iterable<PlannedNotification> others,
  int horizonDays = defaultHorizonDays,
  int limit = maxScheduledNotifications,
}) {
  if (limit < 2) throw RangeError.range(limit, 2, null, 'limit');
  final reminders = [
    for (final notification in others)
      if (notification.kind != ReminderKind.scheduleEnds) notification,
  ];
  if (!remindersCouldCome(settings: settings, properties: properties)) {
    return sortNotifications(reminders);
  }
  // One more than the others' places shows whether the cap cuts them.
  final kept = keptNotifications(
    reminders,
    limit: limit,
    reserved: {scheduleEndsId},
  );
  final DateTime day;
  if (kept.length > limit - 1) {
    final lastKept = kept[limit - 2].fireAt;
    day = DateTime.utc(lastKept.year, lastKept.month, lastKept.day);
  } else {
    day = horizonEnd(now, horizonDays);
  }
  return sortNotifications([
    ...reminders,
    scheduleEndsNotification(
      scheduleEndsAt(now: now, day: day, timeOfDay: settings.time),
    ),
  ]);
}
