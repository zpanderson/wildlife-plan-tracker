import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/activity.dart';

/// A list of strings stored as JSON text, e.g. `["A-1","B-2"]`.
final class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      List.unmodifiable((jsonDecode(fromDb) as List<Object?>).cast<String>());

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

/// A list of integers stored as JSON text, e.g. `[2027,2028]`.
final class IntListConverter extends TypeConverter<List<int>, String> {
  const IntListConverter();

  @override
  List<int> fromSql(String fromDb) =>
      List.unmodifiable((jsonDecode(fromDb) as List<Object?>).cast<int>());

  @override
  String toSql(List<int> value) => jsonEncode(value);
}

/// A list of activities stored as JSON text of their names, e.g.
/// `["habitatControl","census"]`.
final class ActivityListConverter
    extends TypeConverter<List<Activity>, String> {
  const ActivityListConverter();

  @override
  List<Activity> fromSql(String fromDb) => List.unmodifiable(
    (jsonDecode(fromDb) as List<Object?>).cast<String>().map(Activity.fromName),
  );

  @override
  String toSql(List<Activity> value) =>
      jsonEncode([for (final activity in value) activity.name]);
}

/// A calendar date stored as `YYYY-MM-DD` text and read back as
/// `DateTime.utc(y, m, d)`, so it never shifts with the time zone. Text
/// dates sort and compare in date order.
final class DateOnlyConverter extends TypeConverter<DateTime, String> {
  const DateOnlyConverter();

  static final _pattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// `YYYY-MM-DD` for the calendar date of [date].
  ///
  /// Throws an [ArgumentError] when [date] has a time of day, which would
  /// be lost.
  static String format(DateTime date) {
    if (date.hour != 0 ||
        date.minute != 0 ||
        date.second != 0 ||
        date.millisecond != 0 ||
        date.microsecond != 0) {
      throw ArgumentError.value(date, 'date', 'must be a date with no time');
    }
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  DateTime fromSql(String fromDb) {
    final match = _pattern.firstMatch(fromDb);
    if (match == null) {
      throw FormatException('Not a YYYY-MM-DD date', fromDb);
    }
    return DateTime.utc(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
  }

  @override
  String toSql(DateTime value) => format(value);
}

/// A `documents.size_bytes` value [stored], as SQLite holds it, in bytes:
/// null unless it is a whole number of zero or more (read tolerantly, D16,
/// D17; S06-25, S07-17). The column has no CHECK, and its INTEGER affinity
/// keeps text that isn't a number, and a fraction, as they were written.
/// Never throws.
///
/// The one reader of the column: every read of `documents` maps it through
/// [StoredSizeBytesType] and [StoredSizeBytesConverter], which call this.
int? readStoredSizeBytes(Object? stored) => switch (stored) {
  final int bytes when bytes >= 0 => bytes,
  // SQLite stores a whole REAL as an INTEGER, so this isn't reached
  // through the database; kept for any other caller (S07-17's note).
  final double bytes
      when bytes.isFinite &&
          bytes >= 0 &&
          bytes == bytes.truncateToDouble() &&
          bytes <= _largestExactDouble =>
    bytes.toInt(),
  _ => null,
};

/// 2^53: the largest whole number a double holds exactly.
const _largestExactDouble = 9007199254740992.0;

/// `documents.size_bytes`'s SQL type (S07-17): INTEGER, as before, read
/// through [readStoredSizeBytes] instead of drift's own read, which throws
/// on text ('abc', '', a blob) and cuts a fraction to a whole number.
///
/// A value that reads as unknown comes out as [unknown], which
/// [StoredSizeBytesConverter] turns into null; drift calls a type's `read`
/// only for a value that isn't null, and it must return one. Read the
/// column with its converter (`readWithConverter`), never bare.
final class StoredSizeBytesType implements CustomSqlType<int> {
  const StoredSizeBytesType();

  /// What [read] returns for a value that isn't a whole number of zero or
  /// more. Never written: the converter reads it, and any other negative,
  /// as null.
  static const unknown = -1;

  @override
  int read(Object fromSql) => readStoredSizeBytes(fromSql) ?? unknown;

  @override
  Object mapToSqlParameter(int dartValue) => dartValue;

  @override
  String mapToSqlLiteral(int dartValue) => '$dartValue';

  @override
  String sqlTypeName(GenerationContext context) =>
      DriftSqlType.int.sqlTypeName(context);
}

/// `documents.size_bytes` as the app reads it (S07-17): the bytes, or null
/// when the size is unknown, whatever the column holds (D16, D17). Writes
/// pass through unchanged.
final class StoredSizeBytesConverter extends TypeConverter<int?, int?> {
  const StoredSizeBytesConverter();

  @override
  int? fromSql(int? fromDb) => fromDb == null || fromDb < 0 ? null : fromDb;

  @override
  int? toSql(int? value) => value;
}
