/// A notification the reminder rules plan (S03-2, S03-3), and the wall-clock
/// helpers they share. S03-5 schedules these on the phone.
///
/// Wall-clock values are a local date and time held in the fields of a
/// `DateTime.utc(y, m, d, h, min)`. They are never converted between zones,
/// so the rules don't depend on the host's time zone (D2), and every date is
/// built from calendar fields, never by adding a `Duration`, so a
/// daylight-saving change can't shift it.
library;

import '../agenda.dart';

/// How far ahead the reminder rules look, in days from today (S03-2).
const defaultHorizonDays = 90;

/// What a planned notification is for. Persist by [name], never by index;
/// the name is part of the notification's key.
enum ReminderKind {
  /// A practice's window opens (SCH-4).
  windowOpens,

  /// Halfway through a window, for a practice not started (SCH-4).
  windowMidpoint,

  /// 2 weeks before a window closes, for a practice not done (SCH-4).
  windowClosing,

  /// 30 days before the annual report is due (SCH-7).
  reportDue30,

  /// 7 days before the annual report is due (SCH-7).
  reportDue7,

  /// A repeating chore (SCH-6).
  chore,

  /// The monthly plan notification (SCH-5).
  monthlyPlan,

  /// The last notification, on the last day the scheduled reminders cover
  /// (S04-20, O22): it asks the user to open the app, which schedules the
  /// next days. One at most, under one fixed key (`schedule_ends.dart`).
  scheduleEnds,
}

/// A notification to schedule (S03-2 AC16).
final class PlannedNotification {
  const PlannedNotification({
    required this.key,
    required this.kind,
    required this.propertyId,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.route,
  });

  /// Stable across runs, e.g. `P1|windowOpens|2026-12-01`; S03-5 derives
  /// the notification id from it.
  final String key;
  final ReminderKind kind;

  /// The property it is about, or null when it names none (the last
  /// notification, [ReminderKind.scheduleEnds], S04-20 AC3).
  final String? propertyId;

  /// When it fires, as a wall-clock value (see the library comment).
  final DateTime fireAt;
  final String title;
  final String body;

  /// The app route a tap opens.
  final String route;

  @override
  bool operator ==(Object other) =>
      other is PlannedNotification &&
      other.key == key &&
      other.kind == kind &&
      other.propertyId == propertyId &&
      other.fireAt == fireAt &&
      other.title == title &&
      other.body == body &&
      other.route == route;

  @override
  int get hashCode =>
      Object.hash(key, kind, propertyId, fireAt, title, body, route);

  @override
  String toString() =>
      'PlannedNotification($key, ${wallClockText(fireAt)}, "$title", '
      '"$body", $route)';
}

/// Sorts [notifications] in place by [PlannedNotification.fireAt], then by
/// key, and returns them (S03-2 AC16).
List<PlannedNotification> sortNotifications(
  List<PlannedNotification> notifications,
) => notifications
  ..sort((a, b) {
    final byTime = a.fireAt.compareTo(b.fireAt);
    return byTime != 0 ? byTime : a.key.compareTo(b.key);
  });

/// [value]'s own fields as a wall-clock value, to the minute: a local
/// `DateTime` and a UTC one with the same fields give the same result.
DateTime wallClock(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day, value.hour, value.minute);

/// The wall-clock value at [timeOfDay] (minutes after midnight, D2) on the
/// calendar date [day].
DateTime atTimeOfDay(DateTime day, int timeOfDay) =>
    DateTime.utc(day.year, day.month, day.day, timeOfDay ~/ 60, timeOfDay % 60);

/// The calendar days from [now]'s date through that date + [horizonDays],
/// as date-only UTC values.
///
/// Throws a [RangeError] when [horizonDays] is negative.
List<DateTime> horizonDates(DateTime now, int horizonDays) {
  RangeError.checkNotNegative(horizonDays, 'horizonDays');
  return [
    for (var offset = 0; offset <= horizonDays; offset++)
      DateTime.utc(now.year, now.month, now.day + offset),
  ];
}

/// The last calendar day of the horizon: [now]'s date + [horizonDays].
DateTime horizonEnd(DateTime now, int horizonDays) =>
    DateTime.utc(now.year, now.month, now.day + horizonDays);

/// "2026-12-01": a date for keys.
String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// "2026-12-01T08:00": a wall-clock value for logs and payloads.
String wallClockText(DateTime value) =>
    '${isoDate(value)}T${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

/// The Agenda of [propertyId] from the month of [date]:
/// `/schedule?propertyId=<id>&month=<yyyy-mm>`. The same route as
/// `AppRoutes.agenda`, which the domain can't import.
String agendaRoute(String propertyId, DateTime date) => Uri(
  path: '/schedule',
  queryParameters: {
    'propertyId': propertyId,
    'month': agendaMonthParam(monthOf(date)),
  },
).toString();
