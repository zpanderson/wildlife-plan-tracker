/// Which map the Map tab shows (map history design 6.1, "The map has three
/// views"; D44, S05-18 AC6). Today's map is the only one for now. S05-3
/// adds a year and S05-12 a date, each a subclass here with its own `==`,
/// so an answer that arrives after a wait (`Asked.still`,
/// `core/widgets/asked.dart`) follows them with no other change.
abstract base class MapShown {
  const MapShown();

  /// Today's map.
  static const today = TodaysMap._();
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
