// Checks shared by the bundled data files' parsers (counties.json,
// ecoregions.json). Pure Dart with only `dart:` imports, so the build
// scripts under `tool/` can import the parsers and validate their output.

final _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// The calendar date in [text] (YYYY-MM-DD) as a date-only UTC value, or
/// null when [text] isn't a real date ("2026-13-45", "2026-02-30").
DateTime? parseIsoDate(String text) {
  final match = _isoDatePattern.firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// Whether [text] is free of leading, trailing and doubled whitespace.
bool isCleanText(String text) =>
    text.isNotEmpty && text.trim() == text && !text.contains(RegExp(r'\s{2}'));

/// Values that stand for "no value" and must be stored as null instead.
const placeholderValues = {'n/a', 'na', 'none', 'unknown', 'tbd', '-', '--'};

/// Whether [text] is a placeholder such as "N/A" rather than a value.
bool isPlaceholder(String text) =>
    placeholderValues.contains(text.trim().toLowerCase());
