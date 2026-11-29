import 'package:intl/intl.dart';

import 'practice_unit.dart';

final _numberFormat = NumberFormat('#,##0.##', 'en_US');
final _dateFormat = DateFormat.yMMMd('en_US');

/// An amount or acreage as shown to the user: 40, 12.75, 1,250.
String formatNumber(num value) => _numberFormat.format(value);

/// An amount with its unit, e.g. "12.5 acres"; just the number when there
/// is no unit.
String formatAmount(double amount, PracticeUnit? unit) {
  final number = formatNumber(amount);
  return unit == null ? number : '$number ${unit.label}';
}

/// A calendar date as shown to the user: "Mar 14, 2026". Reads the date's
/// own year, month and day, so a date-only UTC value never shifts.
String formatDate(DateTime date) => _dateFormat.format(date);

/// "Mar 14, 2026" for one day, or "Mar 14, 2026 – Mar 16, 2026" (space, en
/// dash, space) for a range.
String formatDateRange(DateTime start, DateTime end) {
  final sameDay =
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;
  return sameDay
      ? formatDate(start)
      : '${formatDate(start)} – ${formatDate(end)}';
}

/// "No entries", "1 entry" or `"<n> entries"`.
String entryCountLabel(int count) => switch (count) {
  0 => 'No entries',
  1 => '1 entry',
  _ => '$count entries',
};

/// A plan's years: "2026 onward" when ongoing, "2024–2028" (en dash) for a
/// fixed range, and "2026" when it starts and ends in the same year.
String formatPlanYears(int startYear, int? endYear) {
  if (endYear == null) return '$startYear onward';
  if (endYear == startYear) return '$startYear';
  return '$startYear–$endYear';
}
