// D04-15 (fixed in S04-35's batch; D30, NFR-7): the real surface starts at
// the move pending when it is built, worked out before its first frame, so
// from that frame it asks only for tiles of the view it shows, and never for
// tiles at Texas's start that the user doesn't see.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';

import '../../support/fake_map_surface.dart';

final _place = GeoPoint(30.0, -98.0);

/// A box about 5 km across around [_place].
final _bounds = GeoBounds(
  southWest: GeoPoint(29.98, -98.03),
  northEast: GeoPoint(30.02, -97.97),
);

class _Map {
  _Map({this.height = 600});

  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final layer = diskBaseLayers().defaultLayer;
  double height;

  Widget build() => ProviderScope(
    overrides: [tileSourceProvider.overrideWithValue(tiles)],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            height: height,
            child: MapSurface(
              layer: layer,
              scene: MapScene.empty,
              controller: controller,
            ),
          ),
        ),
      ),
    ),
  );

  MapCamera camera(WidgetTester tester) =>
      tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

  /// The zoom of the tiles the tile layer asks for at [zoom].
  int tileZoom(double zoom) =>
      zoom.round().clamp(layer.minZoom, layer.maxNativeZoom);

  Set<int> get requestedZooms => {for (final r in tiles.requests) r.z};
}

/// Opens [map] with [move] pending.
Future<void> _open(WidgetTester tester, _Map map, CameraMove move) async {
  map.controller.move(move);
  await tester.pumpWidget(map.build());
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

/// The pending [move] made again on the map as it is: the camera stays.
Future<void> _expectAlreadyThere(
  WidgetTester tester,
  _Map map,
  CameraMove move,
) async {
  final before = map.camera(tester);
  map.controller.move(move);
  await tester.pumpAndSettle();
  final after = map.camera(tester);
  expect(after.zoom, closeTo(before.zoom, 1e-9));
  expect(after.center.latitude, closeTo(before.center.latitude, 1e-9));
  expect(after.center.longitude, closeTo(before.center.longitude, 1e-9));
}

void main() {
  testWidgets('S04-35 (D04-15): a map opened at a fit starts at the fit '
      'flutter_map would make, with its top padding, and asks for tiles only '
      'at its zoom, none at Texas\'s start', (tester) async {
    final map = _Map();
    final fit = FitToBounds(_bounds, topPadding: 160);
    await _open(tester, map, fit);
    final camera = map.camera(tester);
    expect(map.tileZoom(camera.zoom), isNot(texasZoom.round()));
    expect(map.requestedZooms, {map.tileZoom(camera.zoom)});
    // The start is the fit `_CameraView.apply` makes on the map as sized.
    await _expectAlreadyThere(tester, map, fit);
    // Every tile asked for is near the fit, none around Texas's center.
    final n = 1 << map.tileZoom(camera.zoom);
    final x = ((_place.longitude + 180) / 360 * n).floor();
    for (final r in map.tiles.requests) {
      expect((r.x - x).abs(), lessThan(6), reason: '$r');
    }
  });

  testWidgets('S04-35 (D04-18): a move that replaces the waiting one after '
      'the first build and before the surface attaches is where the camera '
      'ends: flutter_map applies no start fit of its own afterwards', (
    tester,
  ) async {
    final map = _Map();
    final first = FitToBounds(_bounds, topPadding: 160);
    final second = FitToBounds(_bounds, topPadding: 300);
    map.controller.move(first);
    var cameras = 0;
    map.controller.addListener(() => cameras++);
    // Runs in the first frame's post-frame callbacks, before flutter_map's
    // `onMapReady` (registered when the map is built) attaches the surface:
    // as the overview's refit for the offline banner does.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => map.controller.move(second),
    );
    await tester.pumpWidget(map.build());
    await tester.pumpAndSettle();
    expect(map.controller.pending, isNull);
    final ended = map.camera(tester);
    await _expectAlreadyThere(tester, map, second);
    final before = cameras;
    // Not at the first fit: making it moves the camera.
    map.controller.move(first);
    await tester.pumpAndSettle();
    expect(cameras, greaterThan(before));
    // The width decides both fits' zoom; the top padding moves the center.
    expect(
      map.camera(tester).center.latitude,
      isNot(closeTo(ended.center.latitude, 1e-6)),
    );
  });

  testWidgets('S04-35 (D04-15): a fit capped by its maxZoom starts at the cap '
      'and asks for tiles only at it', (tester) async {
    final map = _Map();
    final fit = FitToBounds(_bounds, maxZoom: 9);
    await _open(tester, map, fit);
    expect(map.camera(tester).zoom, 9);
    expect(map.requestedZooms, {9});
    await _expectAlreadyThere(tester, map, fit);
  });

  testWidgets('S04-35 (D04-15): a point\'s bounds start at the point at '
      'pointZoom, asking for no tile at Texas\'s start', (tester) async {
    final map = _Map();
    final fit = FitToBounds(GeoBounds(southWest: _place, northEast: _place));
    await _open(tester, map, fit);
    final camera = map.camera(tester);
    expect(camera.zoom, pointZoom);
    expect(camera.center.latitude, closeTo(_place.latitude, 1e-9));
    expect(camera.center.longitude, closeTo(_place.longitude, 1e-9));
    expect(map.requestedZooms, {map.tileZoom(pointZoom)});
    await _expectAlreadyThere(tester, map, fit);
  });

  testWidgets('S04-35 (D04-15): a center deeper than the layer allows starts '
      'at the layer\'s deepest zoom, where the controller puts it', (
    tester,
  ) async {
    final map = _Map();
    final move = CenterOn(_place, map.layer.maxZoom + 5);
    await _open(tester, map, move);
    expect(map.camera(tester).zoom, map.layer.maxZoom);
    expect(map.requestedZooms, {map.layer.maxNativeZoom});
    await _expectAlreadyThere(tester, map, move);
  });

  testWidgets('S04-35 (D04-15): with nothing pending the map starts at Texas, '
      'as before', (tester) async {
    final map = _Map();
    await tester.pumpWidget(map.build());
    await tester.pumpAndSettle();
    final camera = map.camera(tester);
    expect(camera.zoom, texasZoom);
    expect(camera.center.latitude, closeTo(texasCenter.latitude, 1e-9));
    expect(camera.center.longitude, closeTo(texasCenter.longitude, 1e-9));
    expect(map.requestedZooms, {texasZoom.round()});
  });

  testWidgets('S04-35 (D04-15): a map with no height yet makes its fit once '
      'it has one, with nothing thrown (the start as before)', (tester) async {
    final map = _Map(height: 0);
    final fit = FitToBounds(_bounds);
    await _open(tester, map, fit);
    map.height = 600;
    await tester.pumpWidget(map.build());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final camera = map.camera(tester);
    expect(map.tileZoom(camera.zoom), isNot(texasZoom.round()));
    await _expectAlreadyThere(tester, map, fit);
  });
}
