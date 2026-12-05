// The real surface, with a fake tile source: no network (S03-8 AC2, AC3,
// AC7, AC8, AC14).
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/surface/flutter_map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';

import '../../support/fake_map_surface.dart';

final center = GeoPoint(30.0, -98.0);

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

MapFeatureInfo area(String id, List<GeoPoint> ring) => MapFeatureInfo(
  id: id,
  type: MapFeatureType.otherArea,
  name: id,
  activity: Activity.habitatControl,
  geometry: AreaGeometry.ring(ring),
);

/// Records the surface's callbacks.
class Calls {
  final taps = <GeoPoint>[];
  final longPresses = <GeoPoint>[];
  final featureTaps = <String>[];
  final vertexDrags = <(String, int, GeoPoint)>[];
  final vertexDragEnds = <(String, int)>[];
  final markerDrags = <(String, GeoPoint)>[];
  final markerDragEnds = <String>[];
  var failed = 0;
  var recovered = 0;
}

class Harness {
  Harness({MapScene? scene, this.doubleTapZoom = true})
    : scene = scene ?? MapScene.empty;

  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final calls = Calls();
  final layer = diskBaseLayers().defaultLayer;
  MapScene scene;
  bool doubleTapZoom;

  Widget build() => ProviderScope(
    overrides: [tileSourceProvider.overrideWithValue(tiles)],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            height: 600,
            child: MapSurface(
              layer: layer,
              scene: scene,
              controller: controller,
              doubleTapZoom: doubleTapZoom,
              onTap: calls.taps.add,
              onLongPress: calls.longPresses.add,
              onFeatureTap: calls.featureTaps.add,
              onVertexDrag: (id, i, point) =>
                  calls.vertexDrags.add((id, i, point)),
              onVertexDragEnd: (id, i) => calls.vertexDragEnds.add((id, i)),
              onMarkerDrag: (id, point) => calls.markerDrags.add((id, point)),
              onMarkerDragEnd: calls.markerDragEnds.add,
              onTilesFailed: () => calls.failed++,
              onTilesRecovered: () => calls.recovered++,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, {double zoom = 15}) async {
    controller.move(CenterOn(center, zoom));
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }
}

Offset mapCenter(WidgetTester tester) =>
    tester.getCenter(find.byType(FlutterMap));

void expectNear(GeoPoint actual, GeoPoint expected, {double within = 1e-4}) {
  expect(actual.latitude, closeTo(expected.latitude, within));
  expect(actual.longitude, closeTo(expected.longitude, within));
}

void main() {
  testWidgets('S03-8 AC2: the map shows the base layer with its attribution '
      'visible on the map', (tester) async {
    final harness = Harness();
    await harness.pump(tester);

    final layer = harness.layer;
    expect(find.text(layer.attribution), findsOneWidget);
    final attribution = tester.getRect(find.text(layer.attribution));
    final map = tester.getRect(find.byType(FlutterMap));
    expect(map.contains(attribution.center), isTrue);
    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(tileLayer.urlTemplate, layer.tileUrl);
  });

  testWidgets('S03-8 AC7: the real surface gets its tiles from the tile '
      'source provider, which a test overrides: no network request', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester, zoom: 15);
    expect(harness.tiles.requests, isNotEmpty);
    expect(
      harness.tiles.requests.map((r) => r.layer),
      everyElement('usgs_imagery_only'),
    );
    expect(harness.tiles.requests.map((r) => r.z), everyElement(15));
  });

  testWidgets('S03-8 AC7: the map zooms to maxNativeZoom plus 3, enlarging '
      'the deepest tiles', (tester) async {
    final harness = Harness();
    await harness.pump(tester, zoom: 18);
    final layer = harness.layer;
    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(tileLayer.maxNativeZoom, layer.maxNativeZoom);
    expect(tileLayer.maxZoom, layer.maxNativeZoom + 3);
    final options = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
    expect(options.maxZoom, 19);
    expect(options.minZoom, 0);
    // At zoom 18, tiles come from zoom 16, enlarged.
    expect(harness.tiles.requests.map((r) => r.z), everyElement(16));

    harness.controller.zoomIn();
    await tester.pumpAndSettle();
    expect(harness.controller.zoom, 19);
    expect(harness.controller.canZoomIn, isFalse);
    harness.controller.zoomIn();
    await tester.pumpAndSettle();
    expect(harness.controller.zoom, 19);
  });

  group('S03-8 AC3: gestures and the camera', () {
    testWidgets('S03-8 AC3: a tap and a long-press give their coordinates', (
      tester,
    ) async {
      final harness = Harness();
      await harness.pump(tester);

      await tester.tapAt(mapCenter(tester));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(harness.calls.taps, hasLength(1));
      expectNear(harness.calls.taps.single, center);

      await tester.longPressAt(mapCenter(tester));
      await tester.pumpAndSettle();
      expect(harness.calls.longPresses, hasLength(1));
      expectNear(harness.calls.longPresses.single, center);
      expect(harness.calls.featureTaps, isEmpty);
    });

    testWidgets('S03-8 AC3: a tap on an area names the feature, and a small '
        'area inside a large one takes the tap', (tester) async {
      final features = [
        area('pasture', box(29.99, 30.01, -98.01, -97.99)),
        area('foodPlot', box(29.999, 30.001, -98.001, -97.999)),
      ];
      final harness = Harness(
        scene: buildMapScene(
          features,
          null,
          MapFilter.none(),
          null,
          choices: SymbolChoices.none,
        ),
      );
      await harness.pump(tester);

      await tester.tapAt(mapCenter(tester));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(harness.calls.featureTaps, ['foodPlot']);
      expect(harness.calls.taps, isEmpty);

      // Inside the pasture, outside the food plot.
      await tester.tapAt(mapCenter(tester) + const Offset(0, 150));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(harness.calls.featureTaps, ['foodPlot', 'pasture']);
    });

    testWidgets('S03-8 AC3: a tap on a line or a point names the feature', (
      tester,
    ) async {
      final features = [
        MapFeatureInfo(
          id: 'fence',
          type: MapFeatureType.fence,
          name: 'Fence',
          geometry: LineGeometry([p(30.0, -98.01), p(30.0, -97.99)]),
        ),
        MapFeatureInfo(
          id: 'feeder',
          type: MapFeatureType.feeder,
          name: 'Feeder 1',
          activity: Activity.supplementalFood,
          geometry: PointGeometry(p(30.003, -98.0)),
        ),
      ];
      final harness = Harness(
        scene: buildMapScene(
          features,
          null,
          MapFilter.none(),
          null,
          choices: SymbolChoices.none,
        ),
      );
      await harness.pump(tester);

      await tester.tapAt(mapCenter(tester) + const Offset(-100, 0));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(harness.calls.featureTaps, ['fence']);

      await tester.tap(find.bySemanticsLabel('Feeder'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(harness.calls.featureTaps, ['fence', 'feeder']);
      expect(harness.calls.taps, isEmpty);
    });

    testWidgets('S03-8 AC3: dragging a vertex handle reports its position '
        'while it moves, not only at the end, and the map stays put', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(
          handles: [SceneHandle(featureId: 'plot', index: 2, point: center)],
        ),
      );
      await harness.pump(tester);
      final before = harness.controller.center!;

      final gesture = await tester.startGesture(mapCenter(tester));
      // Past the drag slop, then two more moves.
      for (final dx in [20.0, 20.0, 10.0, 10.0]) {
        await gesture.moveBy(Offset(dx, 0));
        await tester.pump();
      }
      expect(harness.calls.vertexDrags, isNotEmpty);
      expect(harness.calls.vertexDragEnds, isEmpty, reason: 'still dragging');
      final during = harness.calls.vertexDrags.last;
      expect(during.$1, 'plot');
      expect(during.$2, 2);
      expect(during.$3.longitude, greaterThan(center.longitude));
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(harness.calls.vertexDragEnds, [('plot', 2)]);
      expect(harness.calls.vertexDrags.length, greaterThanOrEqualTo(2));
      // 100 px east at zoom 15 is about 0.0043° of longitude.
      expect(
        harness.calls.vertexDrags.last.$3.longitude - center.longitude,
        closeTo(100 * 360 / (256 * 32768), 0.0004),
      );
      expectNear(harness.controller.center!, before, within: 1e-9);
    });

    testWidgets('S03-8 AC3: dragging elsewhere moves the map', (tester) async {
      final harness = Harness();
      await harness.pump(tester);
      final before = harness.controller.center!;
      await tester.dragFrom(
        mapCenter(tester) + const Offset(0, 100),
        const Offset(-120, 0),
      );
      await tester.pumpAndSettle();
      expect(
        harness.controller.center!.longitude,
        greaterThan(before.longitude),
      );
    });

    testWidgets('S03-8 AC3: a draggable point reports its position while '
        'dragged', (tester) async {
      final harness = Harness(
        scene: MapScene(
          points: [
            ScenePoint(
              featureId: 'feeder',
              point: center,
              type: MapFeatureType.feeder,
              symbol: MapSymbol.feeder,
              picture: defaultPictureOf(MapSymbol.feeder),
              color: 0xFFFFEA00,
              outlineColor: 0xFF000000,
              outlineWidth: 1.5,
              draggable: true,
            ),
          ],
        ),
      );
      await harness.pump(tester);
      final gesture = await tester.startGesture(mapCenter(tester));
      for (final dy in [20.0, 20.0, 20.0, 20.0]) {
        await gesture.moveBy(Offset(0, dy));
        await tester.pump();
      }
      expect(harness.calls.markerDrags, isNotEmpty);
      expect(harness.calls.markerDrags.last.$2.latitude, lessThan(30.0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(harness.calls.markerDragEnds, ['feeder']);
    });

    testWidgets("S03-8 AC3: the controller exposes the camera's center, zoom "
        'and visible bounds, and fits bounds', (tester) async {
      final harness = Harness();
      await harness.pump(tester, zoom: 15);
      final controller = harness.controller;
      expectNear(controller.center!, center);
      expect(controller.zoom, 15);
      final visible = controller.visibleBounds!;
      expect(visible.southWest.latitude, lessThan(30.0));
      expect(visible.northEast.latitude, greaterThan(30.0));
      expect(visible.southWest.longitude, lessThan(-98.0));
      expect(visible.northEast.longitude, greaterThan(-98.0));

      final target = GeoBounds(
        southWest: p(30.10, -98.20),
        northEast: p(30.12, -98.16),
      );
      controller.move(FitToBounds(target));
      await tester.pumpAndSettle();
      expectNear(controller.center!, p(30.11, -98.18), within: 0.001);
      final fitted = controller.visibleBounds!;
      // The target is inside the view, with room round it.
      expect(fitted.southWest.longitude, lessThan(-98.20));
      expect(fitted.northEast.longitude, greaterThan(-98.16));

      // A target of one point is shown at zoom 17 (AC6).
      controller.move(FitToBounds(GeoBounds.around([center])));
      await tester.pumpAndSettle();
      expect(controller.zoom, 17);
      expectNear(controller.center!, center);
    });

    testWidgets('S03-8 AC3: rotation is off, so north is always up', (
      tester,
    ) async {
      final harness = Harness();
      await harness.pump(tester);
      final options = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options;
      expect(options.interactionOptions.flags & InteractiveFlag.rotate, 0);
      expect(
        options.interactionOptions.flags & InteractiveFlag.pinchZoom,
        isNot(0),
        reason: 'pinch zoom still works (AC14)',
      );
    });
  });

  testWidgets('S03-8 AC14: while drawing or editing, double-tap zoom is off', (
    tester,
  ) async {
    final harness = Harness(doubleTapZoom: false);
    await harness.pump(tester);
    final flags = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .options
        .interactionOptions
        .flags;
    expect(flags & InteractiveFlag.doubleTapZoom, 0);
    expect(flags & InteractiveFlag.doubleTapDragZoom, 0);
    expect(flags & InteractiveFlag.pinchZoom, isNot(0));
  });

  testWidgets('S03-8 AC14: otherwise double-tap zoom is on', (tester) async {
    final harness = Harness();
    await harness.pump(tester);
    final flags = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .options
        .interactionOptions
        .flags;
    expect(flags & InteractiveFlag.doubleTapZoom, isNot(0));
  });

  testWidgets('S03-8 AC8: the surface reports tiles failing, and loading '
      'again', (tester) async {
    final harness = Harness();
    harness.tiles.fetch = TileFetch.failed;
    await harness.pump(tester);
    expect(harness.calls.failed, 1, reason: 'reported once, not per tile');
    expect(harness.calls.recovered, 0);

    harness.tiles.fetch = TileFetch.succeeded;
    // Panning asks for new tiles, which now load.
    await tester.dragFrom(mapCenter(tester), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(harness.calls.recovered, 1);

    // Tiles from the store ask nothing of the server: no report.
    harness.tiles.fetch = TileFetch.notTried;
    await tester.dragFrom(mapCenter(tester), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(harness.calls.failed, 1);
    expect(harness.calls.recovered, 1);
  });

  test('S03-8 AC7: the base layer the surface draws is the first in the '
      'file', () {
    final layers = diskBaseLayers();
    expect(layers.defaultLayer.id, layers.layers.first.id);
    expect(
      layers.defaultLayer.maxZoom,
      layers.defaultLayer.maxNativeZoom + overZoomLevels,
    );
    expect(handleTargetSize, 48);
  });
}
