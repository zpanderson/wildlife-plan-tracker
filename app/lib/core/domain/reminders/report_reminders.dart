/// Annual report reminders (S03-2 AC13 to AC15, SCH-7): 30 and 7 days
/// before the report is due.
library;

import '../formatting.dart';
import '../month_day.dart';
import '../report_requirement.dart';
import 'planned_notification.dart';
import 'reminder_settings.dart';
import 'schedule_input.dart';

/// The next date, on or after [today], that a report due every year on
/// [month] and [day] is due (S03-2 AC13), a date-only UTC value. February
/// 29 falls back to February 28 in a year without it.
///
/// Throws a [RangeError] when [month] and [day] don't name a day that
/// exists in some year ([MonthDay.isValid]).
DateTime nextReportDue(DateTime today, int month, int day) {
  final due = MonthDay(month, day);
  final date = DateTime.utc(today.year, today.month, today.day);
  final thisYear = reportDueIn(today.year, due);
  return thisYear.isBefore(date) ? reportDueIn(today.year + 1, due) : thisYear;
}

/// The date [due] falls on in [year], a date-only UTC value: February 29
/// is February 28 in a year without it.
DateTime reportDueIn(int year, MonthDay due) {
  final lastDay = DateTime.utc(year, due.month + 1, 0).day;
  return DateTime.utc(year, due.month, due.day > lastDay ? lastDay : due.day);
}

/// The due date that [property]'s report reminders and monthly report line
/// use (S03-2 AC15): null when its report is marked not required or no due
/// date is set. Unknown and Required both count.
MonthDay? reportDueOf(PropertyScheduleInput property) =>
    property.reportRequirement == ReportRequirement.notRequired
    ? null
    : property.reportDue;

/// "Annual report due Jan 15, 2027": the monthly notification's report
/// line (S03-3).
String reportDueLine(DateTime due) => 'Annual report due ${formatDate(due)}';

/// The report reminders of [properties] from [now] (a wall-clock value)
/// through today + [horizonDays] (S03-2 AC14, AC15): at the reminder time,
/// 30 and 7 days before each due date, for each property whose report isn't
/// marked not required and has a due date. Only notifications after [now]
/// are kept. None when `reportDue` is off or `onlyMonthly` is on.
///
/// Throws a [RangeError] when [horizonDays] is negative.
List<PlannedNotification> planReportReminders({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
  int horizonDays = defaultHorizonDays,
}) {
  RangeError.checkNotNegative(horizonDays, 'horizonDays');
  if (!settings.reportDueOn) return [];
  final after = wallClock(now);
  final lastDay = horizonEnd(now, horizonDays);
  final result = <PlannedNotification>[];
  for (final property in properties) {
    final dueEachYear = reportDueOf(property);
    if (dueEachYear == null) continue;
    var due = nextReportDue(now, dueEachYear.month, dueEachYear.day);
    // Each due date until its 30-day reminder is past the horizon.
    while (!_daysBefore(due, 30).isAfter(lastDay)) {
      for (final (kind, days) in [
        (ReminderKind.reportDue30, 30),
        (ReminderKind.reportDue7, 7),
      ]) {
        final day = _daysBefore(due, days);
        final fireAt = atTimeOfDay(day, settings.time);
        if (day.isAfter(lastDay) || !fireAt.isAfter(after)) continue;
        result.add(
          PlannedNotification(
            key: '${property.id}|${kind.name}|${isoDate(due)}',
            kind: kind,
            propertyId: property.id,
            fireAt: fireAt,
            title: 'Annual report due in $days days',
            body:
                '${property.name} · Due ${formatDate(due)} to '
                '${_districtOf(property)}',
            route: '/properties/${Uri.encodeComponent(property.id)}',
          ),
        );
      }
      due = nextReportDue(
        DateTime.utc(due.year, due.month, due.day + 1),
        dueEachYear.month,
        dueEachYear.day,
      );
    }
  }
  return sortNotifications(result);
}

DateTime _daysBefore(DateTime date, int days) =>
    DateTime.utc(date.year, date.month, date.day - days);

/// The district's name, or "your appraisal district" when it isn't known.
String _districtOf(PropertyScheduleInput property) {
  final name = property.districtName?.trim();
  return name == null || name.isEmpty ? 'your appraisal district' : name;
}
