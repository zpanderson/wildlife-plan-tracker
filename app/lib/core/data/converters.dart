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
