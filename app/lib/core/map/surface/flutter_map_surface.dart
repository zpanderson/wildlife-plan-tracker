// The flutter_map implementation of `MapSurface` (S03-8 AC3; M9, D21).
// flutter_map and latlong2 types stay in this folder.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/map/geo_point.dart';
import '../../domain/map/geometry.dart';
import '../base_layer.dart';
import '../map_credit.dart';
import '../map_providers.dart';
import '../map_scene.dart';
import '../map_surface.dart';
import '../map_symbol_icon.dart';
import '../property_marker.dart';
import '../tile_source.dart';

/// A vertex handle's touch target and its dot, in dp (map design 3.4).
const handleTargetSize = 48.0;
const handleDotSize = 20.0;

/// A point's touch target, in dp (NFR-5).
const pointTargetSize = 48.0;

/// The "my location" dot, in dp.
const myLocationDotSize = 22.0;

/// Draws a [MapSurface] with flutter_map's own layers: the base layer's
/// tiles from the [TileSource], the boundary, areas, lines, the property's
/// marker, points, vertex handles and the "my location" dot, and the
/// layer's attribution.
/// Rotation is off.
class FlutterMapSurface extends ConsumerStatefulWidget {
  const FlutterMapSurface({super.key, required this.surface});

  final MapSurface surface;

  @override
  ConsumerState<FlutterMapSurface> createState() => _FlutterMapSurfaceState();
}

enum _TileState { ok, failing }

class _FlutterMapSurfaceState extends ConsumerState<FlutterMapSurface> {
  var _mapController = MapController();
  var _mapKey = GlobalKey();

  /// The camera to start a remounted map at ([_remount]).
  CentreOn? _restore;
  final LayerHitNotifier<String> _areaHits = ValueNotifier(null);
  final LayerHitNotifier<String> _lineHits = ValueNotifier(null);
  final LayerHitNotifier<String> _boundaryHits = ValueNotifier(null);
  final _reset = StreamController<void>.broadcast();

  /// The boundary's and the features' layers, and what they were built
  /// from ([_sceneLayers]).
  ({Object key, List<Widget> layers})? _layers;
  _CameraView? _view;
  _TileState? _tileState;
  _StoreTileProvider? _tileProvider;

  MapSurface get _surface => widget.surface;

  @override
  void didUpdateWidget(FlutterMapSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    final view = _view;
    if (view != null &&
        !identical(oldWidget.surface.controller, _surface.controller)) {
      oldWidget.surface.controller.detach(view);
      _surface.controller.attach(view);
    }
    if (view != null) view.layer = _surface.layer;
    if (oldWidget.surface.doubleTapZoom != _surface.doubleTapZoom) _remount();
  }

  /// A fresh map, at the same camera, for a change of double-tap zoom.
  ///
  /// flutter_map 8.3.2's tap detector restarts its tap stream when
  /// double-tap zoom is switched on a map that is already on screen, and
  /// the restart waits for a future that completes only when the map is
  /// disposed: from then on the map hears no taps (and a timer outlives
  /// it). Drawing switches double-tap zoom off and taps add points
  /// (S03-11 AC1), so the surface mounts a new `FlutterMap` with a new
  /// controller instead of switching the flag on the old one. The camera,
  /// the layers' widgets and this state are kept.
  void _remount() {
    final view = _view;
    if (view != null) {
      final camera = _mapController.camera;
      _restore = CentreOn(_toGeoPoint(camera.center), camera.zoom);
      _surface.controller.detach(view);
      _view = null;
    }
    final old = _mapController;
    // The old map lets go of its controller when it unmounts, this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    _mapController = MapController();
    _mapKey = GlobalKey();
  }

  @override
  void dispose() {
    final view = _view;
    if (view != null) _surface.controller.detach(view);
    _mapController.dispose();
    _areaHits.dispose();
    _lineHits.dispose();
    _boundaryHits.dispose();
    unawaited(_reset.close());
    super.dispose();
  }

  void _onMapReady() {
    _restore = null;
    final view = _CameraView(_mapController, _surface.layer);
    _view = view;
    _surface.controller.attach(view);
  }

  /// Reports tiles failing and loading again, once per change (S03-8 AC8).
  void _onTileFetch(TileFetch fetch) {
    if (!mounted) return;
    switch (fetch) {
      case TileFetch.notTried:
        return;
      case TileFetch.failed:
        if (_tileState == _TileState.failing) return;
        _tileState = _TileState.failing;
        _surface.onTilesFailed?.call();
      case TileFetch.succeeded:
        if (_tileState == _TileState.ok) return;
        final wasFailing = _tileState == _TileState.failing;
        _tileState = _TileState.ok;
        _surface.onTilesRecovered?.call();
        // Tiles left blank while offline load again.
        if (wasFailing) _reset.add(null);
    }
  }

  /// The position under the global [offset], or null off the map.
  GeoPoint? _pointAt(Offset globalOffset) {
    final box = _mapKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final local = box.globalToLocal(globalOffset);
    return _toGeoPoint(_mapController.camera.screenOffsetToLatLng(local));
  }

  @override
  Widget build(BuildContext context) {
    final surface = _surface;
    final layer = surface.layer;
    final scene = surface.scene;
    final source = ref.watch(tileSourceProvider);
    final provider = _tileProvider =
        _tileProvider != null &&
            identical(_tileProvider!.source, source) &&
            identical(_tileProvider!.layer, layer)
        ? _tileProvider
        : _StoreTileProvider(source, layer, _onTileFetch);
    var flags = InteractiveFlag.all & ~InteractiveFlag.rotate;
    if (!surface.doubleTapZoom) {
      flags &=
          ~(InteractiveFlag.doubleTapZoom | InteractiveFlag.doubleTapDragZoom);
    }
    // A remounted map starts where the last one was; a move the screen
    // asked for meanwhile is applied once it is ready.
    final pending = _restore ?? surface.controller.pending;
    return FlutterMap(
      key: _mapKey,
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _toLatLng(
          pending is CentreOn ? pending.centre : texasCentre,
        ),
        initialZoom: pending is CentreOn ? pending.zoom : texasZoom,
        initialCameraFit: switch (pending) {
          FitToBounds(:final bounds, :final padding) when !bounds.isPoint =>
            CameraFit.bounds(
              bounds: _toLatLngBounds(bounds),
              padding: EdgeInsets.all(padding),
              maxZoom: layer.maxZoom.toDouble(),
            ),
          _ => null,
        },
        minZoom: layer.minZoom.toDouble(),
        maxZoom: layer.maxZoom.toDouble(),
        backgroundColor: const Color(0xFF3A3A3A),
        interactionOptions: InteractionOptions(flags: flags),
        onMapReady: _onMapReady,
        onPositionChanged: (_, _) => surface.controller.cameraChanged(),
        // Feature and outline taps are heard here too, so that a double
        // tap on them zooms as it does on imagery (D03-160).
        onTap:
            surface.onTap == null &&
                surface.onFeatureTap == null &&
                surface.onBoundaryTap == null
            ? null
            : _onMapTap,
        onLongPress: surface.onLongPress == null
            ? null
            : (_, latLng) => surface.onLongPress!(_toGeoPoint(latLng)),
      ),
      children: [
        TileLayer(
          urlTemplate: layer.tileUrl,
          tileProvider: provider,
          minZoom: layer.minZoom.toDouble(),
          maxZoom: layer.maxZoom.toDouble(),
          minNativeZoom: layer.minZoom,
          maxNativeZoom: layer.maxNativeZoom,
          tileDimension: layer.tileSize,
          userAgentPackageName: 'com.wildlifeplantracker.app',
          reset: _reset.stream,
          evictErrorTileStrategy:
              EvictErrorTileStrategy.notVisibleRespectMargin,
        ),
        ..._sceneLayers(scene),
        ?_sketchLayer(scene.sketch),
        if (scene.handles.isNotEmpty)
          MarkerLayer(
            markers: [
              for (final handle in scene.handles)
                Marker(
                  key: ValueKey('handle-${handle.featureId}-${handle.index}'),
                  point: _toLatLng(handle.point),
                  width: handleTargetSize,
                  height: handleTargetSize,
                  child: _DraggableTarget(
                    pointAt: _pointAt,
                    // Without a listener, the map pans under the handle.
                    onDrag: surface.onVertexDrag == null
                        ? null
                        : (p) => _surface.onVertexDrag?.call(
                            handle.featureId,
                            handle.index,
                            p,
                          ),
                    onDragEnd: () => _surface.onVertexDragEnd?.call(
                      handle.featureId,
                      handle.index,
                    ),
                    child: const _HandleDot(),
                  ),
                ),
            ],
          ),
        // The dot takes no taps, so a tap on a point under it reaches the
        // point (S04-4 AC8, carried-over item 25).
        if (scene.myLocation case final location?)
          MarkerLayer(
            markers: [
              Marker(
                key: const ValueKey('my-location'),
                point: _toLatLng(location),
                width: myLocationDotSize,
                height: myLocationDotSize,
                child: const IgnorePointer(child: _MyLocationDot()),
              ),
            ],
          ),
        MapCredit(text: layer.attribution),
      ],
    );
  }

  /// A tap the map heard (after waiting to see whether a second tap makes
  /// it a double tap): on a point, a line, an area or the boundary's
  /// outline, the top-most takes it; otherwise it is a tap on the map.
  ///
  /// The feature layers take no taps themselves: a detector on them would
  /// win the tap from the map, so a double tap on a feature would open its
  /// sheet instead of zooming (D03-160). Instead the map is hit-tested again
  /// at the tap's position, which sets the layers' hit notifiers afresh.
  void _onMapTap(TapPosition position, LatLng latLng) {
    final surface = _surface;
    switch (_hitAt(position.global)) {
      case _FeatureHit(:final featureId):
        surface.onFeatureTap?.call(featureId);
      case _BoundaryHit():
        surface.onBoundaryTap?.call();
      case null:
        surface.onTap?.call(_toGeoPoint(latLng));
    }
  }

  /// What a tap at [globalOffset] lands on, or null for the map itself.
  ///
  /// The layers are a stack, so only the top-most layer under the offset
  /// is hit-tested: its notifier is set and those below it stay cleared.
  _Hit? _hitAt(Offset globalOffset) {
    final box = _mapKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    _areaHits.value = null;
    _lineHits.value = null;
    _boundaryHits.value = null;
    final result = BoxHitTestResult();
    box.hitTest(result, position: box.globalToLocal(globalOffset));
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderMetaData) {
        if (target.metaData case _PointTag(:final featureId)) {
          return _FeatureHit(featureId);
        }
      }
    }
    // The first value is the top-most element.
    if (_lineHits.value?.hitValues case [final id, ...]) return _FeatureHit(id);
    if (_areaHits.value?.hitValues case [final id, ...]) return _FeatureHit(id);
    if (_boundaryHits.value?.hitValues.isNotEmpty ?? false) {
      return const _BoundaryHit();
    }
    return null;
  }

  /// The layers of the boundary and the features, built again only when
  /// one of their lists, or whether they can be tapped, changes. A scene
  /// that changes only its sketch or handles (a handle moving, S03-11)
  /// keeps the same layer widgets, so flutter_map doesn't project them
  /// again (map design 3.7).
  List<Widget> _sceneLayers(MapScene scene) {
    final surface = _surface;
    final key = (
      scene.boundary,
      scene.areas,
      scene.lines,
      scene.properties,
      scene.points,
      surface.onFeatureTap != null,
      surface.onBoundaryTap != null,
      surface.onMarkerDrag != null,
    );
    final cached = _layers;
    if (cached != null && cached.key == key) return cached.layers;
    final tappable = surface.onFeatureTap != null;
    final layers = [
      if (scene.boundary.isNotEmpty)
        PolygonLayer<String>(
          polygons: [for (final area in scene.boundary) ..._polygons(area)],
        ),
      // A band 48 dp wide along the boundary's outline takes taps on it
      // (S03-12 AC6, through `_onMapTap`); taps inside it, away from the
      // outline, are the map's.
      if (scene.boundary.isNotEmpty && surface.onBoundaryTap != null)
        PolylineLayer<String>(
          hitNotifier: _boundaryHits,
          minimumHitbox: boundaryHitWidth / 2,
          polylines: [
            for (final area in scene.boundary)
              for (final part in area.parts)
                for (final ring in part.rings)
                  Polyline<String>(
                    points: [
                      for (final p in ring) _toLatLng(p),
                      _toLatLng(ring.first),
                    ],
                    color: const Color(0x00000000),
                    strokeWidth: 1,
                    hitValue: boundaryHitValue,
                  ),
          ],
        ),
      // Without feature taps (while drawing), a tap on a feature is a tap
      // on the map, which adds a point.
      if (scene.areas.isNotEmpty)
        PolygonLayer<String>(
          hitNotifier: tappable ? _areaHits : null,
          polygons: [for (final area in scene.areas) ..._polygons(area)],
        ),
      if (scene.lines.isNotEmpty)
        PolylineLayer<String>(
          hitNotifier: tappable ? _lineHits : null,
          minimumHitbox: 16,
          polylines: [
            for (final line in scene.lines)
              Polyline<String>(
                points: [for (final p in line.points) _toLatLng(p)],
                color: Color(line.color),
                strokeWidth: line.width,
                hitValue: line.featureId,
              ),
          ],
        ),
      // The property's marker, above lines and below points (S04-4 AC4).
      // It takes no taps: a tap or long-press on it reaches the map.
      if (scene.properties.isNotEmpty)
        MarkerLayer(
          markers: [
            for (final property in scene.properties)
              Marker(
                key: ValueKey('property-${property.propertyId}'),
                point: _toLatLng(property.point),
                width: pointDiscDiameter,
                height: pointDiscDiameter,
                child: IgnorePointer(
                  child: Semantics(
                    label: '$propertyLocationLabel, ${property.name}',
                    child: const PropertyMarker(),
                  ),
                ),
              ),
          ],
        ),
      if (scene.points.isNotEmpty)
        MarkerLayer(
          markers: [
            for (final point in scene.points)
              Marker(
                key: ValueKey('point-${point.featureId}'),
                point: _toLatLng(point.point),
                width: pointTargetSize,
                height: pointTargetSize,
                child: MetaData(
                  // Names the point to `_hitAt` when it can be tapped.
                  metaData: tappable ? _PointTag(point.featureId) : null,
                  child: _DraggableTarget(
                    pointAt: _pointAt,
                    onDrag: point.draggable && surface.onMarkerDrag != null
                        ? (p) => _surface.onMarkerDrag?.call(point.featureId, p)
                        : null,
                    onDragEnd: point.draggable
                        ? () => _surface.onMarkerDragEnd?.call(point.featureId)
                        : null,
                    child: _PointDisc(
                      point: point,
                      // For a screen reader's double tap, which no map
                      // gesture hears.
                      onTap: tappable
                          ? () => _surface.onFeatureTap?.call(point.featureId)
                          : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
    ];
    _layers = (key: key, layers: layers);
    return layers;
  }

  /// The shape being drawn or edited (S03-11): a ring as a polygon, a line
  /// (or a ring of 2 points) as a polyline, and nothing for 1 point, which
  /// its handle shows. It takes no taps.
  Widget? _sketchLayer(SceneSketch? sketch) {
    if (sketch == null || sketch.points.length < 2) return null;
    final points = [for (final p in sketch.points) _toLatLng(p)];
    final pattern = sketch.dashed
        ? StrokePattern.dashed(segments: const [12, 8])
        : const StrokePattern.solid();
    if (sketch.closed && points.length >= 3) {
      return PolygonLayer<String>(
        key: const ValueKey('sketch-layer'),
        polygons: [
          Polygon<String>(
            points: points,
            color: sketch.fillColor == 0 ? null : Color(sketch.fillColor),
            borderColor: Color(sketch.strokeColor),
            borderStrokeWidth: sketch.strokeWidth,
            pattern: pattern,
          ),
        ],
      );
    }
    return PolylineLayer<String>(
      key: const ValueKey('sketch-layer'),
      polylines: [
        Polyline<String>(
          points: points,
          color: Color(sketch.strokeColor),
          strokeWidth: sketch.strokeWidth,
          pattern: pattern,
        ),
      ],
    );
  }
}

/// What a tap landed on ([_FlutterMapSurfaceState._hitAt]).
sealed class _Hit {
  const _Hit();
}

final class _FeatureHit extends _Hit {
  const _FeatureHit(this.featureId);

  final String featureId;
}

final class _BoundaryHit extends _Hit {
  const _BoundaryHit();
}

/// A point's tag in the hit-test path.
@immutable
class _PointTag {
  const _PointTag(this.featureId);

  final String featureId;
}

/// The width of the band along the boundary's outline that takes a tap on
/// it, in dp (S03-12 AC6; NFR-5's 48 dp).
const boundaryHitWidth = 48.0;

/// The hit value of the boundary's outline.
const boundaryHitValue = 'boundary';

/// [area]'s parts as flutter_map polygons.
Iterable<Polygon<String>> _polygons(SceneArea area) => [
  for (final part in area.parts)
    Polygon<String>(
      points: [for (final p in part.outer) _toLatLng(p)],
      holePointsList: part.holes.isEmpty
          ? null
          : [
              for (final hole in part.holes)
                [for (final p in hole) _toLatLng(p)],
            ],
      color: area.fillColor == 0 ? null : Color(area.fillColor),
      borderColor: Color(area.strokeColor),
      borderStrokeWidth: area.strokeWidth,
      pattern: area.dashed
          ? StrokePattern.dashed(segments: const [12, 8])
          : const StrokePattern.solid(),
      hitValue: area.featureId,
    ),
];

LatLng _toLatLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

GeoPoint _toGeoPoint(LatLng latLng) => GeoPoint(
  latLng.latitude.clamp(-90.0, 90.0),
  // flutter_map may report a longitude past ±180 after a long pan.
  ((latLng.longitude + 180) % 360) - 180,
);

LatLngBounds _toLatLngBounds(GeoBounds bounds) =>
    LatLngBounds(_toLatLng(bounds.southWest), _toLatLng(bounds.northEast));

/// The camera of a flutter_map map, as `MapCameraView`.
class _CameraView implements MapCameraView {
  _CameraView(this._controller, this.layer);

  final MapController _controller;
  BaseLayer layer;

  MapCamera get _camera => _controller.camera;

  @override
  GeoPoint get centre => _toGeoPoint(_camera.center);

  @override
  double get zoom => _camera.zoom;

  @override
  GeoBounds get visibleBounds {
    final bounds = _camera.visibleBounds;
    return GeoBounds(
      southWest: _toGeoPoint(bounds.southWest),
      northEast: _toGeoPoint(bounds.northEast),
    );
  }

  @override
  double get minZoom => layer.minZoom.toDouble();

  @override
  double get maxZoom => layer.maxZoom.toDouble();

  @override
  void apply(CameraMove move) {
    switch (move) {
      case CentreOn(:final centre, :final zoom):
        _controller.move(_toLatLng(centre), zoom);
      case FitToBounds(:final bounds) when bounds.isPoint:
        _controller.move(_toLatLng(bounds.southWest), pointZoom);
      case FitToBounds(:final bounds, :final padding):
        _controller.fitCamera(
          CameraFit.bounds(
            bounds: _toLatLngBounds(bounds),
            padding: EdgeInsets.all(padding),
            maxZoom: maxZoom,
          ),
        );
    }
  }
}

/// A target that reports drags as positions while they move. It takes no
/// taps: the map hears them, so a double tap on it zooms (D03-160).
/// The drag keeps the finger's offset from the target's centre, so the
/// point doesn't jump under the finger.
class _DraggableTarget extends StatefulWidget {
  const _DraggableTarget({
    required this.pointAt,
    required this.child,
    this.onDrag,
    this.onDragEnd,
  });

  final GeoPoint? Function(Offset globalOffset) pointAt;
  final ValueChanged<GeoPoint>? onDrag;
  final VoidCallback? onDragEnd;
  final Widget child;

  @override
  State<_DraggableTarget> createState() => _DraggableTargetState();
}

class _DraggableTargetState extends State<_DraggableTarget> {
  Offset _grabOffset = Offset.zero;

  void _onStart(DragStartDetails details) {
    final box = context.findRenderObject()! as RenderBox;
    final centre = box.localToGlobal(box.size.center(Offset.zero));
    _grabOffset = details.globalPosition - centre;
  }

  void _onUpdate(DragUpdateDetails details) {
    final point = widget.pointAt(details.globalPosition - _grabOffset);
    if (point != null) widget.onDrag?.call(point);
  }

  void _onEnd(DragEndDetails details) => widget.onDragEnd?.call();

  void _onCancel() => widget.onDragEnd?.call();

  @override
  Widget build(BuildContext context) {
    final settings = MediaQuery.maybeGestureSettingsOf(context);
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        if (widget.onDrag != null)
          _TargetDragRecognizer:
              GestureRecognizerFactoryWithHandlers<_TargetDragRecognizer>(
                () => _TargetDragRecognizer(debugOwner: this),
                (recognizer) {
                  recognizer
                    ..gestureSettings = settings
                    ..dragStartBehavior = DragStartBehavior.down
                    ..onStart = _onStart
                    ..onUpdate = _onUpdate
                    ..onEnd = _onEnd
                    ..onCancel = _onCancel;
                },
              ),
      },
      child: widget.child,
    );
  }
}

/// A pan that wins against the map's own drag: it accepts after the touch
/// slop, as the map's horizontal and vertical drags do, not after the
/// pan slop (twice as far). Being deeper in the tree, it sees each move
/// first, so a drag that starts on a handle moves the handle, not the map
/// (map design 3.4).
class _TargetDragRecognizer extends PanGestureRecognizer {
  _TargetDragRecognizer({super.debugOwner});

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      globalDistanceMoved.abs() >
      computeHitSlop(pointerDeviceKind, gestureSettings);
}

/// A point: the scene's picture for it in black on a disc of its activity's
/// color (S04-6 AC6).
class _PointDisc extends StatelessWidget {
  const _PointDisc({required this.point, this.onTap});

  final ScenePoint point;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: point.type.label,
      onTap: onTap,
      child: Center(
        child: Container(
          width: pointDiscDiameter,
          height: pointDiscDiameter,
          decoration: BoxDecoration(
            color: Color(point.color),
            shape: BoxShape.circle,
            border: Border.all(
              color: Color(point.outlineColor),
              width: point.outlineWidth,
            ),
          ),
          // The picture the scene carries (S04-6 AC6, D26).
          child: Center(
            child: MapSymbolIcon(
              point.picture,
              size: 20,
              color: Color(point.iconColor),
            ),
          ),
        ),
      ),
    );
  }
}

/// A vertex handle: a 20 dp dot in its 48 dp target.
class _HandleDot extends StatelessWidget {
  const _HandleDot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: handleDotSize,
        height: handleDotSize,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black, width: 2),
        ),
      ),
    );
  }
}

/// "Go to my location"'s dot (S03-8 AC9).
class _MyLocationDot extends StatelessWidget {
  const _MyLocationDot();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Your location',
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A73E8),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
      ),
    );
  }
}

/// Tiles from a [TileSource], by layer, zoom, x and y.
class _StoreTileProvider extends TileProvider {
  _StoreTileProvider(this.source, this.layer, this.onFetch);

  final TileSource source;
  final BaseLayer layer;
  final ValueChanged<TileFetch> onFetch;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _StoreTileImage(
        source: source,
        layer: layer,
        z: coordinates.z,
        x: coordinates.x,
        y: coordinates.y,
        onFetch: onFetch,
      );
}

/// One tile's image. A blank tile (none stored, and none fetched) is
/// evicted from Flutter's image cache, so it is asked for again later.
@immutable
class _StoreTileImage extends ImageProvider<_StoreTileImage> {
  const _StoreTileImage({
    required this.source,
    required this.layer,
    required this.z,
    required this.x,
    required this.y,
    required this.onFetch,
  });

  final TileSource source;
  final BaseLayer layer;
  final int z;
  final int x;
  final int y;
  final ValueChanged<TileFetch> onFetch;

  @override
  Future<_StoreTileImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _StoreTileImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    // Unlike a one-frame completer, it doesn't fail when the tile has left
    // the screen before its image arrives.
    codec: _load(key, decode),
    scale: 1,
  );

  Future<ui.Codec> _load(
    _StoreTileImage key,
    ImageDecoderCallback decode,
  ) async {
    final result = await source.tile(layer, z, x, y);
    onFetch(result.fetch);
    var bytes = result.bytes;
    if (bytes == null) {
      _evict(key);
      bytes = transparentTile;
    }
    try {
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } on Object {
      // A stored tile that can't be decoded shows blank.
      _evict(key);
      return decode(await ui.ImmutableBuffer.fromUint8List(transparentTile));
    }
  }

  void _evict(_StoreTileImage key) =>
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));

  @override
  bool operator ==(Object other) =>
      other is _StoreTileImage &&
      identical(other.source, source) &&
      other.layer.id == layer.id &&
      other.z == z &&
      other.x == x &&
      other.y == y;

  @override
  int get hashCode => Object.hash(identityHashCode(source), layer.id, z, x, y);
}
