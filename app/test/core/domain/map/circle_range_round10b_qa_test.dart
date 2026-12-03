// QA round 10b, D03-110 re-check (S03-6 AC7's circle tool): a circle that
// would reach past 180° longitude or a pole gives the out-of-range message
// and never throws; a circle just inside the ranges still gives its 64
// points, which the other rules then read without throwing.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

const _outOfRange =
    "The circle can't reach past 180° longitude or a pole. "
    'Draw a smaller circle.';

/// The result is either 64 valid points or a message: never both, never
/// neither, never a throw.
void _expectWellFormed(ShapeToolResult result, String reason) {
  final points = result.points;
  if (points == null) {
    expect(result.error, isNotNull, reason: reason);
    expect(
      [_outOfRange, circleEdgeMessage],
      contains(result.error),
      reason: reason,
    );
    return;
  }
  expect(result.error, isNull, reason: reason);
  expect(points, hasLength(circlePointCount), reason: reason);
  for (final point in points) {
    expect(point.latitude.abs(), lessThanOrEqualTo(90), reason: reason);
    expect(point.longitude.abs(), lessThanOrEqualTo(180), reason: reason);
  }
  // The other rules read it without throwing.
  final area = AreaGeometry.ring(points);
  validateArea(points);
  areaProblem(area);
  areaAcres(area);
  centroid(area);
}

void main() {
  group('QA S03-6 AC7 (D03-110): circles near 180° and the poles', () {
    test('QA S03-6 AC7 (D03-110): circles crossing 180° from either side, or '
        'centered on it, give the message', () {
      for (final (center, edge) in [
        // East side passes +180.
        (p(30, 179.9995), p(30, 179.9985)),
        (p(0, 179.99999), p(0, 179.9999)),
        (p(-45, 179.9), p(-45, 179.75)),
        // West side passes -180.
        (p(30, -179.9995), p(30, -179.9985)),
        (p(-60, -179.99), p(-60, -179.975)),
        // Centered on the line itself.
        (p(10, 180), p(10, 179.999)),
        (p(10, -180), p(10, -179.999)),
        // An edge tapped across the line: the plane measures the long way
        // round, so the circle is far too big.
        (p(30, 179.9999), p(30, -179.9999)),
      ]) {
        final result = circleToPolygon(center, edge);
        expect(result.points, isNull, reason: '$center $edge');
        expect(result.error, _outOfRange, reason: '$center $edge');
      }
    });

    test('QA S03-6 AC7 (D03-110): circles crossing or on a pole give the '
        'message', () {
      for (final (center, edge) in [
        (p(89.9995, 0), p(89.9985, 0)),
        (p(-89.9995, 0), p(-89.9985, 0)),
        (p(90, 0), p(89.999, 0)),
        (p(-90, 45), p(-89.999, 45)),
        (p(89.999999, 120), p(89.99, 120)),
        // Well inside the latitude range, but near the pole a few meters
        // east are many degrees of longitude: past 180.
        (p(89.9999, 179), p(89.9998, 179)),
      ]) {
        final result = circleToPolygon(center, edge);
        expect(result.points, isNull, reason: '$center $edge');
        expect(result.error, _outOfRange, reason: '$center $edge');
      }
    });

    test('QA S03-6 AC7 (D03-110): circles just inside 180° or near a pole '
        'still give 64 valid points', () {
      for (final (center, edge) in [
        (p(30, 179.998), p(30, 179.9985)),
        (p(30, -179.998), p(30, -179.9985)),
        (p(0, 179.99), p(0, 179.991)),
        (p(89.99, 0), p(89.9905, 0)),
        (p(-89.99, 0), p(-89.9905, 0)),
        // A Texas circle is unchanged: 100 m at 30.5°N.
        (p(30.5, -98.5), p(30.5009, -98.5)),
      ]) {
        final result = circleToPolygon(center, edge);
        expect(result.error, isNull, reason: '$center $edge');
        _expectWellFormed(result, '$center $edge');
      }
    });

    test('QA S03-6 AC7 (D03-110): under 1 m keeps its own message, also at '
        'the pole and on 180°', () {
      for (final (center, edge) in [
        (p(90, 0), p(90, 0)),
        (p(90, 0), p(90, 90)),
        (p(0, 180), p(0, 180)),
        (p(30, 179.9999995), p(30, 179.9999995)),
      ]) {
        final result = circleToPolygon(center, edge);
        expect(result.points, isNull, reason: '$center $edge');
        expect(result.error, isNotNull, reason: '$center $edge');
      }
      expect(circleToPolygon(p(0, 180), p(0, 180)).error, circleEdgeMessage);
    });

    test('QA S03-6 AC7 (D03-110): 20,000 random circles over the whole globe, '
        'with edges near the center, far away and at the range ends, never '
        'throw and always give points or a message', () {
      final random = math.Random(110);
      double lat() => random.nextDouble() * 180 - 90;
      double lng() => random.nextDouble() * 360 - 180;
      final ends = [-90.0, 90.0];
      final lngEnds = [-180.0, 180.0];
      for (var i = 0; i < 20000; i++) {
        final GeoPoint center;
        final GeoPoint edge;
        switch (i % 4) {
          case 0:
            center = p(lat(), lng());
            edge = p(lat(), lng());
          case 1:
            center = p(lat(), lng());
            final dLat = (random.nextDouble() - 0.5) * 0.02;
            final dLng = (random.nextDouble() - 0.5) * 0.02;
            edge = p(
              (center.latitude + dLat).clamp(-90, 90),
              (center.longitude + dLng).clamp(-180, 180),
            );
          case 2:
            center = p(
              ends[random.nextInt(2)] * (1 - random.nextDouble() * 1e-4),
              lng(),
            );
            edge = p(
              (center.latitude + (random.nextDouble() - 0.5) * 0.01).clamp(
                -90,
                90,
              ),
              lng(),
            );
          default:
            center = p(
              lat(),
              lngEnds[random.nextInt(2)] * (1 - random.nextDouble() * 1e-5),
            );
            edge = p(
              (center.latitude + (random.nextDouble() - 0.5) * 0.002).clamp(
                -90,
                90,
              ),
              center.longitude,
            );
        }
        final ShapeToolResult result;
        try {
          result = circleToPolygon(center, edge);
        } on Object catch (error) {
          fail('circleToPolygon($center, $edge) threw $error');
        }
        _expectWellFormed(result, '$center $edge');
      }
    });

    test('QA S03-6 AC6 (D03-110): the rectangle tool at the range ends gives '
        'its points or its message, never a throw', () {
      for (final (a, b) in [
        (p(90, 180), p(-90, -180)),
        (p(89.999999, 179.999999), p(89.999998, 179.999998)),
        (p(-90, 0), p(90, 0)),
        (p(10, 180), p(11, -180)),
      ]) {
        final result = rectangleFromCorners(a, b);
        expect(
          (result.points == null) != (result.error == null),
          isTrue,
          reason: '$a $b',
        );
      }
    });
  });
}
