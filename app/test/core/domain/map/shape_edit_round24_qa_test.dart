// QA round 24 (S04-33 AC1, the rule): the bar's acreage against Save's
// check. A stored area of more than 2,000 points keeps the point limit's
// message through its drags; while a handle is held, the only problem the
// bar can miss is a shape squeezed "in a line" (under 1 square meter),
// which the full check catches when the handle is let go (observation 92);
// a crossing is never missed while a handle is held.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// [count] points on a circle of about [radiusDegrees] around a ranch.
List<GeoPoint> circle(int count, {double radiusDegrees = 0.01}) => [
  for (var i = 0; i < count; i++)
    p(
      30.5 + radiusDegrees * math.sin(2 * math.pi * i / count),
      -98.5 + radiusDegrees * math.cos(2 * math.pi * i / count),
    ),
];

void main() {
  group('QA S04-33 AC1: the point limit', () {
    test('QA S04-33 AC1: a stored area of 2,001 points keeps "A shape can '
        'have up to 2,000 points…" and no acreage while a handle is held, '
        'after it is let go and after Undo; Save refuses it', () {
      final ring = circle(2001);
      final message = tooManyPointsMessage(2001);
      var edit = ShapeEdit.area(AreaGeometry.ring(ring));
      expect(edit.error, message);
      expect(edit.acres, isNull);
      // A small move whose edges stay clear.
      final moved = p(ring[10].latitude + 0.00001, ring[10].longitude);
      edit = edit.drag(10, moved, start: true);
      expect(edit.error, message, reason: 'while the handle is held');
      expect(edit.acres, isNull);
      edit = edit.dragEnded();
      expect(edit.error, message, reason: 'once it is let go');
      expect(edit.acres, isNull);
      expect(edit.changed, isTrue);
      final saved = edit.save();
      expect(saved.geometry, isNull);
      expect(saved.edit!.error, message);
      edit = saved.edit!.undo();
      expect(edit.error, message, reason: 'after Undo');
      expect(edit.acres, isNull);
      expect(edit.changed, isFalse);
    });

    test('QA S04-33 AC1: an area of exactly 2,000 points is measured while '
        'edited, and Save takes it', () {
      final ring = circle(2000);
      var edit = ShapeEdit.area(AreaGeometry.ring(ring));
      expect(edit.error, isNull);
      expect(edit.acres, isNotNull);
      edit = edit
          .drag(
            10,
            p(ring[10].latitude + 0.00001, ring[10].longitude),
            start: true,
          )
          .dragEnded();
      expect(edit.error, isNull);
      expect(edit.acres, isNotNull);
      expect(edit.save().geometry, isA<AreaGeometry>());
    });
  });

  group('QA S04-33 AC1: a shape squeezed while a handle is held', () {
    // A thin triangle: a base of about 14.5 m, the apex 11 m off it.
    final a = p(30.000000, -98.000000);
    final b = p(30.000000, -97.999850);
    final apex = p(30.000100, -97.999925);
    // The apex moved to about 0.11 m off the base: about 0.8 square meters,
    // "in a line" for Save, but more than the 0.01 m at which the moved
    // edges count as touching.
    final squeezed = p(30.000001, -97.999925);

    test('QA S04-33 AC1 (as built, observation 92): while the handle is '
        'held, the bar measures the squeezed shape ("<0.1 acres"), which '
        'Save refuses; once let go, "in a line" and no acreage', () {
      var edit = ShapeEdit.area(AreaGeometry.ring([a, b, apex]));
      expect(edit.error, isNull);
      edit = edit.drag(2, squeezed, start: true);
      expect(validateArea(edit.points), areaInALineMessage);
      expect(edit.error, isNull, reason: 'only the two moved edges checked');
      expect(edit.acres, isNotNull);
      expect(acresLabel(edit.acres), '<0.1 acres');

      edit = edit.dragEnded();
      expect(edit.error, areaInALineMessage);
      expect(edit.acres, isNull);
      expect(edit.save().geometry, isNull);
    });

    test('QA S04-33 AC1: Save pressed while the handle is still held runs '
        'the full check and refuses the squeezed shape', () {
      final edit = ShapeEdit.area(AreaGeometry.ring([a, b, apex]))
          .drag(2, squeezed, start: true);
      final saved = edit.save();
      expect(saved.geometry, isNull);
      expect(saved.edit!.error, areaInALineMessage);
      expect(saved.edit!.acres, isNull);
    });
  });

  group('QA S04-33 AC1: a handle dropped on its neighbor (Sprint 3 '
      'observation 211)', () {
    test('QA S04-33 AC1: while held the bar says the edges cross; once let '
        'go, the full check drops the repeated point as Save does, so the '
        'bar measures and Save stores one point fewer', () {
      final square = [
        p(30.00, -98.00),
        p(30.00, -97.99),
        p(30.01, -97.99),
        p(30.01, -98.00),
        p(30.005, -98.005),
      ];
      var edit = ShapeEdit.area(AreaGeometry.ring(square));
      edit = edit.drag(4, square[3], start: true);
      expect(edit.error, areaEdgesCrossMessage, reason: 'a fold, while held');
      expect(edit.acres, isNull);
      edit = edit.dragEnded();
      expect(edit.error, isNull);
      expect(edit.acres, isNotNull);
      final saved = edit.save().geometry! as AreaGeometry;
      expect(saved.parts.single.outer, hasLength(4));
    });
  });

  group('QA S04-33 AC1: random drags while a handle is held', () {
    test('QA S04-33 AC1: over 3,000 random moves of held handles on '
        'star-shaped areas, whenever the bar measures, Save\'s check finds '
        'nothing or only "in a line": a crossing is never measured', () {
      final random = math.Random(2412);
      var measuredFine = 0;
      var measuredInALine = 0;
      var refusedShown = 0;
      for (var shape = 0; shape < 60; shape++) {
        final n = 4 + random.nextInt(9);
        final ring = [
          for (var i = 0; i < n; i++)
            () {
              final angle = 2 * math.pi * i / n;
              final r = 0.002 + random.nextDouble() * 0.004;
              return p(30.0 + r * math.sin(angle), -98.0 + r * math.cos(angle));
            }(),
        ];
        var edit = ShapeEdit.area(AreaGeometry.ring(ring));
        expect(edit.error, isNull, reason: 'a star-shaped start is valid');
        for (var drag = 0; drag < 10; drag++) {
          final index = random.nextInt(n);
          for (var step = 0; step < 5; step++) {
            final to = p(
              30.0 + (random.nextDouble() - 0.5) * 0.014,
              -98.0 + (random.nextDouble() - 0.5) * 0.014,
            );
            edit = edit.drag(index, to, start: step == 0);
            final problem = validateArea(edit.points);
            if (edit.acres != null) {
              expect(
                problem,
                anyOf(isNull, areaInALineMessage),
                reason: 'shape $shape, drag $drag, step $step: ${edit.points}',
              );
              if (problem == null) {
                measuredFine++;
              } else {
                measuredInALine++;
              }
            } else {
              refusedShown++;
            }
          }
          edit = edit.dragEnded();
          // Once let go, the bar measures exactly when Save takes it.
          expect(
            edit.acres == null,
            validateArea(edit.points) != null,
            reason: 'shape $shape, drag $drag, let go',
          );
        }
      }
      expect(measuredFine, greaterThan(100));
      expect(refusedShown, greaterThan(100));
      // Random moves this large almost never squeeze a shape under a
      // square meter; the targeted test above does.
      expect(measuredInALine, lessThan(5));
    });
  });
}
