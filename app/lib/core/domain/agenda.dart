/// The Agenda screen and Home's schedule sections (S02-18, SCH-3): S02-17's
/// schedule rules applied to a year's dashboard, the agenda route's month,
/// and the texts these screens show.
library;

import 'dashboard.dart';
import 'formatting.dart';
import 'schedule.dart';

/// A month of a year; [month] is 1–12.
typedef CalendarMonth = ({int year, int month});

/// The month of [today], a local calendar date.
CalendarMonth monthOf(DateTime today) => (year: today.year, month: today.month);

/// The month after [month]: January of the next year after December.
CalendarMonth monthAfter(CalendarMonth month) => month.month == 12
    ? (year: month.year + 1, month: 1)
    : (year: month.year, month: month.month + 1);

/// The `month` query parameter of the agenda's route, as `YYYY-MM`.
String agendaMonthParam(CalendarMonth month) =>
    '${month.year.toString().padLeft(4, '0')}-'
    '${month.month.toString().padLeft(2, '0')}';

final _monthParam = RegExp(r'^(\d{4})-(0[1-9]|1[0-2])$');

/// The month in the agenda route's `month` parameter ("2027-01"), or null
/// when [text] is missing or isn't a `YYYY-MM` month (the agenda then shows
/// the current month, S02-18 AC6).
CalendarMonth? parseAgendaMonth(String? text) {
  final match = _monthParam.firstMatch(text ?? '');
  if (match == null) return null;
  return (year: int.parse(match.group(1)!), month: int.parse(match.group(2)!));
}

/// One month's section of the Agenda (S02-18 AC1, AC5).
final class AgendaMonth {
  AgendaMonth._({
    required this.year,
    required this.month,
    required this.planInEffect,
    required Iterable<AgendaItem> items,
  }) : items = List.unmodifiable(items);

  final int year;

  /// 1–12.
  final int month;

  /// Whether a plan is in effect for [year] (the dashboard has a plan).
  final bool planInEffect;

  /// [agendaForMonth]'s items, Done ones included.
  final List<AgendaItem> items;

  /// "December 2026".
  String get title => formatMonthYear(year, month);

  /// "No plan in effect for January 2027." without a plan, "Nothing
  /// scheduled in January 2027." with no items, else null.
  String? get emptyMessage {
    if (!planInEffect) return noPlanInEffectForMonthMessage(year, month);
    if (items.isEmpty) return nothingScheduledMessage(year, month);
    return null;
  }
}

/// The agenda for [month] (1–12) of [dashboard]'s year: [agendaForMonth]
/// with the year's version (`versionForYear`), its practices and their
/// progress in that year.
AgendaMonth agendaMonthOf(YearDashboard dashboard, int month) {
  final plan = dashboard.plan;
  return AgendaMonth._(
    year: dashboard.year,
    month: month,
    planInEffect: plan != null,
    items: agendaForMonth(
      year: dashboard.year,
      month: month,
      version: plan?.version,
      practices: plan?.practices ?? const [],
      progress: progressByKey(dashboard.practices),
    ),
  );
}

/// [scheduledThisMonth] for [today] (a local calendar date), from the
/// dashboard of today's year.
///
/// Throws an [ArgumentError] when [dashboard] is for another year.
List<AgendaItem> scheduledThisMonthOf(YearDashboard dashboard, DateTime today) {
  _checkYear(dashboard, today);
  final plan = dashboard.plan;
  return scheduledThisMonth(
    today: today,
    version: plan?.version,
    practices: plan?.practices ?? const [],
    progress: progressByKey(dashboard.practices),
  );
}

/// [overduePractices] on [today] (a local calendar date), from the
/// dashboard of today's year, each marked when it was added after its
/// window ([isAddedAfterWindow], S02-23 AC10) from the property's saved
/// [plans]. The order is [overduePractices]'s.
///
/// Throws an [ArgumentError] when [dashboard] is for another year.
List<OverduePractice> overduePracticesOf(
  YearDashboard dashboard,
  DateTime today, {
  required PropertyPlans plans,
}) {
  _checkYear(dashboard, today);
  final plan = dashboard.plan;
  return [
    for (final overdue in overduePractices(
      today: today,
      version: plan?.version,
      practices: plan?.practices ?? const [],
      progress: progressByKey(dashboard.practices),
    ))
      isAddedAfterWindow(overdue, plans)
          ? overdue.addedAfterItsWindow()
          : overdue,
  ];
}

/// Whether [overdue] was added to the plan after its window ended (S02-23
/// AC10): no saved version of [plans] in effect on its
/// [OverduePractice.windowEndedOn] has a practice with its key that
/// applies in that year. A version that ends before it begins is never in
/// effect (`PlanVersionInfo.isInEffectOn`, S02-23 AC12).
bool isAddedAfterWindow(OverduePractice overdue, PropertyPlans plans) {
  final endedOn = overdue.windowEndedOn;
  final key = overdue.practice.practiceKey;
  for (final version in plans.versions) {
    if (!version.isInEffectOn(endedOn)) continue;
    for (final practice in plans.practicesOf(version.id)) {
      if (practice.practiceKey == key &&
          practice.appliesInYear(endedOn.year, plan: version)) {
        return false;
      }
    }
  }
  return true;
}

void _checkYear(YearDashboard dashboard, DateTime today) {
  if (dashboard.year != today.year) {
    throw ArgumentError.value(
      dashboard.year,
      'dashboard',
      'is for ${dashboard.year}, not ${today.year}',
    );
  }
}

/// The most items Home's "Scheduled in `<Month>`" lists (S02-18 AC8).
const maxScheduledOnHome = 5;

/// The most entries Home's "Recent entries" lists (S02-18 AC11).
const maxRecentEntries = 5;

/// An agenda row's subtitle (S02-18 AC2): "`<activity>` · `<window>`", then
/// " · `<tag>`" when it has one, e.g. "Habitat control · Dec–Mar · Opens this
/// month". The window only when there is one: no "Year-round" (S08-8 H7).
String agendaSubtitle(AgendaItem item) => [
  item.practice.activity.label,
  if (!item.practice.window.coversWholeYear) item.practice.window.label,
  if (item.tag case final tag?) tag.label,
].join(' · ');

/// What an overdue row adds when the practice was added to the plan after
/// its window ended (S02-23 AC9).
const addedAfterWindowText = 'before it was added to your plan';

/// An overdue row's line (S02-18 AC4, AC9): "Window ended Sep 30", or
/// "Window ended May 31, before it was added to your plan" for a practice
/// added after its window (S02-23 AC9).
String windowEndedLabel(OverduePractice overdue) {
  final ended = 'Window ended ${formatMonthDay(overdue.windowEndedOn)}';
  return overdue.addedAfterWindow ? '$ended, $addedAfterWindowText' : ended;
}

/// Home's section title (S02-18 AC8): "Scheduled in December".
String scheduledInTitle(int month) => 'Scheduled in ${formatMonthName(month)}';

/// An agenda month with no items (S02-18 AC5): "Nothing scheduled in
/// January 2027."
String nothingScheduledMessage(int year, int month) =>
    'Nothing scheduled in ${formatMonthYear(year, month)}.';

/// An agenda month with no plan in effect (S02-18 AC5): "No plan in effect
/// for January 2027."
String noPlanInEffectForMonthMessage(int year, int month) =>
    'No plan in effect for ${formatMonthYear(year, month)}.';
