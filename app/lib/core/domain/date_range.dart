/// An inclusive range of calendar dates.
///
/// Date-only values are `DateTime.utc(y, m, d)` so the calendar date never
/// shifts with the phone's time zone.
final class DateRange {
  /// Throws an [ArgumentError] when [end] is before [start].
  DateRange(this.start, this.end) {
    if (end.isBefore(start)) {
      throw ArgumentError.value(end, 'end', 'is before start $start');
    }
  }

  /// First day of the range.
  final DateTime start;

  /// Last day of the range (inclusive).
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'DateRange(${_date(start)} to ${_date(end)})';

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
