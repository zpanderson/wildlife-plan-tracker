// S03-11 and S03-12: the shape being drawn or edited in the scene, its own
// layer over the others, which keep their lists (map design 3.7, D21).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_scene.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

final ring = [
  p(30.00, -98.00),
  p(30.00, -97.99),
  p(30.01, -97.99),
  p(30.01, -98.00),
];

final features = [
  MapFeatureInfo(
    id: 'plot',
    type: MapFeatureType.foodPlot,
    name: 'Plot',
    activity: Activity.supplementalFood,
    geometry: AreaGeometry.ring(ring),
  ),
  MapFeatureInfo(
    id: 'fence',
    type: MapFeatureType.fence,
    name: 'Fence',
    geometry: LineGeometry(ring.take(2)),
  ),
  MapFeatureInfo(
    id: 'feeder',
    type: MapFeatureType.feeder,
    name: 'Feeder',
    activity: Activity.supplementalFood,
    geometry: PointGeometry(ring.first),
  ),
];

void main() {
  final scene = buildMapScene(
    features,
    AreaGeometry.ring(ring),
    MapFilter.none(),
    null,
    choices: SymbolChoices.none,
  );

  test('S03-11 AC1: withSketch adds the sketch and its handles over the '
      'scene, and keeps the other layers as the same lists', () {
    final drawing = Drawing(DrawingTarget.area).add(ring[0]).add(ring[1]);
    final drawn = scene.withSketch(
      drawingSketch(drawing),
      drawingHandles(drawing),
    );
    expect(drawn.sketch!.points, ring.take(2));
    expect(drawn.handles.map((h) => h.point), ring.take(2));
    expect(identical(drawn.areas, scene.areas), isTrue);
    expect(identical(drawn.lines, scene.lines), isTrue);
    expect(identical(drawn.points, scene.points), isTrue);
    expect(identical(drawn.boundary, scene.boundary), isTrue);
    final located = drawn.withMyLocation(p(30.005, -97.995));
    expect(identical(located.areas, scene.areas), isTrue);
    expect(located.sketch, same(drawn.sketch));
    expect(located.handles, same(drawn.handles));
  });

  test('S03-11 AC6: hiding a feature leaves it out, and keeps the lists it '
      'isn\'t in', () {
    final hidden = scene.hiding(featureId: 'plot');
    expect(hidden.areas, isEmpty);
    expect(identical(hidden.lines, scene.lines), isTrue);
    expect(identical(hidden.points, scene.points), isTrue);
    expect(identical(hidden.boundary, scene.boundary), isTrue);
    expect(scene.hiding(featureId: 'fence').lines, isEmpty);
    expect(scene.hiding(featureId: 'feeder').points, isEmpty);
  });

  test('S03-12 AC6: hiding the boundary leaves it out while it is edited', () {
    final hidden = scene.hiding(withoutBoundary: true);
    expect(hidden.boundary, isEmpty);
    expect(identical(hidden.areas, scene.areas), isTrue);
  });

  test('S03-11 AC1: a new line is an open white sketch; a new area a closed '
      'one with a light fill; the boundary a white dashed outline, no fill '
      '(section 1)', () {
    final line = drawingSketch(Drawing(DrawingTarget.line).add(ring[0]));
    expect(line.closed, isFalse);
    expect(line.strokeColor, 0xFFFFFFFF);
    expect(line.fillColor, 0);
    expect(line.strokeWidth, lineWidth);
    final area = drawingSketch(Drawing(DrawingTarget.area).add(ring[0]));
    expect(area.closed, isTrue);
    expect(area.fillColor, sketchFillColor);
    expect(area.dashed, isFalse);
    final boundary = drawingSketch(Drawing(DrawingTarget.boundary));
    expect(boundary.closed, isTrue);
    expect(boundary.dashed, isTrue);
    expect(boundary.fillColor, 0);
    expect(boundary.strokeColor, boundaryColor);
  });

  test('S03-11 AC5: with the rectangle tool, the sketch is the rectangle and '
      'the handles are the two corners tapped', () {
    final drawing = Drawing(DrawingTarget.area)
        .withTool(DrawingTool.rectangle)
        .add(ring[0])
        .add(ring[2]);
    expect(drawingSketch(drawing).points, ring);
    expect(drawingHandles(drawing).map((h) => h.point), [ring[0], ring[2]]);
    expect(drawingHandles(drawing).map((h) => h.featureId), [
      sketchId,
      sketchId,
    ]);
  });

  test("S03-11 AC6: a feature being edited is drawn in its activity's "
      'colour, selected, with a handle on each point named by its id', () {
    final edit = ShapeEdit.area(AreaGeometry.ring(ring));
    final sketch = editSketch(edit, feature: features.first);
    expect(sketch.strokeColor, activityColor(Activity.supplementalFood));
    expect(sketch.strokeWidth, selectedAreaOutlineWidth);
    expect(
      sketch.fillColor,
      withOpacity(activityColor(Activity.supplementalFood), areaFillOpacity),
    );
    final handles = editHandles(edit, 'plot');
    expect(handles.map((h) => (h.featureId, h.index)), [
      ('plot', 0),
      ('plot', 1),
      ('plot', 2),
      ('plot', 3),
    ]);
    final line = editSketch(
      ShapeEdit.line(LineGeometry(ring)),
      feature: features[1],
    );
    expect(line.closed, isFalse);
    expect(line.strokeColor, noActivityColor);
    expect(line.strokeWidth, selectedLineWidth);
  });

  test(
    'S03-12 AC6: the boundary being edited keeps its white dashed outline',
    () {
      final sketch = editSketch(ShapeEdit.area(AreaGeometry.ring(ring)));
      expect(sketch.dashed, isTrue);
      expect(sketch.strokeColor, boundaryColor);
      expect(sketch.fillColor, 0);
      expect(
        editHandles(
          ShapeEdit.area(AreaGeometry.ring(ring)),
          boundaryId,
        ).map((h) => h.featureId),
        everyElement(boundaryId),
      );
    },
  );
}
