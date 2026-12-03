// QA round 9a probes for S03-8: the drag recognizer, taps beside features,
// and the tile store's edges (M7, D20). No network: a fake tile source and
// http's MockClient.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'flutter_map_surface_test.dart'
    show Harness, box, center, expectNear, mapCenter;

ScenePoint feederAt({bool draggable = true}) => ScenePoint(
  featureId: 'feeder',
  point: center,
  type: MapFeatureType.feeder,
  symbol: MapSymbol.feeder,
  picture: defaultPictureOf(MapSymbol.feeder),
  color: 0xFFFFEA00,
  outlineColor: 0xFF000000,
  outlineWidth: 1.5,
  draggable: draggable,
);

final storeLayer = BaseLayer(
  id: 'usgs_imagery_only',
  name: 'USGS imagery',
  tileUrl: 'https://tiles.example.com/tile/{z}/{y}/{x}',
  minZoom: 0,
  maxNativeZoom: 16,
  tileSize: 256,
  attribution: 'Credit',
  attributionUrl: 'https://tiles.example.com/',
  source: 'https://tiles.example.com/?f=json',
  retrieved: DateTime.utc(2026, 12, 1),
);

final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(97, 5)]);

void main() {
  group('QA S03-8 AC3: drags on handles and points', () {
    testWidgets('QA S03-8 AC3: a slow vertical handle drag in 2 px steps '
        'moves the handle and never the map', (tester) async {
      final harness = Harness(
        scene: MapScene(
          handles: [SceneHandle(featureId: 'plot', index: 0, point: center)],
        ),
      );
      await harness.pump(tester);
      final before = harness.controller.center!;
      final gesture = await tester.startGesture(mapCenter(tester));
      for (var i = 0; i < 40; i++) {
        await gesture.moveBy(const Offset(0, 2));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(harness.calls.vertexDrags, isNotEmpty);
      expect(harness.calls.vertexDragEnds, [('plot', 0)]);
      expect(harness.calls.vertexDrags.last.$3.latitude, lessThan(30.0));
      expectNear(harness.controller.center!, before, within: 1e-9);
    });

    testWidgets('QA S03-8 AC3: a diagonal fling from the edge of a handle\'s '
        '48 dp target moves the handle; the map neither pans nor flings', (
      tester,
    ) async {
      final harness = Harness(
        scene: MapScene(
          handles: [SceneHandle(featureId: 'plot', index: 3, point: center)],
        ),
      );
      await harness.pump(tester);
      final before = harness.controller.center!;
      // 20 dp from the center: outside the 20 dp dot, inside the target.
      await tester.flingFrom(
        mapCenter(tester) + const Offset(20, 20),
        const Offset(-150, -120),
        2000,
      );
      await tester.pumpAndSettle();
      expect(harness.calls.vertexDrags, isNotEmpty);
      expect(harness.calls.vertexDragEnds, [('plot', 3)]);
      final last = harness.calls.vertexDrags.last.$3;
      expect(last.latitude, greaterThan(30.0));
      expect(last.longitude, lessThan(-98.0));
      expectNear(harness.controller.center!, before, within: 1e-9);
    });

    testWidgets('QA S03-8 AC3: dragging a draggable point leaves the map '
        'where it was', (tester) async {
      final harness = Harness(scene: MapScene(points: [feederAt()]));
      await harness.pump(tester);
      final before = harness.controller.center!;
      await tester.dragFrom(mapCenter(tester), const Offset(60, -80));
      await tester.pumpAndSettle();
      expect(harness.calls.markerDrags, isNotEmpty);
      expect(harness.calls.markerDragEnds, ['feeder']);
      expectNear(harness.controller.center!, before, within: 1e-9);
    });

    testWidgets('QA S03-8 AC3: a point that is not draggable lets the map pan '
        'and reports no drag', (tester) async {
      final harness = Harness(
        scene: MapScene(points: [feederAt(draggable: false)]),
      );
      await harness.pump(tester);
      final before = harness.controller.center!;
      await tester.dragFrom(mapCenter(tester), const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(harness.calls.markerDrags, isEmpty);
      expect(
        harness.controller.center!.longitude,
        greaterThan(before.longitude),
      );
    });

    testWidgets('QA S03-8 AC3: with areas on the map, a tap beside them still '
        'gives its coordinates', (tester) async {
      final harness = Harness(
        scene: buildMapScene(
          [
            MapFeatureInfo(
              id: 'plot',
              type: MapFeatureType.foodPlot,
              name: 'Food plot 1',
              activity: Activity.supplementalFood,
              geometry: AreaGeometry.ring(
                box(29.999, 30.001, -98.001, -97.999),
              ),
            ),
          ],
          null,
          MapFilter.none(),
          null,
          choices: SymbolChoices.none,
        ),
      );
      await harness.pump(tester);
      await tester.tapAt(mapCenter(tester) + const Offset(150, 150));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(harness.calls.featureTaps, isEmpty);
      expect(harness.calls.taps, hasLength(1));
    });
  });

  group('QA S03-8 AC12: the tile store, probed', () {
    late Directory support;
    var now = DateTime.utc(2026, 12, 1, 15);
    setUp(() {
      support = Directory.systemTemp.createTempSync('qa_tile_store');
      now = DateTime.utc(2026, 12, 1, 15);
    });
    tearDown(() => support.deleteSync(recursive: true));

    TileStore store(http.Client client, {int maxBytes = maxTileStoreBytes}) =>
        TileStore(
          client: client,
          supportFolder: () async => support,
          clock: () => now,
          maxBytes: maxBytes,
        );

    File tileFile(int z, int x, int y) => File(
      p.join(support.path, 'map_tiles', 'usgs_imagery_only', '$z', '$x', '$y'),
    );

    test(
      'QA S03-8 AC12: a captive portal (a redirect answered with a 200 '
      'HTML page) is a failure and is never stored; the stored tile stays',
      () async {
        final good = MockClient(
          (_) async => http.Response.bytes(
            jpeg,
            200,
            headers: {'content-type': 'image/jpeg'},
          ),
        );
        final tiles = store(good);
        await tiles.tile(storeLayer, 16, 1, 1);

        final portal = MockClient(
          (_) async => http.Response(
            '<html><body>Sign in to the hotel Wi-Fi</body></html>',
            200,
            headers: {'content-type': 'text/html; charset=utf-8'},
          ),
        );
        final portalStore = store(portal);
        final never = await portalStore.tile(storeLayer, 16, 2, 2);
        expect(never.bytes, isNull);
        expect(never.fetch, TileFetch.failed);
        expect(tileFile(16, 2, 2).existsSync(), isFalse);

        // A stale stored tile refreshed through the portal keeps its bytes.
        now = now.add(const Duration(days: 31));
        final stale = await portalStore.tile(storeLayer, 16, 1, 1);
        expect(stale.bytes, jpeg);
        await portalStore.settled();
        expect(tileFile(16, 1, 1).readAsBytesSync(), jpeg);
      },
    );

    test('QA S03-8 AC12: a 30-day-old tile is fetched again; at 29 days it '
        'is not', () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response.bytes(
          jpeg,
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      });
      final tiles = store(client);
      await tiles.tile(storeLayer, 16, 3, 3);
      now = now.add(const Duration(days: 29, hours: 23));
      await tiles.tile(storeLayer, 16, 3, 3);
      await tiles.settled();
      expect(requests, 1);
      now = now.add(const Duration(hours: 1));
      await tiles.tile(storeLayer, 16, 3, 3);
      await tiles.settled();
      expect(requests, 2);
    });

    test('QA S03-8 AC12: a stale tile whose refresh gets a 404 keeps the '
        'stored tile', () async {
      final tiles = store(
        MockClient(
          (_) async => http.Response.bytes(
            jpeg,
            200,
            headers: {'content-type': 'image/jpeg'},
          ),
        ),
      );
      await tiles.tile(storeLayer, 16, 4, 4);
      now = now.add(const Duration(days: 60));
      final gone = store(
        MockClient(
          (_) async => http.Response(
            'Not found',
            404,
            headers: {'content-type': 'text/html'},
          ),
        ),
      );
      expect((await gone.tile(storeLayer, 16, 4, 4)).bytes, jpeg);
      await gone.settled();
      expect(tileFile(16, 4, 4).readAsBytesSync(), jpeg);
    });

    test('QA S03-8 AC12: a request that never answers times out as a '
        'failure', () async {
      final hanging = MockClient(
        (_) => Future<http.Response>.delayed(const Duration(days: 1)),
      );
      final tiles = TileStore(
        client: hanging,
        supportFolder: () async => support,
        clock: () => now,
        timeout: const Duration(milliseconds: 50),
      );
      final result = await tiles.tile(storeLayer, 16, 5, 5);
      expect(result.fetch, TileFetch.failed);
      expect(result.bytes, isNull);
    });

    test('QA S03-8 AC12: trimming exactly at the cap removes nothing; one '
        'byte over removes the oldest tile only', () async {
      final client = MockClient(
        (_) async => http.Response.bytes(
          jpeg,
          200,
          headers: {'content-type': 'image/jpeg'},
        ),
      );
      final tiles = store(client, maxBytes: 300);
      for (final n in [1, 2, 3]) {
        await tiles.tile(storeLayer, 16, n, n);
        now = now.add(const Duration(hours: 2));
      }
      await tiles.trimToCap();
      expect(await tiles.sizeBytes(), 300);
      final smaller = store(client, maxBytes: 299);
      await smaller.trimToCap();
      expect(await tiles.sizeBytes(), 200);
      expect(tileFile(16, 1, 1).existsSync(), isFalse);
    });

    test(
      'QA S03-8 AC13: clearing an empty store, and clearing twice, is fine',
      () async {
        final tiles = store(MockClient((_) async => http.Response('', 500)));
        await tiles.clear();
        await tiles.clear();
        expect(await tiles.sizeBytes(), 0);
      },
    );
  });
}
