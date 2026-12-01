/// A window's season and its key dates (S03-2 AC1, AC2, SCH-1, SCH-4).
library;

import '../timing_window.dart';

/// One unbroken run of a timing window: Dec–Feb from 2026 runs from
/// 2026-12-01 to 2027-02-28 (Q16). Dates are date-only UTC values.
final class Season {
  const Season._(this.window, this.start, this.end);

  final TimingWindow window;

  /// The first day.
  final DateTime start;

  /// The last day (inclusive).
  final DateTime end;

  /// The days in the season, both ends counted.
  int get days => end.difference(start).inDays + 1;

  @override
  bool operator ==(Object other) =>
      other is Season &&
      other.window == window &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(window, start, end);

  @override
  String toString() => 'Season($window, $start to $end)';
}

/// The season of [window] that starts in [startYear]: from the first day of
/// its first month to the last day of its last month, in [startYear + 1]
/// when the window wraps the year end. A window covering all 12 months
/// (Jan–Dec, Feb–Jan) is the calendar year [startYear] (Q18).
Season seasonOf(TimingWindow window, int startYear) {
  if (window.coversWholeYear) {
    return Season._(
      window,
      DateTime.utc(startYear),
      DateTime.utc(startYear, 12, 31),
    );
  }
  final endYear = window.wraps ? startYear + 1 : startYear;
  return Season._(
    window,
    DateTime.utc(startYear, window.startMonth),
    // Day 0 of the next month is the last day of this one.
    DateTime.utc(endYear, window.endMonth + 1, 0),
  );
}

/// The days of a season that get window reminders.
typedef KeyDates = ({DateTime opens, DateTime? midpoint, DateTime closing});

/// [season]'s key dates (S03-2 AC2): "opens" is its first day, "midpoint"
/// the first day + ⌊days ÷ 2⌋ (days counted inclusively), and "closing"
/// the last day − 14 days. A midpoint on or after the closing date is
/// dropped (null), as in a one-month February window.
KeyDates keyDates(Season season) {
  final start = season.start;
  final end = season.end;
  final midpoint = DateTime.utc(
    start.year,
    start.month,
    start.day + season.days ~/ 2,
  );
  final closing = DateTime.utc(end.year, end.month, end.day - 14);
  return (
    opens: start,
    midpoint: midpoint.isBefore(closing) ? midpoint : null,
    closing: closing,
  );
}
