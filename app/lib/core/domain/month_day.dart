/// A month and day that repeats every year, such as an annual report's due
/// date (Q20). February 29 is allowed; other years fall back to February 28.
final class MonthDay {
  /// Throws a [RangeError] unless [month] is 1–12 and [day] is 1 to the
  /// month's longest length ([longestMonthLength]).
  MonthDay(this.month, this.day) {
    if (!isValid(month, day)) {
      throw RangeError('Not a month and day: $month/$day');
    }
  }

  final int month;
  final int day;

  /// The most days [month] can have: 29 for February, 30 for April, June,
  /// September and November, and 31 otherwise.
  static int longestMonthLength(int month) => switch (month) {
    2 => 29,
    4 || 6 || 9 || 11 => 30,
    _ => 31,
  };

  /// Whether [month] and [day] name a day that exists in some year.
  static bool isValid(int month, int day) =>
      month >= 1 && month <= 12 && day >= 1 && day <= longestMonthLength(month);

  @override
  bool operator ==(Object other) =>
      other is MonthDay && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(month, day);

  @override
  String toString() => 'MonthDay($month, $day)';
}
