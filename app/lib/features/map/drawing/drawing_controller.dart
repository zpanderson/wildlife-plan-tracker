import 'package:flutter/foundation.dart';

import '../../../core/domain/map/drawing.dart';
import '../../../core/domain/map/geo_point.dart';
import '../../../core/domain/map/geometry.dart';
import '../../../core/widgets/asked.dart' show ToolRun;

/// One drawing while it is drawn (S15-1; plan-places.md 4.4): the shape so
/// far, the accuracy of its last point when that came from the phone, and
/// whether a position is being found for it. It writes nothing and waits for
/// nothing; the screen does both.
class DrawingController extends ChangeNotifier {
  DrawingController(DrawingTarget target) : _drawing = Drawing(target);

  Drawing _drawing;
  Drawing get drawing => _drawing;

  /// The last point's accuracy, in meters, when it was a position.
  double? get accuracyMeters => _accuracyMeters;
  double? _accuracyMeters;

  /// The position being found, if any.
  ToolRun? _finding;

  /// Whether a position is being found.
  bool get locating => _finding != null;

  /// Whether leaving would lose anything.
  bool get hasPoints => _drawing.points.isNotEmpty;

  void _set(Drawing drawing, {double? accuracyMeters}) {
    _drawing = drawing;
    _accuracyMeters = accuracyMeters;
    notifyListeners();
  }

  /// A tap, "Add point" or, with [accuracyMeters], a position.
  void add(GeoPoint point, {double? accuracyMeters}) =>
      _set(_drawing.add(point), accuracyMeters: accuracyMeters);

  void undo() => _set(_drawing.undo());

  /// Starts again with [tool]. A position being found was for the shape
  /// that is gone.
  void useTool(DrawingTool tool) {
    _drop();
    _set(_drawing.withTool(tool));
  }

  /// The finished shape, or null with the bar's error set. A position still
  /// being found is dropped: it must not change a shape that is finished.
  Geometry? finish() {
    final finished = _drawing.finish();
    if (finished.drawing case final drawing?) {
      _set(drawing, accuracyMeters: _accuracyMeters);
      return null;
    }
    if (locating) {
      _drop();
      notifyListeners();
    }
    return finished.geometry;
  }

  /// A position is being found, until [endFinding] or until the drawing no
  /// longer wants it.
  ToolRun startFinding() {
    _drop();
    final finding = _finding = ToolRun();
    notifyListeners();
    return finding;
  }

  /// The search [finding] has its answer. True when the drawing still wants
  /// it.
  bool endFinding(ToolRun finding) {
    if (!finding.going) return false;
    _drop();
    notifyListeners();
    return true;
  }

  void _drop() {
    _finding?.end();
    _finding = null;
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }
}
