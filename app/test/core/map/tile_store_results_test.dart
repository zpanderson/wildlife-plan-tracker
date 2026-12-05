// S04-23: the tile store tells its failures apart (a sealed result from
// fetchAndStore), and refuses tiles that aren't images, fetched or kept
// by an earlier version. `http`'s MockClient and a temporary folder; no
// network.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'tile_store_test.dart' show FakeServer, OfflineClient, layer, tileBytes;

/// A PNG tile: PNG's signature, then [marker] repeated.
Uint8List pngBytes(int marker, {int length = 120}) => Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  ...List.filled(length - 8, marker),
]);

/// Bodies that aren't images, each served as `image/jpeg` (S04-23 AC2).
final notImages = <String, List<int>>{
  'a captive portal page': '<html>Sign in to Wi-Fi</html>'.codeUnits,
  'a JSON error': '{"error":{"code":498,"message":"Invalid token"}}'.codeUnits,
  'a GIF': 'GIF89a\x01\x00\x01\x00'.codeUnits,
  "a JPEG's first 2 bytes only": const [0xFF, 0xD8],
  'a PNG with one byte off': const [0x89, 0x50, 0x4E, 0x46, 0x0D, 0x0A],
};

void main() {
  late Directory support;
  final now = DateTime.utc(2026, 12, 4, 15);

  setUp(() => support = Directory.systemTemp.createTempSync('tile_results'));
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client, {Duration? timeout}) => TileStore(
    client: client,
    supportFolder: () async => support,
    clock: () => now,
    timeout: timeout ?? tileRequestTimeout,
  );

  File tileFile(int z, int x, int y) =>
      File(p.join(support.path, 'map_tiles', layer.id, '$z', '$x', '$y'));

  /// Every file under the store's folder.
  List<String> filesOnDisk() {
    final folder = Directory(p.join(support.path, 'map_tiles'));
    if (!folder.existsSync()) return const [];
    return [
      for (final e in folder.listSync(recursive: true))
        if (e is File) p.relative(e.path, from: folder.path),
    ];
  }

  group('S04-23 AC1: fetchAndStore returns a sealed result', () {
    test('S04-23 AC1: stored, with the size', () async {
      final server = FakeServer(bytes: tileBytes(3, length: 250));
      final tiles = store(server.client);
      final result = await tiles.fetchAndStore(layer, 16, 5, 6);
      expect(result, isA<TileStored>());
      expect(result, const TileStored(250));
      expect((result as TileStored).size, 250);
      expect(tileFile(16, 5, 6).readAsBytesSync(), tileBytes(3, length: 250));
    });

    test('S04-23 AC1: a PNG is stored too, with its size', () async {
      final server = FakeServer(
        bytes: pngBytes(4),
        headers: {'content-type': 'image/png'},
      );
      final result = await store(server.client).fetchAndStore(layer, 16, 5, 6);
      expect(result, const TileStored(120));
      expect(tileFile(16, 5, 6).existsSync(), isTrue);
    });

    test('S04-23 AC1: none there (a 404)', () async {
      final server = FakeServer(status: 404);
      final tiles = store(server.client);
      expect(await tiles.fetchAndStore(layer, 16, 5, 6), const TileNoneThere());
      expect(filesOnDisk(), isEmpty);
    });

    test('S04-23 AC1: request failed: no connection', () async {
      final offline = OfflineClient();
      expect(
        await store(offline.client).fetchAndStore(layer, 16, 5, 6),
        const TileRequestFailed(),
      );
      expect(offline.requests, 1);
      expect(filesOnDisk(), isEmpty);
    });

    test('S04-23 AC1: request failed: a timeout', () async {
      final client = MockClient((_) => Completer<http.Response>().future);
      final result = await store(
        client,
        timeout: const Duration(milliseconds: 50),
      ).fetchAndStore(layer, 16, 5, 6);
      expect(result, const TileRequestFailed());
      expect(filesOnDisk(), isEmpty);
    });

    for (final status in [500, 503, 429, 403, 301, 204]) {
      test('S04-23 AC1: request failed: another status ($status), even with '
          'an image body', () async {
        final server = FakeServer(status: status);
        expect(
          await store(server.client).fetchAndStore(layer, 16, 5, 6),
          const TileRequestFailed(),
        );
        expect(filesOnDisk(), isEmpty);
      });
    }

    test("S04-23 AC1: request failed: a body that isn't an image", () async {
      final server = FakeServer(
        bytes: Uint8List.fromList('<html>Sign in</html>'.codeUnits),
      );
      expect(
        await store(server.client).fetchAndStore(layer, 16, 5, 6),
        const TileRequestFailed(),
      );
      expect(filesOnDisk(), isEmpty);
    });

    test("S04-23 AC1: write failed: the file couldn't be written", () async {
      // A file where zoom 16's folder goes, as a write fails on a full disk.
      File(p.join(support.path, 'map_tiles', layer.id, '16'))
          .createSync(recursive: true);
      final server = FakeServer();
      final tiles = store(server.client);
      expect(
        await tiles.fetchAndStore(layer, 16, 5, 6),
        const TileWriteFailed(),
      );
      expect(server.requests, hasLength(1));
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
    });

    test('S04-23 AC1: the four results are told apart', () {
      const results = <TileSaveResult>[
        TileStored(100),
        TileNoneThere(),
        TileRequestFailed(),
        TileWriteFailed(),
      ];
      for (var i = 0; i < results.length; i++) {
        for (var j = 0; j < results.length; j++) {
          expect(results[i] == results[j], i == j, reason: '$i, $j');
        }
      }
      expect(const TileStored(100), isNot(const TileStored(101)));
      String name(TileSaveResult r) => switch (r) {
        TileStored(:final size) => 'stored $size',
        TileNoneThere() => 'none there',
        TileRequestFailed() => 'request failed',
        TileWriteFailed() => 'write failed',
      };
      expect(results.map(name), [
        'stored 100',
        'none there',
        'request failed',
        'write failed',
      ]);
    });

    test('S04-23 AC1: TileStoreDownloader counts saved tiles as before: '
        'stored and none there are fetched, with the bytes stored', () async {
      final plan = ImageryPlan(
        layer: layer,
        tiles: TilePlan(
          tiles: const [TileId(16, 1, 1), TileId(16, 1, 2), TileId(16, 1, 3)],
          minZoom: 16,
          deepestZoom: 16,
          maxNativeZoom: 16,
        ),
      );
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/16/2/1')) return http.Response('Not found', 404);
        if (path.endsWith('/16/3/1')) {
          throw http.ClientException('No connection', request.url);
        }
        return http.Response.bytes(
          tileBytes(1, length: 300),
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      });
      final result = await TileStoreDownloader(store(client)).save(plan);
      expect(result.fetched, 2);
      expect(result.failed, 1);
      expect(result.bytesSaved, 300);
      expect(result.stopReason, isNull);
    });
  });

  group("S04-23 AC2: a 200 answer that isn't an image is never stored", () {
    for (final contentType in [
      'image/jpeg',
      'image/png',
      'image/jpg; charset=binary',
    ]) {
      for (final MapEntry(key: name, value: body) in notImages.entries) {
        test('S04-23 AC2: $name served as "$contentType": nothing stored, '
            'request failed, and the next view fetches it again', () async {
          final server = FakeServer(
            bytes: Uint8List.fromList(body),
            headers: {'content-type': contentType},
          );
          final tiles = store(server.client);
          expect(
            await tiles.fetchAndStore(layer, 16, 5, 6),
            const TileRequestFailed(),
          );
          expect(filesOnDisk(), isEmpty, reason: 'no tile, no temporary');
          expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);

          // The map's view: blank and failed, and asked again each time.
          final viewed = await tiles.tile(layer, 16, 5, 6);
          expect(viewed.bytes, isNull);
          expect(viewed.fetch, TileFetch.failed);
          expect(server.requests, hasLength(2));
          final again = await tiles.tile(layer, 16, 5, 6);
          expect(again.bytes, isNull);
          expect(server.requests, hasLength(3));
          expect(filesOnDisk(), isEmpty);

          // Once the server sends a tile, it is stored and shown.
          server.bytes = tileBytes(9);
          final shown = await tiles.tile(layer, 16, 5, 6);
          expect(shown.bytes, tileBytes(9));
          expect(shown.fetch, TileFetch.succeeded);
          expect(tileFile(16, 5, 6).readAsBytesSync(), tileBytes(9));
        });
      }
    }

    test('S04-23 AC2: a stale stored tile refreshed with a page that isn\'t '
        'an image keeps the stored tile', () async {
      final server = FakeServer(bytes: tileBytes(2));
      var clock = now;
      final tiles = TileStore(
        client: server.client,
        supportFolder: () async => support,
        clock: () => clock,
      );
      await tiles.tile(layer, 16, 5, 6);
      clock = clock.add(const Duration(days: 40));
      server.bytes = Uint8List.fromList('<html>Portal</html>'.codeUnits);
      final shown = await tiles.tile(layer, 16, 5, 6);
      expect(shown.bytes, tileBytes(2));
      expect(shown.fetch, TileFetch.notTried);
      await tiles.settled();
      expect(server.requests, hasLength(2), reason: 'refreshed in the back');
      expect(tileFile(16, 5, 6).readAsBytesSync(), tileBytes(2));
    });
  });

  group('S04-23 AC3: a stored tile that is not an image', () {
    /// A tile file as an earlier version could have kept it.
    void keep(int z, int x, int y, List<int> bytes) => tileFile(z, x, y)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);

    for (final MapEntry(key: name, value: body) in notImages.entries) {
      test('S04-23 AC3: $name kept before this version: the map deletes it '
          'and fetches the tile as if it were missing', () async {
        keep(16, 5, 6, body);
        final server = FakeServer(bytes: tileBytes(6));
        final tiles = store(server.client);
        final shown = await tiles.tile(layer, 16, 5, 6);
        expect(shown.bytes, tileBytes(6));
        expect(shown.fetch, TileFetch.succeeded, reason: 'fetched, not read');
        expect(server.requests, hasLength(1));
        expect(tileFile(16, 5, 6).readAsBytesSync(), tileBytes(6));
      });
    }

    test('S04-23 AC3: offline, it is deleted and the tile is blank, as a '
        'missing one is', () async {
      keep(16, 5, 6, '<html>Sign in</html>'.codeUnits);
      final offline = OfflineClient();
      final tiles = store(offline.client);
      final shown = await tiles.tile(layer, 16, 5, 6);
      expect(shown.bytes, isNull);
      expect(shown.fetch, TileFetch.failed);
      expect(offline.requests, 1, reason: 'asked as a missing tile is');
      expect(tileFile(16, 5, 6).existsSync(), isFalse);
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
      expect(await tiles.sizeBytes(), 0);
    });

    test('S04-23 AC3: read() (the report\'s reader) deletes it and gives '
        'null, with no request', () async {
      keep(16, 5, 6, '{"error":500}'.codeUnits);
      final server = FakeServer();
      final tiles = store(server.client);
      expect(await tiles.read(layer.id, 16, 5, 6), isNull);
      expect(tileFile(16, 5, 6).existsSync(), isFalse);
      expect(server.requests, isEmpty);
    });

    test('S04-23 AC3: a stored JPEG and a stored PNG are read as before, '
        'with no request', () async {
      keep(16, 5, 6, tileBytes(1));
      keep(16, 5, 7, pngBytes(2));
      final offline = OfflineClient();
      final tiles = store(offline.client);
      expect((await tiles.tile(layer, 16, 5, 6)).bytes, tileBytes(1));
      expect((await tiles.tile(layer, 16, 5, 7)).bytes, pngBytes(2));
      expect(await tiles.read(layer.id, 16, 5, 7), pngBytes(2));
      expect(offline.requests, 0);
      expect(tileFile(16, 5, 6).existsSync(), isTrue);
      expect(tileFile(16, 5, 7).existsSync(), isTrue);
    });

    test('S04-23 AC3: a save after the map deleted it fetches it as '
        'missing', () async {
      keep(16, 1, 1, '<html>Sign in</html>'.codeUnits);
      final offline = OfflineClient();
      await store(offline.client).tile(layer, 16, 1, 1);
      expect(tileFile(16, 1, 1).existsSync(), isFalse);
      final plan = ImageryPlan(
        layer: layer,
        tiles: TilePlan(
          tiles: const [TileId(16, 1, 1)],
          minZoom: 16,
          deepestZoom: 16,
          maxNativeZoom: 16,
        ),
      );
      final server = FakeServer(bytes: tileBytes(4));
      final result = await TileStoreDownloader(store(server.client)).save(plan);
      expect(result.alreadyStored, 0);
      expect(result.fetched, 1);
      expect(tileFile(16, 1, 1).readAsBytesSync(), tileBytes(4));
    });
  });

  group("S04-23 AC4: the map's view shows each result as before", () {
    test('S04-23 AC4: a stored tile shows; none there, a failed request and '
        "a body that isn't an image are blank", () async {
      final stored = await store(FakeServer(bytes: tileBytes(5)).client)
          .tile(layer, 16, 1, 1);
      expect(stored.bytes, tileBytes(5));
      expect(stored.fetch, TileFetch.succeeded);

      final noneThere = await store(FakeServer(status: 404).client)
          .tile(layer, 16, 1, 2);
      expect(noneThere.bytes, isNull);
      expect(noneThere.fetch, TileFetch.succeeded, reason: 'as before');

      final failed = await store(OfflineClient().client).tile(layer, 16, 1, 3);
      expect(failed.bytes, isNull);
      expect(failed.fetch, TileFetch.failed);

      final page = await store(
        FakeServer(bytes: Uint8List.fromList('<html/>'.codeUnits)).client,
      ).tile(layer, 16, 1, 4);
      expect(page.bytes, isNull);
      expect(page.fetch, TileFetch.failed);
    });

    test("S04-23 AC4 (D03-180): a write failure isn't reported as saved, "
        'and the view shows that tile only this time, as before', () async {
      File(p.join(support.path, 'map_tiles', layer.id, '16'))
          .createSync(recursive: true);
      final server = FakeServer(bytes: tileBytes(8));
      final tiles = store(server.client);
      final saved = await tiles.fetchAndStore(layer, 16, 5, 6);
      expect(saved, isNot(isA<TileStored>()));
      expect(saved, const TileWriteFailed());
      final viewed = await tiles.tile(layer, 16, 5, 6);
      expect(viewed.bytes, tileBytes(8));
      expect(viewed.fetch, TileFetch.succeeded);
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
    });
  });
}
