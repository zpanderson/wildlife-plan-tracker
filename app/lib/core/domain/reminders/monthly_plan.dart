/// The monthly plan notification (S03-3 AC7 to AC13, SCH-5): the month's
/// practices in season, what is overdue, the chores, the 3-of-7 status and
/// any report deadline.
library;

import '../activity.dart';
import '../agenda.dart';
import '../formatting.dart';
import '../frequency.dart';
import '../practice_progress.dart';
import '../schedule.dart';
import '../three_of_seven.dart';
import 'planned_notification.dart';
import 'reminder_settings.dart';
import 'report_reminders.dart';
import 'schedule_input.dart';

/// The monthly plan notifications of [properties] from [now] (a wall-clock
/// value) through today + [horizonDays] (S03-3 AC7, AC11 to AC13): one per
/// property each month, on the settings' day and time, after [now]. None
/// when `monthly` is off, unless `onlyMonthly` is on.
///
/// A property gets none in a month when its body ([monthlyPlanBody]) is
/// empty.
///
/// Throws a [RangeError] when [horizonDays] is negative.
List<PlannedNotification> planMonthlyNotifications({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
  int horizonDays = defaultHorizonDays,
}) {
  RangeError.checkNotNegative(horizonDays, 'horizonDays');
  if (!settings.monthlyOn) return [];
  final after = wallClock(now);
  final lastDay = horizonEnd(now, horizonDays);
  final result = <PlannedNotification>[];
  for (
    var day = DateTime.utc(now.year, now.month, settings.monthlyDay);
    !day.isAfter(lastDay);
    day = DateTime.utc(day.year, day.month + 1, settings.monthlyDay)
  ) {
    final fireAt = atTimeOfDay(day, settings.monthlyTime);
    if (!fireAt.isAfter(after)) continue;
    final month = agendaMonthParam(monthOf(day));
    for (final property in properties) {
      final body = monthlyPlanBody(property, day);
      if (body == null) continue;
      result.add(
        PlannedNotification(
          key: '${property.id}|${ReminderKind.monthlyPlan.name}|$month',
          kind: ReminderKind.monthlyPlan,
          propertyId: property.id,
          fireAt: fireAt,
          title: '${formatMonthName(day.month)} plan: ${property.name}',
          body: body,
          route: agendaRoute(property.id, day),
        ),
      );
    }
  }
  return sortNotifications(result);
}

/// The body of [property]'s monthly plan notification fired on the
/// calendar date [day] (S03-3 AC8 to AC10, AC13), its lines joined with
/// `\n`, or null when there is nothing to say. Lines in this order, each
/// left out when empty:
///
/// - `In season:` the practices that apply in the month's year, whose
///   window contains the month and which aren't Done that year (S02-17's
///   agenda, activity order then plan order);
/// - `Overdue:` [overduePractices] on [day];
/// - `Chores:` practices with Weekly or Monthly frequency whose window
///   contains the month (any status), then the property's enabled custom
///   chores;
/// - `3-of-7:` S01-5's result for [day]'s year with today = [day], then the
///   on-track warning when it shows;
/// - `Annual report due <date>` when a due date is set, the report isn't
///   marked not required, and [nextReportDue] from [day] falls in [day]'s
///   month or the next. It ignores the `reportDue` setting.
///
/// The version in effect on [day] decides the practices. With none, or
/// none of its practices applying in [day]'s year, the body is only the
/// report line, or null without one.
String? monthlyPlanBody(PropertyScheduleInput property, DateTime day) {
  final reportLine = _reportLine(property, day);
  final plan = property.planOn(day);
  if (plan == null || plan.practices.isEmpty) return reportLine;

  final year = day.year;
  final progress = property.progressIn(year);
  final agenda = agendaForMonth(
    year: year,
    month: day.month,
    version: plan.version,
    practices: plan.practices,
    progress: progress,
  );
  final inSeason = [
    for (final item in agenda)
      if (item.status != PracticeStatus.done) item.practice.description,
  ];
  final overdue = [
    for (final item in overduePractices(
      today: day,
      version: plan.version,
      practices: plan.practices,
      progress: progress,
    ))
      item.practice.description,
  ];
  final chores = [
    for (final item in agenda)
      if (item.practice.frequency.kind == FrequencyKind.weekly ||
          item.practice.frequency.kind == FrequencyKind.monthly)
        item.practice.description,
    for (final chore in property.chores)
      if (chore.enabled && chore.isCustom) chore.title!,
  ];
  final threeOfSeven = evaluateThreeOfSeven(
    year: year,
    today: day,
    statuses: [
      for (final practice in plan.practices)
        property.progressOf(practice, year).activityStatus,
    ],
  );
  return [
    if (inSeason.isNotEmpty) 'In season: ${cappedList(inSeason)}',
    if (overdue.isNotEmpty) 'Overdue: ${cappedList(overdue)}',
    if (chores.isNotEmpty) 'Chores: ${cappedList(chores)}',
    '3-of-7: ${threeOfSeven.metCount} of ${Activity.values.length} met. '
        '${threeOfSeven.statusLine}.',
    ?threeOfSeven.onTrackWarning,
    ?reportLine,
  ].join('\n');
}

/// The report line for a notification fired on [day], or null.
String? _reportLine(PropertyScheduleInput property, DateTime day) {
  final dueEachYear = reportDueOf(property);
  if (dueEachYear == null) return null;
  final due = nextReportDue(day, dueEachYear.month, dueEachYear.day);
  final monthsAhead = (due.year - day.year) * 12 + due.month - day.month;
  return monthsAhead <= 1 ? reportDueLine(due) : null;
}
