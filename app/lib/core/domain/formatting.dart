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

final _monthDayFormat = DateFormat('MMM d', 'en_US');
final _monthYearFormat = DateFormat('MMMM y', 'en_US');
final _monthNameFormat = DateFormat('MMMM', 'en_US');

/// A month and day as shown to the user: "Sep 30", "Feb 29". Reads the
/// date's own fields, so a date-only UTC value never shifts.
String formatMonthDay(DateTime date) => _monthDayFormat.format(date);

/// A month of a year as shown to the user: "December 2026".
///
/// Throws a [RangeError] when [month] is outside 1–12.
String formatMonthYear(int year, int month) {
  RangeError.checkValueInInterval(month, 1, 12, 'month');
  return _monthYearFormat.format(DateTime.utc(year, month));
}

/// A month's full name: "December".
///
/// Throws a [RangeError] when [month] is outside 1–12.
String formatMonthName(int month) {
  RangeError.checkValueInInterval(month, 1, 12, 'month');
  return _monthNameFormat.format(DateTime.utc(2000, month));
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

/// [items] joined as in the shared labels, showing at most [max] names:
/// "A", "A and B", "A, B and C", "A, B, C and 2 more" (no Oxford comma).
String cappedList(List<String> items, {int max = 3}) {
  if (items.length <= 1) return items.join();
  if (items.length <= max) {
    return '${items.sublist(0, items.length - 1).join(', ')} and '
        '${items.last}';
  }
  return '${items.take(max).join(', ')} and ${items.length - max} more';
}

/// "Prepared by" as shown (S02-9, PLN-13, Q39). When [preparedByOwner], the
/// property's [owners]: "Jane Doe (landowner)", "Jane Doe and John Doe
/// (landowners)", "A, B, C and 1 more (landowners)", or "The landowner"
/// with none. Otherwise the [preparer] text, or null when there is none.
String? preparerLabel({
  required bool preparedByOwner,
  String? preparer,
  List<String> owners = const [],
}) {
  if (!preparedByOwner) {
    final text = preparer?.trim();
    return text == null || text.isEmpty ? null : text;
  }
  final names = [
    for (final owner in owners)
      if (owner.trim().isNotEmpty) owner.trim(),
  ];
  return switch (names.length) {
    0 => 'The landowner',
    1 => '${names.single} (landowner)',
    _ => '${cappedList(names)} (landowners)',
  };
}

/// The helper under the label when no owners are listed (S02-9 AC2).
const noOwnersHelper =
    "Add the owners' names in Edit property to show them here.";
