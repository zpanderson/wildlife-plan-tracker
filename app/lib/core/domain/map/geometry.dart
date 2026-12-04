/// The map's one geometry type and the rules over it (S03-6, M3, M6, D18):
/// validation, area, length, the rectangle and circle tools, the centroid,
/// bounds and `containsPoint`.
///
/// Everything is measured in one local plane on the WGS84 ellipsoid:
/// x = N·cos φ₀·Δλ and y = M·Δφ, where M and N are the meridian and
/// prime-vertical radii of curvature at φ₀, the middle of the shape's
/// latitudes (or of a segment's, for a length). Results are worked out when
/// shown and never stored (D7, D18). Shapes don't cross the 180° meridian or
/// reach the poles (Texas), so nothing here handles that.
library;

import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../formatting.dart';
import 'geo_point.dart';

/// Whether a shape is a point, a line or an area (section 1, "Feature
/// kinds"). A feature's kind is its geometry's and never changes (D15).
enum GeometryKind {
  point('Point'),
  line('Line'),
  area('Area');

  const GeometryKind(this.label);

  /// "Point", "Line" or "Area".
  final String label;
}

/// A shape on the map: a point, a line, or an area of one or more parts,
/// each an outer ring with optional holes (M3).
sealed class Geometry {
  const Geometry();

  /// What kind of shape this is.
  GeometryKind get kind;

  /// Every position in the shape, in order (rings without their closing
  /// position).
  Iterable<GeoPoint> get allPoints;
}

/// A single position: a feeder, a gate, a camera.
final class PointGeometry extends Geometry {
  const PointGeometry(this.point);

  final GeoPoint point;

  @override
  GeometryKind get kind => GeometryKind.point;

  @override
  Iterable<GeoPoint> get allPoints => [point];

  @override
  bool operator ==(Object other) =>
      other is PointGeometry && other.point == point;

  @override
  int get hashCode => point.hashCode;

  @override
  String toString() => 'PointGeometry($point)';
}

/// An open path of two or more positions: a fence, a road, a spotlight
/// route. A line may cross itself.
final class LineGeometry extends Geometry {
  /// Throws an [ArgumentError] with fewer than 2 points.
  LineGeometry(Iterable<GeoPoint> points) : points = List.unmodifiable(points) {
    if (this.points.length < 2) {
      throw ArgumentError.value(
        this.points.length,
        'points',
        'A line needs at least 2 positions',
      );
    }
  }

  final List<GeoPoint> points;

  @override
  GeometryKind get kind => GeometryKind.line;

  @override
  Iterable<GeoPoint> get allPoints => points;

  @override
  bool operator ==(Object other) =>
      other is LineGeometry && _pointsEqual(other.points, points);

  @override
  int get hashCode => Object.hashAll(points);

  @override
  String toString() => 'LineGeometry($points)';
}

/// One part of an area: an outer ring and the holes cut out of it.
///
/// Rings are kept open: a last position equal to the first is dropped once
/// when the part is made, and the written form closes them again (D15).
final class AreaPart {
  /// Throws an [ArgumentError] when a ring has fewer than 3 positions once
  /// its closing position is dropped.
  AreaPart(
    Iterable<GeoPoint> outer, {
    Iterable<Iterable<GeoPoint>> holes = const [],
  }) : outer = _openRing(outer, 'outer'),
       holes = List.unmodifiable([
         for (final hole in holes) _openRing(hole, 'holes'),
       ]);

  /// The outer ring, open.
  final List<GeoPoint> outer;

  /// The holes, each an open ring.
  final List<List<GeoPoint>> holes;

  /// The outer ring, then each hole.
  Iterable<List<GeoPoint>> get rings sync* {
    yield outer;
    yield* holes;
  }

  static List<GeoPoint> _openRing(Iterable<GeoPoint> ring, String name) {
    final points = ring.toList();
    if (points.length > 1 && points.last == points.first) points.removeLast();
    if (points.length < 3) {
      throw ArgumentError.value(
        points.length,
        name,
        'A ring needs at least 3 positions',
      );
    }
    return List.unmodifiable(points);
  }

  @override
  bool operator ==(Object other) =>
      other is AreaPart &&
      _pointsEqual(other.outer, outer) &&
      other.holes.length == holes.length &&
      [
        for (var i = 0; i < holes.length; i++)
          _pointsEqual(other.holes[i], holes[i]),
      ].every((same) => same);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(outer),
    Object.hashAll(holes.map(Object.hashAll)),
  );

  @override
  String toString() => 'AreaPart($outer, holes: $holes)';
}

/// An area of one or more parts (M3, M5). The drawing tools make one part
/// with no holes; parts and holes arrive from imports and other phones.
final class AreaGeometry extends Geometry {
  /// Throws an [ArgumentError] with no parts.
  AreaGeometry(Iterable<AreaPart> parts) : parts = List.unmodifiable(parts) {
    if (this.parts.isEmpty) {
      throw ArgumentError.value(0, 'parts', 'An area needs at least 1 part');
    }
  }

  /// An area of one part with no holes, as the drawing tools make it.
  AreaGeometry.ring(Iterable<GeoPoint> points) : this([AreaPart(points)]);

  final List<AreaPart> parts;

  @override
  GeometryKind get kind => GeometryKind.area;

  @override
  Iterable<GeoPoint> get allPoints => [
    for (final part in parts)
      for (final ring in part.rings) ...ring,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! AreaGeometry || other.parts.length != parts.length) {
      return false;
    }
    for (var i = 0; i < parts.length; i++) {
      if (other.parts[i] != parts[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(parts);

  @override
  String toString() => 'AreaGeometry($parts)';
}

bool _pointsEqual(List<GeoPoint> a, List<GeoPoint> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

// ---------------------------------------------------------------------------
// Validation (S03-6 AC3, AC4; M4, M11, O12)

/// The most points a shape may have (M4). A named constant with no database
/// CHECK, so raising it needs no migration.
const maxShapePoints = 2000;

/// S03-6 AC3.
const lineTooFewPointsMessage = 'A line needs at least 2 points.';

/// S03-6 AC4.
const areaTooFewPointsMessage = 'An area needs at least 3 points.';

/// S03-6 AC4: the points are in a line, or the area is under 1 m².
const areaInALineMessage = "An area's points can't all be in a line.";

/// S03-6 AC4: edges that cross or touch.
const areaEdgesCrossMessage =
    "The area's edges cross. Move a point so they don't.";

/// S03-6 AC6.
const rectangleCornersMessage = 'Tap two opposite corners of the rectangle.';

/// S03-6 AC7.
const circleEdgeMessage =
    "Tap a point on the circle's edge, away from its center.";

/// D03-110: a circle whose points would fall past 180° longitude or a pole,
/// where no [GeoPoint] can hold them.
const circleOutOfRangeMessage =
    "The circle can't reach past 180° longitude or a pole. "
    'Draw a smaller circle.';

/// "A shape can have up to 2,000 points. This one has 2,431." (S03-6 AC3).
String tooManyPointsMessage(int count) =>
    'A shape can have up to ${formatNumber(maxShapePoints)} points. '
    'This one has ${formatNumber(count)}.';

/// The smallest area that isn't "in a line", in square meters (S03-6 AC4).
const _minAreaSquareMeters = 1.0;

/// How close a vertex may come to an edge before the two count as touching,
/// in meters. Distinct 6-decimal positions are at least about 0.096 m apart,
/// so two distinct points never count as the same.
const _touchToleranceMeters = 0.01;

/// How close to an edge a point counts as on it, for [containsPoint].
const _onEdgeToleranceMeters = 0.10;

/// [points] with repeated consecutive points dropped, as a line keeps them.
List<GeoPoint> cleanLinePoints(Iterable<GeoPoint> points) {
  final cleaned = <GeoPoint>[];
  for (final point in points) {
    if (cleaned.isEmpty || cleaned.last != point) cleaned.add(point);
  }
  return cleaned;
}

/// [points] as one open ring: repeated consecutive points dropped, then a
/// last point equal to the first.
List<GeoPoint> cleanRingPoints(Iterable<GeoPoint> points) {
  final cleaned = cleanLinePoints(points);
  if (cleaned.length > 1 && cleaned.last == cleaned.first) {
    cleaned.removeLast();
  }
  return cleaned;
}

/// The error for a line as the drawing tools make it, or null when it is
/// valid (S03-6 AC3). Repeated consecutive points are dropped first. A line
/// may cross itself.
String? validateLine(List<GeoPoint> points) {
  final cleaned = cleanLinePoints(points);
  if (cleaned.length < 2) return lineTooFewPointsMessage;
  if (cleaned.length > maxShapePoints) {
    return tooManyPointsMessage(cleaned.length);
  }
  return null;
}

/// The error for one ring as the drawing tools make it, or null when it is
/// valid (S03-6 AC4). Blocks Finish and Save in the drawing tools (O12).
String? validateArea(List<GeoPoint> points) {
  final cleaned = cleanRingPoints(points);
  if (cleaned.length > maxShapePoints) {
    return tooManyPointsMessage(cleaned.length);
  }
  return _ringProblem(cleaned);
}

/// The first problem with a stored area's shape, or null (S03-6 AC4, M11,
/// O12): each ring (outer, then holes, part by part) checked as
/// [validateArea] checks one, for fewer than 3 points, all in a line, or
/// edges that cross.
///
/// The point limit isn't checked here (S04-28 AC1), so an area with more
/// points than [maxShapePoints], from a later version that allows more, is
/// still measured. The limit blocks where shapes are made: [validateArea],
/// [validateLine], the drawing tools and the repositories' writes
/// ([areaPointCountProblem]).
///
/// Advice only: never throws, and a stored area that fails it is still
/// drawn and read.
String? areaProblem(AreaGeometry area) {
  for (final part in area.parts) {
    for (final ring in part.rings) {
      final problem = _ringProblem(cleanRingPoints(ring));
      if (problem != null) return problem;
    }
  }
  return null;
}

/// [tooManyPointsMessage] when [area] has more than [maxShapePoints] points
/// in all its rings (repeated points dropped, as [validateArea] drops
/// them), or null. A data validation that blocks where an area is made or
/// written (S03-6 AC3, S04-28 AC1); never used to measure.
String? areaPointCountProblem(AreaGeometry area) {
  var count = 0;
  for (final part in area.parts) {
    for (final ring in part.rings) {
      count += cleanRingPoints(ring).length;
    }
  }
  return count > maxShapePoints ? tooManyPointsMessage(count) : null;
}

/// Whether the two edges that meet at [index] of the open [ring] cross or
/// touch another edge, or fold back over a neighboring one: the check while
/// a vertex handle moves (S03-11 AC6, map design 3.4). The other edges
/// aren't checked against each other; [validateArea] does that on Save. A
/// ring of fewer than 3 points never crosses.
bool movedVertexCrosses(List<GeoPoint> ring, int index) {
  final n = ring.length;
  if (n < 3) return false;
  final plane = _Plane.over(ring);
  final xy = ring.map(plane.project).toList();
  int at(int i) => ((i % n) + n) % n;
  const tolerance = _touchToleranceMeters;
  // At the moved vertex and its two neighbors, the edges that meet may meet
  // only there.
  for (final v in [index - 1, index, index + 1]) {
    final previous = xy[at(v - 1)];
    final shared = xy[at(v)];
    final next = xy[at(v + 1)];
    if (_distanceToSegment(next, previous, shared) <= tolerance ||
        _distanceToSegment(previous, shared, next) <= tolerance) {
      return true;
    }
  }
  if (n < 4) return false;
  // The two moved edges, (index - 1, index) and (index, index + 1), against
  // every edge that is neither of them nor a neighbor.
  for (final edge in {at(index - 1), at(index)}) {
    final a = xy[edge];
    final b = xy[at(edge + 1)];
    for (var j = 0; j < n; j++) {
      if (j == edge || j == at(edge - 1) || j == at(edge + 1)) continue;
      if (_segmentsTouch(a, b, xy[j], xy[at(j + 1)], tolerance)) return true;
    }
  }
  return false;
}

/// Fewer than 3 points, in a line, or crossing; [ring] is already clean.
///
/// "In a line" is checked on the points' convex hull first, since points in
/// a line would otherwise read as edges lying over each other, and then on
/// the ring itself once its edges are known not to cross. (The ring's own
/// area can't come first: a bow-tie's two halves cancel to nothing.)
String? _ringProblem(List<GeoPoint> ring) {
  if (ring.length < 3) return areaTooFewPointsMessage;
  final plane = _Plane.over(ring);
  final xy = ring.map(plane.project).toList();
  if (_signedArea(_convexHull(xy)).abs() < _minAreaSquareMeters) {
    return areaInALineMessage;
  }
  if (_edgesCrossOrTouch(xy)) return areaEdgesCrossMessage;
  if (_signedArea(xy).abs() < _minAreaSquareMeters) return areaInALineMessage;
  return null;
}

// ---------------------------------------------------------------------------
// Measuring (S03-6 AC5, AC16; M6, D18)

/// Square meters in an acre.
const squareMetersPerAcre = 4046.8564224;

/// The area in acres: the sum of the parts, less their holes, or null when
/// [areaProblem] faults the area ("Can't be measured", S03-6 AC5). Either
/// winding gives the same positive value.
///
/// Also null when a part's holes leave it a net area of zero or less (a
/// hole outside its part, or larger than it; S04-28 AC2), so no acreage is
/// ever negative or shown as "<0.1 acres" for such a shape.
double? areaAcres(AreaGeometry area) {
  if (areaProblem(area) != null) return null;
  final plane = _Plane.over(area.allPoints);
  var squareMeters = 0.0;
  for (final part in area.parts) {
    final net = _netSquareMeters(part, plane);
    if (net <= 0) return null;
    squareMeters += net;
  }
  return squareMeters / squareMetersPerAcre;
}

/// [part]'s outer ring less its holes, in [plane], each ring by the
/// shoelace formula (either winding).
double _netSquareMeters(AreaPart part, _Plane plane) {
  var squareMeters = _signedArea(part.outer.map(plane.project).toList()).abs();
  for (final hole in part.holes) {
    squareMeters -= _signedArea(hole.map(plane.project).toList()).abs();
  }
  return squareMeters;
}

/// [areaAcres] without [areaProblem]'s check: the shoelace sum of the parts,
/// less their holes, in the same plane. For a live readout while a handle
/// moves (S03-11 AC6), where only the moved vertex's edges are checked
/// ([movedVertexCrosses]) and the full check waits for Save. Anything shown
/// as a stored shape's acreage uses [areaAcres].
double unvalidatedAcres(AreaGeometry area) {
  final plane = _Plane.over(area.allPoints);
  var squareMeters = 0.0;
  for (final part in area.parts) {
    squareMeters += _signedArea(part.outer.map(plane.project).toList()).abs();
    for (final hole in part.holes) {
      squareMeters -= _signedArea(hole.map(plane.project).toList()).abs();
    }
  }
  return squareMeters / squareMetersPerAcre;
}

/// The size of one [part] in square meters, less its holes, measured as
/// [areaAcres] measures, but without validating it, so a stored part whose
/// edges cross still has a size. Used to pick an area's largest part
/// (S03-14 AC11); never shown (such a part is "Can't be measured", D16).
///
/// A ring whose edges cross is split at its crossings into simple loops,
/// its lobes, and their absolute areas are summed (S04-28 AC3), so a
/// bow-tie of two 1 ha lobes measures about 2 ha, not the 0 its shoelace
/// sum nets to. A simple ring is one loop, measured as before.
double partSquareMeters(AreaPart part) {
  final plane = _Plane.over(part.rings.expand((ring) => ring));
  var squareMeters = _lobesSquareMeters(part.outer.map(plane.project).toList());
  for (final hole in part.holes) {
    squareMeters -= _lobesSquareMeters(hole.map(plane.project).toList());
  }
  return squareMeters;
}

/// The sum of the absolute shoelace areas of [ring]'s lobes: the simple
/// loops it splits into at the points where its edges cross or where it
/// passes through the same point twice (S04-28 AC3).
///
/// Each crossing is inserted into both of its edges, in order along each;
/// then the ring is walked, and whenever it comes back to a point already
/// on the walk, the loop since that point is cut off as a lobe. What is
/// left at the end is the last lobe. Edges that overlap along a stretch
/// (parallel) aren't split; their loops are measured as they come.
double _lobesSquareMeters(List<_XY> ring) {
  final n = ring.length;
  if (n < 3) return 0;
  // The nodes along each edge after its start vertex: (key, point, t).
  final along = [for (var i = 0; i < n; i++) <(Object, _XY, double)>[]];
  const atEnd = 1e-9;
  final boxes = [
    for (var i = 0; i < n; i++) _box(ring[i], ring[(i + 1) % n], 0),
  ];
  var crossings = 0;
  for (var i = 0; i < n; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % n];
    for (var j = i + 2; j < n; j++) {
      if (i == 0 && j == n - 1) continue; // Neighbors across the start.
      final boxA = boxes[i];
      final boxB = boxes[j];
      if (boxA.$1 > boxB.$3 ||
          boxB.$1 > boxA.$3 ||
          boxA.$2 > boxB.$4 ||
          boxB.$2 > boxA.$4) {
        continue;
      }
      final c = ring[j];
      final d = ring[(j + 1) % n];
      final rx = b.$1 - a.$1, ry = b.$2 - a.$2;
      final sx = d.$1 - c.$1, sy = d.$2 - c.$2;
      final denominator = rx * sy - ry * sx;
      if (denominator == 0) continue; // Parallel.
      final qx = c.$1 - a.$1, qy = c.$2 - a.$2;
      final t = (qx * sy - qy * sx) / denominator;
      final u = (qx * ry - qy * rx) / denominator;
      if (t < -atEnd || t > 1 + atEnd || u < -atEnd || u > 1 + atEnd) {
        continue;
      }
      // A crossing at a vertex is that vertex, so the walk meets it there.
      final _XY? vertex = t <= atEnd
          ? a
          : t >= 1 - atEnd
          ? b
          : u <= atEnd
          ? c
          : u >= 1 - atEnd
          ? d
          : null;
      final Object key = vertex ?? crossings++;
      final _XY point = vertex ?? (a.$1 + t * rx, a.$2 + t * ry);
      if (t > atEnd && t < 1 - atEnd) along[i].add((key, point, t));
      if (u > atEnd && u < 1 - atEnd) along[j].add((key, point, u));
    }
  }
  final walk = <(Object, _XY)>[];
  final onWalk = <Object, int>{};
  var squareMeters = 0.0;
  void visit(Object key, _XY point) {
    final at = onWalk[key];
    if (at == null) {
      onWalk[key] = walk.length;
      walk.add((key, point));
      return;
    }
    final loop = walk.sublist(at);
    for (final (key, _) in walk.sublist(at + 1)) {
      onWalk.remove(key);
    }
    walk.removeRange(at + 1, walk.length);
    if (loop.length >= 3) {
      squareMeters += _signedArea([for (final (_, p) in loop) p]).abs();
    }
  }

  for (var i = 0; i < n; i++) {
    visit(ring[i], ring[i]);
    final nodes = along[i]..sort((x, y) => x.$3.compareTo(y.$3));
    for (final (key, point, _) in nodes) {
      visit(key, point);
    }
  }
  if (walk.length >= 3) {
    squareMeters += _signedArea([for (final (_, p) in walk) p]).abs();
  }
  return squareMeters;
}

/// The length of [line] in meters: the sum of its segments, each measured in
/// the plane at its own middle latitude (S03-6 AC16, CEN-3).
double lengthMeters(LineGeometry line) {
  var meters = 0.0;
  for (var i = 1; i < line.points.length; i++) {
    meters += _segmentMeters(line.points[i - 1], line.points[i]);
  }
  return meters;
}

double _segmentMeters(GeoPoint a, GeoPoint b) {
  final plane = _Plane.over([a, b]);
  final (ax, ay) = plane.project(a);
  final (bx, by) = plane.project(b);
  return math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
}

/// Section 1's "An area that can't be measured".
const cantBeMeasuredLabel = "Can't be measured";

/// Section 1's "A shape this version can't read" (D16).
const unreadableShapeLabel = "Shape can't be shown in this version";

final _acresFormat = NumberFormat('#,##0.0', 'en_US');
final _milesFormat = NumberFormat('#,##0.00', 'en_US');

/// Section 1's Area format: "264.3 acres", "1,262.4 acres", "<0.1 acres"
/// under 0.05 acres, and [cantBeMeasuredLabel] for null.
String acresLabel(double? acres) {
  if (acres == null) return cantBeMeasuredLabel;
  if (acres < 0.05) return '<0.1 acres';
  return '${_acresFormat.format(acres)} acres';
}

/// Feet in a meter (section 1).
const feetPerMeter = 3.28084;

/// Meters in a statute mile.
const metersPerMile = 1609.344;

/// Section 1's Length format: whole feet under 1,000 ft ("850 ft"),
/// otherwise miles with two decimals ("3.18 miles", "0.19 miles").
String lengthLabel(double meters) {
  final feet = (meters * feetPerMeter).round();
  if (feet < 1000) return '${formatNumber(feet)} ft';
  return '${_milesFormat.format(meters / metersPerMile)} miles';
}

// ---------------------------------------------------------------------------
// Drawing tools (S03-6 AC6, AC7)

/// The points a drawing tool made, or the message saying why it couldn't.
final class ShapeToolResult {
  const ShapeToolResult.points(List<GeoPoint> this.points) : error = null;

  const ShapeToolResult.error(String this.error) : points = null;

  /// The ring's points, open, or null with an [error].
  final List<GeoPoint>? points;

  /// The message to show, or null with [points].
  final String? error;
}

/// A rectangle with north–south and east–west sides from two opposite
/// corners: a, (a's latitude, b's longitude), b, (b's latitude, a's
/// longitude). Corners with the same latitude or longitude give
/// [rectangleCornersMessage].
ShapeToolResult rectangleFromCorners(GeoPoint a, GeoPoint b) {
  if (a.latitudeE6 == b.latitudeE6 || a.longitudeE6 == b.longitudeE6) {
    return const ShapeToolResult.error(rectangleCornersMessage);
  }
  return ShapeToolResult.points([
    a,
    GeoPoint.fromMicrodegrees(a.latitudeE6, b.longitudeE6),
    b,
    GeoPoint.fromMicrodegrees(b.latitudeE6, a.longitudeE6),
  ]);
}

/// How many points [circleToPolygon] makes.
const circlePointCount = 64;

/// The shortest radius [circleToPolygon] accepts, in meters.
const minCircleRadiusMeters = 1.0;

/// A circle as [circlePointCount] points, the first due north of [center],
/// going clockwise. The radius is [lengthMeters] from [center] to
/// [edgePoint]; under [minCircleRadiusMeters] gives [circleEdgeMessage].
/// A circle with a point past 180° longitude or a pole gives
/// [circleOutOfRangeMessage] (D03-110); it never throws.
ShapeToolResult circleToPolygon(GeoPoint center, GeoPoint edgePoint) {
  final radius = lengthMeters(LineGeometry([center, edgePoint]));
  if (radius < minCircleRadiusMeters) {
    return const ShapeToolResult.error(circleEdgeMessage);
  }
  final plane = _Plane.at(center);
  final points = <GeoPoint>[];
  for (var i = 0; i < circlePointCount; i++) {
    final point = plane.tryUnproject(
      radius * math.sin(2 * math.pi * i / circlePointCount),
      radius * math.cos(2 * math.pi * i / circlePointCount),
    );
    if (point == null) {
      return const ShapeToolResult.error(circleOutOfRangeMessage);
    }
    points.add(point);
  }
  return ShapeToolResult.points(points);
}

// ---------------------------------------------------------------------------
// Centroid, bounds and points inside (S03-6 AC13, AC14)

/// The area's centroid: the area-weighted center of all its parts, less
/// their holes, in the local plane, rounded as every [GeoPoint] is. It may
/// fall outside a concave area (S03-6 AC14's U shape). Null when the area
/// has no size.
GeoPoint? centroid(AreaGeometry area) {
  final plane = _Plane.over(area.allPoints);
  var totalArea = 0.0;
  var momentX = 0.0;
  var momentY = 0.0;
  void addRing(List<GeoPoint> ring, {required bool hole}) {
    final xy = ring.map(plane.project).toList();
    var signed = 0.0;
    var mx = 0.0;
    var my = 0.0;
    for (var i = 0; i < xy.length; i++) {
      final (x0, y0) = xy[i];
      final (x1, y1) = xy[(i + 1) % xy.length];
      final cross = x0 * y1 - x1 * y0;
      signed += cross;
      mx += (x0 + x1) * cross;
      my += (y0 + y1) * cross;
    }
    // Make the ring's contribution positive for an outer ring and negative
    // for a hole, whatever its winding.
    final sign = (signed < 0 ? -1.0 : 1.0) * (hole ? -1.0 : 1.0);
    totalArea += sign * signed / 2;
    momentX += sign * mx / 6;
    momentY += sign * my / 6;
  }

  for (final part in area.parts) {
    addRing(part.outer, hole: false);
    for (final hole in part.holes) {
      addRing(hole, hole: true);
    }
  }
  if (totalArea.abs() < _minAreaSquareMeters) return null;
  return plane.unproject(momentX / totalArea, momentY / totalArea);
}

/// A latitude and longitude box. For one point it has no size.
final class GeoBounds {
  const GeoBounds({required this.southWest, required this.northEast});

  /// The box around [points]. Throws an [ArgumentError] when empty.
  factory GeoBounds.around(Iterable<GeoPoint> points) {
    final iterator = points.iterator;
    if (!iterator.moveNext()) {
      throw ArgumentError.value(points, 'points', 'No points');
    }
    var south = iterator.current.latitudeE6;
    var north = south;
    var west = iterator.current.longitudeE6;
    var east = west;
    while (iterator.moveNext()) {
      final point = iterator.current;
      south = math.min(south, point.latitudeE6);
      north = math.max(north, point.latitudeE6);
      west = math.min(west, point.longitudeE6);
      east = math.max(east, point.longitudeE6);
    }
    return GeoBounds(
      southWest: GeoPoint.fromMicrodegrees(south, west),
      northEast: GeoPoint.fromMicrodegrees(north, east),
    );
  }

  final GeoPoint southWest;
  final GeoPoint northEast;

  /// Whether the box is a single point.
  bool get isPoint => southWest == northEast;

  /// Whether [point] is in the box, its edges included (S03-32 AC5: a
  /// saved point outside what the map shows). Boxes don't cross the 180°
  /// meridian (Texas).
  bool contains(GeoPoint point) =>
      point.latitudeE6 >= southWest.latitudeE6 &&
      point.latitudeE6 <= northEast.latitudeE6 &&
      point.longitudeE6 >= southWest.longitudeE6 &&
      point.longitudeE6 <= northEast.longitudeE6;

  @override
  bool operator ==(Object other) =>
      other is GeoBounds &&
      other.southWest == southWest &&
      other.northEast == northEast;

  @override
  int get hashCode => Object.hash(southWest, northEast);

  @override
  String toString() => 'GeoBounds($southWest, $northEast)';
}

/// The bounds of [geometry], over all its parts.
GeoBounds boundsOf(Geometry geometry) => GeoBounds.around(geometry.allPoints);

/// Whether [point] is inside [area]: inside any part and not inside one of
/// its holes (S03-6 AC14, M5). A point within 10 cm of an edge, a hole's
/// included, counts as on it, and on an edge counts as inside. Works on a
/// stored area that [areaProblem] faults, without throwing.
bool containsPoint(AreaGeometry area, GeoPoint point) {
  final plane = _Plane.over(area.allPoints);
  final p = plane.project(point);
  for (final part in area.parts) {
    final outer = part.outer.map(plane.project).toList();
    if (_nearRing(p, outer, _onEdgeToleranceMeters)) return true;
    if (!_insideRing(p, outer)) continue;
    var inHole = false;
    for (final hole in part.holes) {
      final ring = hole.map(plane.project).toList();
      if (_nearRing(p, ring, _onEdgeToleranceMeters)) return true;
      if (_insideRing(p, ring)) {
        inHole = true;
        break;
      }
    }
    if (!inHole) return true;
  }
  return false;
}

// ---------------------------------------------------------------------------
// The local plane on the WGS84 ellipsoid (M6)

/// WGS84's semi-major axis, in meters.
const wgs84SemiMajorAxis = 6378137.0;

/// WGS84's flattening.
const wgs84Flattening = 1 / 298.257223563;

typedef _XY = (double, double);

final class _Plane {
  _Plane._(this._latitude0E6, this._longitude0E6) {
    const e2 = wgs84Flattening * (2 - wgs84Flattening);
    final phi = _latitude0E6 / microdegreesPerDegree * math.pi / 180;
    final sin = math.sin(phi);
    final w = 1 - e2 * sin * sin;
    final meridian = wgs84SemiMajorAxis * (1 - e2) / (w * math.sqrt(w));
    final primeVertical = wgs84SemiMajorAxis / math.sqrt(w);
    const radiansPerMicrodegree = math.pi / 180 / microdegreesPerDegree;
    _metersPerMicroX = primeVertical * math.cos(phi) * radiansPerMicrodegree;
    _metersPerMicroY = meridian * radiansPerMicrodegree;
  }

  /// The plane at the middle of [points]' latitudes and longitudes.
  factory _Plane.over(Iterable<GeoPoint> points) {
    final bounds = GeoBounds.around(points);
    return _Plane._(
      (bounds.southWest.latitudeE6 + bounds.northEast.latitudeE6) / 2,
      (bounds.southWest.longitudeE6 + bounds.northEast.longitudeE6) / 2,
    );
  }

  /// The plane centered on [point].
  factory _Plane.at(GeoPoint point) =>
      _Plane._(point.latitudeE6.toDouble(), point.longitudeE6.toDouble());

  final double _latitude0E6;
  final double _longitude0E6;
  late final double _metersPerMicroX;
  late final double _metersPerMicroY;

  _XY project(GeoPoint point) => (
    (point.longitudeE6 - _longitude0E6) * _metersPerMicroX,
    (point.latitudeE6 - _latitude0E6) * _metersPerMicroY,
  );

  GeoPoint unproject(double x, double y) => GeoPoint(
    (_latitude0E6 + y / _metersPerMicroY) / microdegreesPerDegree,
    (_longitude0E6 + x / _metersPerMicroX) / microdegreesPerDegree,
  );

  /// [unproject], or null when the point falls outside the latitude and
  /// longitude ranges (or isn't a number), where [GeoPoint] would throw
  /// (D03-110).
  GeoPoint? tryUnproject(double x, double y) {
    final latitude =
        (_latitude0E6 + y / _metersPerMicroY) / microdegreesPerDegree;
    final longitude =
        (_longitude0E6 + x / _metersPerMicroX) / microdegreesPerDegree;
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      return null;
    }
    return GeoPoint(latitude, longitude);
  }
}

/// The shoelace sum: positive for counter-clockwise, in square meters.
double _signedArea(List<_XY> ring) {
  var sum = 0.0;
  for (var i = 0; i < ring.length; i++) {
    final (x0, y0) = ring[i];
    final (x1, y1) = ring[(i + 1) % ring.length];
    sum += x0 * y1 - x1 * y0;
  }
  return sum / 2;
}

/// The convex hull of [points], counter-clockwise (Andrew's monotone chain).
List<_XY> _convexHull(List<_XY> points) {
  final sorted = [
    ...points,
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  if (sorted.length < 3) return sorted;
  final hull = <_XY>[];
  for (final pass in [sorted, sorted.reversed.toList()]) {
    final start = hull.length;
    for (final point in pass) {
      while (hull.length >= start + 2 &&
          _cross(hull[hull.length - 2], hull.last, point) <= 0) {
        hull.removeLast();
      }
      hull.add(point);
    }
    hull.removeLast();
  }
  return hull;
}

double _cross(_XY o, _XY a, _XY b) =>
    (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);

double _distanceToSegment(_XY p, _XY a, _XY b) {
  final dx = b.$1 - a.$1;
  final dy = b.$2 - a.$2;
  final lengthSquared = dx * dx + dy * dy;
  var t = lengthSquared == 0
      ? 0.0
      : ((p.$1 - a.$1) * dx + (p.$2 - a.$2) * dy) / lengthSquared;
  t = t.clamp(0.0, 1.0);
  final x = a.$1 + t * dx - p.$1;
  final y = a.$2 + t * dy - p.$2;
  return math.sqrt(x * x + y * y);
}

/// Whether two edges cross or touch: a proper crossing, or an end of one
/// within the tolerance of the other.
bool _segmentsTouch(_XY a, _XY b, _XY c, _XY d, double tolerance) {
  if (_distanceToSegment(c, a, b) <= tolerance ||
      _distanceToSegment(d, a, b) <= tolerance ||
      _distanceToSegment(a, c, d) <= tolerance ||
      _distanceToSegment(b, c, d) <= tolerance) {
    return true;
  }
  final o1 = _cross(a, b, c) > 0;
  final o2 = _cross(a, b, d) > 0;
  final o3 = _cross(c, d, a) > 0;
  final o4 = _cross(c, d, b) > 0;
  return o1 != o2 && o3 != o4;
}

/// Whether any two edges of the closed [ring] cross or touch, other than
/// neighboring edges at their shared point (S03-6 AC4).
bool _edgesCrossOrTouch(List<_XY> ring) {
  final n = ring.length;
  const tolerance = _touchToleranceMeters;
  // Neighboring edges (p[i-1], p[i]) and (p[i], p[i+1]) may meet only at
  // p[i]: either far end lying on the other edge is an overlap.
  for (var i = 0; i < n; i++) {
    final previous = ring[(i - 1 + n) % n];
    final shared = ring[i];
    final next = ring[(i + 1) % n];
    if (_distanceToSegment(next, previous, shared) <= tolerance ||
        _distanceToSegment(previous, shared, next) <= tolerance) {
      return true;
    }
  }
  if (n < 4) return false;
  // Each edge's box, widened by the tolerance, to skip pairs far apart.
  final boxes = [
    for (var i = 0; i < n; i++) _box(ring[i], ring[(i + 1) % n], tolerance),
  ];
  for (var i = 0; i < n; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % n];
    final boxA = boxes[i];
    for (var j = i + 2; j < n; j++) {
      if (i == 0 && j == n - 1) continue; // Neighbors across the start.
      final boxB = boxes[j];
      if (boxA.$1 > boxB.$3 ||
          boxB.$1 > boxA.$3 ||
          boxA.$2 > boxB.$4 ||
          boxB.$2 > boxA.$4) {
        continue;
      }
      if (_segmentsTouch(a, b, ring[j], ring[(j + 1) % n], tolerance)) {
        return true;
      }
    }
  }
  return false;
}

(double, double, double, double) _box(_XY a, _XY b, double margin) => (
  math.min(a.$1, b.$1) - margin,
  math.min(a.$2, b.$2) - margin,
  math.max(a.$1, b.$1) + margin,
  math.max(a.$2, b.$2) + margin,
);

bool _nearRing(_XY p, List<_XY> ring, double tolerance) {
  for (var i = 0; i < ring.length; i++) {
    if (_distanceToSegment(p, ring[i], ring[(i + 1) % ring.length]) <=
        tolerance) {
      return true;
    }
  }
  return false;
}

/// Ray casting (even–odd) for the closed [ring].
bool _insideRing(_XY p, List<_XY> ring) {
  var inside = false;
  final (px, py) = p;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final (xi, yi) = ring[i];
    final (xj, yj) = ring[j];
    if ((yi > py) != (yj > py) && px < (xj - xi) * (py - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}
