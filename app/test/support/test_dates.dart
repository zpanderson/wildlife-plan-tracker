// S05-28 (2026-12-07): dates in tests that pass in any time zone (D2; QA
// observations 41, 46, 66 and 67). A test clock is a moment, usually set
// in UTC, and the app reads today from it in the phone's zone
// (`localToday` in `core/app/today.dart`: the clock read in local time, by
// its year, month and day fields). A test that expects a calendar date
// either derives it from its clock here, as the app does, or builds its
// clock as a local time with [localMoment], which is the same date in
// every zone. No UTC time is: the zones span 26 hours (UTC-12 to UTC+14).
//
// Imports only `lib/` and packages (T2).
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show addDays, calendarDate;

/// [moment]'s calendar date in the zone the test runs in, as a date-only
/// UTC value read by its fields, as the app reads today
/// (`calendarDate(clock.toLocal())`). For a test's clock, today.
DateTime localDate(DateTime moment) => calendarDate(moment.toLocal());

/// The calendar date [days] after [localDate] of [moment] (before it, when
/// [days] is negative): with a test's clock, tomorrow is
/// `localDateAfter(clock, 1)` and yesterday `localDateAfter(clock, -1)`.
DateTime localDateAfter(DateTime moment, int days) =>
    addDays(localDate(moment), days);

/// [localDate] of [moment] as the app writes a date: "Dec 5, 2026".
String localDateText(DateTime moment) => formatDate(localDate(moment));

/// The moment (in UTC, as a test clock returns it) at [hour]:[minute] local
/// time on [year]-[month]-[day] in the zone the test runs in: a clock whose
/// [localDate] is that date in every zone. In UTC it is
/// `DateTime.utc(year, month, day, hour, minute)`.
DateTime localMoment(
  int year,
  int month,
  int day, [
  int hour = 15,
  int minute = 0,
]) => DateTime(year, month, day, hour, minute).toUtc();
