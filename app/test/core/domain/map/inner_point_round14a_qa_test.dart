// QA round 14a: S03-29 AC16 and AC17 probes. Concave and multi-part
// boundaries keep the point inside; a line through a vertex; the same area
// with its ring started elsewhere; equal parts; stored texts that can't be
// read never throw (D16).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';

import 'geometry_test.dart' show box, p, rectangle, uShape;

/// An L shape whose centroid is in the missing corner.
final lShape = [
  p(30.000, -98.000),
  p(30.000, -97.990),
  p(30.002, -97.990),
  p(30.002, -97.998),
  p(30.010, -97.998),
  p(30.010, -98.000),
];

/// A chevron pointing west, whose centroid is its inner notch's vertex:
/// the line through the centroid's latitude passes through two vertices.
final chevron = [
  p(30.004, -98.000),
  p(30.002, -98.004),
  p(30.000, -98.000),
  p(30.002, -98.002),
];

void expectInside(AreaGeometry area, GeoPoint? point) {
  expect(point, isNotNull);
  expect(containsPoint(area, point!), isTrue, reason: '$point');
  expect(
    point,
    GeoPoint.fromMicrodegrees(point.latitudeE6, point.longitudeE6),
    reason: 'rounded to 6 decimal places',
  );
}

void main() {
  group('QA S03-29 AC16: areaInnerPoint, concave and multi-part', () {
    test('QA S03-29 AC16: an L shape whose centroid is outside gives a point '
        'inside', () {
      final area = AreaGeometry.ring(lShape);
      expect(containsPoint(area, centroid(area)!), isFalse);
      expectInside(area, areaInnerPoint(area));
    });

    test('QA S03-29 AC16: a chevron, whose centroid sits on its notch and '
        'whose centroid line runs through two vertices, gives a point '
        'inside', () {
      final area = AreaGeometry.ring(chevron);
      expectInside(area, areaInnerPoint(area));
    });

    test('QA S03-29 AC16: two parts, where the larger is the U shape: the '
        "point is in the U's west arm, not in the smaller part", () {
      final smaller = AreaPart(box(30.100, 30.101, -97.900, -97.899));
      final area = AreaGeometry([smaller, AreaPart(uShape)]);
      final point = areaInnerPoint(area)!;
      expect(point, areaInnerPoint(AreaGeometry.ring(uShape)));
      expect(containsPoint(AreaGeometry.ring(uShape), point), isTrue);
      expect(point.longitude, -97.9985);
    });

    test('QA S03-29 AC16: a larger part whose edges cross (S03-6 AC4) is '
        'passed over for a smaller part that can be measured', () {
      final bowTie = AreaPart([
        p(30, -98),
        p(30.05, -97.95),
        p(30, -97.95),
        p(30.05, -98),
      ]);
      final small = AreaPart(box(30.100, 30.101, -97.900, -97.899));
      final point = areaInnerPoint(AreaGeometry([bowTie, small]));
      expectInside(AreaGeometry([small]), point);
    });

    test('QA S03-29 AC16: two equal parts give the first part, every time', () {
      final west = AreaPart(box(30.000, 30.002, -98.010, -98.008));
      final east = AreaPart(box(30.000, 30.002, -97.910, -97.908));
      final point = areaInnerPoint(AreaGeometry([west, east]))!;
      expect(point, p(30.001, -98.009));
      for (var i = 0; i < 3; i++) {
        expect(areaInnerPoint(AreaGeometry([west, east])), point);
      }
    });

    test('QA S03-29 AC16: the same U shape with its ring started at another '
        'vertex gives the same point', () {
      final first = areaInnerPoint(AreaGeometry.ring(uShape));
      for (var start = 1; start < uShape.length; start++) {
        final rotated = [...uShape.skip(start), ...uShape.take(start)];
        expect(
          areaInnerPoint(AreaGeometry.ring(rotated)),
          first,
          reason: 'start $start',
        );
      }
    });

    test('QA S03-29 AC16: a long thin strip (about 11 m wide) gives a point '
        'inside it', () {
      final strip = AreaGeometry.ring(box(30.0, 30.0001, -98.02, -97.98));
      expectInside(strip, areaInnerPoint(strip));
    });
  });

  group('QA S03-29 AC17: propertyMapPoint never throws (D16)', () {
    final boundaryText = toGeoJson(AreaGeometry.ring(rectangle));

    for (final (name, text) in [
      ('an empty text', ''),
      ('text that is not JSON', 'not json'),
      ('JSON null', 'null'),
      ('a point out of range', '{"type":"Point","coordinates":[-200,95]}'),
      ('a point with one coordinate', '{"type":"Point","coordinates":[-98]}'),
      (
        'a point with text coordinates',
        '{"type":"Point","coordinates":["a","b"]}',
      ),
      ('a line', '{"type":"LineString","coordinates":[[-98,30],[-97.9,30.1]]}'),
    ]) {
      test('QA S03-29 AC17: a placed point that is $name gives no point and '
          'a reason, with no boundary', () {
        final reading = propertyMapPoint(
          boundary: null,
          mapPoint: text,
          addressPoint: null,
        );
        expect(reading.point, isNull);
        expect(reading.source, isNull);
        expect(reading.reason, isNotNull);
      });

      test('QA S03-29 AC17: a placed point that is $name is ignored when the '
          'boundary gives the point', () {
        final reading = propertyMapPoint(
          boundary: boundaryText,
          mapPoint: text,
          addressPoint: null,
        );
        expect(reading, PropertyMapPoint.fromBoundary(p(30.005, -97.995)));
      });
    }

    test('QA S03-29 AC17: a boundary that is a Point, a LineString or empty '
        'text falls through to the placed point', () {
      final placed = toGeoJson(PointGeometry(p(30.75102, -98.67541)));
      for (final boundary in [
        '{"type":"Point","coordinates":[-98,30]}',
        '{"type":"LineString","coordinates":[[-98,30],[-97.9,30.1]]}',
        '',
        '{}',
      ]) {
        expect(
          propertyMapPoint(
            boundary: boundary,
            mapPoint: placed,
            addressPoint: null,
          ),
          PropertyMapPoint.placed(p(30.75102, -98.67541)),
          reason: boundary,
        );
      }
    });

    test('QA S03-29 AC17: a placed point with a third (altitude) coordinate '
        'is read or listed, never thrown', () {
      final reading = propertyMapPoint(
        boundary: null,
        mapPoint: '{"type":"Point","coordinates":[-98.5,30.5,250]}',
        addressPoint: null,
      );
      expect(reading.point != null || reading.reason != null, isTrue);
    });
  });
}
