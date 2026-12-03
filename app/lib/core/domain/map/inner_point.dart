/// A property's map point (S03-29 AC16, AC17; S04-2 AC4; O16, O25, D22):
/// a point inside its boundary when it has one, otherwise the point placed
/// on the map or from the phone's position, otherwise the point of a
/// picked address suggestion. The point from the boundary is worked out
/// when shown and never stored (D7, D18); no source is stored (D22).
library;

import 'boundary.dart';
import 'geo_point.dart';
import 'geojson.dart';
import 'geometry.dart';

/// A point inside [area], rounded to 6 decimal places, that `containsPoint`
/// puts inside it; the same area always gives the same point (S03-29
/// AC16). Null when no point inside can be found.
///
/// - Of several parts, the largest by `areaAcres` is used; a part that
///   can't be measured (S03-6 AC4) is passed over.
/// - The part's centroid, when it is inside the part.
/// - Otherwise (a U shape, or a hole round the centroid), the middle of the
///   widest stretch inside the part along the east–west line through the
///   centroid's latitude. A tie goes to the western stretch.
GeoPoint? areaInnerPoint(AreaGeometry area) {
  AreaGeometry? largest;
  var largestAcres = 0.0;
  for (final part in area.parts) {
    final single = AreaGeometry([part]);
    final acres = areaAcres(single);
    if (acres == null || acres <= largestAcres) continue;
    largest = single;
    largestAcres = acres;
  }
  if (largest == null) return null;
  final centre = centroid(largest);
  if (centre == null) return null;
  if (containsPoint(largest, centre)) return centre;
  final stretch = _widestStretch(largest.parts.single, centre.latitude);
  if (stretch == null) return null;
  final (west, east) = stretch;
  final point = GeoPoint(centre.latitude, (west + east) / 2);
  return containsPoint(largest, point) ? point : null;
}

/// The widest stretch of [part] along the line at [latitude], as its west
/// and east longitudes, or null when the line misses it. The western one
/// wins a tie.
///
/// Worked out in degrees: the local plane's x and y are each linear in
/// longitude and latitude, so the stretches and their middles are the
/// same as in the plane.
(double, double)? _widestStretch(AreaPart part, double latitude) {
  final crossings = <double>[];
  for (final ring in part.rings) {
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final a = ring[i];
      final b = ring[j];
      // Half-open, as the ray cast is, so a vertex on the line counts once.
      if ((a.latitude > latitude) == (b.latitude > latitude)) continue;
      final t = (latitude - a.latitude) / (b.latitude - a.latitude);
      crossings.add(a.longitude + t * (b.longitude - a.longitude));
    }
  }
  crossings.sort();
  (double, double)? best;
  var bestWidth = 0.0;
  for (var i = 0; i + 1 < crossings.length; i += 2) {
    final width = crossings[i + 1] - crossings[i];
    // A hair of tolerance, so equal widths in binary count as a tie.
    if (width > bestWidth + _tieDegrees) {
      best = (crossings[i], crossings[i + 1]);
      bestWidth = width;
    }
  }
  return best;
}

/// Widths closer than this, in degrees (about 1 mm), are a tie.
const _tieDegrees = 1e-8;

/// Where a property's map point came from (S03-29 AC17, AC19).
enum MapPointSource {
  /// Worked out from the boundary ("From the property boundary").
  boundary,

  /// Placed on the map or from the phone's position ("Placed on the map").
  placed,

  /// The point of a picked address suggestion, stored with the address
  /// ("From the address (approximate)", S04-2, O25).
  address,
}

/// A property's map point, read tolerantly (S03-29 AC17, D16).
final class PropertyMapPoint {
  const PropertyMapPoint.none() : point = null, source = null, reason = null;

  const PropertyMapPoint.fromBoundary(GeoPoint this.point)
    : source = MapPointSource.boundary,
      reason = null;

  const PropertyMapPoint.placed(GeoPoint this.point)
    : source = MapPointSource.placed,
      reason = null;

  const PropertyMapPoint.fromAddress(GeoPoint this.point)
    : source = MapPointSource.address,
      reason = null;

  /// A stored point this version can't read, and why (for logs).
  const PropertyMapPoint.unreadable(String this.reason)
    : point = null,
      source = null;

  /// The point, or null when there is none or it can't be read.
  final GeoPoint? point;

  /// Where [point] came from, or null with no point.
  final MapPointSource? source;

  /// Why a stored point couldn't be read, or null.
  final String? reason;

  @override
  bool operator ==(Object other) =>
      other is PropertyMapPoint &&
      other.point == point &&
      other.source == source &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(point, source, reason);

  @override
  String toString() => 'PropertyMapPoint($point, $source, $reason)';
}

/// A property's map point from its stored texts, `properties.boundary`,
/// `properties.map_point` and `properties.address_point` (S03-29 AC17,
/// S04-2 AC4, D22). The first that applies:
/// - a readable boundary with an inner point ([areaInnerPoint]) gives that
///   point, from the boundary, whatever points are stored;
/// - otherwise a stored placed point: readable, it is the point, as
///   placed; unreadable, no point and a reason. It never falls through to
///   the address's point, which would in effect replace the point the user
///   placed;
/// - otherwise a stored address's point: readable, it is the point, from
///   the address; unreadable, no point and a reason;
/// - otherwise none.
///
/// A boundary that can't be read, or has no inner point, falls through.
/// Nothing is rewritten. Never throws (D16). One property's texts in, so
/// the overview map of all properties (MAP-14) can call it per property.
PropertyMapPoint propertyMapPoint({
  required String? boundary,
  required String? mapPoint,
  required String? addressPoint,
}) {
  final area = readBoundary(boundary).area;
  final inner = area == null ? null : areaInnerPoint(area);
  if (inner != null) return PropertyMapPoint.fromBoundary(inner);
  if (mapPoint != null) {
    final read = readPointText(mapPoint);
    final point = read.point;
    return point == null
        ? PropertyMapPoint.unreadable(read.reason!)
        : PropertyMapPoint.placed(point);
  }
  if (addressPoint != null) {
    final read = readPointText(addressPoint);
    final point = read.point;
    return point == null
        ? PropertyMapPoint.unreadable(read.reason!)
        : PropertyMapPoint.fromAddress(point);
  }
  return const PropertyMapPoint.none();
}

/// A stored GeoJSON `Point` ([text]) read tolerantly (D16): the point, or
/// no point and why. Never throws.
({GeoPoint? point, String? reason}) readPointText(String text) {
  final reading = readGeometry(text);
  return switch (reading.geometry) {
    PointGeometry(:final point) => (point: point, reason: null),
    null => (point: null, reason: reading.reason!),
    final Geometry other => (
      point: null,
      reason:
          'A map point must be a point, not a '
          '${other.kind.label.toLowerCase()}',
    ),
  };
}
