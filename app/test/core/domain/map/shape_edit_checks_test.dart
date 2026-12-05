// S04-33 AC1 (the rule, without a map): while a handle moves only its two
// edges are checked; when the drag ends S03-6 AC4's full check runs once,
// and a crossing found anywhere keeps its message and no acreage until it
// is fixed (observation 213).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A notch down from the top edge, with a bulge on each side, so the east
/// bulge's edges stay clear of the notch's (QA round 12a's shape).
final notched = [
  p(30.000, -98.000),
  p(30.000, -97.990),
  p(30.005, -97.985),
  p(30.010, -97.990),
  p(30.005, -97.995),
  p(30.010, -98.000),
  p(30.005, -98.005),
];

/// One whole drag of handle [index] through [to], then let go.
ShapeEdit dragAndEnd(ShapeEdit edit, int index, List<GeoPoint> to) {
  var moved = edit;
  for (final (i, point) in to.indexed) {
    moved = moved.drag(index, point, start: i == 0);
  }
  return moved.dragEnded();
}

void main() {
  late ShapeEdit start;
  late int notch;
  late int eastBulge;

  setUp(() {
    start = ShapeEdit.area(AreaGeometry.ring(notched));
    notch = start.points.indexOf(p(30.005, -97.995));
    eastBulge = start.points.indexOf(p(30.005, -97.985));
    expect(notch, isNot(-1));
    expect(eastBulge, isNot(-1));
    expect(start.error, isNull);
    expect(start.acres, isNotNull);
  });

  group('S04-33 AC1: the full check when a drag ends', () {
    test('S04-33 AC1: a crossing made by one drag stays, with no acreage, '
        'while another handle whose edges are clear moves and after it is '
        'let go', () {
      // The notch pulled down through the bottom edge.
      var edit = dragAndEnd(start, notch, [p(29.995, -97.995)]);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.acres, isNull);

      // The east bulge moves a little: its own edges cross nothing.
      edit = edit.drag(eastBulge, p(30.005, -97.9845), start: true);
      expect(movedVertexCrosses(edit.points, eastBulge), isFalse);
      expect(edit.error, areaEdgesCrossMessage, reason: 'while it moves');
      expect(edit.acres, isNull);
      edit = edit.drag(eastBulge, p(30.005, -97.984), start: false);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.acres, isNull);
      edit = edit.dragEnded();
      expect(edit.error, areaEdgesCrossMessage, reason: 'once it is let go');
      expect(edit.acres, isNull);
      expect(edit.save().geometry, isNull);
    });

    test('S04-33 AC1: once a drag fixes the crossing, the message goes and '
        'the acreage shows when it is let go', () {
      var edit = dragAndEnd(start, notch, [p(29.995, -97.995)]);
      edit = dragAndEnd(edit, eastBulge, [p(30.005, -97.984)]);
      expect(edit.error, areaEdgesCrossMessage);

      // The notch moved back: until the drag ends, the crossing the last
      // full check found still shows.
      edit = edit.drag(notch, p(30.005, -97.995), start: true);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.acres, isNull);
      edit = edit.dragEnded();
      expect(edit.error, isNull);
      expect(edit.acres, isNotNull);
      expect(edit.save().geometry, isNotNull);
    });

    test('S04-33 AC1: a crossing at the moved edges shows while the handle '
        'moves, and goes as the handle moves clear, as today', () {
      var edit = start.drag(notch, p(29.995, -97.995), start: true);
      expect(edit.error, areaEdgesCrossMessage);
      edit = edit.drag(notch, p(30.004, -97.995), start: false);
      expect(edit.error, isNull);
      expect(edit.acres, isNotNull);
      edit = edit.dragEnded();
      expect(edit.error, isNull);
    });

    test('S04-33 AC1: a stored area that crosses (O12) keeps its message '
        'when a point the crossing doesn\'t involve moves', () {
      var edit = ShapeEdit.area(
        AreaGeometry.ring([
          p(30.00, -98.00),
          p(30.01, -97.99),
          p(30.01, -98.00),
          p(30.00, -97.99),
          p(29.995, -97.995),
        ]),
      );
      expect(edit.error, areaEdgesCrossMessage);
      edit = edit.drag(4, p(29.994, -97.995), start: true);
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.acres, isNull);
      edit = edit.dragEnded();
      expect(edit.error, areaEdgesCrossMessage);
      expect(edit.acres, isNull);
    });

    test('S04-33 AC1: Undo brings back the message the full check gave '
        'before the move', () {
      final crossed = dragAndEnd(start, notch, [p(29.995, -97.995)]);
      final fixed = dragAndEnd(crossed, notch, [p(30.005, -97.995)]);
      expect(fixed.error, isNull);
      final undone = fixed.undo();
      expect(undone.points, crossed.points);
      expect(undone.error, areaEdgesCrossMessage);
      expect(undone.acres, isNull);
      // A move after Undo still keeps it while the handle moves.
      final moving = undone.drag(eastBulge, p(30.005, -97.984), start: true);
      expect(moving.error, areaEdgesCrossMessage);
      expect(undone.undo().error, isNull);
    });

    test('S04-33 AC1: a line is unchanged when a drag ends; Save checks '
        'it', () {
      final line = ShapeEdit.line(
        LineGeometry([p(30.00, -98.00), p(30.01, -98.00), p(30.01, -97.99)]),
      );
      final moved = line.drag(1, p(30.02, -98.00), start: true);
      expect(identical(moved.dragEnded(), moved), isTrue);
      expect(moved.error, isNull);
    });

    test('S04-33 AC1: over 400 random drags, once each is let go the bar '
        'measures the shape exactly when Save would store it', () {
      final random = math.Random(33);
      var edit = start;
      for (var i = 0; i < 400; i++) {
        final index = random.nextInt(edit.points.length);
        final from = edit.points[index];
        final to = [
          for (var step = 1; step <= 3; step++)
            p(
              from.latitude + (random.nextDouble() - 0.5) * 0.004 * step,
              from.longitude + (random.nextDouble() - 0.5) * 0.004 * step,
            ),
        ];
        edit = dragAndEnd(edit, index, to);
        final refused = edit.save().geometry == null;
        expect(edit.acres == null, refused, reason: 'move $i');
        expect(edit.error == null, !refused, reason: 'move $i');
        if (random.nextInt(4) == 0) {
          edit = edit.undo();
          expect(
            edit.acres == null,
            edit.save().geometry == null,
            reason: 'undo after move $i',
          );
        }
      }
    });
  });
}
