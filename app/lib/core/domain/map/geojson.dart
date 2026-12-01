/// The map's wire format (D15, D16; S03-6 AC2): one written form for every
/// shape, and a reader that is tolerant of what other writers produce.
///
/// The written form: a GeoJSON geometry (RFC 7946) with the keys `type` then
/// `coordinates`; no spaces; longitude before latitude; numbers written from
/// whole millionths of a degree, with no exponent and no trailing zeros;
/// rings closed; outer rings counter-clockwise and holes clockwise; no
/// `bbox` and no third coordinate. An area of one part is a `Polygon`, of
/// several a `MultiPolygon`.
library;

import 'dart:convert';

import 'geo_point.dart';
import 'geometry.dart';

/// [geometry] in D15's written form. The same shape always gives the same
/// text, so writes and merges can compare it (D5).
String toGeoJson(Geometry geometry) {
  final buffer = StringBuffer();
  switch (geometry) {
    case PointGeometry(:final point):
      buffer.write('{"type":"Point","coordinates":');
      _writePosition(buffer, point);
    case LineGeometry(:final points):
      buffer.write('{"type":"LineString","coordinates":');
      _writePositions(buffer, points, close: false);
    case AreaGeometry(:final parts) when parts.length == 1:
      buffer.write('{"type":"Polygon","coordinates":');
      _writePart(buffer, parts.single);
    case AreaGeometry(:final parts):
      buffer.write('{"type":"MultiPolygon","coordinates":[');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) buffer.write(',');
        _writePart(buffer, parts[i]);
      }
      buffer.write(']');
  }
  buffer.write('}');
  return buffer.toString();
}

void _writePosition(StringBuffer buffer, GeoPoint point) {
  buffer
    ..write('[')
    ..write(formatDegrees(point.longitudeE6))
    ..write(',')
    ..write(formatDegrees(point.latitudeE6))
    ..write(']');
}

void _writePositions(
  StringBuffer buffer,
  List<GeoPoint> points, {
  required bool close,
}) {
  buffer.write('[');
  for (var i = 0; i < points.length; i++) {
    if (i > 0) buffer.write(',');
    _writePosition(buffer, points[i]);
  }
  if (close) {
    buffer.write(',');
    _writePosition(buffer, points.first);
  }
  buffer.write(']');
}

void _writePart(StringBuffer buffer, AreaPart part) {
  buffer.write('[');
  _writePositions(
    buffer,
    _wound(part.outer, counterClockwise: true),
    close: true,
  );
  for (final hole in part.holes) {
    buffer.write(',');
    _writePositions(buffer, _wound(hole, counterClockwise: false), close: true);
  }
  buffer.write(']');
}

/// [ring] in the given winding, keeping its first point. A ring with no
/// area keeps its order.
List<GeoPoint> _wound(List<GeoPoint> ring, {required bool counterClockwise}) {
  final first = ring.first;
  // Twice the signed area in square millionths of a degree, relative to the
  // first point so the products stay small; positive is counter-clockwise.
  var twiceArea = 0;
  for (var i = 0; i < ring.length; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % ring.length];
    final ax = a.longitudeE6 - first.longitudeE6;
    final ay = a.latitudeE6 - first.latitudeE6;
    final bx = b.longitudeE6 - first.longitudeE6;
    final by = b.latitudeE6 - first.latitudeE6;
    twiceArea += ax * by - bx * ay;
  }
  if (twiceArea == 0 || (twiceArea > 0) == counterClockwise) return ring;
  return [first, ...ring.skip(1).toList().reversed];
}

/// The shape in [text], read tolerantly (S03-6 AC2, D16): `Point`,
/// `LineString`, `Polygon` (holes included) and `MultiPolygon`, either
/// winding, with or without each ring's closing position, ignoring a third
/// coordinate, `bbox` and members it doesn't know. Coordinates are rounded
/// to 6 decimal places, so non-canonical text comes back canonical through
/// [toGeoJson].
///
/// Throws a [FormatException], and nothing else, for invalid JSON, an
/// unknown type, missing coordinates, a non-number, a latitude or longitude
/// out of range (such as a point written latitude first), a line of fewer
/// than 2 positions, or a ring of fewer than 3 once closed.
Geometry geometryFromGeoJson(String text) {
  final Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException catch (e) {
    throw FormatException('Not JSON: ${e.message}', text);
  }
  if (json is! Map<String, Object?>) {
    throw FormatException('A geometry must be a JSON object', text);
  }
  final type = json['type'];
  if (type is! String) {
    throw FormatException('A geometry needs a "type"', text);
  }
  if (!_types.contains(type)) {
    throw FormatException('Unknown geometry type "$type"', text);
  }
  if (!json.containsKey('coordinates')) {
    throw FormatException('A $type needs "coordinates"', text);
  }
  final coordinates = json['coordinates'];
  return switch (type) {
    'Point' => PointGeometry(_position(coordinates)),
    'LineString' => _line(coordinates),
    'Polygon' => AreaGeometry([_part(coordinates)]),
    'MultiPolygon' => AreaGeometry([
      for (final polygon in _list(coordinates, 'A MultiPolygon', min: 1))
        _part(polygon),
    ]),
    _ => throw FormatException('Unknown geometry type "$type"', text),
  };
}

const _types = {'Point', 'LineString', 'Polygon', 'MultiPolygon'};

/// A geometry read from stored text, or no geometry and the reason
/// (D16).
final class GeometryReading {
  const GeometryReading.readable(Geometry this.geometry) : reason = null;

  const GeometryReading.unreadable(String this.reason) : geometry = null;

  /// The shape, or null when this version can't read it.
  final Geometry? geometry;

  /// Why the shape couldn't be read, for logs; screens show
  /// [unreadableShapeLabel].
  final String? reason;

  bool get isReadable => geometry != null;
}

/// [text] read as [geometryFromGeoJson] reads it, but never throwing: a
/// shape this version can't read gives no geometry and a reason, so it is
/// listed and not drawn (D16).
GeometryReading readGeometry(String text) {
  try {
    return GeometryReading.readable(geometryFromGeoJson(text));
  } on FormatException catch (e) {
    return GeometryReading.unreadable(e.message);
  }
}

List<Object?> _list(Object? value, String what, {required int min}) {
  if (value is! List<Object?>) {
    throw FormatException('$what needs a list of coordinates');
  }
  if (value.length < min) {
    throw FormatException('$what needs at least $min positions or rings');
  }
  return value;
}

GeoPoint _position(Object? value) {
  if (value is! List<Object?> || value.length < 2) {
    throw const FormatException('A position needs a longitude and a latitude');
  }
  final longitude = _degrees(value[0], 180, 'longitude');
  final latitude = _degrees(value[1], 90, 'latitude');
  return GeoPoint(latitude, longitude);
}

double _degrees(Object? value, int limit, String name) {
  if (value is! num) throw FormatException('A $name must be a number');
  final degrees = value.toDouble();
  if (degrees.isNaN || degrees.isInfinite || degrees.abs() > limit) {
    throw FormatException('$value is not a valid $name');
  }
  return degrees;
}

LineGeometry _line(Object? coordinates) => LineGeometry([
  for (final position in _list(coordinates, 'A LineString', min: 2))
    _position(position),
]);

AreaPart _part(Object? coordinates) {
  final rings = [
    for (final ring in _list(coordinates, 'A Polygon', min: 1)) _ring(ring),
  ];
  return AreaPart(rings.first, holes: rings.skip(1));
}

List<GeoPoint> _ring(Object? value) {
  final points = [
    for (final position in _list(value, 'A ring', min: 1)) _position(position),
  ];
  // AreaPart drops the closing position itself.
  final closed = points.length > 1 && points.last == points.first;
  if (points.length - (closed ? 1 : 0) < 3) {
    throw const FormatException('A ring needs at least 3 positions');
  }
  return points;
}
