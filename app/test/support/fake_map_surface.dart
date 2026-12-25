// A fake map surface for screen tests (S03-8 AC3): it records the scene
// and the camera moves, and lets a test send gestures at coordinates. No
// tiles, no flutter_map.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

/// A camera that applies moves to its own fields.
class FakeCameraView implements MapCameraView {
  FakeCameraView({required this.minZoom, required this.maxZoom});

  @override
  GeoPoint center = GeoPoint(31.0, -99.9);

  @override
  double zoom = 6;

  @override
  final double minZoom;

  @override
  final double maxZoom;

  /// Every move applied, in order.
  final moves = <CameraMove>[];

  /// Called after each move, as a real surface reports camera changes.
  VoidCallback? onChanged;

  @override
  GeoBounds get visibleBounds => GeoBounds(
    southWest: GeoPoint(center.latitude - 0.01, center.longitude - 0.01),
    northEast: GeoPoint(center.latitude + 0.01, center.longitude + 0.01),
  );

  @override
  void apply(CameraMove move) {
    moves.add(move);
    switch (move) {
      case CenterOn(:final center, :final zoom):
        this.center = center;
        this.zoom = zoom;
      case FitToBounds(:final bounds, maxZoom: final deepest):
        center = GeoPoint(
          (bounds.southWest.latitude + bounds.northEast.latitude) / 2,
          (bounds.southWest.longitude + bounds.northEast.longitude) / 2,
        );
        // No deeper than the fit's deepest zoom (S04-13 AC6).
        zoom = deepest == null || deepest > 15 ? 15 : deepest;
    }
    onChanged?.call();
  }
}

/// Records what screens draw through [MapSurface], and stands in for it.
class FakeMapSurface {
  /// The last surface built.
  MapSurface? last;

  /// The camera of the surface on screen.
  FakeCameraView? camera;

  /// Every surface built, in order.
  final built = <MapSurface>[];

  /// The move waiting for each surface when it was built, in order: where
  /// a real surface starts (S04-46 AC3).
  final pendingAtBuild = <CameraMove?>[];

  /// The names (`MapScene.referenceLabels`) each surface was given when it
  /// was built, in order (S04-45 AC8).
  final labelsAtBuild = <List<SceneReferenceLabel>>[];

  MapScene get scene => last!.scene;

  /// The names the last surface was given (S04-45 AC8).
  List<SceneReferenceLabel> get referenceLabels => scene.referenceLabels;
  MapSurface get surface => last!;

  Override get override => mapSurfaceBuilderProvider.overrideWithValue(_build);

  Widget _build(MapSurface surface) {
    last = surface;
    built.add(surface);
    pendingAtBuild.add(surface.controller.pending);
    labelsAtBuild.add(surface.scene.referenceLabels);
    return _FakeSurfaceWidget(fake: this, surface: surface);
  }

  void tap(GeoPoint point) => surface.onTap!(point);
  void longPress(GeoPoint point) => surface.onLongPress!(point);
  void tapFeature(String id) => surface.onFeatureTap!(id);

  /// A tap on the property marker whose anchor is [id] (S04-13 AC7): it
  /// calls `onPropertyTap` with [id], as the real surface does for a tap
  /// anywhere in the marker's box. As on the real surface, only a drawn
  /// marker can be tapped: [id] must be a `SceneProperty.propertyId` in the
  /// scene (a marker's anchor, not another member), and the surface must
  /// have `onPropertyTap`.
  void tapProperty(String id) {
    final onPropertyTap = surface.onPropertyTap;
    if (onPropertyTap == null) {
      throw StateError('tapProperty($id): the surface has no onPropertyTap');
    }
    if (!scene.properties.any((property) => property.propertyId == id)) {
      throw StateError(
        'tapProperty($id): no marker in the scene has $id as its anchor '
        '(markers: ${scene.properties.map((p) => p.propertyId).join(', ')})',
      );
    }
    onPropertyTap(id);
  }

  /// Drags a draggable point to [point], then lets go (S03-10 AC5).
  void dragMarker(String id, GeoPoint point) =>
      surface.onMarkerDrag!(id, point);
  void endMarkerDrag(String id) => surface.onMarkerDragEnd!(id);

  /// Drags vertex handle [index] of [id] through [points], one report per
  /// position, then lets go: one move (S03-11 AC6).
  void dragVertex(String id, int index, List<GeoPoint> points) {
    for (final point in points) {
      surface.onVertexDrag!(id, index, point);
    }
    surface.onVertexDragEnd!(id, index);
  }

  /// A tap on the boundary's outline (S03-12 AC6).
  void tapBoundary() => surface.onBoundaryTap!();
  void tilesFailed() => surface.onTilesFailed!();
  void tilesRecovered() => surface.onTilesRecovered!();
}

class _FakeSurfaceWidget extends StatefulWidget {
  const _FakeSurfaceWidget({required this.fake, required this.surface});

  final FakeMapSurface fake;
  final MapSurface surface;

  @override
  State<_FakeSurfaceWidget> createState() => _FakeSurfaceWidgetState();
}

class _FakeSurfaceWidgetState extends State<_FakeSurfaceWidget> {
  late final FakeCameraView _camera;

  @override
  void initState() {
    super.initState();
    final layer = widget.surface.layer;
    _camera = FakeCameraView(
      minZoom: layer.minZoom.toDouble(),
      maxZoom: layer.maxZoom.toDouble(),
    );
    widget.fake.camera = _camera;
    // As a real surface: ready after its first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _camera.onChanged = widget.surface.controller.cameraChanged;
      widget.surface.controller.attach(_camera);
    });
  }

  @override
  void dispose() {
    widget.surface.controller.detach(_camera);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(
    key: ValueKey('fake-map-surface'),
    color: Color(0xFF3A3A3A),
  );
}

/// A tile source that serves a blank tile, makes no network request, and
/// records what it was asked for. With [fetch] set, each tile reports it
/// (for example [TileFetch.failed]).
class FakeTileSource implements TileSource {
  final requests = <({String layer, int z, int x, int y})>[];
  TileFetch fetch = TileFetch.notTried;

  @override
  Future<TileResult> tile(BaseLayer layer, int z, int x, int y) async {
    requests.add((layer: layer.id, z: z, x: x, y: y));
    return TileResult(
      fetch == TileFetch.failed ? null : Uint8List.fromList(transparentTile),
      fetch,
    );
  }
}

/// A [SavedImagery] in memory.
class FakeSavedImagery implements SavedImagery {
  FakeSavedImagery(this.bytes);

  int bytes;
  var clears = 0;

  @override
  Future<void> clear() async {
    clears++;
    bytes = 0;
  }

  @override
  Future<int> sizeBytes() async => bytes;
}

/// A [LocationService] that answers [result] and counts its calls.
class FakeLocationService implements LocationService {
  FakeLocationService([this.result = const LocationTimedOut()]);

  LocationResult result;
  var calls = 0;

  /// When set, each request waits for it and answers what it completes with
  /// (a slow fix, S15-1).
  Completer<LocationResult>? answerLater;

  /// Whether location permission is granted (S03-19 AC3).
  bool permitted = true;

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    calls++;
    final later = answerLater;
    if (later != null) return later.future;
    return result;
  }
}

/// The bundled `base_layer.json`, read from disk so tests need no asset
/// I/O.
BaseLayers diskBaseLayers() =>
    parseBaseLayers(File('assets/map/base_layer.json').readAsStringSync());

/// Overrides that keep the map off the network: the fake tile source and
/// the base layer file read from disk.
List<Override> mapOverrides({
  required FakeTileSource tiles,
  FakeMapSurface? surface,
  FakeLocationService? location,
  SavedImagery? savedImagery,
  BaseLayers? layers,
}) => [
  tileSourceProvider.overrideWithValue(tiles),
  if (surface != null) surface.override,
  if (location != null) locationServiceProvider.overrideWithValue(location),
  if (savedImagery != null)
    savedImageryProvider.overrideWithValue(savedImagery),
  baseLayersProvider.overrideWith((ref) => layers ?? diskBaseLayers()),
];
