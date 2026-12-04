// S03-28 AC3: saving a plan's tiles into the tile store, with `http`'s
// MockClient and a temporary folder. No network.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/saved_imagery.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'tile_store_test.dart' show layer, tileBytes;

GeoPoint p2(double lat, double lng) => GeoPoint(lat, lng);

/// S03-6 AC5's rectangle, at zoom 15 to 16 only: 4 + 9 tiles.
final rectangle = AreaGeometry([
  AreaPart([
    p2(30.00, -98.00),
    p2(30.00, -97.99),
    p2(30.01, -97.99),
    p2(30.01, -98.00),
  ]),
]);

ImageryPlan plan13() => ImageryPlan(
  layer: layer,
  tiles: planTiles(rectangle, maxNativeZoom: 16, minZoom: 15),
);

/// A tile server: each request is held until the test lets it go (or at
/// once with [autoRespond]), and those listed in [failing] fail.
class TileServer {
  TileServer({this.autoRespond = true});

  final bool autoRespond;
  final requests = <http.BaseRequest>[];
  final failing = <String>{};
  var open = 0;
  var mostOpen = 0;
  final _held = <Completer<void>>[];

  /// Lets every held request answer.
  void releaseAll() {
    for (final c in List.of(_held)) {
      if (!c.isCompleted) c.complete();
    }
    _held.clear();
  }

  int get held => _held.length;

  http.Client get client => MockClient((request) async {
    requests.add(request);
    open++;
    if (open > mostOpen) mostOpen = open;
    try {
      if (!autoRespond) {
        final gate = Completer<void>();
        _held.add(gate);
        await gate.future;
      } else {
        await Future<void>.delayed(Duration.zero);
      }
      final path = request.url.path;
      if (failing.any(path.endsWith)) {
        throw http.ClientException('No connection', request.url);
      }
      return http.Response.bytes(
        tileBytes(7),
        200,
        headers: {'content-type': 'image/jpeg'},
      );
    } finally {
      open--;
    }
  });
}

/// Waits, on the real event loop (the store writes real files), until
/// [condition] holds; fails after 10 seconds.
Future<void> waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Timed out');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

/// The tile's `z/y/x` URL ending, as the layer's template writes it.
String urlEnd(TileId t) => '/tile/${t.z}/${t.y}/${t.x}';

// 2026-12-04, S04-23 AC1: fetchAndStore returns a TileSaveResult instead
// of `int?`: where these tests expected null for a tile that couldn't be
// written they now expect TileWriteFailed, and a size is TileStored(size).
void main() {
  late Directory support;
  final now = DateTime.utc(2026, 12, 2, 15);

  setUp(() => support = Directory.systemTemp.createTempSync('imagery_test'));
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client) => TileStore(
    client: client,
    supportFolder: () async => support,
    clock: () => now,
  );

  File tileFile(TileId t) => File(
    p.join(support.path, 'map_tiles', layer.id, '${t.z}', '${t.x}', '${t.y}'),
  );

  group('S03-28 AC3: ImageryDownloader.save', () {
    test('S03-28 AC3: it fetches only the planned tiles the store lacks, '
        'into the same files as viewed tiles, with the same request', () async {
      final server = TileServer();
      final tiles = store(server.client);
      final plan = plan13();
      // Two tiles viewed before.
      final viewed = plan.tiles.tiles.take(2).toList();
      for (final t in viewed) {
        await tiles.tile(layer, t.z, t.x, t.y);
      }
      server.requests.clear();

      final result = await TileStoreDownloader(tiles).save(plan);
      expect(result.total, 13);
      expect(result.alreadyStored, 2);
      expect(result.fetched, 11);
      expect(result.failed, 0);
      expect(result.stopped, isFalse);
      expect(result.bytesSaved, 11 * 100);
      expect(server.requests, hasLength(11));
      expect(server.requests.map((r) => r.url.path).toSet(), {
        for (final t in plan.tiles.tiles.skip(2)) urlEnd(t),
      });
      for (final request in server.requests) {
        expect(request.method, 'GET');
        // Only the tile's address and the application id (O13).
        expect(request.headers, {'User-Agent': tileUserAgent});
        expect(request.url.query, isEmpty);
        expect(request.url.host, 'tiles.example.com');
      }
      for (final t in plan.tiles.tiles) {
        expect(tileFile(t).existsSync(), isTrue, reason: '$t');
      }
      // Written through a temporary name: none is left.
      final leftovers = Directory(p.join(support.path, 'map_tiles'))
          .listSync(recursive: true)
          .where((e) => e.path.endsWith('.tmp'));
      expect(leftovers, isEmpty);
      // And the map reads them as stored tiles, with no request.
      final offline = store(
        MockClient((r) async => throw http.ClientException('offline')),
      );
      final shown = await offline.tile(layer, 16, 14927, 27036);
      expect(shown.fetch, TileFetch.notTried);
      expect(shown.bytes, tileBytes(7));
    });

    test('S03-28 AC3: at most maxConcurrentTileRequests (2) requests are '
        'open at once', () async {
      final server = TileServer(autoRespond: false);
      final tiles = store(server.client);
      var finished = false;
      final saving = TileStoreDownloader(tiles)
          .save(plan13())
          .whenComplete(() => finished = true);
      while (!finished) {
        await waitFor(() => finished || server.held == 2 || server.open == 1);
        // Give a third request every chance to start before releasing.
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(server.open, lessThanOrEqualTo(2));
        server.releaseAll();
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final result = await saving;
      expect(result.fetched, 13);
      expect(server.mostOpen, 2);
      expect(maxConcurrentTileRequests, 2);
    });

    test(
      'S03-28 AC3: it reports progress, done and total, as it goes',
      () async {
        final server = TileServer();
        final tiles = store(server.client);
        final plan = plan13();
        final first = plan.tiles.tiles.first;
        await tiles.tile(layer, first.z, first.x, first.y);
        final reports = <ImageryProgress>[];
        await TileStoreDownloader(tiles).save(plan, onProgress: reports.add);
        // The tile already stored counts as done at the start.
        expect(reports.first, const ImageryProgress(done: 1, total: 13));
        expect(reports.map((r) => r.done).toList(), [
          for (var done = 1; done <= 13; done++) done,
        ]);
        expect(reports.every((r) => r.total == 13), isTrue);
        expect(reports.last.bytesSaved, 12 * 100);
      },
    );

    test('S03-28 AC3: a failed tile is skipped and counted, and the rest go '
        'on', () async {
      final server = TileServer();
      final plan = plan13();
      final bad = plan.tiles.tiles[3];
      server.failing.add(urlEnd(bad));
      final tiles = store(server.client);
      final reports = <ImageryProgress>[];
      final result = await TileStoreDownloader(tiles)
          .save(plan, onProgress: reports.add);
      expect(result.failed, 1);
      expect(result.fetched, 12);
      expect(reports.last.failed, 1);
      expect(reports.last.done, 13);
      expect(tileFile(bad).existsSync(), isFalse);
      for (final t in plan.tiles.tiles.where((t) => t != bad)) {
        expect(tileFile(t).existsSync(), isTrue, reason: '$t');
      }
    });

    test('S03-28 AC3: a page that isn\'t an image (a captive portal) counts '
        'as failed and is never stored', () async {
      final client = MockClient(
        (r) async => http.Response(
          '<html>Sign in</html>',
          200,
          headers: {'content-type': 'text/html'},
        ),
      );
      final result = await TileStoreDownloader(store(client)).save(plan13());
      expect(result.failed, 13);
      expect(
        Directory(p.join(support.path, 'map_tiles')).existsSync() &&
            Directory(p.join(support.path, 'map_tiles'))
                .listSync(recursive: true)
                .any((e) => e is File),
        isFalse,
      );
    });

    test(
      'S03-28 AC3: "Stop" ends it before the next request and keeps what '
      'is stored; running it again fetches only what is still missing',
      () async {
        final server = TileServer(autoRespond: false);
        final tiles = store(server.client);
        final plan = plan13();
        final stop = StopSignal();
        final saving = TileStoreDownloader(tiles).save(plan, stop: stop);
        await waitFor(() => server.held == 2);
        // Let the first two finish, then stop while the next two are open.
        server.releaseAll();
        await waitFor(() => server.held == 2);
        stop.stop();
        server.releaseAll();
        final result = await saving;
        expect(result.stopped, isTrue);
        // The two open when "Stop" came finished; no request started after.
        expect(server.requests, hasLength(4));
        expect(result.fetched, 4);
        final stored = [
          for (final t in plan.tiles.tiles)
            if (tileFile(t).existsSync()) t,
        ];
        expect(stored, hasLength(4));

        final again = TileServer();
        final result2 = await TileStoreDownloader(store(again.client))
            .save(plan);
        expect(result2.alreadyStored, 4);
        expect(result2.fetched, 9);
        expect(result2.stopped, isFalse);
        expect(again.requests.map((r) => r.url.path).toSet(), {
          for (final t in plan.tiles.tiles)
            if (!stored.contains(t)) urlEnd(t),
        });
      },
    );

    test('S03-28 AC3: a server with no tile there (404) is no failure, and '
        'nothing is stored', () async {
      final client = MockClient((r) async => http.Response('Not found', 404));
      final result = await TileStoreDownloader(store(client)).save(plan13());
      expect(result.failed, 0);
      expect(result.fetched, 13);
      expect(result.bytesSaved, 0);
    });

    test('S03-28 AC3: TileStore.holds reads the store only', () async {
      final server = TileServer();
      final tiles = store(server.client);
      expect(await tiles.holds(layer.id, 16, 14927, 27036), isFalse);
      expect(
        await tiles.fetchAndStore(layer, 16, 14927, 27036),
        const TileStored(100),
      );
      expect(await tiles.holds(layer.id, 16, 14927, 27036), isTrue);
      expect(server.requests, hasLength(1));
      expect(await tiles.holds('../escape', 1, 1, 1), isFalse);
    });
  });

  group("S03-28 AC3 (D03-180): tiles the store can't write", () {
    /// A file where zoom 16's folder goes: writing a zoom-16 tile throws a
    /// FileSystemException, as on a full disk.
    File blockZoom16() =>
        File(p.join(support.path, 'map_tiles', layer.id, '16'))
          ..createSync(recursive: true);

    /// The bytes of the tiles on disk (the blocker is empty).
    int bytesOnDisk() {
      final folder = Directory(p.join(support.path, 'map_tiles'));
      if (!folder.existsSync()) return 0;
      return folder
          .listSync(recursive: true)
          .whereType<File>()
          .fold(0, (sum, f) => sum + f.lengthSync());
    }

    test('S03-28 AC3 (D03-180): progress never counts a tile or a byte '
        'that is not on disk; at the end the bytes saved are the bytes '
        'stored', () async {
      blockZoom16();
      final server = TileServer();
      final progress = <ImageryProgress>[];
      final onDisk = <int>[];
      final result = await TileStoreDownloader(store(server.client)).save(
        plan13(),
        onProgress: (p) {
          progress.add(p);
          onDisk.add(bytesOnDisk());
        },
      );
      // 2026-12-04, S04-24 AC1: the first tile that can't be written stops
      // the save; only the requests already open finish (1 or 2 zoom-16
      // tiles fail, not all 9).
      expect(result.fetched, 4);
      expect(result.failed, inInclusiveRange(1, 2));
      expect(server.requests, hasLength(4 + result.failed));
      expect(result.bytesSaved, 400);
      expect(result.stopReason, ImagerySaveStop.storage);
      for (var i = 0; i < progress.length; i++) {
        expect(progress[i].bytesSaved, lessThanOrEqualTo(onDisk[i]));
      }
      expect(
        progress.last,
        ImageryProgress(
          done: 4 + result.failed,
          total: 13,
          failed: result.failed,
          bytesSaved: 400,
        ),
      );
      expect(await store(server.client).sizeBytes(), result.bytesSaved);
    });

    test('S03-28 AC3 (D03-180): with room again, saving again fetches only '
        "the tiles that couldn't be written", () async {
      final blocker = blockZoom16();
      final plan = plan13();
      final first = await TileStoreDownloader(store(TileServer().client))
          .save(plan);
      // 2026-12-04, S04-24 AC1: it stops at the first write that fails, so
      // fewer than the 9 zoom-16 tiles were asked for; all 9 are missing.
      expect(first.failed, inInclusiveRange(1, 2));
      expect(first.stopReason, ImagerySaveStop.storage);

      blocker.deleteSync();
      final again = TileServer();
      final second = await TileStoreDownloader(store(again.client)).save(plan);
      expect(second.alreadyStored, 4);
      expect(second.fetched, 9);
      expect(second.failed, 0);
      expect(second.bytesSaved, 900);
      expect(again.requests.map((r) => r.url.path).toSet(), {
        for (final t in plan.tiles.tiles)
          if (t.z == 16) urlEnd(t),
      });
      for (final t in plan.tiles.tiles) {
        expect(tileFile(t).existsSync(), isTrue);
      }
    });

    // 2026-12-04, S04-24 AC1: a full disk now stops the save, with the
    // storage reason, and the section says so instead of "except 9 tiles".
    test('S03-28 AC4 (D03-180): the saver ends a save on a full disk with '
        "the tiles that couldn't be written as failed, and the storage "
        'reason', () async {
      blockZoom16();
      final container = ProviderContainer(
        overrides: [
          imageryDownloaderProvider.overrideWithValue(
            TileStoreDownloader(store(TileServer().client)),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(
        container.read(imagerySaverProvider.notifier).start('home', plan13()),
        isTrue,
      );
      await waitFor(() => container.read(imagerySaverProvider)?.result != null);
      final saving = container.read(imagerySaverProvider)!;
      final result = saving.result!;
      expect(result.failed, inInclusiveRange(1, 2));
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(result.bytesSaved, 400);
      expect(saving.progress.bytesSaved, 400);
      expect(
        imageryStoppedStorageMessage,
        "Saving stopped: imagery couldn't be stored on this phone. Free some "
        'space and try again.',
      );
    });
  });
}
