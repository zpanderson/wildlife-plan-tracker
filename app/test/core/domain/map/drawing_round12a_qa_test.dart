// QA round 12a, S03-11 and S03-12 (domain): the one-vertex check against the
// full check for any single move (O12, observation 141's 1 cm), the
// 2,000-point limit at its edge (M4), D15's written form for what the tools
// make, D18's lengths and areas against the ellipsoid's own formulas (not
// the sphere), the circle and rectangle at 180° and the poles (D03-110),
// Undo after a tool's refusal, and a handle dropped on its neighbour.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

Drawing drawn(Drawing start, List<GeoPoint> points) =>
    points.fold(start, (d, point) => d.add(point));

/// [count] points on a circle of [radiusMetres] round (30.5, -98.5), going
/// round once: a valid ring, or a line when left open.
List<GeoPoint> ringOf(int count, {double radiusMetres = 2000}) {
  const lat0 = 30.5;
  const lng0 = -98.5;
  const metresPerDegreeLat = 110850.0;
  final metresPerDegreeLng = 96490.0;
  return [
    for (var i = 0; i < count; i++)
      p(
        lat0 +
            radiusMetres *
                math.cos(2 * math.pi * i / count) /
                metresPerDegreeLat,
        lng0 +
            radiusMetres *
                math.sin(2 * math.pi * i / count) /
                metresPerDegreeLng,
      ),
  ];
}

// WGS84, written out here so the check doesn't lean on the code under test.
const _a = 6378137.0;
const _f = 1 / 298.257223563;
final _e2 = _f * (2 - _f);
final _e = math.sqrt(_e2);

double _rad(double degrees) => degrees * math.pi / 180;

/// Snyder's authalic q(φ) on the ellipsoid.
double _q(double phi) {
  final s = math.sin(phi);
  return (1 - _e2) *
      (s / (1 - _e2 * s * s) -
          (1 / (2 * _e)) * math.log((1 - _e * s) / (1 + _e * s)));
}

/// The exact area of the latitude and longitude box on the WGS84 ellipsoid,
/// in square metres.
double ellipsoidBoxSquareMetres(
  double south,
  double north,
  double west,
  double east,
) => _a * _a * _rad(east - west) / 2 * (_q(_rad(north)) - _q(_rad(south)));

/// The same box on a sphere of the mean radius: what D18 replaced.
double sphereBoxSquareMetres(
  double south,
  double north,
  double west,
  double east,
) {
  const r = 6371008.8;
  return r *
      r *
      _rad(east - west) *
      (math.sin(_rad(north)) - math.sin(_rad(south)));
}

/// The meridian arc from [south] to [north] on the ellipsoid, by Simpson's
/// rule over M(φ).
double meridianArcMetres(double south, double north) {
  double m(double phi) {
    final s = math.sin(phi);
    return _a * (1 - _e2) / math.pow(1 - _e2 * s * s, 1.5);
  }

  const n = 1000;
  final a = _rad(south);
  final b = _rad(north);
  final h = (b - a) / n;
  var sum = m(a) + m(b);
  for (var i = 1; i < n; i++) {
    sum += (i.isOdd ? 4 : 2) * m(a + i * h);
  }
  return sum * h / 3;
}

const acre = 4046.8564224;

/// Whether [text] is D15's form: every number with at most 6 decimals and
/// no trailing zero or "+".
bool canonicalNumbers(String text) {
  final numbers = RegExp(r'-?\d+(\.\d+)?').allMatches(text);
  for (final match in numbers) {
    final number = match.group(0)!;
    if (number.contains('.')) {
      final decimals = number.split('.').last;
      if (decimals.length > 6 || decimals.endsWith('0')) return false;
    }
  }
  return !text.contains(' ') && !text.contains('+');
}

void main() {
  group('QA S03-11 AC6 (O12): the one-vertex check', () {
    test('QA S03-11 AC6 (O12): for 3,000 random moves of one point of a '
        'valid ring, the check while the handle moves says "cross" exactly '
        'when the full check on Save does', () {
      final random = math.Random(1203);
      var crossings = 0;
      var cases = 0;
      for (var trial = 0; trial < 3000; trial++) {
        final n = 4 + random.nextInt(9);
        // A star-shaped ring: angles in order, random radii, so it is valid.
        final angles = [
          for (var i = 0; i < n; i++)
            2 * math.pi * (i + 0.15 + 0.7 * random.nextDouble()) / n,
        ];
        final ring = [
          for (final angle in angles)
            () {
              final r = 50 + 450 * random.nextDouble();
              return p(
                30.5 + r * math.cos(angle) / 110850,
                -98.5 + r * math.sin(angle) / 96490,
              );
            }(),
        ];
        if (validateArea(ring) != null) continue;
        final index = random.nextInt(n);
        final to = p(
          30.5 + (random.nextDouble() * 1400 - 700) / 110850,
          -98.5 + (random.nextDouble() * 1400 - 700) / 96490,
        );
        final moved = [...ring]..[index] = to;
        final full = validateArea(moved);
        if (full == areaInALineMessage || full == areaTooFewPointsMessage) {
          continue;
        }
        cases++;
        final crosses = full == areaEdgesCrossMessage;
        if (crosses) crossings++;
        expect(
          movedVertexCrosses(moved, index),
          crosses,
          reason: 'ring $ring, point $index moved to $to: full check "$full"',
        );
        // ShapeEdit shows the same in its bar.
        final edit = ShapeEdit.area(AreaGeometry.ring(ring))
            .drag(index, to, start: true);
        expect(edit.error, crosses ? areaEdgesCrossMessage : null);
        expect(edit.acres == null, crosses);
      }
      // Both outcomes were really tried.
      expect(cases, greaterThan(2500));
      expect(crossings, greaterThan(300));
      expect(cases - crossings, greaterThan(300));
    });

    // An "M": a notch from the top down to (30.005, -97.995).
    final notched = [
      p(30.000, -98.000),
      p(30.000, -97.990),
      p(30.010, -97.990),
      p(30.005, -97.995),
      p(30.010, -98.000),
    ];

    test('QA S03-11 AC6 (O12, observation 141): a point moved exactly onto a '
        'non-neighbouring edge touches it and blocks; one millionth of a '
        'degree off (about 11 cm) is clear, in both checks', () {
      expect(validateArea(notched), isNull);
      final onEdge = [...notched]..[3] = p(30.000, -97.995);
      expect(movedVertexCrosses(onEdge, 3), isTrue);
      expect(validateArea(onEdge), areaEdgesCrossMessage);
      final justOff = [...notched]..[3] = p(30.000001, -97.995);
      expect(movedVertexCrosses(justOff, 3), isFalse);
      expect(validateArea(justOff), isNull);
      final edit = ShapeEdit.area(AreaGeometry.ring(notched))
          .drag(3, p(30.000, -97.995), start: true);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.save().geometry, isNull);
      expect(edit.save().edit!.error, areaEdgesCrossMessage);
    });

    test('QA S03-11 AC2 (O12): drawing a point onto an earlier edge blocks '
        'Finish, with the message, and drawing goes on', () {
      final drawing = drawn(Drawing(DrawingTarget.area), [
        ...notched.take(3),
        p(30.000, -97.995),
        p(30.010, -98.000),
      ]);
      final finished = drawing.finish();
      expect(finished.geometry, isNull);
      expect(finished.drawing!.error, areaEdgesCrossMessage);
      expect(finished.drawing!.points, drawing.points);
      expect(drawing.acres, isNull, reason: "Can't be measured");
    });

    test('QA S03-11 AC6 (observation 211): a point dropped exactly on its '
        'neighbour reads as a fold while it is held, and Save then drops the '
        'repeated point (S03-6 AC3) and saves one point fewer', () {
      final square = [
        p(30.00, -98.00),
        p(30.00, -97.99),
        p(30.01, -97.99),
        p(30.01, -98.00),
        p(30.005, -98.005),
      ];
      final edit = ShapeEdit.area(AreaGeometry.ring(square))
          .drag(4, square[3], start: true);
      expect(edit.error, areaEdgesCrossMessage);
      final saved = edit.save().geometry! as AreaGeometry;
      expect(saved.parts.single.outer, hasLength(4));
    });
  });

  group('QA S03-11 AC2 (M4, D15): the limit and the written form', () {
    test('QA S03-11 AC2 (M4): a line of exactly 2,000 points finishes; '
        '2,001 shows "A shape can have up to 2,000 points. This one has '
        '2,001." and drawing goes on', () {
      final points = ringOf(2001);
      final ok = drawn(Drawing(DrawingTarget.line), points.take(2000).toList());
      expect(ok.finish().geometry, isA<LineGeometry>());
      final over = ok.add(points.last);
      final failed = over.finish();
      expect(failed.geometry, isNull);
      expect(
        failed.drawing!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      expect(failed.drawing!.points, hasLength(2001));
    });

    test('QA S03-11 AC2 (M4): an area of exactly 2,000 points finishes; '
        '2,001 is refused; 2,001 taps whose last is the first again is 2,000 '
        'and finishes (the ring closes itself)', () {
      final points = ringOf(2001);
      expect(
        drawn(
          Drawing(DrawingTarget.area),
          points.take(2000).toList(),
        ).finish().geometry,
        isA<AreaGeometry>(),
      );
      expect(
        drawn(Drawing(DrawingTarget.area), points).finish().drawing!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      final closing = drawn(Drawing(DrawingTarget.area), [
        ...points.take(2000),
        points.first,
      ]);
      expect(closing.points, hasLength(2001));
      final area = closing.finish().geometry! as AreaGeometry;
      expect(area.parts.single.outer, hasLength(2000));
    });

    test('QA S03-11 AC6 (M4): a stored line of 2,001 points (from an import) '
        "edits, but Save says it's over the limit and nothing is saved", () {
      final edit = ShapeEdit.line(LineGeometry(ringOf(2001)))
          .drag(0, p(30.52, -98.5), start: true);
      final saved = edit.save();
      expect(saved.geometry, isNull);
      expect(
        saved.edit!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
    });

    test('QA S03-11 AC2 (D15): what each tool finishes is written in one '
        'form: at most 6 decimals, no trailing zeros, longitude first, the '
        'ring closed, and reading it back writes the same text', () {
      final shapes = <Geometry>[
        drawn(Drawing(DrawingTarget.line), [
          p(30.123456789, -98.1),
          p(30.2, -98.20000049),
        ]).finish().geometry!,
        drawn(Drawing(DrawingTarget.area, tool: DrawingTool.rectangle), [
          p(30.75102, -98.67541),
          p(30.7531, -98.671),
        ]).finish().geometry!,
        drawn(Drawing(DrawingTarget.area, tool: DrawingTool.circle), [
          p(30.75102, -98.67541),
          p(30.75202, -98.67541),
        ]).finish().geometry!,
        drawn(Drawing(DrawingTarget.boundary), ringOf(500)).finish().geometry!,
      ];
      for (final shape in shapes) {
        final text = toGeoJson(shape);
        expect(canonicalNumbers(text), isTrue, reason: text);
        expect(toGeoJson(readGeometry(text).geometry!), text);
      }
      expect(
        toGeoJson(shapes.first),
        '{"type":"LineString","coordinates":[[-98.1,30.123457],'
        '[-98.2,30.2]]}',
      );
      final rectangle = toGeoJson(shapes[1]);
      expect(rectangle, startsWith('{"type":"Polygon","coordinates":[[['));
      final ring = (readGeometry(rectangle).geometry! as AreaGeometry)
          .parts
          .single
          .outer;
      expect(ring, hasLength(4));
      // Closed in the text: the first position is written again last.
      expect(rectangle, endsWith('[-98.67541,30.75102]]]}'));
      final circle = readGeometry(toGeoJson(shapes[2])).geometry!;
      expect((circle as AreaGeometry).parts.single.outer, hasLength(64));
    });
  });

  group('QA S03-11 AC1 (D18): lengths and areas on the ellipsoid', () {
    test(
      'QA S03-11 AC1 (D18): a 0.01° box measures within 0.01% of the '
      "WGS84 ellipsoid's exact area at 26°, 30° and 36° N (south to north "
      'Texas), and differs from the sphere by more than 0.1% up to 30° N',
      () {
        for (final south in [26.0, 30.0, 36.0]) {
          final box = [
            p(south, -98.00),
            p(south, -97.99),
            p(south + 0.01, -97.99),
            p(south + 0.01, -98.00),
          ];
          final exact =
              ellipsoidBoxSquareMetres(south, south + 0.01, -98, -97.99) / acre;
          final sphere =
              sphereBoxSquareMetres(south, south + 0.01, -98, -97.99) / acre;
          final drawing = drawn(Drawing(DrawingTarget.area), box);
          final measured = drawing.acres!;
          expect(
            (measured - exact).abs() / exact,
            lessThan(1e-4),
            reason: '$south',
          );
          // The mean-radius sphere is 0.19% high at 26° N and 0.11% at 30°
          // (it happens to agree near 36°).
          if (south <= 30) {
            expect((sphere - exact).abs() / exact, greaterThan(1e-3));
          }
          // The finished shape, its edit and the boundary all read the same.
          final area = drawing.finish().geometry! as AreaGeometry;
          expect(areaAcres(area), measured);
          expect(ShapeEdit.area(area).acres, closeTo(measured, 1e-9));
        }
      },
    );

    test('QA S03-11 AC1 (D18): a ranch-sized boundary in south Texas reads '
        'its ellipsoid acreage to the tenth, where the sphere would be more '
        'than 1.5 acres off', () {
      // About 1,500 acres: 0.0215° by 0.0257° at 27.5° N.
      const south = 27.5;
      const north = 27.5215;
      const west = -98.0257;
      const east = -98.0;
      final exact = ellipsoidBoxSquareMetres(south, north, west, east) / acre;
      final sphere = sphereBoxSquareMetres(south, north, west, east) / acre;
      final measured = areaAcres(
        AreaGeometry.ring([
          p(south, west),
          p(south, east),
          p(north, east),
          p(north, west),
        ]),
      )!;
      expect(roundAcres(measured), roundAcres(exact));
      expect((sphere - exact).abs(), greaterThan(1.5));
    });

    test('QA S03-11 AC1 (D18): a north-south line of 0.1° measures within '
        "0.01% of the meridian arc on the ellipsoid; the drawing bar's line "
        'and an edited line give the same', () {
      for (final south in [26.0, 30.0, 36.0]) {
        final exact = meridianArcMetres(south, south + 0.1);
        final points = [p(south, -98.0), p(south + 0.1, -98.0)];
        final drawing = drawn(Drawing(DrawingTarget.line), points);
        expect(
          (drawing.metres! - exact).abs() / exact,
          lessThan(1e-4),
          reason: '$south',
        );
        expect(ShapeEdit.line(LineGeometry(points)).metres, drawing.metres);
      }
    });
  });

  group('QA S03-11 AC5 (D03-110): the tools at 180° and the poles', () {
    test('QA S03-11 AC5 (D03-110): a circle reaching past 180° or a pole is '
        'refused with the message, never throws, and the centre stays', () {
      final cases = [
        (p(30.0, 179.995), p(30.0, 179.98)),
        (p(30.0, -179.995), p(30.0, -179.98)),
        (p(30.0, 179.999999), p(30.001, 179.999999)),
        (p(89.999, 0.0), p(89.995, 0.0)),
        (p(90.0, 0.0), p(89.999, 0.0)),
        (p(-89.999, 45.0), p(-89.995, 45.0)),
      ];
      for (final (centre, edge) in cases) {
        final drawing = drawn(
          Drawing(DrawingTarget.area, tool: DrawingTool.circle),
          [centre, edge],
        );
        expect(drawing.error, circleOutOfRangeMessage, reason: '$centre');
        expect(drawing.points, [centre]);
        expect(drawing.canFinish, isFalse);
        expect(drawing.shape, [centre]);
        expect(drawing.acres, isNull);
        // Undo takes the centre back and clears the message.
        final undone = drawing.undo();
        expect(undone.points, isEmpty);
        expect(undone.error, isNull);
      }
      // The same circle well inside the ranges is made.
      final inside = drawn(
        Drawing(DrawingTarget.boundary, tool: DrawingTool.circle),
        [p(30.0, 179.9), p(30.0, 179.89)],
      );
      expect(inside.error, isNull);
      expect(inside.finish().geometry, isA<AreaGeometry>());
    });

    test('QA S03-11 AC5: a rectangle with a corner at a pole or on 180° is '
        'made without throwing; two corners across 180° make the box the '
        'long way round (observation 212: no check, as geometry.dart '
        'assumes Texas)', () {
      final atPole = drawn(
        Drawing(DrawingTarget.area, tool: DrawingTool.rectangle),
        [p(89.99, 0.0), p(90.0, 10.0)],
      );
      expect(atPole.error, isNull);
      expect(atPole.shape, hasLength(4));
      final across = drawn(
        Drawing(DrawingTarget.area, tool: DrawingTool.rectangle),
        [p(30.0, 179.99), p(30.01, -179.99)],
      );
      expect(across.error, isNull);
      final shape = across.finish().geometry;
      expect(shape, isA<AreaGeometry>());
      // Not the 2 km box across the line: one about 35,000 km wide.
      expect(boundsOf(shape!).northEast.longitude, 179.99);
      expect(boundsOf(shape).southWest.longitude, -179.99);
      expect(across.acres, greaterThan(1e6));
    });

    test("QA S03-11 AC3 AC5: Undo after the rectangle's refused second tap "
        'takes back the first corner and clears the message', () {
      final drawing = drawn(
        Drawing(DrawingTarget.area, tool: DrawingTool.rectangle),
        [p(30.0, -98.0), p(30.0, -97.99)],
      );
      expect(drawing.error, rectangleCornersMessage);
      expect(drawing.points, [p(30.0, -98.0)]);
      final undone = drawing.undo();
      expect(undone.points, isEmpty);
      expect(undone.error, isNull);
      expect(undone.canUndo, isFalse);
    });
  });
}
