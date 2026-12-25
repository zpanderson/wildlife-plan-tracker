/// What a practice picks on the map, and what the map measures for it
/// (S12-1; D89; docs/design/map-work.md 3 and 4.1). It is data in the
/// catalog: code knows measures, never a practice.
library;

import '../practice_unit.dart';
import 'geometry.dart';
import 'map_feature.dart';

/// What the map gives an entry's amount from the places picked. The names
/// are the file's.
enum PlaceMeasure {
  /// How many places.
  count(PracticeUnit.each),

  /// The acres of the areas.
  acres(PracticeUnit.acres),

  /// The miles of the lines.
  miles(PracticeUnit.miles);

  const PlaceMeasure(this.unit);

  /// The unit it is in: a plan that counts the practice in another gets no
  /// measure.
  final PracticeUnit unit;

  /// The measure the file calls [name], or null when this build doesn't
  /// know it (D16).
  static PlaceMeasure? fromName(String name) => values.asNameMap()[name];
}

/// What one practice picks on the map.
final class PracticePlaces {
  PracticePlaces({required Iterable<MapFeatureType> types, this.measure})
    : types = List.unmodifiable(types);

  /// Every type of [kind], for a practice that says no more than what it is
  /// measured in: the type with no name of its own first.
  factory PracticePlaces.any(GeometryKind kind, {PlaceMeasure? measure}) {
    final other = MapFeatureType.otherOf(kind);
    return PracticePlaces(
      types: [
        other,
        for (final type in MapFeatureType.values)
          if (type.kind == kind && type != other) type,
      ],
      measure: measure,
    );
  }

  /// The types offered, in that order. Never empty in the catalog's; empty
  /// for a practice that names none, whose places only say where (S15-10).
  final List<MapFeatureType> types;

  /// What the map measures for the amount; null when the places only say
  /// where, as for visits and animals.
  final PlaceMeasure? measure;

  /// These places for a plan that counts the practice in [unit]: with no
  /// [measure] when that isn't the measure's unit.
  PracticePlaces inUnit(PracticeUnit? unit) =>
      measure == null || measure!.unit == unit
      ? this
      : PracticePlaces(types: types);

  /// Whether work with no place is worth a word (S13-5): the map measures
  /// it, and it isn't a count of things the map has no type for. The
  /// catalog offers "Other point" for those, such as brush piles: nobody
  /// marks forty of them one by one.
  bool get isWorthAsking => switch (measure) {
    null => false,
    PlaceMeasure.count => !types.contains(
      MapFeatureType.otherOf(GeometryKind.point),
    ),
    PlaceMeasure.acres || PlaceMeasure.miles => true,
  };

  @override
  String toString() =>
      'PracticePlaces(${types.map((t) => t.name).join(', ')}; '
      '${measure?.name ?? 'where only'})';
}

/// What a practice in the plan's own words picks when it is counted in
/// [unit]: areas for acres and lines for miles, otherwise nothing, since
/// "each" alone doesn't say whether it counts things or visits.
PracticePlaces? ownWordsPlaces(PracticeUnit? unit) => switch (unit) {
  PracticeUnit.acres => PracticePlaces.any(
    GeometryKind.area,
    measure: PlaceMeasure.acres,
  ),
  PracticeUnit.miles => PracticePlaces.any(
    GeometryKind.line,
    measure: PlaceMeasure.miles,
  ),
  _ => null,
};
