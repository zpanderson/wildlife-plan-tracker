// QA round 13a, S03-28 AC2, AC3 and AC5: the tile plan's limits, failures
// midway through a save (a dropped connection, pages that aren't tiles, a
// full disk), the same request as a viewed tile (D20, O13), tiles already
// held, the 500 MB cap (O13), and the saver's one-save rule. `http`'s
// MockClient and a temporary folder; no network.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'tile_store_test.dart' show layer, tileBytes;

GeoPoint gp(double lat, double lng) => GeoPoint(lat, lng);

AreaPart box(double south, double north, double west, double east) => AreaPart([
  gp(south, west),
  gp(south, east),
  gp(north, east),
  gp(north, west),
]);

/// S03-6 AC5's rectangle.
final rectangle = AreaGeometry([box(30.00, 30.01, -98.00, -97.99)]);

/// The rectangle's plan at zoom 15 and 16 only: 4 + 9 tiles.
ImageryPlan plan13() => ImageryPlan(
  layer: layer,
  tiles: planTiles(rectangle, maxNativeZoom: 16, minZoom: 15),
);

http.Response jpeg([int marker = 7]) => http.Response.bytes(
  tileBytes(marker),
  200,
  headers: {'content-type': 'image/jpeg'},
);

// 2026-12-04, S04-23 AC1: fetchAndStore returns a TileSaveResult instead
// of `int?`: where these tests expected null for a tile that couldn't be
// written they now expect TileWriteFailed, and a size is TileStored(size).
void main() {
  late Directory support;
  var now = DateTime.utc(2026, 12, 2, 15);

  setUp(() {
    support = Directory.systemTemp.createTempSync('imagery_qa13a');
    now = DateTime.utc(2026, 12, 2, 15);
  });
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client, {int? maxBytes}) => TileStore(
    client: client,
    supportFolder: () async => support,
    clock: () => now,
    maxBytes: maxBytes ?? maxTileStoreBytes,
  );

  File tileFile(TileId t) => File(
    p.join(support.path, 'map_tiles', layer.id, '${t.z}', '${t.x}', '${t.y}'),
  );

  List<File> leftovers() => [
    if (Directory(p.join(support.path, 'map_tiles')).existsSync())
      for (final e in Directory(
        p.join(support.path, 'map_tiles'),
      ).listSync(recursive: true))
        if (e is File && e.path.endsWith('.tmp')) e,
  ];

  group('QA S03-28 AC2: the plan', () {
    test('QA S03-28 AC2: a plan of exactly the limit keeps every level; one '
        'tile less drops the deepest', () {
      final all = imageryTiles(rectangle, 10, 16).length;
      expect(all, 21);
      final exact = planTiles(rectangle, maxNativeZoom: 16, maxTiles: all);
      expect(exact.tileCount, all);
      expect(exact.deepestZoom, 16);
      expect(exact.droppedLevels, isFalse);
      final under = planTiles(rectangle, maxNativeZoom: 16, maxTiles: all - 1);
      expect(under.deepestZoom, 15);
      expect(under.droppedLevels, isTrue);
      expect(under.tileCount, 12);
    });

    test("QA S03-28 AC2: the architect's 1,262-acre property plans every "
        'level, 10 to 16, far under 5,000 tiles', () {
      // About 2.26 km square at 30°N.
      final ranch = AreaGeometry([box(30.20, 30.2204, -98.40, -98.3766)]);
      final plan = planTiles(ranch, maxNativeZoom: 16);
      expect(plan.minZoom, 10);
      expect(plan.deepestZoom, 16);
      expect(plan.tileCount, lessThan(100));
      expect(plan.tiles.toSet(), hasLength(plan.tileCount));
    });

    test('QA S03-28 AC2: an 825,000-acre ranch drops zoom 16; all of Texas '
        'keeps zoom 10 only; neither goes over 5,000', () {
      // About 57 km square.
      final kingRanch = AreaGeometry([box(27.3, 27.815, -97.9, -97.32)]);
      final big = planTiles(kingRanch, maxNativeZoom: 16);
      expect(big.droppedLevels, isTrue);
      expect(big.deepestZoom, 15);
      expect(big.tileCount, lessThanOrEqualTo(maxSavedTiles));
      expect(big.tiles.map((t) => t.z).toSet(), {10, 11, 12, 13, 14, 15});

      final texas = AreaGeometry([box(25.84, 36.5, -106.65, -93.51)]);
      final state = planTiles(texas, maxNativeZoom: 16);
      expect(state.deepestZoom, 10);
      expect(state.tileCount, lessThanOrEqualTo(maxSavedTiles));
      expect(state.tiles.every((t) => t.z == 10), isTrue);
    });

    test('QA S03-28 AC2: a hole changes nothing (the bounds of the outer '
        'ring count), and a second tract adds its own tiles once', () {
      final withHole = AreaGeometry([
        AreaPart(
          [
            gp(30.00, -98.00),
            gp(30.00, -97.99),
            gp(30.01, -97.99),
            gp(30.01, -98.00),
          ],
          holes: [
            [
              gp(30.004, -97.996),
              gp(30.004, -97.994),
              gp(30.006, -97.994),
              gp(30.006, -97.996),
            ],
          ],
        ),
      ]);
      expect(imageryTiles(withHole, 10, 16), imageryTiles(rectangle, 10, 16));
      final twoTracts = AreaGeometry([
        ...rectangle.parts,
        box(30.00, 30.01, -98.00, -97.99),
      ]);
      expect(imageryTiles(twoTracts, 10, 16), imageryTiles(rectangle, 10, 16));
    });

    test('QA S03-28 AC2: every planned tile is in range for its zoom, and '
        'the plan runs shallowest first', () {
      final plan = planTiles(
        AreaGeometry([box(29.5, 30.5, -99.0, -98.0)]),
        maxNativeZoom: 16,
      );
      for (final t in plan.tiles) {
        final n = 1 << t.z;
        expect(t.x, inInclusiveRange(0, n - 1));
        expect(t.y, inInclusiveRange(0, n - 1));
      }
      for (var i = 1; i < plan.tiles.length; i++) {
        expect(plan.tiles[i - 1].z, lessThanOrEqualTo(plan.tiles[i].z));
      }
    });
  });

  group('QA S03-28 AC3: failures midway', () {
    test('QA S03-28 AC3: the connection drops after 5 tiles: the rest fail '
        'and are counted, the save ends (not stopped), what was stored stays, '
        'and saving again fetches only the rest', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        if (calls > 5) {
          throw const SocketException('Network is unreachable');
        }
        return jpeg();
      });
      final plan = plan13();
      final progress = <ImageryProgress>[];
      final result = await TileStoreDownloader(store(client))
          .save(plan, onProgress: progress.add);
      expect(result.fetched, 5);
      expect(result.failed, 8);
      expect(result.stopped, isFalse);
      expect(result.bytesSaved, 500);
      expect(
        progress.last,
        const ImageryProgress(done: 13, total: 13, failed: 8, bytesSaved: 500),
      );
      final stored = [
        for (final t in plan.tiles.tiles)
          if (tileFile(t).existsSync()) t,
      ];
      expect(stored, hasLength(5));
      expect(leftovers(), isEmpty);

      final asked = <String>[];
      final back = MockClient((request) async {
        asked.add(request.url.path);
        return jpeg();
      });
      final again = await TileStoreDownloader(store(back)).save(plan);
      expect(again.alreadyStored, 5);
      expect(again.fetched, 8);
      expect(again.failed, 0);
      expect(asked, hasLength(8));
    });

    test('QA S03-28 AC3: an error status, a page that isn\'t an image, an '
        'empty image and a missing content type each fail, are counted, and '
        'store nothing', () async {
      for (final response in [
        http.Response('Busy', 503, headers: {'content-type': 'text/plain'}),
        http.Response.bytes(
          tileBytes(1),
          429,
          headers: {'content-type': 'image/jpeg'},
        ),
        http.Response.bytes(
          tileBytes(1),
          500,
          headers: {'content-type': 'image/jpeg'},
        ),
        http.Response(
          '<html>Sign in to Wi-Fi</html>',
          200,
          headers: {'content-type': 'text/html'},
        ),
        http.Response.bytes(
          Uint8List(0),
          200,
          headers: {'content-type': 'image/jpeg'},
        ),
        http.Response.bytes(tileBytes(1), 200),
      ]) {
        final client = MockClient((_) async => response);
        final plan = plan13();
        final result = await TileStoreDownloader(store(client)).save(plan);
        final reason = '${response.statusCode} ${response.headers}';
        expect(result.failed, 13, reason: reason);
        expect(result.fetched, 0, reason: reason);
        expect(result.bytesSaved, 0, reason: reason);
        for (final t in plan.tiles.tiles) {
          expect(tileFile(t).existsSync(), isFalse, reason: reason);
        }
      }
    });

    test('QA S03-28 AC3: a request that never answers times out and counts '
        'as failed; the other worker goes on', () async {
      final first = plan13().tiles.tiles.first;
      final slow = TileStore(
        client: MockClient((request) async {
          if (request.url.path == '/tile/${first.z}/${first.y}/${first.x}') {
            await Completer<void>().future;
          }
          return jpeg();
        }),
        supportFolder: () async => support,
        clock: () => now,
        timeout: const Duration(milliseconds: 200),
      );
      final result = await TileStoreDownloader(slow).save(plan13());
      expect(result.failed, 1);
      expect(result.fetched, 12);
    });

    test(
      'QA S03-28 AC3: a tile the store can\'t write (a full disk) is counted '
      'as failed, with no bytes saved, so the end message says it couldn\'t '
      'be loaded',
      () async {
        // Zoom 16's folder can't be made: a file is in its place, as a
        // write fails on a full disk.
        final blocker = File(p.join(support.path, 'map_tiles', layer.id, '16'))
          ..createSync(recursive: true);
        expect(blocker.existsSync(), isTrue);
        final client = MockClient((_) async => jpeg());
        final plan = plan13();
        final result = await TileStoreDownloader(store(client)).save(plan);
        final at16 = [
          for (final t in plan.tiles.tiles)
            if (t.z == 16) t,
        ];
        expect(at16, hasLength(9));
        for (final t in at16) {
          expect(await store(client).holds(layer.id, t.z, t.x, t.y), isFalse);
        }
        expect(leftovers(), isEmpty);
        // 2026-12-04, S04-24 AC1: a tile that can't be written now stops
        // the save, so only the zoom-16 requests open when the first write
        // failed are counted (1 or 2, maxConcurrentTileRequests), not all 9.
        expect(
          (fetched: result.fetched, bytes: result.bytesSaved),
          (fetched: 4, bytes: 400),
          reason: 'the zoom-16 tiles were not stored',
        );
        expect(result.failed, inInclusiveRange(1, 2));
        expect(result.stopReason, ImagerySaveStop.storage);
      },
      // D03-180 (fixed in 669acc5, re-checked in round 14b): before the
      // fix, TileStore._write swallowed the FileSystemException and
      // fetchAndStore reported the tile's bytes as saved.
      skip: false,
    );
  });

  group('QA S03-28 AC3 (D20, O13): the same request as a viewed tile', () {
    test('QA S03-28 AC3: a saved tile and a viewed tile send the same GET, '
        'with only the application id as user agent, and land in the same '
        'file', () async {
      final requests = <http.BaseRequest>[];
      final client = MockClient((request) async {
        requests.add(request);
        return jpeg();
      });
      final tiles = store(client);
      // Viewed.
      await tiles.tile(layer, 16, 14927, 27036);
      // Saved.
      expect(
        await tiles.fetchAndStore(layer, 16, 14928, 27036),
        const TileStored(100),
      );
      expect(requests, hasLength(2));
      final viewed = requests[0];
      final saved = requests[1];
      expect(saved.method, viewed.method);
      expect(saved.method, 'GET');
      expect(saved.headers, viewed.headers);
      expect(saved.headers, {'User-Agent': 'com.wildlifeplantracker.app'});
      expect(saved.url.query, isEmpty);
      expect(saved.url.host, viewed.url.host);
      expect(saved.url.path, '/tile/16/27036/14928');
      expect(saved.contentLength ?? 0, 0);
      expect(
        tileFile(const TileId(16, 14928, 27036)).readAsBytesSync(),
        tileBytes(7),
      );
      // The same layout and reader as a viewed tile.
      expect(await tiles.read(layer.id, 16, 14928, 27036), tileBytes(7));
    });

    test('QA S03-28 AC3: a tile the map asks for while the save fetches it '
        'is asked of the server once', () async {
      final gate = Completer<void>();
      var asked = 0;
      final client = MockClient((request) async {
        asked++;
        await gate.future;
        return jpeg();
      });
      final tiles = store(client);
      final saving = tiles.fetchAndStore(layer, 16, 14927, 27036);
      final viewing = tiles.tile(layer, 16, 14927, 27036);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      gate.complete();
      expect(await saving, const TileStored(100));
      expect((await viewing).bytes, tileBytes(7));
      expect(asked, 1);
    });

    test('QA S03-28 AC3: a stored tile, however old, is held: a save asks '
        'nothing for it and leaves it as it was', () async {
      final first = MockClient((_) async => jpeg(1));
      final tiles = store(first);
      final plan = plan13();
      await TileStoreDownloader(tiles).save(plan);
      // 400 days on: older than the refresh age.
      now = now.add(const Duration(days: 400));
      final asked = <String>[];
      final later = MockClient((request) async {
        asked.add(request.url.path);
        return jpeg(2);
      });
      final result = await TileStoreDownloader(store(later)).save(plan);
      expect(asked, isEmpty);
      expect(result.alreadyStored, 13);
      expect(result.fetched, 0);
      expect(result.stopped, isFalse);
      for (final t in plan.tiles.tiles) {
        expect(tileFile(t).readAsBytesSync(), tileBytes(1));
      }
    });

    test('QA S03-28 AC3: a zero-byte file left by a crash is not held, and '
        'is fetched again', () async {
      final t = plan13().tiles.tiles.first;
      tileFile(t)
        ..createSync(recursive: true)
        ..writeAsBytesSync(const []);
      final client = MockClient((_) async => jpeg());
      final result = await TileStoreDownloader(store(client)).save(plan13());
      expect(result.alreadyStored, 0);
      expect(result.fetched, 13);
      expect(tileFile(t).lengthSync(), 100);
    });

    test('QA S03-28 AC3: "Stop" before the first request asks nothing and '
        'stores nothing; a plan already stored asks nothing and is not '
        '"stopped"', () async {
      var asked = 0;
      final client = MockClient((_) async {
        asked++;
        return jpeg();
      });
      final stop = StopSignal()..stop();
      final stopped = await TileStoreDownloader(store(client))
          .save(plan13(), stop: stop);
      expect(asked, 0);
      expect(stopped.stopped, isTrue);
      expect(stopped.fetched, 0);

      await TileStoreDownloader(store(client)).save(plan13());
      expect(asked, 13);
      final progress = <ImageryProgress>[];
      final done = await TileStoreDownloader(store(client))
          .save(plan13(), onProgress: progress.add, stop: StopSignal()..stop());
      expect(asked, 13);
      expect(done.stopped, isFalse);
      expect(progress, [const ImageryProgress(done: 13, total: 13)]);
    });

    test('QA S03-28 AC3: progress only goes up, never past the total, and '
        'ends with everything accounted for', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        if (calls.isEven) throw http.ClientException('dropped');
        return jpeg();
      });
      final tiles = store(client);
      final first = plan13().tiles.tiles.first;
      await tiles.fetchAndStore(layer, first.z, first.x, first.y);
      calls = 0;
      final progress = <ImageryProgress>[];
      final result = await TileStoreDownloader(tiles)
          .save(plan13(), onProgress: progress.add);
      for (var i = 1; i < progress.length; i++) {
        expect(progress[i].done, greaterThan(progress[i - 1].done));
        expect(progress[i].done, lessThanOrEqualTo(13));
      }
      expect(progress.first.done, 1);
      expect(progress.last.done, 13);
      expect(
        result.alreadyStored + result.fetched + result.failed,
        result.total,
      );
    });
  });

  group('QA S03-28 (O13): the 500 MB cap', () {
    test('QA S03-28: saved tiles count toward the cap, and the next '
        "start-up's trim removes older viewed tiles before them", () async {
      final client = MockClient((_) async => jpeg());
      // Room for the 13 saved tiles and 2 more.
      final tiles = store(client, maxBytes: 1500);
      // Viewed a day earlier, elsewhere.
      final viewed = [for (var x = 0; x < 5; x++) TileId(16, 15000 + x, 27000)];
      for (final t in viewed) {
        await tiles.tile(layer, t.z, t.x, t.y);
      }
      expect(await tiles.sizeBytes(), 500);
      now = now.add(const Duration(days: 1));
      final plan = plan13();
      await TileStoreDownloader(tiles).save(plan);
      expect(await tiles.sizeBytes(), 1800);

      await tiles.trimToCap();
      expect(await tiles.sizeBytes(), lessThanOrEqualTo(1500));
      for (final t in plan.tiles.tiles) {
        expect(tileFile(t).existsSync(), isTrue, reason: '$t');
      }
      expect(viewed.where((t) => tileFile(t).existsSync()), hasLength(2));
      expect(maxTileStoreBytes, 500 * 1000 * 1000);
    });
  });

  group('QA S03-28 AC5: the saver', () {
    test('QA S03-28 AC5: one save at a time; a downloader that throws ends '
        'the save with what was left counted as failed', () async {
      final downloader = _ThrowingDownloader();
      final container = ProviderContainer(
        overrides: [imageryDownloaderProvider.overrideWithValue(downloader)],
      );
      addTearDown(container.dispose);
      final saver = container.read(imagerySaverProvider.notifier);
      expect(saver.start('home', plan13()), isTrue);
      expect(saver.isRunning, isTrue);
      expect(saver.start('other', plan13()), isFalse);
      expect(downloader.calls, 1);

      downloader.progress!(
        const ImageryProgress(done: 4, total: 13, bytesSaved: 400),
      );
      downloader.fail.completeError(StateError('the disk went away'));
      await Future<void>.delayed(Duration.zero);
      final state = container.read(imagerySaverProvider)!;
      expect(state.running, isFalse);
      expect(state.result!.failed, 9);
      expect(state.result!.fetched, 4);
      expect(state.result!.stopped, isFalse);
      expect(saver.start('other', plan13()), isTrue);
    });
  });
}

class _ThrowingDownloader implements ImageryDownloader {
  var calls = 0;
  void Function(ImageryProgress progress)? progress;
  final fail = Completer<ImagerySaveResult>();

  @override
  Future<ImagerySaveResult> save(
    ImageryPlan plan, {
    void Function(ImageryProgress progress)? onProgress,
    StopSignal? stop,
  }) {
    calls++;
    progress = onProgress;
    return calls == 1 ? fail.future : Completer<ImagerySaveResult>().future;
  }
}
