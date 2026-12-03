import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// S03-6 AC5's rectangle, counter-clockwise.
final rectangle = [p(30, -98), p(30, -97.99), p(30.01, -97.99), p(30.01, -98)];

/// The same rectangle, clockwise from the same first point.
final rectangleClockwise = [
  p(30, -98),
  p(30.01, -98),
  p(30.01, -97.99),
  p(30, -97.99),
];

/// A hole in the rectangle, counter-clockwise.
final hole = [
  p(30.004, -97.996),
  p(30.004, -97.994),
  p(30.006, -97.994),
  p(30.006, -97.996),
];

/// A second part east of the rectangle, counter-clockwise.
final secondPart = [
  p(30, -97.98),
  p(30, -97.97),
  p(30.01, -97.97),
  p(30.01, -97.98),
];

const rectangleText =
    '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[-97.99,30.01],'
    '[-98,30.01],[-98,30]]]}';

void main() {
  group('S03-6 AC2: the geometry type', () {
    test('S03-6 AC2: a geometry is a point, a line, or an area of parts with optional holes', () {
      final Geometry point = PointGeometry(p(30.751024, -98.675413));
      final Geometry line = LineGeometry([p(30, -98), p(30.01, -98)]);
      final Geometry area = AreaGeometry([
        AreaPart(rectangle, holes: [hole]),
        AreaPart(secondPart),
      ]);
      expect(point.kind, GeometryKind.point);
      expect(line.kind, GeometryKind.line);
      expect(area.kind, GeometryKind.area);
      expect((area as AreaGeometry).parts, hasLength(2));
      expect(area.parts.first.holes.single, hole);
      expect(GeometryKind.values.map((k) => k.label), [
        'Point',
        'Line',
        'Area',
      ]);
    });

    test('S03-6 AC2: a ring is kept open, its closing position dropped', () {
      final part = AreaPart([...rectangle, rectangle.first]);
      expect(part.outer, rectangle);
      expect(
        AreaGeometry.ring([...rectangle, rectangle.first]),
        AreaGeometry.ring(rectangle),
      );
    });

    test('S03-6 AC2: a line of fewer than 2 points, a ring of fewer than 3, or an area of no parts throws', () {
      expect(() => LineGeometry([p(30, -98)]), throwsArgumentError);
      expect(() => AreaPart([p(30, -98), p(30, -97.99)]), throwsArgumentError);
      expect(
        () => AreaPart([p(30, -98), p(30, -97.99), p(30, -98)]),
        throwsArgumentError,
      );
      expect(() => AreaGeometry([]), throwsArgumentError);
    });
  });

  group('S03-6 AC2: toGeoJson writes D15\'s one written form', () {
    test('S03-6 AC2: a point is written longitude first', () {
      expect(
        toGeoJson(PointGeometry(p(30.751024, -98.675413))),
        '{"type":"Point","coordinates":[-98.675413,30.751024]}',
      );
    });

    test(
      'S03-6 AC2: AC5\'s rectangle is a closed, counter-clockwise Polygon',
      () {
        expect(toGeoJson(AreaGeometry.ring(rectangle)), rectangleText);
      },
    );

    test('S03-6 AC2: a clockwise outer ring is written counter-clockwise, from the same first point', () {
      expect(toGeoJson(AreaGeometry.ring(rectangleClockwise)), rectangleText);
    });

    test('S03-6 AC2: holes are written clockwise', () {
      final clockwiseHole =
          '[[-97.996,30.004],[-97.996,30.006],[-97.994,30.006],'
          '[-97.994,30.004],[-97.996,30.004]]';
      final expected =
          '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
          '[-97.99,30.01],[-98,30.01],[-98,30]],$clockwiseHole]}';
      expect(
        toGeoJson(
          AreaGeometry([
            AreaPart(rectangle, holes: [hole]),
          ]),
        ),
        expected,
      );
      // A hole given clockwise is written as given.
      expect(
        toGeoJson(
          AreaGeometry([
            AreaPart(
              rectangle,
              holes: [
                [hole.first, ...hole.skip(1).toList().reversed],
              ],
            ),
          ]),
        ),
        expected,
      );
    });

    test('S03-6 AC2: an area of several parts is a MultiPolygon', () {
      expect(
        toGeoJson(AreaGeometry([AreaPart(rectangle), AreaPart(secondPart)])),
        '{"type":"MultiPolygon","coordinates":[[[[-98,30],[-97.99,30],'
        '[-97.99,30.01],[-98,30.01],[-98,30]]],[[[-97.98,30],[-97.97,30],'
        '[-97.97,30.01],[-97.98,30.01],[-97.98,30]]]]}',
      );
    });

    test('S03-6 AC2: a line is a LineString, not closed', () {
      expect(
        toGeoJson(LineGeometry([p(30, -98), p(30.02, -98), p(30.02, -97.97)])),
        '{"type":"LineString","coordinates":[[-98,30],[-98,30.02],'
        '[-97.97,30.02]]}',
      );
    });

    test('S03-6 AC2: tiny and whole numbers have no exponent and no trailing zeros', () {
      expect(
        toGeoJson(PointGeometry(p(0.000001, -0.000001))),
        '{"type":"Point","coordinates":[-0.000001,0.000001]}',
      );
      expect(
        toGeoJson(PointGeometry(p(30.010000, -98.100000))),
        '{"type":"Point","coordinates":[-98.1,30.01]}',
      );
      expect(
        toGeoJson(PointGeometry(p(0, 0))),
        '{"type":"Point","coordinates":[0,0]}',
      );
    });
  });

  group('S03-6 AC2: geometryFromGeoJson reads tolerantly', () {
    test('S03-6 AC2: reads a Point', () {
      expect(
        geometryFromGeoJson(
          '{"type":"Point","coordinates":[-98.675413,30.751024]}',
        ),
        PointGeometry(p(30.751024, -98.675413)),
      );
    });

    test('S03-6 AC2: reads a LineString', () {
      expect(
        geometryFromGeoJson(
          '{"type":"LineString","coordinates":[[-98,30],[-98,30.01]]}',
        ),
        LineGeometry([p(30, -98), p(30.01, -98)]),
      );
    });

    test('S03-6 AC2: reads a Polygon with holes', () {
      final read = geometryFromGeoJson(
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[-97.99,30.01],'
        '[-98,30.01],[-98,30]],[[-97.996,30.004],[-97.994,30.004],'
        '[-97.994,30.006],[-97.996,30.006],[-97.996,30.004]]]}',
      );
      expect(
        read,
        AreaGeometry([
          AreaPart(rectangle, holes: [hole]),
        ]),
      );
    });

    test('S03-6 AC2: reads a MultiPolygon', () {
      final read = geometryFromGeoJson(
        '{"type":"MultiPolygon","coordinates":[[[[-98,30],[-97.99,30],'
        '[-97.99,30.01],[-98,30.01],[-98,30]]],[[[-97.98,30],[-97.97,30],'
        '[-97.97,30.01],[-97.98,30.01],[-97.98,30]]]]}',
      );
      expect(read, AreaGeometry([AreaPart(rectangle), AreaPart(secondPart)]));
    });

    test(
      'S03-6 AC2: reads either winding, with or without the closing position',
      () {
        final unclosed = geometryFromGeoJson(
          '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
          '[-97.99,30.01],[-98,30.01]]]}',
        );
        final clockwise = geometryFromGeoJson(
          '{"type":"Polygon","coordinates":[[[-98,30],[-98,30.01],'
          '[-97.99,30.01],[-97.99,30],[-98,30]]]}',
        );
        expect(unclosed, AreaGeometry.ring(rectangle));
        expect(clockwise, AreaGeometry.ring(rectangleClockwise));
        expect(toGeoJson(unclosed), rectangleText);
        expect(toGeoJson(clockwise), rectangleText);
      },
    );

    test('S03-6 AC2: ignores a third coordinate, bbox and unknown members', () {
      expect(
        geometryFromGeoJson(
          '{"bbox":[-99,29,-97,31],"type":"Point","crs":{"x":1},'
          '"coordinates":[-98.675413,30.751024,312.5],"extra":[1,2]}',
        ),
        PointGeometry(p(30.751024, -98.675413)),
      );
      expect(
        geometryFromGeoJson(
          '{"type":"LineString","coordinates":[[-98,30,1],[-98,30.01,2]],'
          '"bbox":[0,0,0,0]}',
        ),
        LineGeometry([p(30, -98), p(30.01, -98)]),
      );
    });

    test(
      'S03-6 AC2: a point written latitude first gives a FormatException',
      () {
        expect(
          () => geometryFromGeoJson(
            '{"type":"Point","coordinates":[30.751024,-98.675413]}',
          ),
          throwsFormatException,
        );
      },
    );

    test('S03-6 AC2: an unknown type, missing coordinates or a non-number gives a FormatException', () {
      for (final text in [
        '{"type":"GeometryCollection","geometries":[]}',
        '{"type":"Feature","geometry":null}',
        '{"type":"Point"}',
        '{"coordinates":[-98,30]}',
        '{"type":"Point","coordinates":null}',
        '{"type":"Point","coordinates":["-98",30]}',
        '{"type":"Point","coordinates":[-98,null]}',
        '{"type":"Point","coordinates":[-98]}',
        '{"type":"LineString","coordinates":[[-98,30],[-98,"30.01"]]}',
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[true,30.01]]]}',
        '{"type":"LineString","coordinates":[[-98,30]]}',
        '{"type":"Polygon","coordinates":[]}',
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[-98,30]]]}',
        '{"type":"MultiPolygon","coordinates":[]}',
        '{"type":"Point","coordinates":[-98,1e400]}',
        'not json',
        '',
        '[]',
        'null',
        '{"type":7,"coordinates":[0,0]}',
      ]) {
        expect(
          () => geometryFromGeoJson(text),
          throwsFormatException,
          reason: text,
        );
      }
    });

    test('S03-6 AC2: writing what was read from canonical text gives the same text', () {
      for (final text in [
        '{"type":"Point","coordinates":[-98.675413,30.751024]}',
        '{"type":"LineString","coordinates":[[-98,30],[-98,30.02],[-97.97,30.02]]}',
        rectangleText,
        toGeoJson(
          AreaGeometry([
            AreaPart(rectangle, holes: [hole]),
          ]),
        ),
        toGeoJson(AreaGeometry([AreaPart(rectangle), AreaPart(secondPart)])),
      ]) {
        expect(toGeoJson(geometryFromGeoJson(text)), text);
      }
    });

    test('S03-6 AC2: non-canonical text (9 decimals, spaces, clockwise) comes back canonical', () {
      expect(
        toGeoJson(
          geometryFromGeoJson(
            '{ "coordinates" : [ -98.675413211 , 30.751023987 ] , '
            '"type" : "Point" }',
          ),
        ),
        '{"type":"Point","coordinates":[-98.675413,30.751024]}',
      );
      expect(
        toGeoJson(
          geometryFromGeoJson(
            '{"type": "Polygon", "coordinates": [[[-98.000000000, 30.0], '
            '[-98.0, 30.010000001], [-97.990000000, 30.01], '
            '[-97.99, 30.000000000], [-98, 30]]]}',
          ),
        ),
        rectangleText,
      );
    });
  });

  group('S03-6 AC2: readGeometry never throws (D16)', () {
    test('S03-6 AC2: a readable shape gives the geometry and no reason', () {
      final reading = readGeometry(rectangleText);
      expect(reading.isReadable, isTrue);
      expect(reading.geometry, AreaGeometry.ring(rectangle));
      expect(reading.reason, isNull);
    });

    test('S03-6 AC2: an unknown type, invalid JSON or a non-number gives no geometry with a reason', () {
      for (final text in [
        '{"type":"GeometryCollection","geometries":[{"type":"Point",'
            '"coordinates":[-98,30]}]}',
        '{"type":"Polygon","coordinates":[[[-98,30],',
        '{"type":"Point","coordinates":["x","y"]}',
        '{"type":"Point","coordinates":[30.751024,-98.675413]}',
        '',
        '42',
        '"Point"',
        '{"type":"Point","coordinates":{"lng":-98,"lat":30}}',
        '{"type":"Polygon","coordinates":[[1,2,3]]}',
        '{"type":"MultiPolygon","coordinates":[[[[-98,30]]]]}',
        '${'[' * 5000}${']' * 5000}',
      ]) {
        final reading = readGeometry(text);
        expect(reading.isReadable, isFalse, reason: text);
        expect(reading.geometry, isNull, reason: text);
        expect(reading.reason, isNotEmpty, reason: text);
      }
      expect(
        readGeometry('{"type":"GeometryCollection","geometries":[]}').reason,
        contains('GeometryCollection'),
      );
    });

    test('S03-6 AC2: a stored shape whose edges cross is still read (M11)', () {
      final reading = readGeometry(
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30.01],'
        '[-98,30.01],[-97.99,30],[-98,30]]]}',
      );
      expect(reading.isReadable, isTrue);
    });
  });
}
