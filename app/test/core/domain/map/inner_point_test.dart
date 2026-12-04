import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';

import 'geometry_test.dart' show box, hole, p, rectangle, uShape;

void main() {
  group('S03-29 AC16: areaInnerPoint', () {
    test("S03-29 AC16: S03-6 AC5's rectangle gives its centroid", () {
      final area = AreaGeometry.ring(rectangle);
      final point = areaInnerPoint(area);
      expect(point, centroid(area));
      expect(point, p(30.005, -97.995));
      expect(containsPoint(area, point!), isTrue);
    });

    test('S03-29 AC16: the U shape, whose centroid is in the notch, gives the '
        "middle of the west arm's stretch at the centroid's latitude", () {
      final area = AreaGeometry.ring(uShape);
      final center = centroid(area)!;
      expect(containsPoint(area, center), isFalse);
      final point = areaInnerPoint(area)!;
      expect(point.latitude, center.latitude);
      expect(point.latitude, closeTo(30.0044, 0.0001));
      expect(point.longitude, -97.9985);
      expect(containsPoint(area, point), isTrue);
    });

    test('S03-29 AC16: a tie between the arms goes to the western one, '
        'whichever way the ring is wound', () {
      final reversed = AreaGeometry.ring(uShape.reversed.toList());
      expect(areaInnerPoint(reversed)!.longitude, -97.9985);
    });

    test('S03-29 AC16: of several parts, a point in the largest by '
        "areaAcres: the rectangle's centroid", () {
      final area = AreaGeometry([
        AreaPart(box(30.00, 30.002, -97.98, -97.978)),
        AreaPart(rectangle),
      ]);
      expect(areaInnerPoint(area), p(30.005, -97.995));
    });

    test('S03-29 AC16: the rectangle with a hole round its centroid gives a '
        "point outside the hole: the west stretch's middle", () {
      final area = AreaGeometry([
        AreaPart(rectangle, holes: [hole]),
      ]);
      final point = areaInnerPoint(area)!;
      expect(point, p(30.005, -97.998));
      expect(containsPoint(area, point), isTrue);
    });

    test('S03-29 AC16: the same area always gives the same point, rounded to '
        '6 decimal places', () {
      final area = AreaGeometry.ring(uShape);
      final first = areaInnerPoint(area)!;
      for (var i = 0; i < 5; i++) {
        expect(areaInnerPoint(AreaGeometry.ring(uShape)), first);
      }
      expect(
        first,
        GeoPoint.fromMicrodegrees(first.latitudeE6, first.longitudeE6),
      );
    });

    test('S03-29 AC16: an area that fails S03-6 AC4 gives null', () {
      // In a line.
      expect(
        areaInnerPoint(
          AreaGeometry.ring([p(30, -98), p(30.001, -98), p(30.002, -98)]),
        ),
        isNull,
      );
      // A bow-tie: its edges cross.
      expect(
        areaInnerPoint(
          AreaGeometry.ring([
            p(30, -98),
            p(30.01, -97.99),
            p(30, -97.99),
            p(30.01, -98),
          ]),
        ),
        isNull,
      );
    });

    test('S03-29 AC16: a C shape opening west, whose centroid is in its '
        'mouth, gives a point inside', () {
      final area = AreaGeometry.ring([
        p(30.000, -98.000),
        p(30.000, -97.990),
        p(30.010, -97.990),
        p(30.010, -98.000),
        p(30.007, -98.000),
        p(30.007, -97.993),
        p(30.003, -97.993),
        p(30.003, -98.000),
      ]);
      final point = areaInnerPoint(area)!;
      expect(containsPoint(area, point), isTrue);
    });
  });

  group('S03-29 AC17: propertyMapPoint', () {
    final boundaryText = toGeoJson(AreaGeometry.ring(rectangle));
    final placedText = toGeoJson(PointGeometry(p(30.75102, -98.67541)));

    test('S03-29 AC17: a readable boundary gives its inner point, from the '
        'boundary, whether or not a point was placed', () {
      for (final placed in [null, placedText]) {
        final result = propertyMapPoint(
          boundary: boundaryText,
          mapPoint: placed,
          addressPoint: null,
        );
        expect(result.point, p(30.005, -97.995));
        expect(result.source, MapPointSource.boundary);
        expect(result.reason, isNull);
      }
    });

    test(
      'S03-29 AC17: with no boundary, a readable placed point, as placed',
      () {
        final result = propertyMapPoint(
          boundary: null,
          mapPoint: placedText,
          addressPoint: null,
        );
        expect(result, PropertyMapPoint.placed(p(30.75102, -98.67541)));
        expect(result.source, MapPointSource.placed);
      },
    );

    test('S03-29 AC17: neither gives no point and no reason', () {
      final result = propertyMapPoint(
        boundary: null,
        mapPoint: null,
        addressPoint: null,
      );
      expect(result.point, isNull);
      expect(result.source, isNull);
      expect(result.reason, isNull);
    });

    test("S03-29 AC17: a boundary that can't be read (D16) falls through to "
        'the placed point', () {
      for (final unreadable in [
        'not json',
        '{"type":"Curve","coordinates":[]}',
        toGeoJson(PointGeometry(p(30, -98))),
      ]) {
        final result = propertyMapPoint(
          boundary: unreadable,
          mapPoint: placedText,
          addressPoint: null,
        );
        expect(result.source, MapPointSource.placed, reason: unreadable);
        expect(result.point, p(30.75102, -98.67541));
      }
    });

    test('S03-29 AC17: a boundary with no inner point falls through to the '
        'placed point, or to none', () {
      final line = toGeoJson(
        AreaGeometry.ring([p(30, -98), p(30.001, -98), p(30.002, -98)]),
      );
      expect(
        propertyMapPoint(
          boundary: line,
          mapPoint: placedText,
          addressPoint: null,
        ).source,
        MapPointSource.placed,
      );
      expect(
        propertyMapPoint(
          boundary: line,
          mapPoint: null,
          addressPoint: null,
        ).point,
        isNull,
      );
    });

    test("S03-29 AC17: a placed point that can't be read gives no point and "
        'a reason, and its text is left as it was', () {
      for (final unreadable in [
        'not json',
        '{"type":"Point","coordinates":[-98,95]}',
        toGeoJson(AreaGeometry.ring(rectangle)),
      ]) {
        final copy = String.fromCharCodes(unreadable.codeUnits);
        final result = propertyMapPoint(
          boundary: null,
          mapPoint: unreadable,
          addressPoint: null,
        );
        expect(result.point, isNull, reason: unreadable);
        expect(result.source, isNull);
        expect(result.reason, isNotEmpty);
        expect(unreadable, copy);
      }
    });
  });
}
