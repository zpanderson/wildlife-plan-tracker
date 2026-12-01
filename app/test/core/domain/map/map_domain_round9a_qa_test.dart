// QA round 9a probes for S03-6: the wire format (D15, D16), measurements
// against an independent reference, and shapes the criteria imply.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

const crossMessage = "The area's edges cross. Move a point so they don't.";
const lineMessage = "An area's points can't all be in a line.";

Matcher within2bp(double expected) => closeTo(expected, expected.abs() * 2e-4);

/// Twice the signed area of a written ring, in degrees² (positive is
/// counter-clockwise), and whether it is closed.
double signedTwice(List<Object?> ring) {
  var sum = 0.0;
  for (var i = 0; i < ring.length - 1; i++) {
    final a = ring[i]! as List<Object?>;
    final b = ring[i + 1]! as List<Object?>;
    sum += (a[0]! as num) * (b[1]! as num) - (b[0]! as num) * (a[1]! as num);
  }
  return sum;
}

/// A random simple ring: a star-shaped polygon around [lat], [lng], with
/// [n] points at increasing angles, so it never crosses itself.
List<GeoPoint> randomRing(
  math.Random random,
  double lat,
  double lng,
  double radiusDegrees,
  int n,
) {
  final points = <GeoPoint>[];
  for (var i = 0; i < n; i++) {
    final angle = 2 * math.pi * i / n;
    final r = radiusDegrees * (0.5 + 0.5 * random.nextDouble());
    points.add(p(lat + r * math.sin(angle), lng + r * math.cos(angle)));
  }
  return points;
}

String jsonRing(List<GeoPoint> ring, {bool close = true, int decimals = 9}) {
  final positions = [
    for (final point in [...ring, if (close) ring.first])
      '[${point.longitude.toStringAsFixed(decimals)}, '
          '${point.latitude.toStringAsFixed(decimals)}]',
  ];
  return '[${positions.join(', ')}]';
}

void main() {
  group('QA S03-6 AC2: the written form, probed', () {
    test('QA S03-6 AC2: random areas with holes and parts are written '
        'canonically and read back text-stable', () {
      final random = math.Random(9);
      for (var shape = 0; shape < 300; shape++) {
        final parts = <AreaPart>[];
        final partCount = 1 + random.nextInt(3);
        for (var i = 0; i < partCount; i++) {
          final lat = 26 + random.nextDouble() * 10;
          final lng = -106 + random.nextDouble() * 12;
          var outer = randomRing(
            random,
            lat,
            lng,
            0.01,
            3 + random.nextInt(40),
          );
          if (random.nextBool()) outer = outer.reversed.toList();
          final holes = [
            if (random.nextBool())
              randomRing(random, lat, lng, 0.002, 3 + random.nextInt(8)),
          ];
          parts.add(AreaPart(outer, holes: holes));
        }
        final text = toGeoJson(AreaGeometry(parts));
        // No spaces, no exponent, keys in order.
        expect(text, isNot(contains(' ')));
        expect(text, isNot(matches(RegExp(r'\d[eE]'))), reason: text);
        expect(
          text,
          startsWith(
            partCount == 1
                ? '{"type":"Polygon","coordinates":'
                : '{"type":"MultiPolygon","coordinates":',
          ),
        );
        // Numbers: at most 6 decimals, no trailing zero.
        for (final match in RegExp(r'-?\d+(\.\d+)?').allMatches(text)) {
          final number = match.group(0)!;
          if (number.contains('.')) {
            final decimals = number.split('.').last;
            expect(decimals.length, lessThanOrEqualTo(6), reason: number);
            expect(decimals, isNot(endsWith('0')), reason: number);
          }
        }
        // Closed rings, outer counter-clockwise, holes clockwise.
        final json = jsonDecode(text) as Map<String, Object?>;
        final polygons = partCount == 1
            ? [json['coordinates']! as List<Object?>]
            : (json['coordinates']! as List<Object?>).cast<List<Object?>>();
        for (final polygon in polygons) {
          for (var r = 0; r < polygon.length; r++) {
            final ring = polygon[r]! as List<Object?>;
            expect(jsonEncode(ring.first), jsonEncode(ring.last));
            final twice = signedTwice(ring);
            if (r == 0) {
              expect(twice, greaterThan(0), reason: 'outer CCW in $text');
            } else {
              expect(twice, lessThan(0), reason: 'hole CW in $text');
            }
          }
        }
        // Text-stable round trip.
        expect(toGeoJson(geometryFromGeoJson(text)), text);
        // What was read is the same shape, rewound: the same acreage.
        final read = geometryFromGeoJson(text) as AreaGeometry;
        final acres = areaAcres(AreaGeometry(parts));
        expect(areaAcres(read), acres == null ? isNull : closeTo(acres, 1e-9));
        // And reading canonical text gives the model as written.
        expect(geometryFromGeoJson(toGeoJson(read)), read);
      }
    });

    test('QA S03-6 AC2: non-canonical input (9 decimals, spaces, open or '
        'clockwise rings, keys reversed) is canonical after one write and '
        'stable after that', () {
      final random = math.Random(91);
      for (var shape = 0; shape < 100; shape++) {
        var outer = randomRing(
          random,
          30.75,
          -98.68,
          0.01,
          3 + random.nextInt(20),
        );
        if (random.nextBool()) outer = outer.reversed.toList();
        final hole = randomRing(random, 30.75, -98.68, 0.002, 4);
        final input =
            '{ "coordinates" : [ ${jsonRing(outer, close: random.nextBool())}, '
            '${jsonRing(hole)} ], "bbox": [1,2,3,4], "type" : "Polygon" }';
        final once = toGeoJson(geometryFromGeoJson(input));
        expect(toGeoJson(geometryFromGeoJson(once)), once);
        expect(once, startsWith('{"type":"Polygon","coordinates":[[['));
      }
    });

    test('QA S03-6 AC2: a closed line keeps its closing position (lines '
        "aren't rings)", () {
      const text =
          '{"type":"LineString","coordinates":[[-98,30],[-97.99,30],[-98,30]]}';
      expect(toGeoJson(geometryFromGeoJson(text)), text);
    });

    test('QA S03-6 AC2: the ends of the ranges, zero and small negatives are '
        'written exactly', () {
      expect(
        toGeoJson(PointGeometry(p(-90, -180))),
        '{"type":"Point","coordinates":[-180,-90]}',
      );
      expect(
        toGeoJson(PointGeometry(p(90, 180))),
        '{"type":"Point","coordinates":[180,90]}',
      );
      expect(
        toGeoJson(PointGeometry(p(-0.0, -0.0000004))),
        '{"type":"Point","coordinates":[0,0]}',
      );
      expect(
        toGeoJson(PointGeometry(p(-0.5, -0.000001))),
        '{"type":"Point","coordinates":[-0.000001,-0.5]}',
      );
      // Halves round away from zero, either sign.
      expect(p(30.0000005, -98.0000005).latitudeE6, 30000001);
      expect(p(30.0000005, -98.0000005).longitudeE6, -98000001);
    });

    test('QA S03-6 AC2: readGeometry never throws on hostile or odd text', () {
      final inputs = <String>[
        '',
        'null',
        '[]',
        '"Point"',
        '{}',
        '{"type":null,"coordinates":[1,2]}',
        '{"type":"point","coordinates":[1,2]}',
        '{"type":"Point","coordinates":null}',
        '{"type":"Point","coordinates":[]}',
        '{"type":"Point","coordinates":[1]}',
        '{"type":"Point","coordinates":[[1,2]]}',
        '{"type":"Point","coordinates":["1","2"]}',
        '{"type":"Point","coordinates":[1e400,2]}',
        '{"type":"Point","coordinates":[-1e400,2]}',
        '{"type":"Point","coordinates":[180.0000001,2]}',
        '{"type":"Point","coordinates":[1,90.0000001]}',
        '{"type":"Point","coordinates":[99999999999999999999999,2]}',
        '{"type":"LineString","coordinates":[[1,2]]}',
        '{"type":"LineString","coordinates":"x"}',
        '{"type":"Polygon","coordinates":[]}',
        '{"type":"Polygon","coordinates":[[]]}',
        '{"type":"Polygon","coordinates":[[[1,2],[3,4],[1,2]]]}',
        '{"type":"Polygon","coordinates":[[[1,2],[3,4],[5,6],[1,2]],"x"]}',
        '{"type":"MultiPolygon","coordinates":[]}',
        '{"type":"MultiPolygon","coordinates":[[]]}',
        '{"type":"MultiPolygon","coordinates":[1]}',
        '{"type":"GeometryCollection","geometries":[]}',
        '{"type":"Feature","geometry":{"type":"Point","coordinates":[1,2]}}',
        '{"type":"Point","coordinates":[1,2]',
        // Deep nesting.
        '${'[' * 5000}${']' * 5000}',
        '{"type":"Polygon","coordinates":${'[' * 5000}${']' * 5000}}',
      ];
      for (final input in inputs) {
        final reading = readGeometry(input);
        if (reading.isReadable) {
          fail('Expected unreadable: $input');
        }
        expect(reading.reason, isNotEmpty, reason: input);
      }
      // A huge number written as an integer is out of range, not a crash.
      expect(
        readGeometry('{"type":"Point","coordinates":[1,2,"z",{"m":1}]}')
            .geometry,
        PointGeometry(p(2, 1)),
      );
    });

    test('QA S03-6 AC2: a ring with duplicate and closing points keeps them '
        'through a round trip (nothing is rewritten on read, D16)', () {
      const text =
          '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[-97.99,30],'
          '[-97.99,30.01],[-98,30.01],[-98,30]]]}';
      expect(toGeoJson(geometryFromGeoJson(text)), text);
      // A ring written closed twice keeps the extra copy.
      const twice =
          '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
          '[-97.99,30.01],[-98,30.01],[-98,30],[-98,30]]]}';
      expect(toGeoJson(geometryFromGeoJson(twice)), twice);
    });
  });

  group('QA S03-6 AC3 AC4: the 2,000-point limit, probed', () {
    List<GeoPoint> circle(int count) => [
      for (var i = 0; i < count; i++)
        p(
          30 + 0.005 * math.cos(2 * math.pi * i / count),
          -98 + 0.005 * math.sin(2 * math.pi * i / count),
        ),
    ];

    test('QA S03-6 AC3: a line of 2,000 points is valid, of 2,001 not; '
        'repeats are dropped before counting', () {
      final line = [for (var i = 0; i < 2000; i++) p(30, -98 + i / 1e5)];
      expect(validateLine(line), isNull);
      expect(validateLine([...line, line.last]), isNull);
      expect(
        validateLine([...line, p(30.1, -98)]),
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
    });

    test('QA S03-6 AC4: a ring of 2,000 points is valid, also written closed; '
        '2,001 is not', () {
      final ring = circle(2000);
      expect(validateArea(ring), isNull);
      expect(validateArea([...ring, ring.first]), isNull);
      expect(
        validateArea(circle(2001)),
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
    });

    test('QA S03-6 AC4: the crossing check at 2,000 points is quick enough to '
        'run on Finish and Save', () {
      final ring = circle(2000);
      final watch = Stopwatch()..start();
      for (var i = 0; i < 5; i++) {
        validateArea(ring);
      }
      watch.stop();
      // Generous: the architect measured 32 ms for one check on a host.
      expect(watch.elapsedMilliseconds / 5, lessThan(200));
    });
  });

  group('QA S03-6 AC4: shapes the criteria imply', () {
    test('QA S03-6 AC4: a bow-tie with unequal halves crosses too', () {
      expect(
        validateArea([
          p(30.00, -98.00),
          p(30.02, -97.99),
          p(30.02, -98.00),
          p(30.00, -97.995),
        ]),
        crossMessage,
      );
    });

    test('QA S03-6 AC4: a ring that touches itself at a repeated vertex '
        '(a figure eight through one point) is refused', () {
      expect(
        validateArea([
          p(30.00, -98.00),
          p(30.01, -98.00),
          p(30.005, -97.995),
          p(30.01, -97.99),
          p(30.00, -97.99),
          p(30.005, -97.995),
        ]),
        crossMessage,
      );
    });

    test('QA S03-6 AC4: a spike that goes out and back along one edge is '
        'refused', () {
      expect(
        validateArea([
          p(30, -98),
          p(30, -97.99),
          p(30.01, -97.99),
          p(30.01, -98),
          p(30.02, -98),
          p(30.01, -98),
        ]),
        anyOf(crossMessage, lineMessage),
      );
    });

    test(
      'QA S03-6 AC4: a vertex 1 m from a non-neighbouring edge is valid',
      () {
        // The U with its notch's corner about 1.0 m short of the south edge.
        expect(
          validateArea([
            p(30.000, -98.000),
            p(30.000, -97.990),
            p(30.010, -97.990),
            p(30.010, -97.993),
            p(30.000009, -97.995),
            p(30.010, -97.997),
            p(30.010, -98.000),
          ]),
          isNull,
        );
      },
    );

    test('QA S03-6 AC4: every repeated or closing point is dropped, so a ring '
        'of one repeated point has too few', () {
      expect(
        validateArea([p(30, -98), p(30, -98), p(30, -98), p(30, -98)]),
        'An area needs at least 3 points.',
      );
      expect(
        validateArea([p(30, -98), p(30.01, -98), p(30, -98)]),
        'An area needs at least 3 points.',
      );
      // Two points back and forth: in a line.
      expect(
        validateArea([p(30, -98), p(30.01, -98), p(30, -98), p(30.01, -98)]),
        lineMessage,
      );
    });

    test(
      'QA S03-6 AC4: just over 1 m² is valid and just under is "in a line"',
      () {
        // 0.00001° is about 1.108 m north and 0.964 m east at 30°N.
        expect(validateArea(box(30, 30.00001, -98, -97.99999)), isNull);
        expect(validateArea(box(30, 30.000009, -98, -97.999991)), lineMessage);
      },
    );

    test('QA S03-6 AC4: a huge shape (most of Texas) is checked and measured '
        'without trouble', () {
      final texas = box(26, 36, -106, -94);
      expect(validateArea(texas), isNull);
      // pyproj 3.8.0 gives 313,814,723.6 acres; the plane is within 0.06%.
      expect(
        areaAcres(AreaGeometry.ring(texas)),
        closeTo(313814723.6, 313814723.6 * 6e-4),
      );
    });

    test('QA S03-6 AC4: holes are checked ring by ring only: a hole sharing a '
        "vertex with its outer ring isn't advice", () {
      final outer = box(30, 30.01, -98, -97.99);
      final touching = [p(30, -98), p(30.002, -97.995), p(30.004, -97.998)];
      expect(
        areaProblem(
          AreaGeometry([
            AreaPart(outer, holes: [touching]),
          ]),
        ),
        isNull,
      );
    });
  });

  group('QA S03-6 AC5 AC16: measurements against pyproj 3.8.0 and '
      'GeographicLib 2.1 (run by QA, 2026-12-01)', () {
    test('QA S03-6 AC5: an irregular five-sided area near 30.75°N', () {
      final area = AreaGeometry.ring([
        p(30.751024, -98.675413),
        p(30.760111, -98.66),
        p(30.772, -98.681234),
        p(30.765, -98.70),
        p(30.749, -98.695),
      ]);
      expect(areaAcres(area), within2bp(1487.326700));
    });

    test('QA S03-6 AC5: a one-degree square at 31°N is within 0.002%', () {
      expect(
        areaAcres(AreaGeometry.ring(box(31, 32, -100, -99))),
        closeTo(2602907.280753, 2602907.280753 * 2e-5),
      );
    });

    test('QA S03-6 AC5: a tiny square of about 4 m²', () {
      expect(
        areaAcres(AreaGeometry.ring(box(30, 30.00002, -98, -97.99998))),
        within2bp(0.0010571898),
      );
    });

    test('QA S03-6 AC16: a diagonal line', () {
      expect(
        lengthMetres(
          LineGeometry([p(30.751024, -98.675413), p(30.772, -98.681234)]),
        ),
        within2bp(2391.3594),
      );
    });

    test('QA S03-6 AC7: a circle drawn at 30.5°N stays within 0.5 m of its '
        'radius by pyproj too', () {
      // The radius is lengthMetres to (30.5, -98.49896): pyproj 99.8389 m.
      // pyproj measured the 64 written points at 99.804 to 99.886 m from
      // the centre and the polygon at 7.725298 acres.
      final result = circleToPolygon(p(30.5, -98.5), p(30.5, -98.49896));
      expect(result.points, hasLength(64));
      expect(areaAcres(AreaGeometry.ring(result.points!)), within2bp(7.725298));
      expect(
        lengthMetres(LineGeometry([p(30.5, -98.5), p(30.5, -98.49896)])),
        within2bp(99.8389),
      );
    });
  });

  group('QA S03-6: far from Texas (the antimeridian and the poles)', () {
    test('QA S03-6: areas near a pole or across the antimeridian are '
        'measured or refused without throwing', () {
      final polar = AreaGeometry.ring([
        p(89.99, 0),
        p(89.99, 120),
        p(89.99, -120),
      ]);
      expect(() => areaAcres(polar), returnsNormally);
      expect(() => areaProblem(polar), returnsNormally);
      expect(() => centroid(polar), returnsNormally);
      expect(() => containsPoint(polar, p(90, 0)), returnsNormally);
      final atPole = AreaGeometry.ring([p(90, 0), p(89.999, 1), p(89.999, -1)]);
      expect(() => areaAcres(atPole), returnsNormally);
      final across = AreaGeometry.ring(box(10, 10.01, 179.995, -179.995));
      expect(() => areaAcres(across), returnsNormally);
      expect(() => centroid(across), returnsNormally);
      expect(() => containsPoint(across, p(10.005, 180)), returnsNormally);
      expect(
        () => loggedSiteStatus(p(10.005, 180), 5, across),
        returnsNormally,
      );
      expect(
        () => lengthMetres(LineGeometry([p(10, 179.999), p(10, -179.999)])),
        returnsNormally,
      );
      expect(
        toGeoJson(geometryFromGeoJson(toGeoJson(across))),
        toGeoJson(across),
      );
    });

    test(
      'QA S03-6 AC6 AC7 (D03-110): the rectangle and circle tools near the '
      'antimeridian or a pole give a result or a message, never throw',
      skip:
          'D03-110: circleToPolygon throws an ArgumentError when the circle '
          'reaches past 180 degrees or a pole',
      () {
        expect(
          () => rectangleFromCorners(p(10, 179.999), p(10.001, -179.999)),
          returnsNormally,
        );
        // A circle at 30°N whose edge reaches past 180°.
        expect(
          () => circleToPolygon(p(30, 179.9995), p(30, 179.9985)),
          returnsNormally,
        );
        // A circle whose edge reaches past the North Pole.
        expect(
          () => circleToPolygon(p(89.9995, 0), p(89.9985, 0)),
          returnsNormally,
        );
      },
    );
  });

  group('QA S03-6: holes the per-ring check lets through', () {
    test('QA S03-6 AC5: a hole outside its outer ring gives a negative '
        "acreage, which the label hides as '<0.1 acres'", () {
      final area = AreaGeometry([
        AreaPart(
          box(30, 30.001, -98, -97.999),
          holes: [box(30.1, 30.11, -98, -97.99)],
        ),
      ]);
      // Recorded, not asserted as right: see the report's observation.
      final acres = areaAcres(area);
      expect(areaProblem(area), isNull);
      expect(acres, isNotNull);
      expect(acres!, lessThan(0));
      expect(acresLabel(acres), '<0.1 acres');
    });
  });

  group('QA S03-6 AC8: types on the wrong geometry', () {
    test('QA S03-6 AC8: fromName is exact (case, spaces) and gives the '
        "kind's other type for any name it can't use", () {
      expect(
        MapFeatureType.fromName('feeder', GeometryKind.point),
        MapFeatureType.feeder,
      );
      expect(
        MapFeatureType.fromName('Feeder', GeometryKind.point),
        MapFeatureType.otherPoint,
      );
      expect(
        MapFeatureType.fromName(' feeder', GeometryKind.point),
        MapFeatureType.otherPoint,
      );
      expect(
        MapFeatureType.fromName('', GeometryKind.line),
        MapFeatureType.otherLine,
      );
      expect(
        MapFeatureType.fromName('feeder', GeometryKind.area),
        MapFeatureType.otherArea,
      );
      expect(
        MapFeatureType.fromName('pasture', GeometryKind.line),
        MapFeatureType.otherLine,
      );
      expect(
        MapFeatureType.fromName('otherArea', GeometryKind.point),
        MapFeatureType.otherPoint,
      );
      for (final kind in GeometryKind.values) {
        for (final type in MapFeatureType.values) {
          expect(MapFeatureType.fromName(type.name, kind).kind, kind);
        }
      }
    });

    test('QA S03-6 AC8: a boundary stored as a point or a line is unreadable '
        'with a reason, never an error', () {
      final point = readBoundary('{"type":"Point","coordinates":[-98,30]}');
      expect(point.area, isNull);
      expect(point.isUnreadable, isTrue);
      final line = readBoundary(
        '{"type":"LineString","coordinates":[[-98,30],[-97,30]]}',
      );
      expect(line.isUnreadable, isTrue);
      expect(readBoundary(null).isUnreadable, isFalse);
    });

    test('QA S03-6 AC11 AC13: a feature with no shape is listed with its '
        "type's kind, never visible, and never moves the camera", () {
      final feature = MapFeatureInfo(
        id: 'a',
        type: MapFeatureType.fromName('trough', GeometryKind.point),
        name: 'Trough 1',
        geometry: null,
        unreadableReason: 'Unknown geometry type "GeometryCollection"',
      );
      expect(feature.kind, GeometryKind.point);
      expect(visibleFeatures([feature], MapFilter.none(), const {}), isEmpty);
      expect(cameraTarget(null, [feature]), isNull);
    });
  });

  group('QA S03-6 AC12: filter JSON, probed', () {
    test(
      'QA S03-6 AC12: odd filter text gives a usable filter, never throws',
      () {
        for (final text in [
          '',
          'null',
          '[]',
          '{"year":"2026"}',
          '{"year":2026.0}',
          '{"year":999}',
          '{"year":10000}',
          '{"hiddenActivities":"census"}',
          '{"hiddenActivities":[1,null,"census"]}',
          '{"hideNoActivity":"true"}',
        ]) {
          expect(() => MapFilter.fromJson(text), returnsNormally, reason: text);
        }
        expect(MapFilter.fromJson('{"year":2026.0}').year, isNull);
        expect(
          MapFilter.fromJson('{"hideNoActivity":"true"}').hideNoActivity,
          isFalse,
        );
        expect(
          MapFilter.fromJson('{"hiddenActivities":[1,null,"census"]}')
              .hiddenActivities,
          hasLength(1),
        );
      },
    );
  });
}
