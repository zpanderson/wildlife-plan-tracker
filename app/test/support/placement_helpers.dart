// Placements for the map history rules' tests (S05-2, S05-13): S05-1's
// `Placement` rows with a date, a shape and a created time, and the shapes
// they hold.
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

/// The calendar date [year]-[month]-[day].
DateTime day(int year, [int month = 1, int dayOfMonth = 1]) =>
    DateTime.utc(year, month, dayOfMonth);

/// A point shape numbered [n], each number a different place.
PointGeometry spot(int n) =>
    PointGeometry(GeoPoint(30 + n / 1000, -98 - n / 1000));

/// A square area numbered [n], each number a different outline.
AreaGeometry outline(int n) {
  final lat = 30 + n / 100;
  return AreaGeometry([
    AreaPart([
      GeoPoint(lat, -98),
      GeoPoint(lat, -97.99),
      GeoPoint(lat + 0.01, -97.99),
      GeoPoint(lat + 0.01, -98),
    ]),
  ]);
}

/// The created time of a row written [n] minutes into Jan 1, 2020.
DateTime written(int n) => DateTime.utc(2020, 1, 1, 0, n);

/// A placement [id] from [from] (null: from the beginning) with [shape]
/// (null: "not there"), written [order] minutes into 2020. With
/// [unreadable], a shape this version can't read; with [badDate], a stored
/// date that isn't a real date in place of [from].
Placement place(
  String id,
  DateTime? from,
  Geometry? shape, {
  int order = 0,
  String? unreadable,
  String? badDate,
}) => Placement(
  id: id,
  effectiveFrom: badDate == null ? from : null,
  unreadableDate: badDate,
  shapeText: unreadable != null
      ? '{"type":"Circle"}'
      : (shape == null ? null : toGeoJson(shape)),
  geometry: shape,
  unreadableReason: unreadable,
  createdAt: written(order),
);

/// A "not there" placement [id] from [from].
Placement gone(String id, DateTime from, {int order = 0}) =>
    place(id, from, null, order: order);

/// A boundary row [id] from [from] with [shape] (null: no boundary).
Placement boundaryRow(
  String id,
  DateTime? from,
  AreaGeometry? shape, {
  int order = 0,
}) => place(id, from, shape, order: order);

/// The history of [rows].
PlaceHistory history(List<Placement> rows) => PlaceHistory(rows);
