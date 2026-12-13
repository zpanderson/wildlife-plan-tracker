/// A run's route and its visible acres (S07-3 AC1 to AC4; D37, D61;
/// design 6.3, rules 1 to 5): the entry's one linked line, its shape and
/// length on the run's date, the measurement in effect on that date, and
/// the run's miles and visible acres from it. Nothing resolved is stored.
library;

import 'dart:convert';

import '../map/geometry.dart';
import '../map/placements.dart';

// ---------------------------------------------------------------------------
// Rule 1: the route

/// A feature linked to the run's entry: its id and its kind (a feature's
/// kind never changes, D15).
typedef LinkedShape = ({String id, GeometryKind kind});

/// The run's route, read from its entry's linked features (rule 1).
sealed class RunRoute {
  const RunRoute();
}

/// No line is linked: the run has no route.
final class NoRoute extends RunRoute {
  const NoRoute();

  @override
  bool operator ==(Object other) => other is NoRoute;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'NoRoute()';
}

/// Exactly one line is linked: the run's route.
final class OneRoute extends RunRoute {
  const OneRoute(this.featureId);

  final String featureId;

  @override
  bool operator ==(Object other) =>
      other is OneRoute && other.featureId == featureId;

  @override
  int get hashCode => featureId.hashCode;

  @override
  String toString() => 'OneRoute($featureId)';
}

/// Several lines are linked (two phones each changed the route): no single
/// route until one is unlinked (6.6 says so).
final class SeveralRoutes extends RunRoute {
  SeveralRoutes(List<String> featureIds)
    : featureIds = List.unmodifiable(featureIds);

  /// The lines, in the order given.
  final List<String> featureIds;

  @override
  bool operator ==(Object other) =>
      other is SeveralRoutes &&
      other.featureIds.length == featureIds.length &&
      [
        for (var i = 0; i < featureIds.length; i++)
          other.featureIds[i] == featureIds[i],
      ].every((same) => same);

  @override
  int get hashCode => Object.hashAll(featureIds);

  @override
  String toString() => 'SeveralRoutes($featureIds)';
}

/// The run's route (rule 1): the one linked line; none gives [NoRoute],
/// several [SeveralRoutes]. Linked points and areas are ignored.
RunRoute runRouteOf(Iterable<LinkedShape> linked) {
  final lines = [
    for (final feature in linked)
      if (feature.kind == GeometryKind.line) feature.id,
  ];
  return switch (lines) {
    [] => const NoRoute(),
    [final one] => OneRoute(one),
    _ => SeveralRoutes(lines),
  };
}

// ---------------------------------------------------------------------------
// Rule 2: its shape and mapped length on the run's date

/// The route's shape on [date] (rule 2; `PlaceHistory.onDate`, D37): null
/// when the route isn't on the map that day, or its shape there isn't a
/// line this version can read.
LineGeometry? routeShapeOn(PlaceHistory history, DateTime date) {
  final shape = history.onDate(date)?.shape;
  return shape is LineGeometry ? shape : null;
}

/// The route's mapped length on [date] in meters ([lengthMeters] of
/// [routeShapeOn]), or null with no shape that day.
double? mappedLengthMetersOn(PlaceHistory history, DateTime date) {
  final shape = routeShapeOn(history, date);
  return shape == null ? null : lengthMeters(shape);
}

// ---------------------------------------------------------------------------
// Rule 3: the measurement in effect

/// One visibility reading: how far a deer can be seen to the left and to
/// the right of the road, in yards.
typedef VisibilityReading = ({num left, num right});

/// [text] (`route_visibility.readings`) read as a list of `[left, right]`
/// yards, or null when it isn't one: not JSON, not a list, empty, or with
/// an item that isn't a pair of numbers of at least 0 (design 6.2, "Reading
/// tolerantly": such readings are no readings). Never throws.
List<VisibilityReading>? readVisibilityReadings(String? text) {
  if (text == null) return null;
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return null;
  }
  if (decoded is! List<Object?> || decoded.isEmpty) return null;
  final readings = <VisibilityReading>[];
  for (final item in decoded) {
    if (item is! List<Object?> || item.length != 2) return null;
    final [left, right] = item;
    if (left is! num || right is! num) return null;
    if (!left.isFinite || !right.isFinite || left < 0 || right < 0) {
      return null;
    }
    readings.add((left: left, right: right));
  }
  return readings;
}

/// One `route_visibility` row, read: a route's visible acres from a date
/// (D61). The date is kept as stored, so a date that isn't a real one
/// sorts as its text, as SQL sorts it (D16).
final class VisibilityMeasurement {
  const VisibilityMeasurement({
    required this.id,
    this.effectiveFrom,
    this.visibleAcres,
    this.readingsText,
    this.routeMiles,
    this.createdAt,
    this.deleted = false,
  });

  final String id;

  /// `effective_from` as stored (`YYYY-MM-DD`), or null: from the
  /// beginning.
  final String? effectiveFrom;

  /// The visible acres entered, or null.
  final double? visibleAcres;

  /// `readings` as stored, or null.
  final String? readingsText;

  /// The miles driven while reading, or null.
  final double? routeMiles;

  final DateTime? createdAt;

  /// Whether the row is soft-deleted.
  final bool deleted;

  /// The readings when they can be read; else null.
  List<VisibilityReading>? get readings => readVisibilityReadings(readingsText);

  /// A row with neither acres nor readable readings says nothing and is
  /// ignored (design 6.2, the registry's rules).
  bool get saysNothing => visibleAcres == null && readings == null;

  @override
  String toString() =>
      'VisibilityMeasurement($id, from: ${effectiveFrom ?? 'the beginning'})';
}

/// D35's order: no date first, then the date, then created, then id.
int compareMeasurements(VisibilityMeasurement a, VisibilityMeasurement b) {
  final aDate = a.effectiveFrom;
  final bDate = b.effectiveFrom;
  if (aDate != bDate) {
    if (aDate == null) return -1;
    if (bDate == null) return 1;
    return aDate.compareTo(bDate);
  }
  final aCreated = a.createdAt;
  final bCreated = b.createdAt;
  if (aCreated != bCreated) {
    if (aCreated == null) return -1;
    if (bCreated == null) return 1;
    final byCreated = aCreated.compareTo(bCreated);
    if (byCreated != 0) return byCreated;
  }
  return a.id.compareTo(b.id);
}

/// The measurement in effect on the run's [date] (rule 3): of the live rows
/// that say something, the last in D35's order whose date is none or on or
/// before [date]. Null when none is.
VisibilityMeasurement? measurementInEffect(
  Iterable<VisibilityMeasurement> rows,
  DateTime date,
) {
  final day = workDateText(date);
  final applying = [
    for (final row in rows)
      if (!row.deleted &&
          !row.saysNothing &&
          (row.effectiveFrom == null || row.effectiveFrom!.compareTo(day) <= 0))
        row,
  ]..sort(compareMeasurements);
  return applying.isEmpty ? null : applying.last;
}

// ---------------------------------------------------------------------------
// Rules 4 and 5: the run's miles and visible acres

/// Yards in a mile.
const yardsPerMile = 1760;

/// Square yards in an acre.
const squareYardsPerAcre = 4840;

/// The run's miles and visible acres, worked out from the measurement in
/// effect (rules 4 and 5).
final class RunAcres {
  const RunAcres({this.miles, this.visibleAcres, this.measurement});

  /// The measurement's `route_miles`, else the mapped length; or null.
  final double? miles;

  /// From readings by TPWD's formula, else the entered acres; or null.
  final double? visibleAcres;

  /// The measurement in effect, or null.
  final VisibilityMeasurement? measurement;
}

/// Visible acres from [readings] over [miles] (TPWD's formula, Appendix
/// L): the average of each reading's left plus right, times the miles in
/// yards, over the square yards in an acre. "Number of readings" is TPWD's
/// "stops + 1": the start is a reading. [readings] is not empty.
double visibleAcresFromReadings(
  List<VisibilityReading> readings,
  double miles,
) {
  var yards = 0.0;
  for (final reading in readings) {
    yards += reading.left + reading.right;
  }
  return yards / readings.length * miles * yardsPerMile / squareYardsPerAcre;
}

/// The run's miles and visible acres (rules 4 and 5) from the measurement
/// in effect, given the route's mapped length that day in meters
/// ([mappedLengthMeters], null with no shape).
RunAcres runAcres(
  VisibilityMeasurement? measurement, {
  double? mappedLengthMeters,
}) {
  final mapped = mappedLengthMeters == null
      ? null
      : mappedLengthMeters / metersPerMile;
  if (measurement == null) return RunAcres(miles: mapped);
  final miles = measurement.routeMiles ?? mapped;
  final readings = measurement.readings;
  final acres = readings != null && miles != null
      ? visibleAcresFromReadings(readings, miles)
      : measurement.visibleAcres;
  return RunAcres(miles: miles, visibleAcres: acres, measurement: measurement);
}
