// Checks shared by the bundled data files' parsers (practices.json,
// counties.json, ecoregions.json, references.json). Pure Dart with only
// `dart:` imports, so the build scripts under `tool/` can import the parsers
// and validate their output.
import 'dart:convert';

import '../domain/data_format.dart';

export '../domain/data_format.dart';

/// The top-level `format` of the data file named [file] (such as
/// `practices.json`), decoded into [decoded] (D13, S02-22 AC2).
///
/// Throws a [FormatException] naming the file, the field and its value
/// unless it is the integer [supportedDataFormat]. Parsers call it before
/// they read anything else in the file, so a downloaded file (CAD-4) gets
/// the same check.
int checkDataFormat(Map<String, Object?> decoded, String file) {
  final format = decoded['format'];
  if (format is int && format == supportedDataFormat) return format;
  final value = decoded.containsKey('format') ? jsonEncode(format) : 'missing';
  throw FormatException(
    '$file: "format" is $value; this app reads format $supportedDataFormat',
  );
}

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

/// The optional help text [value] of a field (S11-4), or null when it is
/// missing or anything but clean text: help this build can't read is left
/// out, and the file still loads.
String? readHelp(Object? value) =>
    value is String && isCleanText(value) ? value : null;

/// Values that stand for "no value" and must be stored as null instead.
const placeholderValues = {'n/a', 'na', 'none', 'unknown', 'tbd', '-', '--'};

/// Whether [text] is a placeholder such as "N/A" rather than a value.
bool isPlaceholder(String text) =>
    placeholderValues.contains(text.trim().toLowerCase());
