import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A rectangle from its south, north, west and east edges, counter-clockwise
/// from the south-west corner.
List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// S03-6 AC5's rectangle.
final rectangle = box(30, 30.01, -98, -97.99);

/// S03-6 AC14's U-shaped area.
final uShape = [
  p(30.000, -98.000),
  p(30.000, -97.990),
  p(30.010, -97.990),
  p(30.010, -97.993),
  p(30.003, -97.993),
  p(30.003, -97.997),
  p(30.010, -97.997),
  p(30.010, -98.000),
];

/// The second part of AC14's two-part boundary.
final secondPart = box(30, 30.01, -97.98, -97.97);

/// The hole of AC5 and AC14.
final hole = box(30.004, 30.006, -97.996, -97.994);

/// Reference values from the geodesic reference library, pyproj 3.8.0
/// (`Geod(ellps='WGS84')`, which wraps Karney's GeographicLib):
/// `polygon_area_perimeter` divided by 4,046.8564224 for areas, and
/// `line_length` for lengths, on 2026-12-01.
abstract final class Reference {
  static const rectangleAt30 = 264.2844376782944;
  static const triangle = 132.14884445835176;
  static const rectangleAt26 = 274.07393680098886;
  static const rectangleAt36 = 247.2005041134215;
  static const uShape = 190.28441569207257;
  static const twoParts = 528.5688753565888;
  static const withHole = 253.713060164847;
  static const northMeters = 1108.5252676742564;
  static const eastMeters = 964.8628022032983;
  static const routeMeters = 5111.060021899388;
}

/// Within 0.02% of [expected] (S03-6 AC5, AC16).
Matcher within2bp(double expected) => closeTo(expected, expected * 0.0002);

List<GeoPoint> manyPoints(int count) => [
  // A circle-like ring with [count] distinct points, about 1 km across.
  for (var i = 0; i < count; i++)
    p(
      30 + 0.005 * math.cos(2 * math.pi * i / count),
      -98 + 0.005 * math.sin(2 * math.pi * i / count),
    ),
];

void main() {
  group('S03-6 AC3: validateLine', () {
    test('S03-6 AC3: two points make a line', () {
      expect(validateLine([p(30, -98), p(30.01, -98)]), isNull);
    });

    test('S03-6 AC3: repeated consecutive points are dropped first, so fewer than 2 left is an error', () {
      expect(validateLine([]), 'A line needs at least 2 points.');
      expect(validateLine([p(30, -98)]), 'A line needs at least 2 points.');
      expect(
        validateLine([p(30, -98), p(30, -98), GeoPoint(30.0000001, -98)]),
        'A line needs at least 2 points.',
      );
      expect(
        cleanLinePoints([p(30, -98), p(30, -98), p(30.01, -98), p(30, -98)]),
        [p(30, -98), p(30.01, -98), p(30, -98)],
      );
    });

    test('S03-6 AC3: a line may cross itself, as a spotlight route does', () {
      expect(
        validateLine([
          p(30, -98),
          p(30.01, -97.99),
          p(30.01, -98),
          p(30, -97.99),
        ]),
        isNull,
      );
    });

    test(
      'S03-6 AC3: more than 2,000 points gives the limit with the count',
      () {
        expect(maxShapePoints, 2000);
        expect(validateLine(manyPoints(2000)), isNull);
        expect(
          validateLine(manyPoints(2001)),
          'A shape can have up to 2,000 points. This one has 2,001.',
        );
        expect(
          validateLine(manyPoints(2431)),
          'A shape can have up to 2,000 points. This one has 2,431.',
        );
      },
    );
  });

  group('S03-6 AC4: validateArea', () {
    test('S03-6 AC4: a square, a triangle and an L-shaped (concave) area are valid', () {
      expect(validateArea(rectangle), isNull);
      expect(validateArea([p(30, -98), p(30, -97.99), p(30.01, -98)]), isNull);
      expect(
        validateArea([
          p(30, -98),
          p(30, -97.99),
          p(30.003, -97.99),
          p(30.003, -97.997),
          p(30.01, -97.997),
          p(30.01, -98),
        ]),
        isNull,
      );
      expect(validateArea(uShape), isNull);
      expect(validateArea(rectangle.reversed.toList()), isNull);
    });

    test('S03-6 AC4: repeated consecutive points and a last point equal to the first are dropped', () {
      expect(
        validateArea([
          rectangle[0],
          rectangle[0],
          rectangle[1],
          rectangle[2],
          rectangle[2],
          rectangle[3],
          rectangle[0],
        ]),
        isNull,
      );
      expect(cleanRingPoints([...rectangle, rectangle.first]), rectangle);
      expect(
        validateArea([p(30, -98), p(30, -97.99), p(30, -98)]),
        'An area needs at least 3 points.',
      );
    });

    test('S03-6 AC4: more than 2,000 points gives AC3\'s message', () {
      expect(validateArea(manyPoints(2000)), isNull);
      expect(
        validateArea(manyPoints(2431)),
        'A shape can have up to 2,000 points. This one has 2,431.',
      );
      expect(
        validateArea([...manyPoints(2000), manyPoints(2000).first]),
        isNull,
        reason: 'the closing point is dropped before counting',
      );
    });

    test('S03-6 AC4: fewer than 3 points is an error', () {
      expect(validateArea([]), 'An area needs at least 3 points.');
      expect(
        validateArea([p(30, -98), p(30.01, -98)]),
        'An area needs at least 3 points.',
      );
    });

    test(
      'S03-6 AC4: points in a line, or under 1 square meter, are an error',
      () {
        expect(
          validateArea([p(30, -98), p(30.005, -98), p(30.01, -98)]),
          "An area's points can't all be in a line.",
        );
        expect(
          validateArea([p(30, -98), p(30.005, -97.995), p(30.01, -97.99)]),
          "An area's points can't all be in a line.",
        );
        // About 0.5 m²: 1 millionth of a degree (11 cm) by 100 (9.6 m).
        expect(
          validateArea([p(30, -98), p(30, -97.9999), p(30.000001, -98)]),
          "An area's points can't all be in a line.",
        );
        // About 1.07 m² (11 cm by 19.3 m) is enough.
        expect(
          validateArea([p(30, -98), p(30, -97.9998), p(30.000001, -98)]),
          isNull,
        );
      },
    );

    test('S03-6 AC4: the bow-tie\'s edges cross', () {
      expect(
        validateArea([
          p(30.00, -98.00),
          p(30.01, -97.99),
          p(30.01, -98.00),
          p(30.00, -97.99),
        ]),
        "The area's edges cross. Move a point so they don't.",
      );
    });

    test(
      'S03-6 AC4: a point lying on an edge that isn\'t its neighbor touches it',
      () {
        // D lies on the edge A–B: two triangles meeting at a point.
        expect(
          validateArea([
            p(30.00, -98.00),
            p(30.00, -97.99),
            p(30.01, -97.99),
            p(30.00, -97.995),
            p(30.01, -98.00),
          ]),
          "The area's edges cross. Move a point so they don't.",
        );
        // A vertex of the U's notch touching the far side.
        expect(
          validateArea([
            p(30.000, -98.000),
            p(30.000, -97.990),
            p(30.010, -97.990),
            p(30.010, -97.993),
            p(30.000, -97.995),
            p(30.010, -97.997),
            p(30.010, -98.000),
          ]),
          "The area's edges cross. Move a point so they don't.",
        );
      },
    );

    test(
      'S03-6 AC4: neighboring edges that fold back over each other touch',
      () {
        expect(
          validateArea([
            p(30, -98),
            p(30, -97.99),
            p(30.01, -97.99),
            p(30.01, -98),
            p(30.005, -98),
            p(30.008, -98),
          ]),
          "The area's edges cross. Move a point so they don't.",
        );
      },
    );

    test(
      'S03-6 AC4: the checks run in order: limit, count, line, crossing',
      () {
        final bowTie = [
          p(30.00, -98.00),
          p(30.01, -97.99),
          p(30.01, -98.00),
          p(30.00, -97.99),
        ];
        expect(validateArea(bowTie), contains('cross'));
        expect(
          validateArea([for (var i = 0; i < 2431; i++) p(30, -98 + i / 1e5)]),
          'A shape can have up to 2,000 points. This one has 2,431.',
        );
      },
    );
  });

  group('S03-6 AC4: areaProblem for stored areas (M11, O12)', () {
    test('S03-6 AC4: a valid area of any parts and holes has no problem', () {
      expect(areaProblem(AreaGeometry.ring(rectangle)), isNull);
      expect(
        areaProblem(
          AreaGeometry([
            AreaPart(rectangle, holes: [hole]),
            AreaPart(secondPart),
          ]),
        ),
        isNull,
      );
    });

    test('S03-6 AC4: a stored area that crosses gives the message and never throws', () {
      final bowTie = AreaGeometry.ring([
        p(30.00, -98.00),
        p(30.01, -97.99),
        p(30.01, -98.00),
        p(30.00, -97.99),
      ]);
      expect(
        areaProblem(bowTie),
        "The area's edges cross. Move a point so they don't.",
      );
    });

    test('S03-6 AC4: each ring is checked: a second part, or a hole', () {
      expect(
        areaProblem(
          AreaGeometry([
            AreaPart(rectangle),
            AreaPart([p(30, -97.98), p(30, -97.97), p(30, -97.975)]),
          ]),
        ),
        "An area's points can't all be in a line.",
      );
      expect(
        areaProblem(
          AreaGeometry([
            AreaPart(
              rectangle,
              holes: [
                [
                  p(30.004, -97.996),
                  p(30.006, -97.994),
                  p(30.006, -97.996),
                  p(30.004, -97.994),
                ],
              ],
            ),
          ]),
        ),
        "The area's edges cross. Move a point so they don't.",
      );
      expect(
        areaProblem(
          AreaGeometry([
            AreaPart([p(30, -98), p(30, -98), p(30.01, -98)]),
          ]),
        ),
        'An area needs at least 3 points.',
      );
    });

    // Updated on 2026-12-04 by S04-28 AC1 (observation 142): areaProblem
    // no longer checks the limit; areaPointCountProblem, used where shapes
    // are written, counts every ring as this test did.
    test('S03-6 AC4: a stored area counts all its rings toward the 2,000-point limit (M4: per shape)', () {
      final half = manyPoints(1200);
      final shifted = [
        for (final point in half) p(point.latitude, point.longitude + 0.1),
      ];
      final area = AreaGeometry([AreaPart(half), AreaPart(shifted)]);
      expect(
        areaPointCountProblem(area),
        'A shape can have up to 2,000 points. This one has 2,400.',
      );
      expect(areaProblem(area), isNull);
    });

    test('S03-6 AC4: repeated points in a stored ring are not a problem', () {
      expect(
        areaProblem(
          AreaGeometry.ring([
            rectangle[0],
            rectangle[1],
            rectangle[1],
            rectangle[2],
            rectangle[3],
          ]),
        ),
        isNull,
      );
    });
  });

  group('S03-6 AC5: areaAcres on the WGS84 ellipsoid', () {
    test('S03-6 AC5: AC5\'s rectangle is 264.284 acres', () {
      expect(areaAcres(AreaGeometry.ring(rectangle)), within2bp(264.284));
      expect(
        areaAcres(AreaGeometry.ring(rectangle)),
        within2bp(Reference.rectangleAt30),
      );
    });

    test('S03-6 AC5: the triangle is 132.149 acres', () {
      final triangle = AreaGeometry.ring([
        p(30.00, -98.00),
        p(30.00, -97.99),
        p(30.01, -98.00),
      ]);
      expect(areaAcres(triangle), within2bp(132.149));
      expect(areaAcres(triangle), within2bp(Reference.triangle));
    });

    test(
      'S03-6 AC5: the rectangle at 26°N is 274.074 acres and at 36°N 247.201',
      () {
        final at26 = AreaGeometry.ring(box(26, 26.01, -98, -97.99));
        final at36 = AreaGeometry.ring(box(36, 36.01, -101, -100.99));
        expect(areaAcres(at26), within2bp(274.074));
        expect(areaAcres(at26), within2bp(Reference.rectangleAt26));
        expect(areaAcres(at36), within2bp(247.201));
        expect(areaAcres(at36), within2bp(Reference.rectangleAt36));
      },
    );

    test('S03-6 AC5: AC14\'s U-shaped area is 190.284 acres', () {
      expect(areaAcres(AreaGeometry.ring(uShape)), within2bp(190.284));
      expect(areaAcres(AreaGeometry.ring(uShape)), within2bp(Reference.uShape));
    });

    test('S03-6 AC5: clockwise and counter-clockwise orders give the same positive value', () {
      final counter = areaAcres(AreaGeometry.ring(rectangle))!;
      final clockwise = areaAcres(
        AreaGeometry.ring(rectangle.reversed.toList()),
      )!;
      expect(counter, greaterThan(0));
      expect(clockwise, counter);
      expect(
        areaAcres(AreaGeometry.ring(uShape.reversed.toList())),
        areaAcres(AreaGeometry.ring(uShape)),
      );
    });

    test('S03-6 AC5: several parts are summed, and a hole is taken off', () {
      final twoParts = AreaGeometry([
        AreaPart(rectangle),
        AreaPart(secondPart),
      ]);
      final withHole = AreaGeometry([
        AreaPart(rectangle, holes: [hole]),
      ]);
      expect(areaAcres(twoParts), within2bp(528.568));
      expect(areaAcres(twoParts), within2bp(Reference.twoParts));
      expect(areaAcres(withHole), within2bp(253.713));
      expect(areaAcres(withHole), within2bp(Reference.withHole));
      // The hole's winding doesn't matter.
      expect(
        areaAcres(
          AreaGeometry([
            AreaPart(rectangle, holes: [hole.reversed]),
          ]),
        ),
        areaAcres(withHole),
      );
    });

    test('S03-6 AC5: an area that areaProblem faults gives no acreage, shown as "Can\'t be measured"', () {
      final bowTie = AreaGeometry.ring([
        p(30.00, -98.00),
        p(30.01, -97.99),
        p(30.01, -98.00),
        p(30.00, -97.99),
      ]);
      expect(areaAcres(bowTie), isNull);
      expect(acresLabel(areaAcres(bowTie)), "Can't be measured");
    });

    test('S03-6 AC5: one acre is 4,046.8564224 m², on WGS84', () {
      expect(squareMetersPerAcre, 4046.8564224);
      expect(wgs84SemiMajorAxis, 6378137);
      expect(wgs84Flattening, 1 / 298.257223563);
    });

    test('S03-6 AC5: section 1\'s Area label', () {
      expect(
        acresLabel(areaAcres(AreaGeometry.ring(rectangle))),
        '264.3 acres',
      );
      expect(acresLabel(1262.4), '1,262.4 acres');
      expect(acresLabel(0.3), '0.3 acres');
      expect(acresLabel(0.06), '0.1 acres');
      expect(acresLabel(0.049), '<0.1 acres');
      expect(acresLabel(null), "Can't be measured");
    });
  });

  group('S03-6 AC6: rectangleFromCorners', () {
    test('S03-6 AC6: gives a, (a\'s latitude, b\'s longitude), b, (b\'s latitude, a\'s longitude)', () {
      final result = rectangleFromCorners(p(30, -98), p(30.01, -97.99));
      expect(result.error, isNull);
      expect(result.points, [
        p(30, -98),
        p(30, -97.99),
        p(30.01, -97.99),
        p(30.01, -98),
      ]);
      expect(areaAcres(AreaGeometry.ring(result.points!)), within2bp(264.284));
    });

    test('S03-6 AC6: its sides run north–south and east–west, whichever corners are tapped', () {
      final result = rectangleFromCorners(p(30.01, -97.99), p(30, -98)).points!;
      for (var i = 0; i < 4; i++) {
        final a = result[i];
        final b = result[(i + 1) % 4];
        expect(
          a.latitudeE6 == b.latitudeE6 || a.longitudeE6 == b.longitudeE6,
          isTrue,
        );
      }
      expect(validateArea(result), isNull);
    });

    test('S03-6 AC6: two corners with the same latitude or longitude give the message', () {
      for (final (a, b) in [
        (p(30, -98), p(30, -97.99)),
        (p(30, -98), p(30.01, -98)),
        (p(30, -98), p(30, -98)),
      ]) {
        final result = rectangleFromCorners(a, b);
        expect(result.points, isNull);
        expect(result.error, 'Tap two opposite corners of the rectangle.');
      }
    });
  });

  group('S03-6 AC7: circleToPolygon', () {
    final center = p(30, -98);
    // lengthMeters gives 99.99998 m from the center to this point.
    final edge100 = p(30.000588, -97.999214);

    test(
      'S03-6 AC7: the radius is lengthMeters from the center to the edge point',
      () {
        expect(
          lengthMeters(LineGeometry([center, edge100])),
          closeTo(100, 0.001),
        );
      },
    );

    test('S03-6 AC7: 64 points, the first due north, each within 0.5 m of the radius', () {
      final points = circleToPolygon(center, edge100).points!;
      expect(points, hasLength(64));
      expect(points.first.longitudeE6, center.longitudeE6);
      expect(points.first.latitude, greaterThan(center.latitude));
      for (final point in points) {
        expect(lengthMeters(LineGeometry([center, point])), closeTo(100, 0.5));
      }
      expect(points.toSet(), hasLength(64));
      expect(validateArea(points), isNull);
    });

    test('S03-6 AC7: a radius of 100 m gives 7.75 acres within 0.1%', () {
      final points = circleToPolygon(center, edge100).points!;
      final acres = areaAcres(AreaGeometry.ring(points))!;
      expect(acres, closeTo(7.75, 7.75 * 0.001));
      // A 64-sided polygon is about 0.16% smaller than the circle.
      final circle = math.pi * 100 * 100 / squareMetersPerAcre;
      expect(acres / circle, closeTo(1 - 0.0016, 0.0005));
    });

    test('S03-6 AC7: a radius under 1 m gives the message', () {
      for (final edge in [center, p(30.000001, -98), p(30.000006, -98)]) {
        final result = circleToPolygon(center, edge);
        expect(result.points, isNull);
        expect(
          result.error,
          "Tap a point on the circle's edge, away from its center.",
        );
      }
      expect(circleToPolygon(center, p(30.00001, -98)).error, isNull);
    });

    test(
      'D03-110: a circle reaching past 180 degrees or a pole gives a message, '
      'not an error thrown',
      () {
        const message =
            "The circle can't reach past 180° longitude or a pole. "
            'Draw a smaller circle.';
        for (final (center, edge) in [
          (p(30, 179.9995), p(30, 179.9985)),
          (p(30, -179.9995), p(30, -179.9985)),
          (p(89.9995, 0), p(89.9985, 0)),
          (p(-89.9995, 0), p(-89.9985, 0)),
          (p(90, 0), p(89.999, 0)),
        ]) {
          final result = circleToPolygon(center, edge);
          expect(result.points, isNull, reason: '$center');
          expect(result.error, message, reason: '$center');
        }
        // A circle just inside 180 still gives its 64 points.
        final inside = circleToPolygon(p(30, 179.998), p(30, 179.9985));
        expect(inside.error, isNull);
        expect(inside.points, hasLength(64));
      },
    );
  });

  group('S03-6 AC14: containsPoint', () {
    final rect = AreaGeometry.ring(rectangle);

    test('S03-6 AC14: AC5\'s rectangle contains (30.005, -97.995) and not (30.02, -97.995)', () {
      expect(containsPoint(rect, p(30.005, -97.995)), isTrue);
      expect(containsPoint(rect, p(30.02, -97.995)), isFalse);
      expect(containsPoint(rect, p(29.995, -97.995)), isFalse);
      expect(containsPoint(rect, p(30.005, -97.985)), isFalse);
    });

    test('S03-6 AC14: a point on an edge or at a corner counts as inside', () {
      for (final point in [
        p(30.00, -97.995),
        p(30.01, -97.995),
        p(30.005, -98.00),
        p(30.005, -97.99),
        p(30.00, -98.00),
        p(30.01, -97.99),
      ]) {
        expect(containsPoint(rect, point), isTrue, reason: '$point');
      }
    });

    test('S03-6 AC14: within 10 cm of an edge counts as on it', () {
      // One millionth of a degree east is about 9.6 cm at 30°N.
      expect(containsPoint(rect, p(30.005, -97.989999)), isTrue);
      // One millionth of a degree south is about 11.1 cm.
      expect(containsPoint(rect, p(29.999999, -97.995)), isFalse);
    });

    test('S03-6 AC14: the U-shaped area\'s notch is outside and its west arm inside', () {
      final u = AreaGeometry.ring(uShape);
      expect(containsPoint(u, p(30.006, -97.995)), isFalse);
      expect(containsPoint(u, p(30.006, -97.999)), isTrue);
      expect(containsPoint(u, p(30.006, -97.991)), isTrue);
      expect(containsPoint(u, p(30.001, -97.995)), isTrue);
    });

    test('S03-6 AC14: the U-shaped area\'s centroid, about (30.0044, -97.9950), is outside', () {
      final u = AreaGeometry.ring(uShape);
      final center = centroid(u)!;
      expect(center.latitude, closeTo(30.0044, 0.00005));
      expect(center.longitude, closeTo(-97.9950, 0.00005));
      expect(containsPoint(u, center), isFalse);
    });

    test('S03-6 AC14: a boundary of two parts contains points in either, not between them (M5, O11)', () {
      final twoParts = AreaGeometry([
        AreaPart(rectangle),
        AreaPart(secondPart),
      ]);
      expect(containsPoint(twoParts, p(30.005, -97.995)), isTrue);
      expect(containsPoint(twoParts, p(30.005, -97.975)), isTrue);
      expect(containsPoint(twoParts, p(30.005, -97.985)), isFalse);
    });

    test(
      'S03-6 AC14: a point in a hole is outside; on the hole\'s edge, inside',
      () {
        final withHole = AreaGeometry([
          AreaPart(rectangle, holes: [hole]),
        ]);
        expect(containsPoint(withHole, p(30.005, -97.995)), isFalse);
        expect(containsPoint(withHole, p(30.002, -97.995)), isTrue);
        expect(containsPoint(withHole, p(30.004, -97.995)), isTrue);
        expect(containsPoint(withHole, p(30.006, -97.996)), isTrue);
        expect(containsPoint(withHole, p(30.005, -97.994)), isTrue);
      },
    );

    test(
      'S03-6 AC14: works on a stored area that crosses, without throwing',
      () {
        final bowTie = AreaGeometry.ring([
          p(30.00, -98.00),
          p(30.01, -97.99),
          p(30.01, -98.00),
          p(30.00, -97.99),
        ]);
        expect(containsPoint(bowTie, p(30.008, -97.995)), isTrue);
        expect(containsPoint(bowTie, p(30.005, -97.991)), isFalse);
      },
    );
  });

  group('S03-6 AC14: centroid', () {
    test('S03-6 AC14: a rectangle\'s centroid is its middle', () {
      final center = centroid(AreaGeometry.ring(rectangle))!;
      expect(
        lengthMeters(LineGeometry([center, p(30.005, -97.995)])),
        lessThan(1),
      );
    });

    test(
      'S03-6 AC14: a hole around the middle moves nothing when centered',
      () {
        final center = centroid(
          AreaGeometry([
            AreaPart(rectangle, holes: [hole]),
          ]),
        )!;
        expect(
          lengthMeters(LineGeometry([center, p(30.005, -97.995)])),
          lessThan(1),
        );
      },
    );

    test('S03-6 AC14: an area with no size has no centroid', () {
      expect(
        centroid(
          AreaGeometry.ring([p(30, -98), p(30.005, -98), p(30.01, -98)]),
        ),
        isNull,
      );
    });
  });

  group('S03-6 AC16: lengthMeters and lengthLabel', () {
    test('S03-6 AC16: 0.01° north at 30°N is 1,108.53 m', () {
      final line = LineGeometry([p(30.00, -98.00), p(30.01, -98.00)]);
      expect(lengthMeters(line), within2bp(1108.53));
      expect(lengthMeters(line), within2bp(Reference.northMeters));
    });

    test('S03-6 AC16: 0.01° east at 30°N is 964.86 m', () {
      final line = LineGeometry([p(30.00, -98.00), p(30.00, -97.99)]);
      expect(lengthMeters(line), within2bp(964.86));
      expect(lengthMeters(line), within2bp(Reference.eastMeters));
    });

    test('S03-6 AC16: the route is 5,111.06 m', () {
      final route = LineGeometry([
        p(30.00, -98.00),
        p(30.02, -98.00),
        p(30.02, -97.97),
      ]);
      expect(lengthMeters(route), within2bp(5111.06));
      expect(lengthMeters(route), within2bp(Reference.routeMeters));
      expect(lengthLabel(lengthMeters(route)), '3.18 miles');
    });

    test('S03-6 AC16: repeated points add nothing', () {
      expect(lengthMeters(LineGeometry([p(30, -98), p(30, -98)])), 0);
    });

    test('S03-6 AC16: lengthLabel gives section 1\'s Length format', () {
      expect(lengthLabel(5111.06), '3.18 miles');
      expect(lengthLabel(259), '850 ft');
      expect(lengthLabel(304.8), '0.19 miles');
      expect(lengthLabel(0), '0 ft');
      expect(lengthLabel(304.6), '999 ft');
      expect(lengthLabel(160934.4), '100.00 miles');
      expect(lengthLabel(1609344), '1,000.00 miles');
    });
  });

  group('S03-6 AC13: bounds', () {
    test('S03-6 AC13: boundsOf covers all of an area\'s parts', () {
      final bounds = boundsOf(
        AreaGeometry([AreaPart(rectangle), AreaPart(secondPart)]),
      );
      expect(bounds.southWest, p(30, -98));
      expect(bounds.northEast, p(30.01, -97.97));
      expect(bounds.isPoint, isFalse);
    });

    test('S03-6 AC13: one point gives bounds of zero size', () {
      final bounds = boundsOf(PointGeometry(p(30.751024, -98.675413)));
      expect(bounds.southWest, bounds.northEast);
      expect(bounds.isPoint, isTrue);
    });
  });
}
