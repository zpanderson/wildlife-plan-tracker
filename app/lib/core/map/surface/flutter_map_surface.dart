// The flutter_map implementation of `MapSurface` (S03-8 AC3; M9, D21).
// flutter_map and latlong2 types stay in this folder.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/map/geo_point.dart';
import '../../domain/map/geometry.dart';
import '../base_layer.dart';
import '../feature_icons.dart';
import '../map_providers.dart';
import '../map_scene.dart';
import '../map_surface.dart';
import '../tile_source.dart';

/// A vertex handle's touch target and its dot, in dp (map design 3.4).
const handleTargetSize = 48.0;
const handleDotSize = 20.0;

/// A point's touch target, in dp (NFR-5).
const pointTargetSize = 48.0;

/// The "my location" dot, in dp.
const myLocationDotSize = 22.0;

/// Draws a [MapSurface] with flutter_map's own layers: the base layer's
/// tiles from the [TileSource], the boundary, areas, lines, points, vertex
/// handles and the "my location" dot, and the layer's attribution.
/// Rotation is off.
class FlutterMapSurface extends ConsumerStatefulWidget {
  const FlutterMapSurface({super.key, required this.surface});

  final MapSurface surface;

  @override
  ConsumerState<FlutterMapSurface> createState() => _FlutterMapSurfaceState();
}

enum _TileState { ok, failing }

class _FlutterMapSurfaceState extends ConsumerState<FlutterMapSurface> {
  final _mapController = MapController();
  final _mapKey = GlobalKey();
  final LayerHitNotifier<String> _areaHits = ValueNotifier(null);
  final LayerHitNotifier<String> _lineHits = ValueNotifier(null);
  final _reset = StreamController<void>.broadcast();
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
  }

  @override
  void dispose() {
    final view = _view;
    if (view != null) _surface.controller.detach(view);
    _mapController.dispose();
    _areaHits.dispose();
    _lineHits.dispose();
    unawaited(_reset.close());
    super.dispose();
  }

  void _onMapReady() {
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
      flags &= ~(InteractiveFlag.doubleTapZoom |
          InteractiveFlag.doubleTapDragZoom);
    }
    final pending = surface.controller.pending;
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
        onTap: surface.onTap == null
            ? null
            : (_, latLng) => surface.onTap!(_toGeoPoint(latLng)),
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
          evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
        ),
        if (scene.boundary.isNotEmpty)
          PolygonLayer<String>(
            polygons: [
              for (final area in scene.boundary) ..._polygons(area),
            ],
          ),
        if (scene.areas.isNotEmpty)
          GestureDetector(
            onTap: () => _tapHit(_areaHits),
            child: PolygonLayer<String>(
              hitNotifier: _areaHits,
              polygons: [for (final area in scene.areas) ..._polygons(area)],
            ),
          ),
        if (scene.lines.isNotEmpty)
          GestureDetector(
            onTap: () => _tapHit(_lineHits),
            child: PolylineLayer<String>(
              hitNotifier: _lineHits,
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
                  child: _DraggableTarget(
                    pointAt: _pointAt,
                    onTap: surface.onFeatureTap == null
                        ? null
                        : () => surface.onFeatureTap!(point.featureId),
                    onDrag: point.draggable && surface.onMarkerDrag != null
                        ? (p) => surface.onMarkerDrag!(point.featureId, p)
                        : null,
                    onDragEnd: point.draggable
                        ? () => surface.onMarkerDragEnd?.call(point.featureId)
                        : null,
                    child: _PointDisc(point: point),
                  ),
                ),
            ],
          ),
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
                    onDrag: (p) => surface.onVertexDrag?.call(
                      handle.featureId,
                      handle.index,
                      p,
                    ),
                    onDragEnd: () => surface.onVertexDragEnd?.call(
                      handle.featureId,
                      handle.index,
                    ),
                    child: const _HandleDot(),
                  ),
                ),
            ],
          ),
        if (scene.myLocation case final location?)
          MarkerLayer(
            markers: [
              Marker(
                point: _toLatLng(location),
                width: myLocationDotSize,
                height: myLocationDotSize,
                child: const _MyLocationDot(),
              ),
            ],
          ),
        _Attribution(text: layer.attribution),
      ],
    );
  }

  void _tapHit(LayerHitNotifier<String> hits) {
    final values = hits.value?.hitValues;
    if (values == null || values.isEmpty) return;
    // The first value is the top-most element.
    _surface.onFeatureTap?.call(values.first);
  }
}

/// [area]'s parts as flutter_map polygons.
Iterable<Polygon<String>> _polygons(SceneArea area) => [
  for (final part in area.parts)
    Polygon<String>(
      points: [for (final p in part.outer) _toLatLng(p)],
      holePointsList: part.holes.isEmpty
          ? null
          : [
              for (final hole in part.holes) [for (final p in hole) _toLatLng(p)],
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

/// A target that reports taps, and drags as positions while they move.
/// The drag keeps the finger's offset from the target's centre, so the
/// point doesn't jump under the finger.
class _DraggableTarget extends StatefulWidget {
  const _DraggableTarget({
    required this.pointAt,
    required this.child,
    this.onTap,
    this.onDrag,
    this.onDragEnd,
  });

  final GeoPoint? Function(Offset globalOffset) pointAt;
  final VoidCallback? onTap;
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
    final onTap = widget.onTap;
    final settings = MediaQuery.maybeGestureSettingsOf(context);
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        if (onTap != null)
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                () => TapGestureRecognizer(debugOwner: this),
                (recognizer) => recognizer.onTap = onTap,
              ),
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

/// A point: its type's icon in black on a disc of its activity's colour.
class _PointDisc extends StatelessWidget {
  const _PointDisc({required this.point});

  final ScenePoint point;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: point.type.label,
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
          child: Icon(
            featureIcon(point.type),
            size: 20,
            color: Color(point.iconColor),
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

/// The base layer's credit, on the map (S03-8 AC2), readable on any
/// imagery: white on a dark band.
class _Attribution extends StatelessWidget {
  const _Attribution({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        color: const Color(0xCC000000),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 12),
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

  void _evict(_StoreTileImage key) => scheduleMicrotask(
    () => PaintingBinding.instance.imageCache.evict(key),
  );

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
