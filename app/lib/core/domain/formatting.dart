import 'package:intl/intl.dart';

final _numberFormat = NumberFormat('#,##0.##', 'en_US');

/// An amount or acreage as shown to the user: 40, 12.75, 1,250.
String formatNumber(num value) => _numberFormat.format(value);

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
