import '../../../core/domain/map/activity_colors.dart';
import '../../../core/domain/map/drawing.dart';
import '../../../core/domain/map/map_feature.dart';
import '../../../core/map/map_scene.dart';

/// The shape being drawn (S03-11 AC1): an open line or a closed ring in
/// white, the boundary dashed as it is drawn once saved (S03-12).
SceneSketch drawingSketch(Drawing drawing) {
  final boundary = drawing.target == DrawingTarget.boundary;
  return SceneSketch(
    points: drawing.shape,
    closed: drawing.target.closed,
    strokeColor: sketchStrokeColor,
    strokeWidth: switch (drawing.target) {
      DrawingTarget.line => lineWidth,
      DrawingTarget.area => areaOutlineWidth,
      DrawingTarget.boundary => boundaryOutlineWidth,
    },
    fillColor: drawing.target == DrawingTarget.area ? sketchFillColor : 0,
    dashed: boundary,
  );
}

/// A handle on each point added so far (S03-11 AC1): the vertices, or the
/// rectangle's corners and the circle's centre and edge point.
List<SceneHandle> drawingHandles(Drawing drawing) => [
  for (final (i, point) in drawing.points.indexed)
    SceneHandle(featureId: sketchId, index: i, point: point),
];

/// The shape whose points are moved (S03-11 AC6): [feature]'s, in its
/// activity's colour and drawn selected; or, with no feature, the
/// boundary's white dashed outline (S03-12 AC6).
SceneSketch editSketch(ShapeEdit edit, {MapFeatureInfo? feature}) {
  if (feature == null) {
    return SceneSketch(
      points: edit.points,
      closed: true,
      strokeColor: boundaryColor,
      strokeWidth: boundaryOutlineWidth,
      dashed: true,
    );
  }
  final color = activityColor(feature.activity);
  return SceneSketch(
    points: edit.points,
    closed: edit.closed,
    strokeColor: color,
    strokeWidth: edit.closed ? selectedAreaOutlineWidth : selectedLineWidth,
    fillColor: edit.closed ? withOpacity(color, areaFillOpacity) : 0,
  );
}

/// A draggable handle on each of the shape's points, named by [id] (the
/// feature's, or [boundaryId]).
List<SceneHandle> editHandles(ShapeEdit edit, String id) => [
  for (final (i, point) in edit.points.indexed)
    SceneHandle(featureId: id, index: i, point: point),
];
