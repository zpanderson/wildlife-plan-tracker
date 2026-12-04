// S04-28: the point limit leaves areaProblem (AC1), a part whose holes
// leave it no area is "Can't be measured" (AC2), and a part whose edges
// cross is ranked by its lobes (AC3).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A circle-like ring of [count] distinct points, about 1 km across.
List<GeoPoint> circle(int count) => [
  for (var i = 0; i < count; i++)
    p(
      30 + 0.005 * math.cos(2 * math.pi * i / count),
      -98 + 0.005 * math.sin(2 * math.pi * i / count),
    ),
];

/// A box from [south] to [north] and [west] to [east], counter-clockwise.
List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// Degrees of latitude and of longitude (at 30° N) in [meters], near enough
/// for sizes checked to a few percent.
double latDegrees(double meters) => meters / 110852;
double lngDegrees(double meters) => meters / 96486;

/// A square [side] meters across with its south-west corner at
/// [lat], [lng].
List<GeoPoint> square(double lat, double lng, double side) =>
    box(lat, lat + latDegrees(side), lng, lng + lngDegrees(side));

/// A symmetric bow-tie on a square [side] meters across: its two lobes are
/// each a quarter of the square.
List<GeoPoint> bowTie(double lat, double lng, double side) {
  final north = lat + latDegrees(side);
  final east = lng + lngDegrees(side);
  return [p(lat, lng), p(north, east), p(north, lng), p(lat, east)];
}

MapFeatureInfo areaFeature(AreaGeometry area) => MapFeatureInfo(
  id: 'f1',
  type: MapFeatureType.foodPlot,
  name: 'Plot 1',
  geometry: area,
);

void main() {
  group('S04-28 AC1: the point limit leaves areaProblem', () {
    test('S04-28 AC1: an area over the limit has no problem from areaProblem '
        'and is measured, but validateArea gives an error', () {
      final ring = circle(maxShapePoints + 100);
      final area = AreaGeometry.ring(ring);
      expect(areaProblem(area), isNull);
      expect(areaAcres(area), isNotNull);
      // About a 1 km circle: π × 555 m × 482 m is about 207 acres.
      expect(areaAcres(area), closeTo(207, 5));
      expect(
        featureMeasure(areaFeature(area)).text,
        acresLabel(areaAcres(area)),
      );
      expect(featureMeasure(areaFeature(area)).problem, isNull);
      expect(
        validateArea(ring),
        'A shape can have up to 2,000 points. This one has 2,100.',
      );
    });

    test('S04-28 AC1: areaPointCountProblem counts every ring of every '
        'part, as the limit did', () {
      expect(areaPointCountProblem(AreaGeometry.ring(circle(2000))), isNull);
      final area = AreaGeometry([
        AreaPart(circle(1995), holes: [circle(400).sublist(0, 3)]),
        AreaPart(box(31, 31.01, -98, -97.99)),
      ]);
      // 1,995 + 3 (the hole) + 4 points.
      expect(
        areaPointCountProblem(area),
        'A shape can have up to 2,000 points. This one has 2,002.',
      );
      final over = AreaGeometry([
        AreaPart(circle(1500)),
        AreaPart([
          for (final point in circle(600))
            p(point.latitude + 0.1, point.longitude),
        ]),
      ]);
      expect(
        areaPointCountProblem(over),
        'A shape can have up to 2,000 points. This one has 2,100.',
      );
      expect(areaProblem(over), isNull);
    });

    test('S04-28 AC1: the shape checks stay in areaProblem', () {
      expect(
        areaProblem(AreaGeometry.ring(box(30, 30.01, -98, -97.99))),
        isNull,
      );
      expect(
        areaProblem(
          AreaGeometry.ring([
            p(30.00, -98.00),
            p(30.01, -97.99),
            p(30.01, -98.00),
            p(30.00, -97.99),
          ]),
        ),
        areaEdgesCrossMessage,
      );
      expect(
        areaProblem(
          AreaGeometry([
            AreaPart([p(30, -98), p(30.01, -98), p(30.02, -98)]),
          ]),
        ),
        areaInALineMessage,
      );
    });

    test('S04-28 AC1: the limit still blocks in validateLine and the drawing '
        'tools', () {
      expect(
        validateLine(circle(2001)),
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      final area = Drawing(DrawingTarget.area, points: circle(2001)).finish();
      expect(area.geometry, isNull);
      expect(
        area.drawing!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      final line = Drawing(DrawingTarget.line, points: circle(2001)).finish();
      expect(line.geometry, isNull);
      expect(
        line.drawing!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );

      // "Edit shape" on a stored area over the limit starts with the
      // message, as before, and Save is refused.
      final edit = ShapeEdit.area(AreaGeometry.ring(circle(2001)));
      expect(
        edit.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      final saved = edit.save();
      expect(saved.geometry, isNull);
      expect(
        saved.edit!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
    });
  });

  group("S04-28 AC2: a part with no area left is \"Can't be measured\"", () {
    final outer = box(30, 30.001, -98, -97.999);

    test('S04-28 AC2: a hole outside its part', () {
      final area = AreaGeometry([
        AreaPart(outer, holes: [box(30.1, 30.11, -98, -97.99)]),
      ]);
      expect(areaAcres(area), isNull);
      expect(acresLabel(areaAcres(area)), "Can't be measured");
      final measure = featureMeasure(areaFeature(area));
      expect(measure.text, "Can't be measured");
    });

    test('S04-28 AC2: a hole larger than its part, or the same as it', () {
      for (final hole in [box(29.99, 30.01, -98.01, -97.99), outer]) {
        final area = AreaGeometry([
          AreaPart(outer, holes: [hole]),
        ]);
        expect(areaAcres(area), isNull, reason: '$hole');
        expect(featureMeasure(areaFeature(area)).text, "Can't be measured");
      }
    });

    test('S04-28 AC2: one such part makes the whole shape "Can\'t be '
        'measured", though the other parts are fine', () {
      final area = AreaGeometry([
        AreaPart(box(31, 31.01, -98, -97.99)),
        AreaPart(outer, holes: [box(30.1, 30.11, -98, -97.99)]),
      ]);
      expect(areaAcres(area), isNull);
    });

    test('S04-28 AC2: the boundary offers no acres to copy', () {
      final area = AreaGeometry([
        AreaPart(outer, holes: [box(30.1, 30.11, -98, -97.99)]),
      ]);
      expect(
        boundaryAcresOffer(
          boundaryAcres: areaAcres(area),
          totalAcres: 100,
          wildlifeAcres: null,
        ),
        isA<NoAcresOffer>(),
      );
    });

    test('S04-28 AC2: a real area under 0.1 acres still shows "<0.1 acres", '
        'and a hole inside its part is taken off as before', () {
      // 10 m by 10 m: 100 m², about 0.025 acres.
      final tiny = AreaGeometry.ring(square(30, -98, 10));
      expect(areaAcres(tiny), closeTo(100 / squareMetersPerAcre, 0.002));
      expect(acresLabel(areaAcres(tiny)), '<0.1 acres');
      expect(featureMeasure(areaFeature(tiny)).text, '<0.1 acres');

      final withHole = AreaGeometry([
        AreaPart(
          box(30, 30.01, -98, -97.99),
          holes: [box(30.004, 30.006, -97.996, -97.994)],
        ),
      ]);
      final whole = areaAcres(AreaGeometry.ring(box(30, 30.01, -98, -97.99)))!;
      final hole = areaAcres(
        AreaGeometry.ring(box(30.004, 30.006, -97.996, -97.994)),
      )!;
      expect(areaAcres(withHole), closeTo(whole - hole, 0.1));
      expect(unvalidatedAcres(withHole), areaAcres(withHole));
    });
  });

  group('S04-28 AC3: a part whose edges cross is ranked by its lobes', () {
    test('S04-28 AC3: a symmetric bow-tie of two 1 ha lobes measures about '
        '2 ha, not 0', () {
      // A 200 m square: each lobe is a quarter, 10,000 m².
      final part = AreaPart(bowTie(30, -98, 200));
      expect(partSquareMeters(part), closeTo(20000, 400));
    });

    test("S04-28 AC3: S03-14 AC11's largest part is the bow-tie over a valid "
        'part of 0.5 ha', () {
      final tie = AreaPart(bowTie(30, -98, 200));
      // About 70.7 m across: 5,000 m².
      final valid = AreaPart(square(30.01, -98, 70.71));
      expect(partSquareMeters(valid), closeTo(5000, 100));
      expect(partSquareMeters(tie), greaterThan(partSquareMeters(valid)));
      for (final parts in [
        [valid, tie],
        [tie, valid],
      ]) {
        final location = featureLocation(AreaGeometry(parts))!;
        expect(
          containsPoint(AreaGeometry([valid]), location),
          isFalse,
          reason: 'the bow-tie is the larger part',
        );
        expect(
          lengthMeters(LineGeometry([location, p(30, -98)])),
          lessThan(300),
          reason: "at the bow-tie's location",
        );
      }
    });

    test('S04-28 AC3: such a part still shows "Can\'t be measured" (D16)', () {
      final area = AreaGeometry([AreaPart(bowTie(30, -98, 200))]);
      expect(areaProblem(area), areaEdgesCrossMessage);
      expect(areaAcres(area), isNull);
      final measure = featureMeasure(areaFeature(area));
      expect(measure.text, "Can't be measured");
      expect(measure.problem, areaEdgesCrossMessage);
    });

    test('S04-28 AC3: lobes of different sizes each count', () {
      // A bow-tie whose crossing is off center: the lobes' absolute sum is
      // more than the shoelace sum's difference of the two.
      final lopsided = AreaPart([
        p(30.00, -98.00),
        p(30.02, -97.99),
        p(30.00, -97.99),
        p(30.01, -98.00),
      ]);
      final size = partSquareMeters(lopsided);
      expect(size.isFinite, isTrue);
      // Its lobes, cut at the crossing (30.006667, -97.996667): a triangle
      // on the east edge, 0.02° long and 0.0066667° deep, and one on the
      // west edge, 0.01° long and 0.0033333° deep.
      const degree2 = 110852 * 96486;
      const lobes = (0.02 * 0.0066667 / 2 + 0.01 * 0.0033333 / 2) * degree2;
      expect(size, closeTo(lobes, lobes * 0.01));
    });

    test('S04-28 AC3: a ring through the same point twice is cut there into '
        'its two loops', () {
      // Two 0.001° squares that meet at one corner, walked as one ring.
      final part = AreaPart([
        p(30.000, -98.000),
        p(30.000, -97.999),
        p(30.001, -97.999),
        p(30.001, -97.998),
        p(30.002, -97.998),
        p(30.002, -97.999),
        p(30.001, -97.999),
        p(30.001, -98.000),
      ]);
      final one = partSquareMeters(
        AreaPart(box(30.000, 30.001, -98.000, -97.999)),
      );
      expect(partSquareMeters(part), closeTo(2 * one, one * 0.01));
    });

    test('S04-28 AC3: a star whose edges cross many times never throws and '
        'is finite and at least its outline', () {
      // A five-pointed star drawn as {5/2}.
      final star = AreaPart([
        for (var i = 0; i < 5; i++)
          p(
            30 + 0.01 * math.cos(math.pi / 2 + 4 * math.pi * i / 5),
            -98 + 0.01 * math.sin(math.pi / 2 + 4 * math.pi * i / 5),
          ),
      ]);
      final size = partSquareMeters(star);
      expect(size.isFinite, isTrue);
      expect(size, greaterThan(0));
    });

    test('S04-28 AC3: simple parts measure as before', () {
      for (final area in [
        AreaGeometry.ring(box(30, 30.01, -98, -97.99)),
        AreaGeometry.ring(circle(500)),
        // An L shape (concave).
        AreaGeometry.ring([
          p(30.00, -98.00),
          p(30.00, -97.98),
          p(30.01, -97.98),
          p(30.01, -97.99),
          p(30.02, -97.99),
          p(30.02, -98.00),
        ]),
        AreaGeometry([
          AreaPart(
            box(30, 30.01, -98, -97.99),
            holes: [box(30.004, 30.006, -97.996, -97.994)],
          ),
        ]),
      ]) {
        final part = area.parts.single;
        expect(
          partSquareMeters(part),
          closeTo(areaAcres(area)! * squareMetersPerAcre, 1e-6),
        );
      }
    });
  });
}
