/// The CSV export's text (S06-3; RPT-4, D2, D54; reports design 6.9),
/// written from a list of columns (`entry_columns.dart`).
///
/// - UTF-8 with a byte order mark, so Excel reads accents.
/// - CRLF line ends and RFC 4180 quoting: a cell holding a comma, a quote,
///   a line break, or a space or tab at either end is quoted, and its
///   quotes are doubled.
/// - Numbers with "." and no thousands separator or unit; dates
///   `YYYY-MM-DD`; instants in UTC to the millisecond with `Z`; yes or no
///   as "Yes" or "No"; no value is an empty cell.
/// - A text cell starting with `=`, `+`, `-`, `@`, a tab or a carriage
///   return gets an apostrophe in front, so a spreadsheet doesn't run it
///   as a formula. Only text cells: numbers, dates and instants are the
///   app's own and stay as they are, so a longitude stays a number. The
///   guard is this writer's alone (D54); the column list holds raw values.
library;

import 'dart:convert';

import 'entry_columns.dart';

/// The byte order mark the text starts with.
const csvByteOrderMark = '\uFEFF';

/// Every line's end, the header's and the last row's included.
const csvLineEnd = '\r\n';

/// The first characters that make a spreadsheet read a text cell as a
/// formula.
const csvFormulaStarts = {'=', '+', '-', '@', '\t', '\r'};

/// The CSV text of [records] under [columns]: the byte order mark, the
/// header line, then one line per record in the order given.
String csvText<T>(List<ExportColumn<T>> columns, Iterable<T> records) {
  final out = StringBuffer(csvByteOrderMark)
    ..write(_line([for (final column in columns) column.header]))
    ..write(csvLineEnd);
  for (final record in records) {
    out
      ..write(
        _line([
          for (final column in columns) csvCell(column, column.value(record)),
        ]),
      )
      ..write(csvLineEnd);
  }
  return out.toString();
}

/// [csvText] as UTF-8 bytes: what the file holds.
List<int> csvBytes<T>(List<ExportColumn<T>> columns, Iterable<T> records) =>
    utf8.encode(csvText(columns, records));

String _line(List<String> cells) => cells.map(csvField).join(',');

/// [value], of [column]'s type, as its cell's text before quoting. Throws
/// an [ArgumentError] when the value isn't of the column's type (a
/// column's mistake).
String csvCell<T>(ExportColumn<T> column, Object? value) {
  if (value == null) return '';
  return switch ((column.type, value)) {
    (ColumnType.text, final String text) => guardCsvText(text),
    (ColumnType.number, final num number) => csvNumber(
      number,
      fractionDigits: column.fractionDigits,
    ),
    (ColumnType.date, final DateTime date) => csvDate(date),
    (ColumnType.instant, final DateTime instant) => csvInstant(instant),
    (ColumnType.yesNo, final bool yes) => yes ? 'Yes' : 'No',
    _ => throw ArgumentError.value(
      value,
      column.header,
      'is not a ${column.type.name} value',
    ),
  };
}

/// [text] with an apostrophe in front when it starts with one of
/// [csvFormulaStarts].
String guardCsvText(String text) =>
    text.isNotEmpty && csvFormulaStarts.contains(text[0]) ? "'$text" : text;

/// [cell] as one RFC 4180 field: quoted, with its quotes doubled, when it
/// holds a comma, a quote, a line break, or a space or tab at either end.
String csvField(String cell) {
  final quoted =
      cell.contains(RegExp('[,"\r\n]')) ||
      (cell.isNotEmpty &&
          (_isEdgeSpace(cell[0]) || _isEdgeSpace(cell[cell.length - 1])));
  return quoted ? '"${cell.replaceAll('"', '""')}"' : cell;
}

bool _isEdgeSpace(String char) => char == ' ' || char == '\t';

/// [value] with "." and no thousands separator, exponent or unit: with
/// [fractionDigits] digits after the point, or else in its shortest form
/// ("12.5", "12", "-98.6798765432"). Throws an [ArgumentError] for a value
/// that isn't finite.
String csvNumber(num value, {int? fractionDigits}) {
  if (!value.isFinite) {
    throw ArgumentError.value(value, 'value', 'is not finite');
  }
  if (fractionDigits != null) {
    final fixed = value.toStringAsFixed(fractionDigits);
    return fixed.contains('e')
        ? _plainFromExponent(value, fractionDigits)
        : fixed;
  }
  if (value is int) return '$value';
  final number = value.toDouble();
  if (number == number.truncateToDouble()) {
    return number.abs() < 1e18
        ? '${number.toInt()}'
        : BigInt.from(number).toString();
  }
  final shortest = '$number';
  return shortest.contains('e') ? _plainFromExponent(number, 20) : shortest;
}

/// A number too large or too small for Dart's plain form, written out with
/// [fractionDigits] digits and trailing zeros dropped.
String _plainFromExponent(num value, int fractionDigits) {
  if (value.abs() >= 1) {
    final whole = BigInt.from(value);
    return fractionDigits == 0 ? '$whole' : '$whole.${'0' * fractionDigits}';
  }
  final fixed = value.toStringAsFixed(fractionDigits);
  return fixed.contains('.')
      ? fixed.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : fixed;
}

/// [date]'s calendar date as `YYYY-MM-DD`: its own year, month and day,
/// with no time zone change (work dates, D2).
String csvDate(DateTime date) =>
    '${_digits(date.year, 4)}-${_digits(date.month, 2)}-'
    '${_digits(date.day, 2)}';

/// [instant] in UTC to the millisecond with `Z`, as the app stores
/// instants (D2): `2026-03-14T10:30:15.123Z`.
String csvInstant(DateTime instant) {
  final utc = instant.toUtc();
  return '${csvDate(utc)}T${_digits(utc.hour, 2)}:${_digits(utc.minute, 2)}:'
      '${_digits(utc.second, 2)}.${_digits(utc.millisecond, 3)}Z';
}

String _digits(int value, int width) => '$value'.padLeft(width, '0');
