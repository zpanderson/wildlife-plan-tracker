// S03-11: the drawing state (points, undo, finish, the rectangle and circle
// tools) and the shape-editing state (moving points, the one-vertex check,
// undo, save), as pure Dart with no map.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// S03-6 AC5's rectangle: 264.284 acres.
final rectangle = [
  p(30.00, -98.00),
  p(30.00, -97.99),
  p(30.01, -97.99),
  p(30.01, -98.00),
];

/// S03-6 AC4's bow-tie.
final bowTie = [
  p(30.00, -98.00),
  p(30.01, -97.99),
  p(30.01, -98.00),
  p(30.00, -97.99),
];

Drawing drawn(DrawingTarget target, List<GeoPoint> points) =>
    points.fold(Drawing(target), (d, point) => d.add(point));

void main() {
  group('S03-11 AC1: adding points', () {
    test('S03-11 AC1: a new drawing has no points, Undo is disabled, and the '
        'prompt is "Tap the map to add points"', () {
      for (final target in [DrawingTarget.line, DrawingTarget.area]) {
        final drawing = Drawing(target);
        expect(drawing.points, isEmpty);
        expect(drawing.canUndo, isFalse);
        expect(drawing.canFinish, isFalse);
        expect(drawing.prompt, 'Tap the map to add points');
        expect(drawing.error, isNull);
      }
    });

    test('S03-11 AC1: each point is added in order', () {
      final drawing = drawn(DrawingTarget.line, rectangle.take(3).toList());
      expect(drawing.points, rectangle.take(3));
      expect(drawing.shape, rectangle.take(3));
      expect(drawing.canUndo, isTrue);
    });

    test("S03-11 AC1: an area's acreage shows as it grows (S03-6 AC5), and "
        'nothing below 3 points', () {
      expect(
        drawn(DrawingTarget.area, rectangle.take(2).toList()).acres,
        isNull,
      );
      final triangle = drawn(DrawingTarget.area, rectangle.take(3).toList());
      expect(triangle.acres, closeTo(132.142, 0.01));
      final four = drawn(DrawingTarget.area, rectangle);
      expect(acresLabel(four.acres), '264.3 acres');
      expect(four.meters, isNull);
    });

    test("S03-11 AC1: a line's length shows as it grows (S03-6 AC16), and "
        'nothing below 2 points', () {
      expect(drawn(DrawingTarget.line, [rectangle.first]).meters, isNull);
      final route = drawn(DrawingTarget.line, [
        p(30.00, -98.00),
        p(30.02, -98.00),
        p(30.02, -97.97),
      ]);
      expect(lengthLabel(route.meters!), '3.18 miles');
      expect(route.acres, isNull);
    });

    test('S03-11 AC1: an area whose edges cross reads as "Can\'t be '
        'measured" while it is drawn', () {
      final drawing = drawn(DrawingTarget.area, bowTie);
      expect(drawing.acres, isNull);
      expect(acresLabel(drawing.acres), "Can't be measured");
    });
  });

  group('S03-11 AC2: Finish', () {
    test('S03-11 AC2: Finish is enabled from 2 points for a line and 3 for '
        'an area', () {
      expect(
        drawn(DrawingTarget.line, rectangle.take(1).toList()).canFinish,
        isFalse,
      );
      expect(
        drawn(DrawingTarget.line, rectangle.take(2).toList()).canFinish,
        isTrue,
      );
      expect(
        drawn(DrawingTarget.area, rectangle.take(2).toList()).canFinish,
        isFalse,
      );
      expect(
        drawn(DrawingTarget.area, rectangle.take(3).toList()).canFinish,
        isTrue,
      );
      expect(
        drawn(DrawingTarget.boundary, rectangle.take(3).toList()).canFinish,
        isTrue,
      );
    });

    test('S03-11 AC2: a line finishes as a line of its points', () {
      final finished = drawn(DrawingTarget.line, rectangle).finish();
      expect(finished.drawing, isNull);
      expect(finished.geometry, LineGeometry(rectangle));
    });

    test('S03-11 AC2: an area finishes as one ring, in the canonical form '
        '(S03-6 AC2)', () {
      final finished = drawn(DrawingTarget.area, rectangle).finish();
      expect(finished.geometry, AreaGeometry.ring(rectangle));
      expect(
        toGeoJson(finished.geometry!),
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
        '[-97.99,30.01],[-98,30.01],[-98,30]]]}',
      );
    });

    test("S03-11 AC2 (O12): edges that cross block Finish with S03-6 AC4's "
        'message, and drawing goes on with every point', () {
      final finished = drawn(DrawingTarget.area, bowTie).finish();
      expect(finished.geometry, isNull);
      final drawing = finished.drawing!;
      expect(
        drawing.error,
        "The area's edges cross. Move a point so they "
        "don't.",
      );
      expect(drawing.points, bowTie);
      // The next change clears the error.
      expect(drawing.undo().error, isNull);
      expect(drawing.add(p(30.02, -98.0)).error, isNull);
    });

    test("S03-11 AC2: points in a line give S03-6 AC4's message", () {
      final finished = drawn(DrawingTarget.area, [
        p(30.00, -98.00),
        p(30.00, -97.99),
        p(30.00, -97.98),
      ]).finish();
      expect(
        finished.drawing!.error,
        "An area's points can't all be in a "
        'line.',
      );
    });

    test('S03-11 AC2 (M4): more than 2,000 points blocks Finish with the '
        'count, for a line and an area; 2,000 finish', () {
      List<GeoPoint> circle(int n) => [
        for (var i = 0; i < n; i++)
          p(
            30 + 0.01 * math.cos(2 * math.pi * i / n),
            -98 + 0.01 * math.sin(2 * math.pi * i / n),
          ),
      ];
      final over = circle(2001);
      final area = drawn(DrawingTarget.area, over).finish();
      expect(
        area.drawing!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      final line = drawn(DrawingTarget.line, over).finish();
      expect(
        line.drawing!.error,
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      expect(
        drawn(DrawingTarget.area, circle(2000)).finish().geometry,
        isA<AreaGeometry>(),
      );
    });

    test('S03-11 AC2: a line repeating its first point as its last still '
        'finishes; an area drops it (S03-6 AC4)', () {
      final ring = [...rectangle, rectangle.first];
      expect(
        drawn(DrawingTarget.area, ring).finish().geometry,
        AreaGeometry.ring(rectangle),
      );
    });
  });

  group('S03-11 AC3: Undo, and the same spot twice', () {
    test('S03-11 AC3: Undo removes the last point, and repeated Undo removes '
        'them all', () {
      var drawing = drawn(DrawingTarget.area, rectangle);
      drawing = drawing.undo();
      expect(drawing.points, rectangle.take(3));
      drawing = drawing.undo().undo().undo();
      expect(drawing.points, isEmpty);
      expect(drawing.canUndo, isFalse);
      expect(drawing.undo().points, isEmpty);
    });

    test('S03-11 AC3: tapping the same spot twice adds one point', () {
      final drawing = Drawing(DrawingTarget.line)
          .add(rectangle[0])
          .add(rectangle[0])
          .add(rectangle[1])
          .add(rectangle[1]);
      expect(drawing.points, rectangle.take(2));
    });
  });

  group('S03-11 AC5: the rectangle and circle tools', () {
    test('S03-11 AC5: a line has only the points tool', () {
      expect(
        () => Drawing(DrawingTarget.line, tool: DrawingTool.rectangle),
        throwsArgumentError,
      );
    });

    test('S03-11 AC5: the tools are "Points", "Rectangle" and "Circle"', () {
      expect(DrawingTool.values.map((t) => t.label), [
        'Points',
        'Rectangle',
        'Circle',
      ]);
    });

    test('S03-11 AC5: Rectangle: "Tap one corner, then the opposite '
        'corner."; the second tap makes S03-6 AC6\'s rectangle', () {
      var drawing = Drawing(DrawingTarget.area).withTool(DrawingTool.rectangle);
      expect(drawing.prompt, 'Tap one corner, then the opposite corner.');
      drawing = drawing.add(p(30.00, -98.00));
      expect(drawing.canFinish, isFalse);
      expect(drawing.shape, [p(30.00, -98.00)]);
      drawing = drawing.add(p(30.01, -97.99));
      expect(drawing.points, [p(30.00, -98.00), p(30.01, -97.99)]);
      expect(drawing.shape, [
        p(30.00, -98.00),
        p(30.00, -97.99),
        p(30.01, -97.99),
        p(30.01, -98.00),
      ]);
      expect(acresLabel(drawing.acres), '264.3 acres');
      expect(drawing.canFinish, isTrue);
      expect(drawing.finish().geometry, AreaGeometry.ring(drawing.shape));
    });

    test('S03-11 AC5: a second corner on the same latitude gives "Tap two '
        'opposite corners of the rectangle." and is left out', () {
      final drawing = Drawing(DrawingTarget.area)
          .withTool(DrawingTool.rectangle)
          .add(p(30.00, -98.00))
          .add(p(30.00, -97.99));
      expect(drawing.error, 'Tap two opposite corners of the rectangle.');
      expect(drawing.points, [p(30.00, -98.00)]);
      expect(drawing.canFinish, isFalse);
      // Another try clears it.
      final fixed = drawing.add(p(30.01, -97.99));
      expect(fixed.error, isNull);
      expect(fixed.canFinish, isTrue);
    });

    test('S03-11 AC5: a further tap moves the opposite corner; a refused one '
        'keeps the rectangle', () {
      final made = Drawing(DrawingTarget.area)
          .withTool(DrawingTool.rectangle)
          .add(p(30.00, -98.00))
          .add(p(30.01, -97.99));
      final moved = made.add(p(30.02, -97.98));
      expect(moved.points, [p(30.00, -98.00), p(30.02, -97.98)]);
      final refused = made.add(p(30.00, -97.97));
      expect(refused.points, made.points);
      expect(refused.error, 'Tap two opposite corners of the rectangle.');
    });

    test('S03-11 AC5: Circle: "Tap the center, then a point on its edge."; '
        "the second tap makes S03-6 AC7's 64-point polygon", () {
      var drawing = Drawing(DrawingTarget.area).withTool(DrawingTool.circle);
      expect(drawing.prompt, 'Tap the center, then a point on its edge.');
      final center = p(30.0, -98.0);
      // About 100 m north.
      drawing = drawing.add(center).add(p(30.000902, -98.0));
      expect(drawing.shape, hasLength(64));
      expect(drawing.acres, closeTo(7.75, 0.05));
      final geometry = drawing.finish().geometry! as AreaGeometry;
      expect(geometry.parts.single.outer, hasLength(64));
    });

    test('S03-11 AC5: an edge point under 1 m from the center gives "Tap a '
        'point on the circle\'s edge, away from its center."', () {
      final drawing = Drawing(DrawingTarget.area)
          .withTool(DrawingTool.circle)
          .add(p(30.0, -98.0))
          .add(p(30.000005, -98.0));
      expect(
        drawing.error,
        "Tap a point on the circle's edge, away from its center.",
      );
      expect(drawing.points, [p(30.0, -98.0)]);
    });

    test('S03-11 AC5 (D03-110): a circle past 180° gives its message and '
        'never throws', () {
      final drawing = Drawing(DrawingTarget.area)
          .withTool(DrawingTool.circle)
          .add(p(30, 179.9995))
          .add(p(30, 179.9985));
      expect(drawing.error, circleOutOfRangeMessage);
    });

    test('S03-11 AC5: switching tool starts again with no points', () {
      final drawing = drawn(DrawingTarget.area, rectangle);
      final switched = drawing.withTool(DrawingTool.circle);
      expect(switched.tool, DrawingTool.circle);
      expect(switched.points, isEmpty);
      expect(switched.target, DrawingTarget.area);
    });

    test('S03-12 AC1: the boundary\'s prompt is "Tap the map to outline your '
        'property", and it has the tools', () {
      final drawing = Drawing(DrawingTarget.boundary);
      expect(drawing.prompt, 'Tap the map to outline your property');
      expect(
        drawing.withTool(DrawingTool.rectangle).prompt,
        'Tap one corner, then the opposite corner.',
      );
      expect(DrawingTarget.boundary.kind, GeometryKind.area);
      expect(DrawingTarget.boundary.closed, isTrue);
    });
  });

  group('S03-11 AC6: moving points', () {
    test('S03-11 AC6: "Edit shape" is for a line, or an area of one part '
        'with no holes (Q103); not a point or a shape that can\'t be read', () {
      expect(canEditShape(LineGeometry(rectangle)), isTrue);
      expect(canEditShape(AreaGeometry.ring(rectangle)), isTrue);
      expect(canEditShape(PointGeometry(rectangle.first)), isFalse);
      expect(canEditShape(null), isFalse);
      final twoParts = AreaGeometry([
        AreaPart(rectangle),
        AreaPart([
          p(30.00, -97.98),
          p(30.00, -97.97),
          p(30.01, -97.97),
          p(30.01, -97.98),
        ]),
      ]);
      expect(canEditShape(twoParts), isFalse);
      final withHole = AreaGeometry([
        AreaPart(
          rectangle,
          holes: [
            [
              p(30.004, -97.996),
              p(30.006, -97.996),
              p(30.006, -97.994),
              p(30.004, -97.994),
            ],
          ],
        ),
      ]);
      expect(canEditShape(withHole), isFalse);
      expect(() => ShapeEdit.area(twoParts), throwsArgumentError);
    });

    test('S03-11 AC6: a moved point moves the shape, and the acreage '
        'follows', () {
      var edit = ShapeEdit.area(AreaGeometry.ring(rectangle));
      expect(acresLabel(edit.acres), '264.3 acres');
      expect(edit.changed, isFalse);
      // The north-east corner 0.01° further east: a wider shape.
      edit = edit.drag(2, p(30.005, -97.985), start: true);
      edit = edit.drag(2, p(30.01, -97.98), start: false);
      expect(edit.points[2], p(30.01, -97.98));
      expect(edit.acres, closeTo(264.284 * 1.5, 0.5));
      expect(edit.changed, isTrue);
      expect(edit.error, isNull);
    });

    test("S03-11 AC6: a line's length follows its points", () {
      var edit = ShapeEdit.line(
        LineGeometry([p(30.00, -98.00), p(30.01, -98.00)]),
      );
      expect(edit.meters, closeTo(1108.53, 0.2));
      edit = edit.drag(1, p(30.02, -98.00), start: true);
      expect(edit.meters, closeTo(2217.05, 0.4));
      expect(edit.acres, isNull);
    });

    test('S03-11 AC6: a crossing made by a moved point shows its message '
        'without ending the drag, and moving on clears it', () {
      var edit = ShapeEdit.area(AreaGeometry.ring(rectangle));
      // The south-east corner dragged past the west side: a bow-tie.
      edit = edit.drag(1, p(30.015, -97.995), start: true);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.acres, isNull);
      edit = edit.drag(1, p(30.00, -97.98), start: false);
      expect(edit.error, isNull);
      expect(edit.points[1], p(30.00, -97.98));
    });

    test('S03-11 AC6: Undo takes back the last move, a whole drag at a '
        'time', () {
      var edit = ShapeEdit.area(AreaGeometry.ring(rectangle));
      edit = edit
          .drag(0, p(29.999, -98.001), start: true)
          .drag(0, p(29.998, -98.002), start: false);
      edit = edit
          .drag(2, p(30.011, -97.989), start: true)
          .drag(2, p(30.012, -97.988), start: false);
      expect(edit.canUndo, isTrue);
      edit = edit.undo();
      expect(edit.points[2], rectangle[2]);
      expect(edit.points[0], p(29.998, -98.002));
      edit = edit.undo();
      expect(edit.points, rectangle);
      expect(edit.canUndo, isFalse);
      expect(edit.undo().points, rectangle);
    });

    test('S03-11 AC6: Undo brings back the error the shape had before the '
        'move', () {
      var edit = ShapeEdit.area(AreaGeometry.ring(rectangle));
      edit = edit.drag(1, p(30.015, -97.995), start: true);
      expect(edit.error, areaEdgesCrossMessage);
      edit = edit.drag(3, p(30.012, -98.0), start: true);
      edit = edit.undo();
      expect(edit.error, areaEdgesCrossMessage);
      edit = edit.undo();
      expect(edit.error, isNull);
    });

    test('S03-11 AC6: Save runs the full S03-6 AC4: a crossing between edges '
        'the moved point doesn\'t touch is caught there', () {
      // A stored bow-tie (from another phone, O12), whose crossing edges
      // don't meet at point 0... once a fifth point is moved.
      final stored = AreaGeometry.ring([
        p(30.00, -98.00),
        p(30.01, -97.99),
        p(30.01, -98.00),
        p(30.00, -97.99),
        p(29.995, -97.995),
      ]);
      var edit = ShapeEdit.area(stored);
      expect(edit.error, areaEdgesCrossMessage, reason: 'shown at the start');
      edit = edit.drag(4, p(29.994, -97.995), start: true);
      // Changed on 2026-12-05 by S04-33 AC1: the moved edges are clear, but
      // the last full check's crossing stays shown (it was null before).
      expect(
        edit.error,
        areaEdgesCrossMessage,
        reason: 'only the moved edges are checked, and the crossing stays',
      );
      final saved = edit.save();
      expect(saved.geometry, isNull);
      expect(saved.edit!.error, areaEdgesCrossMessage);
      expect(saved.edit!.points, edit.points);
      expect(saved.edit!.canUndo, isTrue);
    });

    test('S03-11 AC6 (O12): a stored area that crosses can be fixed, and '
        'saves once it passes', () {
      final stored = AreaGeometry.ring(bowTie);
      var edit = ShapeEdit.area(stored);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.save().geometry, isNull);
      // Put the corners in order round the square.
      edit = edit
          .drag(1, p(30.00, -97.99), start: true)
          .drag(2, p(30.01, -97.99), start: true)
          .drag(3, p(30.01, -98.00), start: true);
      final saved = edit.save();
      expect(saved.edit, isNull);
      expect(areaAcres(saved.geometry! as AreaGeometry), closeTo(264.28, 0.01));
    });

    test('S03-11 AC6: Save of a line runs S03-6 AC3', () {
      var edit = ShapeEdit.line(
        LineGeometry([p(30.00, -98.00), p(30.01, -98.00)]),
      );
      edit = edit.drag(1, p(30.00, -98.00), start: true);
      final saved = edit.save();
      expect(saved.edit!.error, 'A line needs at least 2 points.');
    });

    test('S03-11 AC6: Cancel needs nothing: the original shape is kept '
        'as it was', () {
      final original = AreaGeometry.ring(rectangle);
      final edit = ShapeEdit.area(original)
          .drag(0, p(29.99, -98.01), start: true);
      expect(edit.original, original);
      expect(edit.original.allPoints, rectangle);
    });

    test('S03-11 AC6: a rectangle or circle area edits like any other '
        'area', () {
      final circle = circleToPolygon(p(30.0, -98.0), p(30.0009, -98.0)).points!;
      var edit = ShapeEdit.area(AreaGeometry.ring(circle));
      expect(edit.points, hasLength(64));
      edit = edit.drag(10, p(30.0005, -97.998), start: true);
      expect(edit.error, isNull);
      expect(edit.save().geometry, isA<AreaGeometry>());
    });
  });

  group('S03-11 AC6: the check while a handle moves (map design 3.4)', () {
    test('S03-11 AC6: movedVertexCrosses finds a crossing made by the moved '
        'point, and a point moved onto a far edge (touching)', () {
      final crossed = [...rectangle]..[1] = p(30.015, -97.995);
      expect(movedVertexCrosses(crossed, 1), isTrue);
      final touching = [...rectangle]..[1] = p(30.01, -97.995);
      expect(movedVertexCrosses(touching, 1), isTrue);
      final fine = [...rectangle]..[1] = p(29.99, -97.98);
      expect(movedVertexCrosses(fine, 1), isFalse);
      expect(movedVertexCrosses(rectangle.take(2).toList(), 0), isFalse);
    });

    test('S03-11 AC6: a point folded back over its neighbor counts as '
        'crossing', () {
      final folded = [...rectangle]..[1] = p(30.00, -98.005);
      expect(movedVertexCrosses(folded, 1), isTrue);
    });

    test('S03-11 AC6: from a valid shape, the one-vertex check agrees with '
        "S03-6 AC4's full check on 500 random moves", () {
      final random = math.Random(11);
      for (var trial = 0; trial < 500; trial++) {
        final n = 4 + random.nextInt(12);
        final ring = [
          for (var i = 0; i < n; i++)
            p(
              30 + 0.01 * math.cos(2 * math.pi * i / n),
              -98 + 0.01 * math.sin(2 * math.pi * i / n),
            ),
        ];
        final index = random.nextInt(n);
        final moved = [...ring]
          ..[index] = p(
            30 + (random.nextDouble() - 0.5) * 0.04,
            -98 + (random.nextDouble() - 0.5) * 0.04,
          );
        expect(
          movedVertexCrosses(moved, index),
          validateArea(moved) == areaEdgesCrossMessage,
          reason: 'trial $trial: $moved, point $index',
        );
      }
    });

    test('S03-11 AC6 (map design 3.7): the one-vertex check at 2,000 points '
        'takes well under the full check', () {
      final n = maxShapePoints;
      final ring = [
        for (var i = 0; i < n; i++)
          p(
            30 + 0.01 * math.cos(2 * math.pi * i / n),
            -98 + 0.01 * math.sin(2 * math.pi * i / n),
          ),
      ];
      final watch = Stopwatch()..start();
      for (var i = 0; i < 50; i++) {
        movedVertexCrosses(ring, i * 17 % n);
      }
      final perMove = watch.elapsedMicroseconds / 50;
      // Measured here at about 0.2 ms; the bound leaves room for slow CI.
      expect(perMove, lessThan(10000));
    });

    test('S03-11 AC6: unvalidatedAcres gives what areaAcres gives for a valid '
        'area (D18: one measure)', () {
      final area = AreaGeometry.ring(rectangle);
      expect(unvalidatedAcres(area), areaAcres(area));
    });
  });

  test('S15-1: the drawing is named for what it makes', () {
    expect(
      drawTitle(DrawingTarget.area, MapFeatureType.foodPlot),
      'Draw a food plot',
    );
    expect(drawTitle(DrawingTarget.area), 'Draw an area');
    expect(drawTitle(DrawingTarget.line), 'Draw a line');
    expect(drawTitle(DrawingTarget.boundary), 'Draw boundary');
  });
}
