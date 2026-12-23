/// Whether the phone is at the property when a place is added from "Log
/// work" (S12-3, D12-1). Pure.
library;

import 'geo_point.dart';
import 'geometry.dart';
import 'map_feature.dart';

/// How far from what is known of a property with no boundary a position may
/// be and still be at it: 2 miles.
const nearPropertyMeters = 3218.688;

/// Whether [here] is at the property: inside its [boundary], or, with none
/// drawn, within [nearPropertyMeters] of one of its [places] or its own
/// [point] (placed, or the address's). With none of these there is nothing
/// to judge by, and it is.
bool isAtProperty(
  GeoPoint here, {
  required AreaGeometry? boundary,
  required Iterable<MapFeatureInfo> places,
  required GeoPoint? point,
}) {
  if (boundary != null) return containsPoint(boundary, here);
  final known = [
    ?point,
    for (final place in places) ...?place.geometry?.allPoints,
  ];
  return known.isEmpty ||
      known.any(
        (at) => lengthMeters(LineGeometry([here, at])) <= nearPropertyMeters,
      );
}
