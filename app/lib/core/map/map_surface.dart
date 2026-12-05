// The map seam (S03-8 AC3; M9, D10, D21). Screens draw a pure `MapScene`
// through `MapSurface` and hear gestures as `GeoPoint`s; map-package types
// stay in `core/map/surface/`. Screen tests swap the surface for a fake
// through `mapSurfaceBuilderProvider`.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/map/geo_point.dart';
import '../domain/map/geometry.dart';
import '../domain/map/map_filter.dart';
import '../domain/map/overview.dart' show propertyZoom;
import 'base_layer.dart';
import 'map_scene.dart';
import 'surface/flutter_map_surface.dart';

// The zoom for a property's map point lives beside the overview's rules,
// which cap their fit at it (S04-12 AC4, AC7); screens read it from here.
export '../domain/map/overview.dart' show propertyZoom;

/// Where the map shows with nothing to fit: Texas (S03-8 AC6).
final texasCenter = GeoPoint(31.0, -99.9);

/// The zoom that shows Texas.
const texasZoom = 6.0;

/// The zoom for one point, and for "Go to my location" (S03-8 AC6, AC9).
const pointZoom = 17.0;

/// The padding round fitted bounds, in dp (S03-8 AC6).
const fitPadding = 48.0;

/// What a map shows where it has no imagery (ARGB): the surface's
/// background, and the overview's while it waits a frame to measure its
/// status cards (S04-46 AC3).
const mapBackgroundColor = 0xFF3A3A3A;

/// A camera move a screen asks for.
sealed class CameraMove {
  const CameraMove();
}

/// Fit [bounds] with [padding] dp on the left, right and bottom and
/// [topPadding] dp at the top, going no deeper than [maxZoom] when it is
/// set (S04-13 AC6; the overview's fit, overview design 4.5), and no deeper
/// than the layer allows.
///
/// [topPadding] is [padding] unless given: the overview gives a larger one
/// so its markers sit below its status cards (S04-46 AC2). Without it a
/// fit is as it was, so the property map's fits don't change.
final class FitToBounds extends CameraMove {
  const FitToBounds(
    this.bounds, {
    this.padding = fitPadding,
    double? topPadding,
    this.maxZoom,
  }) : topPadding = topPadding ?? padding;

  final GeoBounds bounds;

  /// The padding on the left, right and bottom, and at the top unless
  /// [topPadding] is given.
  final double padding;

  /// The padding at the top (S04-46 AC2).
  final double topPadding;

  /// The deepest zoom the fit may reach; null for the layer's deepest.
  final double? maxZoom;

  @override
  bool operator ==(Object other) =>
      other is FitToBounds &&
      other.bounds == bounds &&
      other.padding == padding &&
      other.topPadding == topPadding &&
      other.maxZoom == maxZoom;

  @override
  int get hashCode => Object.hash(bounds, padding, topPadding, maxZoom);

  @override
  String toString() =>
      'FitToBounds($bounds, $padding'
      '${topPadding == padding ? '' : ', topPadding: $topPadding'}'
      '${maxZoom == null ? '' : ', maxZoom: $maxZoom'})';
}

/// Center the map on [center] at [zoom].
final class CenterOn extends CameraMove {
  const CenterOn(this.center, this.zoom);

  final GeoPoint center;
  final double zoom;

  @override
  bool operator ==(Object other) =>
      other is CenterOn && other.center == center && other.zoom == zoom;

  @override
  int get hashCode => Object.hash(center, zoom);

  @override
  String toString() => 'CenterOn($center, $zoom)';
}

/// The camera move for [start] (S04-4 AC1, AC2): fit bounds with
/// [fitPadding], one feature's point at [pointZoom], the property's map
/// point at [propertyZoom], or Texas.
CameraMove startMove(MapStart start) => switch (start) {
  MapStartFit(:final bounds) => FitToBounds(bounds),
  MapStartFeaturePoint(:final point) => CenterOn(point, pointZoom),
  MapStartPropertyPoint(:final point) => CenterOn(point, propertyZoom),
  MapStartTexas() => CenterOn(texasCenter, texasZoom),
};

/// The camera of a surface on screen: what it shows, and how to move it.
/// Rotation is off, so north is always up.
abstract interface class MapCameraView {
  GeoPoint get center;
  double get zoom;

  /// The area on screen.
  GeoBounds get visibleBounds;

  double get minZoom;
  double get maxZoom;

  void apply(CameraMove move);
}

/// A screen's handle on its surface's camera: fit bounds, move to a point,
/// zoom in and out, and read the center, zoom and visible bounds (for
/// S03-9's "Point at the center of the map" and S03-11's crosshair).
///
/// A move asked for before the surface is on screen is applied when it
/// attaches. Listeners hear every camera change.
class MapSurfaceController extends ChangeNotifier {
  MapCameraView? _view;
  CameraMove? _pending;

  /// The surface's camera, or null before it is on screen.
  MapCameraView? get view => _view;

  /// A move waiting for the surface.
  CameraMove? get pending => _pending;

  /// Called by the surface when its camera is ready.
  void attach(MapCameraView view) {
    _view = view;
    final pending = _pending;
    _pending = null;
    if (pending != null) view.apply(pending);
    notifyListeners();
  }

  /// Called by the surface when it leaves the screen.
  void detach(MapCameraView view) {
    if (identical(_view, view)) _view = null;
  }

  /// Called by the surface after the camera moved.
  void cameraChanged() => notifyListeners();

  /// Moves the camera now, or when the surface attaches.
  void move(CameraMove move) {
    final view = _view;
    if (view == null) {
      _pending = move;
    } else {
      view.apply(move);
    }
  }

  GeoPoint? get center => _view?.center;
  double? get zoom => _view?.zoom;
  GeoBounds? get visibleBounds => _view?.visibleBounds;

  static const _epsilon = 1e-6;

  /// Whether "+" can zoom in (S03-8 AC14).
  bool get canZoomIn {
    final view = _view;
    return view != null && view.zoom < view.maxZoom - _epsilon;
  }

  /// Whether "−" can zoom out (S03-8 AC14).
  bool get canZoomOut {
    final view = _view;
    return view != null && view.zoom > view.minZoom + _epsilon;
  }

  /// One level in, at most to the deepest zoom.
  void zoomIn() => _zoomBy(1);

  /// One level out, at least to the least zoom.
  void zoomOut() => _zoomBy(-1);

  void _zoomBy(double delta) {
    final view = _view;
    if (view == null) return;
    final zoom = (view.zoom + delta).clamp(view.minZoom, view.maxZoom);
    view.apply(CenterOn(view.center, zoom.toDouble()));
  }
}

/// A map: the base layer and a [scene], through the surface that
/// [mapSurfaceBuilderProvider] builds (the flutter_map one in the app, a
/// fake in screen tests).
///
/// It reports taps, long-presses, taps on a feature or a property marker,
/// a point or a vertex handle's position while it is dragged and when the
/// drag ends, and when tiles fail to load and load again (S03-8 AC3, AC8).
class MapSurface extends ConsumerWidget {
  const MapSurface({
    super.key,
    required this.layer,
    required this.scene,
    required this.controller,
    this.doubleTapZoom = true,
    this.onTap,
    this.onLongPress,
    this.onFeatureTap,
    this.onBoundaryTap,
    this.onPropertyTap,
    this.onMarkerDrag,
    this.onMarkerDragEnd,
    this.onVertexDrag,
    this.onVertexDragEnd,
    this.onTilesFailed,
    this.onTilesRecovered,
  });

  final BaseLayer layer;
  final MapScene scene;
  final MapSurfaceController controller;

  /// Off while drawing or editing (S03-8 AC14, S03-11): with it on, a tap
  /// waits to see whether a second tap follows.
  final bool doubleTapZoom;

  final ValueChanged<GeoPoint>? onTap;
  final ValueChanged<GeoPoint>? onLongPress;

  /// A feature's area, line or point was tapped. Without it (while
  /// drawing), a tap on a feature is a tap on the map.
  final ValueChanged<String>? onFeatureTap;

  /// The boundary's outline was tapped (S03-12 AC6): within 24 dp of it,
  /// where no feature takes the tap.
  final VoidCallback? onBoundaryTap;

  /// A property marker was tapped, anywhere in its box: the marker's
  /// anchor's id (`SceneProperty.propertyId`; S04-13 AC2, overview design
  /// 4.2). Without it a marker takes no taps, and a tap on it reaches the
  /// map (S04-4 AC4).
  final ValueChanged<String>? onPropertyTap;

  /// A draggable point moved to a position, while it is dragged.
  final void Function(String featureId, GeoPoint point)? onMarkerDrag;
  final ValueChanged<String>? onMarkerDragEnd;

  /// A vertex handle moved to a position, while it is dragged. Without it,
  /// handles can't be dragged and the map pans under them.
  final void Function(String featureId, int index, GeoPoint point)?
  onVertexDrag;
  final void Function(String featureId, int index)? onVertexDragEnd;

  /// Tiles failed to load (offline, or the server failed).
  final VoidCallback? onTilesFailed;

  /// Tiles loaded from the server again.
  final VoidCallback? onTilesRecovered;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(mapSurfaceBuilderProvider)(this);
}

/// Builds the widget that draws a [MapSurface].
typedef MapSurfaceBuilder = Widget Function(MapSurface surface);

/// The app's surface: flutter_map with the tile store's tiles (M9).
/// Screen tests override it with `FakeMapSurface`.
final mapSurfaceBuilderProvider = Provider<MapSurfaceBuilder>(
  (ref) =>
      (surface) => FlutterMapSurface(surface: surface),
);
