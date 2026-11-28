import 'date_range.dart';

/// Short month names, index 0 = January.
const monthShortNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Short name of [month] (1–12), e.g. 3 gives "Mar".
///
/// Throws a [RangeError] (an [ArgumentError]) outside 1–12.
String monthShortName(int month) {
  RangeError.checkValueInInterval(month, 1, 12, 'month');
  return monthShortNames[month - 1];
}

/// The months of the year when a practice is normally done (SCH-1).
///
/// The window runs from [startMonth] to [endMonth], both inclusive, and wraps
/// the year end when the start is after the end (Dec–Feb is December, January
/// and February).
final class TimingWindow {
  /// Throws a [RangeError] (an [ArgumentError]) when either month is outside
  /// 1–12.
  TimingWindow(this.startMonth, this.endMonth) {
    RangeError.checkValueInInterval(startMonth, 1, 12, 'startMonth');
    RangeError.checkValueInInterval(endMonth, 1, 12, 'endMonth');
  }

  /// Reads `{"startMonth": 12, "endMonth": 2}`.
  ///
  /// Throws a [FormatException] when a month is missing, not an integer or
  /// outside 1–12.
  factory TimingWindow.fromJson(Map<String, Object?> json) {
    final start = json['startMonth'];
    final end = json['endMonth'];
    if (start is! int || end is! int) {
      throw FormatException(
        'A timing window needs integer startMonth and endMonth',
        json,
      );
    }
    if (start < 1 || start > 12 || end < 1 || end > 12) {
      throw FormatException(
        'Timing window months must be from 1 to 12, got $start and $end',
        json,
      );
    }
    return TimingWindow(start, end);
  }

  /// Jan–Dec.
  static final TimingWindow yearRound = TimingWindow(1, 12);

  /// First month of the window, 1–12.
  final int startMonth;

  /// Last month of the window, 1–12.
  final int endMonth;

  /// Whether the window crosses the year end (the start is after the end).
  bool get wraps => startMonth > endMonth;

  /// The window's months in window order, e.g. Dec–Feb gives [12, 1, 2].
  List<int> get months {
    final result = <int>[];
    for (var month = startMonth; ; month = month % 12 + 1) {
      result.add(month);
      if (month == endMonth) return result;
    }
  }

  /// Whether every month of the year is in the window.
  bool get coversWholeYear => months.length == 12;

  /// Whether [month] (1–12) is in the window.
  bool containsMonth(int month) {
    RangeError.checkValueInInterval(month, 1, 12, 'month');
    return wraps
        ? month >= startMonth || month <= endMonth
        : month >= startMonth && month <= endMonth;
  }

  /// Whether the window is open on the calendar date [date].
  bool isOpenOn(DateTime date) => containsMonth(date.month);

  /// The parts of [year] that fall in the window, as date ranges in date
  /// order. Adjacent months are merged, so a wrapping window gives two ranges
  /// (Dec–Feb: Jan 1–end of Feb and Dec 1–31) unless it covers the whole year.
  List<DateRange> periodsInYear(int year) {
    final ranges = <DateRange>[];
    int? runStart;
    for (var month = 1; month <= 13; month++) {
      final inWindow = month <= 12 && containsMonth(month);
      if (inWindow) {
        runStart ??= month;
      } else if (runStart != null) {
        ranges.add(
          DateRange(
            DateTime.utc(year, runStart, 1),
            // Day 0 of the next month is the last day of this one.
            DateTime.utc(year, month, 0),
          ),
        );
        runStart = null;
      }
    }
    return ranges;
  }

  /// "Dec–Feb" (en dash, no spaces), "May" for a single month, and
  /// "Year-round" for Jan–Dec.
  String get label {
    if (startMonth == 1 && endMonth == 12) return 'Year-round';
    if (startMonth == endMonth) return monthShortName(startMonth);
    return '${monthShortName(startMonth)}–${monthShortName(endMonth)}';
  }

  Map<String, Object?> toJson() => {
    'startMonth': startMonth,
    'endMonth': endMonth,
  };

  @override
  bool operator ==(Object other) =>
      other is TimingWindow &&
      other.startMonth == startMonth &&
      other.endMonth == endMonth;

  @override
  int get hashCode => Object.hash(startMonth, endMonth);

  @override
  String toString() => 'TimingWindow($startMonth, $endMonth)';
}
