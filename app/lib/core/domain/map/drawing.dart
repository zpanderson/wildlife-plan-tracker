/// Drawing a line or an area by adding points, and moving the points of a
/// saved shape (S03-11, S03-12): small immutable states, so each way of
/// adding a point, Undo, Finish and the tools are one call each and are
/// tested without a map (S03-11's notes).
///
/// Crossing edges block here, in the drawing tools, as a data validation
/// (O12, M11): Finish and Save run S03-6 AC3 or AC4 in full. While a handle
/// moves, only its two edges are checked ([movedVertexCrosses]).
library;

import 'geo_point.dart';
import 'geometry.dart';
import 'map_feature.dart' show MapFeatureType;

/// What is being drawn.
enum DrawingTarget {
  /// A line feature: a fence, a road, a spotlight route.
  line,

  /// An area feature: a food plot, a pasture.
  area,

  /// The property boundary (S03-12): drawn as an area, saved on the
  /// property.
  boundary;

  /// The kind of shape it makes.
  GeometryKind get kind => this == line ? GeometryKind.line : GeometryKind.area;

  /// Whether it is closed into a ring.
  bool get closed => this != line;
}

/// What drawing [target] is called, for a place of [type] when it is known:
/// "Draw a food plot", "Draw an area", "Draw boundary" (S15-1).
String drawTitle(DrawingTarget target, [MapFeatureType? type]) {
  if (target == DrawingTarget.boundary) return 'Draw boundary';
  final name = (type ?? MapFeatureType.otherOf(target.kind)).defaultName;
  final one = '${name[0].toLowerCase()}${name.substring(1)}';
  return 'Draw ${'aeiou'.contains(one[0]) ? 'an' : 'a'} $one';
}

/// How an area's points are made (S03-11 AC5, Q50): each tap a vertex, two
/// opposite corners, or a center and a point on the edge.
enum DrawingTool {
  points('Points'),
  rectangle('Rectangle'),
  circle('Circle');

  const DrawingTool(this.label);

  /// "Points", "Rectangle", "Circle".
  final String label;
}

/// The bar's prompt with the points tool (S03-11 AC1).
const drawPointsPrompt = 'Tap the map to add points';

/// The bar's prompt for the boundary with the points tool (S03-12 AC1).
const drawBoundaryPrompt = 'Tap the map to outline your property';

/// The bar's prompt with the rectangle tool (S03-11 AC5).
const drawRectanglePrompt = 'Tap one corner, then the opposite corner.';

/// The bar's prompt with the circle tool (S03-11 AC5).
const drawCirclePrompt = 'Tap the center, then a point on its edge.';

/// A shape being drawn: the [target], the [tool], the [points] added so far
/// (vertices with the points tool; the two corners, or the center and the
/// edge point, with the others), and the [error] Finish or a tool last gave,
/// shown in the bar until the next change.
final class Drawing {
  Drawing(
    this.target, {
    this.tool = DrawingTool.points,
    List<GeoPoint> points = const [],
    this.error,
  }) : points = List.unmodifiable(points) {
    if (target == DrawingTarget.line && tool != DrawingTool.points) {
      throw ArgumentError.value(tool, 'tool', 'A line is drawn point by point');
    }
  }

  final DrawingTarget target;
  final DrawingTool tool;
  final List<GeoPoint> points;
  final String? error;

  /// What the bar says to do.
  String get prompt => switch (tool) {
    DrawingTool.points =>
      target == DrawingTarget.boundary ? drawBoundaryPrompt : drawPointsPrompt,
    DrawingTool.rectangle => drawRectanglePrompt,
    DrawingTool.circle => drawCirclePrompt,
  };

  /// Whether Undo can remove a point (S03-11 AC1).
  bool get canUndo => points.isNotEmpty;

  /// Whether Finish is enabled: from 2 points for a line and 3 for an area
  /// (S03-11 AC2), and once both taps of a rectangle or a circle are in.
  bool get canFinish => switch (tool) {
    DrawingTool.points => points.length >= (target.closed ? 3 : 2),
    DrawingTool.rectangle || DrawingTool.circle => points.length == 2,
  };

  /// Adds [point], from a tap, "Add point" at the crosshair, or "Add my
  /// position". The same spot twice in a row adds one point (S03-6 AC3).
  ///
  /// With the rectangle or circle tool, the first point is a corner or the
  /// center, and the second makes the shape. A second point the tool refuses
  /// ("Tap two opposite corners of the rectangle.") is left out, with the
  /// message as [error]. Once the shape is made, a further point replaces
  /// the second, so the shape can be tried again.
  Drawing add(GeoPoint point) {
    if (points.isNotEmpty && points.last == point) return this;
    switch (tool) {
      case DrawingTool.points:
        return _copy(points: [...points, point]);
      case DrawingTool.rectangle || DrawingTool.circle:
        if (points.isEmpty) return _copy(points: [point]);
        final first = points.first;
        if (first == point) return this;
        final made = _toolResult(first, point);
        if (made.error case final error?) {
          return Drawing(target, tool: tool, points: points, error: error);
        }
        return _copy(points: [first, point]);
    }
  }

  /// Removes the last point; repeated, it removes them all (S03-11 AC3).
  Drawing undo() => points.isEmpty
      ? this
      : _copy(points: points.sublist(0, points.length - 1));

  /// Switches to [tool], starting again with no points (S03-11 AC5: the
  /// screen asks first when there are points).
  Drawing withTool(DrawingTool tool) => Drawing(target, tool: tool);

  /// The shape drawn so far, for the preview: the points themselves, or the
  /// rectangle's 4 and the circle's 64 once both taps are in.
  List<GeoPoint> get shape {
    if (tool == DrawingTool.points || points.length < 2) return points;
    return _toolResult(points[0], points[1]).points ?? points;
  }

  /// The area's acreage as it grows (S03-11 AC1, S03-6 AC5): null for a
  /// line, below 3 points, or when it can't be measured (edges that cross).
  double? get acres {
    if (!target.closed) return null;
    final ring = cleanRingPoints(shape);
    if (ring.length < 3) return null;
    return areaAcres(AreaGeometry.ring(ring));
  }

  /// The line's length as it grows (S03-6 AC16): null for an area or below
  /// 2 points.
  double? get meters {
    if (target.closed) return null;
    final line = cleanLinePoints(points);
    if (line.length < 2) return null;
    return lengthMeters(LineGeometry(line));
  }

  /// Finish (S03-11 AC2): S03-6 AC3 for a line and AC4 for an area, the
  /// 2,000-point limit included. On a failure, the drawing goes on with the
  /// message as its [error].
  DrawingFinish finish() {
    final String? problem;
    final Geometry? geometry;
    if (target.closed) {
      final ring = shape;
      problem = validateArea(ring);
      geometry = problem == null
          ? AreaGeometry.ring(cleanRingPoints(ring))
          : null;
    } else {
      problem = validateLine(points);
      geometry = problem == null ? LineGeometry(cleanLinePoints(points)) : null;
    }
    if (problem != null) {
      return DrawingFinish._failed(
        Drawing(target, tool: tool, points: points, error: problem),
      );
    }
    return DrawingFinish._done(geometry!);
  }

  ShapeToolResult _toolResult(GeoPoint a, GeoPoint b) => switch (tool) {
    DrawingTool.rectangle => rectangleFromCorners(a, b),
    DrawingTool.circle => circleToPolygon(a, b),
    DrawingTool.points => ShapeToolResult.points([a, b]),
  };

  Drawing _copy({required List<GeoPoint> points}) =>
      Drawing(target, tool: tool, points: points);
}

/// What Finish gave: the shape, or the drawing to go on with, its error set.
final class DrawingFinish {
  const DrawingFinish._done(Geometry this.geometry) : drawing = null;

  const DrawingFinish._failed(Drawing this.drawing) : geometry = null;

  /// The finished shape: a [LineGeometry] or an [AreaGeometry] of one ring.
  final Geometry? geometry;

  /// The drawing with Finish's error, when it failed.
  final Drawing? drawing;
}

/// Moving the points of a saved line or area of one ring (S03-11 AC6). Each
/// drag is one move, and Undo takes back the last move.
///
/// For an area, the full S03-6 AC4 check runs when editing starts, once
/// when each drag ends ([dragEnded]) and on Save. While a handle moves only
/// its two edges are checked, and a problem the last full check found stays
/// in [error] until a full check no longer finds it (S04-33 AC1), so the
/// bar never measures a shape that check refuses.
final class ShapeEdit {
  ShapeEdit._({
    required this.closed,
    required this.original,
    required List<GeoPoint> points,
    required List<_ShapeEditStep> history,
    this.error,
    this._checked,
  }) : points = List.unmodifiable(points),
       _history = List.unmodifiable(history);

  /// Editing [line]'s points.
  factory ShapeEdit.line(LineGeometry line) => ShapeEdit._(
    closed: false,
    original: line,
    points: line.points,
    history: const [],
  );

  /// Editing [area], which must be one part with no holes (Q103). A stored
  /// area that fails S03-6 AC4, or has more points than the limit, starts
  /// with that message as [error], so it can be fixed here (O12). The limit
  /// still blocks in the drawing tools (S04-28 AC1), though `areaProblem`
  /// no longer checks it.
  factory ShapeEdit.area(AreaGeometry area) {
    if (!canEditShape(area)) {
      throw ArgumentError.value(
        area,
        'area',
        'Only an area of one part with no holes can be edited',
      );
    }
    final problem = areaPointCountProblem(area) ?? areaProblem(area);
    return ShapeEdit._(
      closed: true,
      original: area,
      points: area.parts.single.outer,
      history: const [],
      error: problem,
      checked: problem,
    );
  }

  /// Whether the shape is a ring (an area) rather than a line.
  final bool closed;

  /// The shape as it was when editing began; Cancel puts it back.
  final Geometry original;

  /// The points as they are now.
  final List<GeoPoint> points;

  /// The crossing a moved vertex makes, the last full check's problem, or
  /// Save's error, shown in the bar.
  final String? error;

  /// An area's problem as the last full check found it (when editing
  /// began, when a drag ended, or on Save), or null; always null for a
  /// line. It stays in [error] while a handle moves (S04-33 AC1).
  final String? _checked;

  final List<_ShapeEditStep> _history;

  /// Whether Undo can take back a move.
  bool get canUndo => _history.isNotEmpty;

  /// Whether any point has moved from where it was when editing began, so
  /// moves that put every point back are no change (S04-33 AC3).
  bool get changed {
    final before = original.allPoints.toList();
    if (before.length != points.length) return true;
    for (var i = 0; i < points.length; i++) {
      if (before[i] != points[i]) return true;
    }
    return false;
  }

  /// Point [index] dragged to [to]. With [start], this is the first position
  /// of a new drag, so it begins a move that Undo takes back. Only the two
  /// edges that meet at the point are checked (map design 3.4); a crossing
  /// shows as [error] without ending the drag. Without one, [error] is the
  /// last full check's problem, if any (S04-33 AC1).
  ShapeEdit drag(int index, GeoPoint to, {required bool start}) {
    RangeError.checkValidIndex(index, points);
    final moved = [...points]..[index] = to;
    final crosses = closed && movedVertexCrosses(moved, index);
    return ShapeEdit._(
      closed: closed,
      original: original,
      points: moved,
      history: start
          ? [..._history, (points: points, error: error, checked: _checked)]
          : _history,
      error: crosses ? areaEdgesCrossMessage : _checked,
      checked: _checked,
    );
  }

  /// The drag has ended: for an area, S03-6 AC4's full check runs once, and
  /// its problem, or none, is [error] from now on (S04-33 AC1). A line is
  /// returned as it is: Save checks it.
  ShapeEdit dragEnded() {
    if (!closed) return this;
    final problem = validateArea(points);
    return ShapeEdit._(
      closed: closed,
      original: original,
      points: points,
      history: _history,
      error: problem,
      checked: problem,
    );
  }

  /// Takes back the last move.
  ShapeEdit undo() {
    if (_history.isEmpty) return this;
    final last = _history.last;
    return ShapeEdit._(
      closed: closed,
      original: original,
      points: last.points,
      history: _history.sublist(0, _history.length - 1),
      error: last.error,
      checked: last.checked,
    );
  }

  /// The acreage as the points move: null for a line, or while [error]
  /// shows (a crossing at the moved edges, or the last full check's
  /// problem). Measured without the full check (D18's plane), which runs
  /// when a drag ends and on Save.
  double? get acres => !closed || error != null
      ? null
      : unvalidatedAcres(AreaGeometry.ring(points));

  /// The length as the points move; null for an area.
  double? get meters => closed ? null : lengthMeters(LineGeometry(points));

  /// Save (S03-11 AC6): the full S03-6 AC3 or AC4. On a failure, the edit
  /// goes on with the message as its [error].
  ShapeEditSave save() {
    final problem = closed ? validateArea(points) : validateLine(points);
    if (problem != null) {
      return ShapeEditSave._failed(
        ShapeEdit._(
          closed: closed,
          original: original,
          points: points,
          history: _history,
          error: problem,
          checked: closed ? problem : _checked,
        ),
      );
    }
    return ShapeEditSave._done(
      closed
          ? AreaGeometry.ring(cleanRingPoints(points))
          : LineGeometry(cleanLinePoints(points)),
    );
  }
}

/// A move Undo takes back: the points before it, the error then, and the
/// last full check's problem then.
typedef _ShapeEditStep = ({
  List<GeoPoint> points,
  String? error,
  String? checked,
});

/// What Save gave: the shape to store, or the edit to go on with.
final class ShapeEditSave {
  const ShapeEditSave._done(Geometry this.geometry) : edit = null;

  const ShapeEditSave._failed(ShapeEdit this.edit) : geometry = null;

  final Geometry? geometry;
  final ShapeEdit? edit;
}

/// Whether "Edit shape" is offered for [geometry] (S03-11 AC6, Q103): a
/// line, or an area of one part with no holes. Points move with "Move", and
/// a shape this version can't read (null) has no "Edit shape".
bool canEditShape(Geometry? geometry) => switch (geometry) {
  LineGeometry() => true,
  AreaGeometry(:final parts) => parts.length == 1 && parts.single.holes.isEmpty,
  PointGeometry() || null => false,
};
