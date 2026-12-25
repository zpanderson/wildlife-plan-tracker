// S15-1: one drawing's state outside the Map tab
// (features/map/drawing/drawing_controller.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_controller.dart';

void main() {
  final a = GeoPoint(30, -98);
  final b = GeoPoint(30, -97.99);
  final c = GeoPoint(30.01, -97.99);
  final d = GeoPoint(30.01, -98);

  test('S15-1: only the last point\'s accuracy is kept', () {
    final drawing = DrawingController(DrawingTarget.line)
      ..add(a, accuracyMeters: 4);
    expect(drawing.accuracyMeters, 4);
    drawing.add(b);
    expect(drawing.accuracyMeters, isNull);
  });

  test('S15-1: Finish drops a position being found; an error keeps it', () {
    final drawing = DrawingController(DrawingTarget.area);
    // Edges that cross.
    for (final point in [a, c, d, b]) {
      drawing.add(point);
    }
    var finding = drawing.startFinding();
    expect(drawing.finish(), isNull);
    expect(drawing.drawing.error, isNotNull);
    expect(drawing.locating, isTrue);
    expect(drawing.endFinding(finding), isTrue);
    expect(drawing.locating, isFalse);

    drawing
      ..undo()
      ..undo();
    finding = drawing.startFinding();
    drawing.add(d);
    expect(drawing.finish(), isA<AreaGeometry>());
    expect(drawing.locating, isFalse);
    expect(drawing.endFinding(finding), isFalse);
  });

  test('S15-1: another tool, a newer request and closing each drop a '
      'position being found', () {
    final drawing = DrawingController(DrawingTarget.area)..add(a);
    final first = drawing.startFinding();
    drawing.useTool(DrawingTool.circle);
    expect(drawing.hasPoints, isFalse);
    expect(drawing.endFinding(first), isFalse);

    final second = drawing.startFinding();
    final third = drawing.startFinding();
    expect(drawing.endFinding(second), isFalse);
    expect(drawing.locating, isTrue);
    drawing.dispose();
    expect(drawing.endFinding(third), isFalse);
  });
}
