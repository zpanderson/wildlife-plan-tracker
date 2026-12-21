import 'package:intl/intl.dart';

import 'count_word.dart';
import 'practice_unit.dart';

final _numberFormat = NumberFormat('#,##0.##', 'en_US');
final _dateFormat = DateFormat.yMMMd('en_US');

/// An amount or acreage as shown to the user: 40, 12.75, 1,250.
String formatNumber(num value) => _numberFormat.format(value);

/// An amount with its unit, e.g. "12.5 acres"; just the number when there
/// is no unit. [unitWord] replaces the unit's word ("1 count", S07-31);
/// otherwise `each` reads what is counted, [countWord]'s form ("2 boxes"),
/// or "done" ("2 done"), never "each" (S08-9, [amountWord]).
String formatAmount(
  double amount,
  PracticeUnit? unit, {
  String? unitWord,
  CountWord? countWord,
}) {
  final number = formatNumber(amount);
  final word =
      unitWord ??
      (unit == null ? null : amountWord(unit, amount, word: countWord));
  return word == null ? number : '$number $word';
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

/// [years] ascending, without repeats, joined as in the shared labels with
/// no cap: "2027", "2027 and 2029", "2025, 2026 and 2028".
String joinYears(Iterable<int> years) {
  final sorted = years.toSet().toList()..sort();
  return cappedList([for (final year in sorted) '$year'], max: sorted.length);
}

/// The line under a practice limited to certain plan years (PLN-6): "Only
/// in 2027", "Only in 2027 and 2029", "Only in 2025, 2026 and 2028" (years
/// ascending). Null when [years] is empty, meaning every plan year.
String? formatPracticeYears(Iterable<int> years) =>
    years.isEmpty ? null : 'Only in ${joinYears(years)}';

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

/// How this install's user is named on an entry (USR-6).
const youLabel = 'You';

/// How any other user is named on an entry, until members have names
/// (USR-6).
const anotherUserLabel = 'Another user';

/// "You" when [userId] is [currentUserId], this install's user, else
/// "Another user" (S02-14 AC2, USR-6).
String userLabel(String userId, String currentUserId) =>
    userId == currentUserId ? youLabel : anotherUserLabel;

// A plain space before AM and PM: intl's `jm` skeleton uses a narrow
// no-break space with newer CLDR data.
final _dateTimeFormat = DateFormat("MMM d, y 'at' h:mm a", 'en_US');

/// An instant as shown to the user: "Mar 14, 2026 at 3:42 PM". It reads
/// [time]'s own fields, so pass a local time (`toLocal()`): domain code
/// never reads the time zone (D2).
String formatDateTime(DateTime time) => _dateTimeFormat.format(time);

final _wholeNumberFormat = NumberFormat('#,##0', 'en_US');

/// A cost in whole cents with 2 decimals and thousands commas, and no
/// dollar sign: 125050 is "1,250.50", as the entry form shows it for
/// editing (S02-14 AC3).
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  final abs = cents.abs();
  final dollars = _wholeNumberFormat.format(abs ~/ 100);
  final rest = (abs % 100).toString().padLeft(2, '0');
  return '$sign$dollars.$rest';
}

/// A cost as shown on an entry: 125000 cents is "$1,250.00".
String formatCost(int cents) =>
    cents < 0 ? '-\$${formatCents(-cents)}' : '\$${formatCents(cents)}';

/// Hours worked as shown on an entry: "3.5 hours", or "1 hour".
String formatHours(double hours) =>
    hours == 1 ? '1 hour' : '${formatNumber(hours)} hours';

/// A time of day, in minutes after midnight (D2), as shown to the user:
/// 420 is "7:00 AM", 1110 is "6:30 PM", 0 is "12:00 AM" and 720 is
/// "12:00 PM". A plain space comes before AM and PM.
///
/// Throws a [RangeError] outside 0 to 1439.
String formatTimeOfDay(int minutes) {
  RangeError.checkValueInInterval(minutes, 0, 24 * 60 - 1, 'minutes');
  final hour = minutes ~/ 60;
  final minute = (minutes % 60).toString().padLeft(2, '0');
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$hour12:$minute ${hour < 12 ? 'AM' : 'PM'}';
}
