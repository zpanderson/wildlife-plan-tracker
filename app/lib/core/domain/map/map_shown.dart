/// Which map the Map tab shows (map history design 6.1, "The map has three
/// views"; D44, S05-18 AC6): today's map, a year's map or the map on a
/// date. Each is a subclass here with its own `==`, so an answer that
/// arrives after a wait (`Asked.still`, `core/widgets/asked.dart`) follows
/// them with no other change. S05-2 adds the year and the date as values,
/// for the rules that say for when they read (D37, `placements.dart`);
/// S05-3 and S05-12 make the Map tab show them.
abstract base class MapShown {
  const MapShown();

  /// Today's map.
  static const today = TodaysMap._();

  /// The map of [year] (S05-2 AC4): everything that was there on some day
  /// of it, each where it last stood that year.
  const factory MapShown.year(int year) = YearMap;

  /// The map on [date] (S05-2 AC2), a calendar date; only its year, month
  /// and day are kept.
  factory MapShown.on(DateTime date) = MapOnDate;
}

/// Today's map: where everything is now.
final class TodaysMap extends MapShown {
  const TodaysMap._();

  @override
  bool operator ==(Object other) => other is TodaysMap;

  @override
  int get hashCode => (TodaysMap).hashCode;

  @override
  String toString() => 'today';
}

/// A year's map (MAP-9, MAP-17; design 6.3, "A year's map").
final class YearMap extends MapShown {
  const YearMap(this.year);

  final int year;

  @override
  bool operator ==(Object other) => other is YearMap && other.year == year;

  @override
  int get hashCode => Object.hash(YearMap, year);

  @override
  String toString() => 'year $year';
}

/// The map on a date (design 6.1, "On a date").
final class MapOnDate extends MapShown {
  /// [date]'s calendar date, as a date-only UTC value read from its own
  /// year, month and day fields (D2).
  MapOnDate(DateTime date)
    : date = DateTime.utc(date.year, date.month, date.day);

  final DateTime date;

  @override
  bool operator ==(Object other) => other is MapOnDate && other.date == date;

  @override
  int get hashCode => Object.hash(MapOnDate, date);

  @override
  String toString() => 'on ${date.toIso8601String().substring(0, 10)}';
}
