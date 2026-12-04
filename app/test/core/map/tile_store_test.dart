import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

final layer = BaseLayer(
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

/// A tile's bytes: a JPEG's first bytes, then [marker] repeated.
Uint8List tileBytes(int marker, {int length = 100}) =>
    Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(length - 3, marker)]);

/// A server that answers each request with [bytes] and [headers], and
/// records the requests.
class FakeServer {
  FakeServer({
    Uint8List? bytes,
    this.status = 200,
    Map<String, String>? headers,
  }) : bytes = bytes ?? tileBytes(1),
       headers = headers ?? {'content-type': 'image/jpeg'};

  Uint8List bytes;
  int status;
  Map<String, String> headers;
  final requests = <http.BaseRequest>[];

  http.Client get client => MockClient((request) async {
    requests.add(request);
    return http.Response.bytes(bytes, status, headers: headers);
  });
}

/// A client with no connection: every request throws.
class OfflineClient {
  var requests = 0;

  http.Client get client => MockClient((request) async {
    requests++;
    throw http.ClientException('No connection', request.url);
  });
}

// 2026-12-04, S04-23 AC1: fetchAndStore returns a TileSaveResult instead
// of `int?`: where these tests expected null for a tile that couldn't be
// written they now expect TileWriteFailed, and a size is TileStored(size).
void main() {
  late Directory support;
  var now = DateTime.utc(2026, 12, 1, 15);

  setUp(() {
    support = Directory.systemTemp.createTempSync('tile_store_test');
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

  File tileFile(int z, int x, int y, {String layerId = 'usgs_imagery_only'}) =>
      File(p.join(support.path, 'map_tiles', layerId, '$z', '$x', '$y'));

  group('S03-8 AC12: a stored tile is always shown', () {
    final headerCases = <String, Map<String, String>>{
      'max-age=1': {'content-type': 'image/jpeg', 'cache-control': 'max-age=1'},
      'no-cache with Expires: -1': {
        'content-type': 'image/jpeg',
        'cache-control': 'no-cache',
        'expires': '-1',
        'date': 'Tue, 01 Dec 2026 15:00:00 GMT',
      },
      'max-age with no Date': {
        'content-type': 'image/jpeg',
        'cache-control': 'max-age=86400',
      },
      'none': {'content-type': 'image/jpeg'},
    };

    for (final MapEntry(key: name, value: headers) in headerCases.entries) {
      test('S03-8 AC12: fetched once, then shown offline, with headers '
          '"$name"', () async {
        final server = FakeServer(bytes: tileBytes(7), headers: headers);
        final first = await store(server.client).tile(layer, 16, 14803, 26880);
        expect(first.bytes, tileBytes(7));
        expect(first.fetch, TileFetch.succeeded);

        final offline = OfflineClient();
        final again = await store(offline.client).tile(layer, 16, 14803, 26880);
        expect(again.bytes, tileBytes(7));
        expect(again.fetch, TileFetch.notTried);
        expect(offline.requests, 0, reason: 'a fresh tile asks nothing');
      });

      test('S03-8 AC12: fetched once, then shown offline 400 days on, with '
          'headers "$name"', () async {
        final server = FakeServer(bytes: tileBytes(8), headers: headers);
        await store(server.client).tile(layer, 16, 14803, 26880);

        now = now.add(const Duration(days: 400));
        final offline = OfflineClient();
        final offlineStore = store(offline.client);
        final later = await offlineStore.tile(layer, 16, 14803, 26880);
        expect(later.bytes, tileBytes(8));
        expect(later.fetch, TileFetch.notTried);
        await offlineStore.settled();
        // Its age only made the store try again, which failed quietly; the
        // stored tile is unchanged.
        expect(offline.requests, 1);
        expect(tileFile(16, 14803, 26880).readAsBytesSync(), tileBytes(8));
        final still = await offlineStore.tile(layer, 16, 14803, 26880);
        expect(still.bytes, tileBytes(8));
      });
    }

    test('S03-8 AC12: online, a tile older than the refresh age is fetched '
        'again in the background and replaced', () async {
      final server = FakeServer(bytes: tileBytes(1));
      final online = store(server.client);
      await online.tile(layer, 15, 7401, 13440);

      now = now.add(tileRefreshAge - const Duration(days: 1));
      expect((await online.tile(layer, 15, 7401, 13440)).bytes, tileBytes(1));
      expect(server.requests, hasLength(1), reason: 'not yet stale');

      now = now.add(const Duration(days: 2));
      server.bytes = tileBytes(2);
      final stale = await online.tile(layer, 15, 7401, 13440);
      // Shown from the store at once; the new one arrives behind it.
      expect(stale.bytes, tileBytes(1));
      await online.settled();
      expect(server.requests, hasLength(2));
      expect(tileFile(15, 7401, 13440).readAsBytesSync(), tileBytes(2));
      expect((await online.tile(layer, 15, 7401, 13440)).bytes, tileBytes(2));
    });
  });

  group('S03-8 AC12: a tile never fetched', () {
    test(
      'S03-8 AC12: offline, it is blank and reports the failure (AC8)',
      () async {
        final offline = OfflineClient();
        final result = await store(offline.client).tile(layer, 16, 1, 2);
        expect(result.bytes, isNull);
        expect(result.fetch, TileFetch.failed);
        expect(tileFile(16, 1, 2).existsSync(), isFalse);
      },
    );

    test('S03-8 AC12: a server error or a page that is not an image is a '
        'failure and is never stored', () async {
      for (final server in [
        FakeServer(status: 500),
        FakeServer(status: 503),
        FakeServer(headers: {'content-type': 'text/html'}),
        FakeServer(bytes: Uint8List(0)),
      ]) {
        final result = await store(server.client).tile(layer, 16, 1, 2);
        expect(result.bytes, isNull);
        expect(result.fetch, TileFetch.failed);
        expect(tileFile(16, 1, 2).existsSync(), isFalse);
      }
    });

    test('S03-8 AC12: a 404 (no imagery there) is blank but the server was '
        'reached', () async {
      final server = FakeServer(
        status: 404,
        headers: {'content-type': 'text/html'},
      );
      final result = await store(server.client).tile(layer, 17, 1, 2);
      expect(result.bytes, isNull);
      expect(result.fetch, TileFetch.succeeded);
      expect(tileFile(17, 1, 2).existsSync(), isFalse);
    });
  });

  group('S03-8 AC12: files', () {
    test('S03-8 AC12: a tile is map_tiles/<layer id>/<z>/<x>/<y> under the '
        'app support folder', () async {
      final server = FakeServer(bytes: tileBytes(3));
      final tiles = store(server.client);
      await tiles.tile(layer, 16, 14803, 26880);
      final file = tileFile(16, 14803, 26880);
      expect(file.existsSync(), isTrue);
      expect(file.readAsBytesSync(), tileBytes(3));
      expect(
        (await tiles.fileFor('usgs_imagery_only', 16, 14803, 26880)).path,
        file.path,
      );
      expect(
        await tiles.read('usgs_imagery_only', 16, 14803, 26880),
        tileBytes(3),
      );
      expect(await tiles.read('usgs_imagery_only', 16, 0, 0), isNull);
    });

    test('S03-8 AC12: it is written to a temporary name and renamed, so no '
        'temporary file is left', () async {
      final server = FakeServer();
      await store(server.client).tile(layer, 16, 5, 6);
      final folder = tileFile(16, 5, 6).parent;
      expect(folder.listSync().map((e) => p.basename(e.path)), ['6']);
    });

    test('S03-8 AC12: a write that fails leaves neither half a tile nor a '
        'temporary file, and the tile still shows', () async {
      // A folder where the tile's file should be makes the rename fail.
      tileFile(16, 5, 6).createSync(recursive: true);
      tileFile(16, 5, 6).deleteSync();
      Directory(tileFile(16, 5, 6).path).createSync();
      final server = FakeServer(bytes: tileBytes(4));
      final result = await store(server.client).tile(layer, 16, 5, 6);
      expect(result.bytes, tileBytes(4));
      final names = tileFile(
        16,
        5,
        6,
      ).parent.listSync().map((e) => p.basename(e.path));
      expect(names.where((n) => n.endsWith('.tmp')), isEmpty);
    });

    test("S03-8 AC12: a crash's leftover temporary file is never shown, "
        'and start-up removes it', () async {
      final leftover = File('${tileFile(16, 5, 6).path}.1a2b.tmp')
        ..createSync(recursive: true)
        ..writeAsBytesSync(tileBytes(9, length: 10));
      final offline = OfflineClient();
      final tiles = store(offline.client);
      final result = await tiles.tile(layer, 16, 5, 6);
      expect(result.bytes, isNull);
      expect(result.fetch, TileFetch.failed);
      await tiles.trimToCap();
      expect(leftover.existsSync(), isFalse);
    });

    test('S03-8 AC12: a tile id outside the store is refused', () async {
      final tiles = store(OfflineClient().client);
      expect(() => tiles.fileFor('../x', 1, 2, 3), throwsArgumentError);
      expect(() => tiles.fileFor('usgs', -1, 2, 3), throwsArgumentError);
    });
  });

  group('S03-8 AC12: the cap', () {
    test('S03-8 AC12: maxTileStoreBytes is 500 MB', () {
      expect(maxTileStoreBytes, 500000000);
    });

    test('S03-8 AC12: over the cap, start-up removes the least recently used '
        'tiles until it fits', () async {
      final server = FakeServer(bytes: tileBytes(1, length: 1000));
      final tiles = store(server.client, maxBytes: 2500);
      // Fetched an hour apart: (16,1,1) first, then (16,2,2), (16,3,3).
      for (final n in [1, 2, 3]) {
        await tiles.tile(layer, 16, n, n);
        now = now.add(const Duration(hours: 2));
      }
      // Viewing (16,1,1) again makes it the most recently used.
      await tiles.tile(layer, 16, 1, 1);
      now = now.add(const Duration(hours: 2));
      await tiles.tile(layer, 16, 4, 4);
      expect(await tiles.sizeBytes(), 4000);

      await tiles.trimToCap();

      expect(await tiles.sizeBytes(), 2000);
      expect(tileFile(16, 2, 2).existsSync(), isFalse);
      expect(tileFile(16, 3, 3).existsSync(), isFalse);
      expect(tileFile(16, 1, 1).existsSync(), isTrue);
      expect(tileFile(16, 4, 4).existsSync(), isTrue);
    });

    test('S03-8 AC12: under the cap, start-up removes nothing', () async {
      final server = FakeServer(bytes: tileBytes(1, length: 1000));
      final tiles = store(server.client, maxBytes: 3000);
      for (final n in [1, 2, 3]) {
        await tiles.tile(layer, 16, n, n);
      }
      await tiles.trimToCap();
      expect(await tiles.sizeBytes(), 3000);
    });

    test(
      'S03-8 AC12: trimming an empty or missing store does nothing',
      () async {
        final tiles = store(OfflineClient().client, maxBytes: 1);
        await tiles.trimToCap();
        expect(await tiles.sizeBytes(), 0);
      },
    );
  });

  group('S03-8 AC12: requests', () {
    test('S03-8 AC12: a request carries the application id as the user '
        'agent, and nothing about the property or the position', () async {
      final server = FakeServer();
      await store(server.client).tile(layer, 16, 14803, 26880);
      final request = server.requests.single;
      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'https://tiles.example.com/tile/16/26880/14803',
      );
      expect(request.url.query, isEmpty);
      expect(request.headers['user-agent'], 'com.wildlifeplantracker.app');
      expect(tileUserAgent, 'com.wildlifeplantracker.app');
      expect(request.headers.keys.map((k) => k.toLowerCase()), ['user-agent']);
    });

    test('S03-8 AC12: one request per tile at a time', () async {
      final server = FakeServer();
      final tiles = store(server.client);
      final results = await Future.wait([
        tiles.tile(layer, 16, 1, 1),
        tiles.tile(layer, 16, 1, 1),
      ]);
      expect(results.map((r) => r.bytes), everyElement(isNotNull));
      expect(server.requests, hasLength(1));
    });
  });

  group('S03-8 AC13: size and clearing', () {
    test('S03-8 AC13: sizeBytes counts every saved tile, and clear empties '
        'the store', () async {
      final server = FakeServer(bytes: tileBytes(1, length: 500));
      final tiles = store(server.client);
      await tiles.tile(layer, 16, 1, 1);
      await tiles.tile(layer, 15, 1, 1);
      final other = BaseLayer(
        id: 'other',
        name: 'Other',
        tileUrl: layer.tileUrl,
        minZoom: 0,
        maxNativeZoom: 16,
        tileSize: 256,
        attribution: 'Credit',
        attributionUrl: layer.attributionUrl,
        source: layer.source,
        retrieved: layer.retrieved,
      );
      await tiles.tile(other, 16, 1, 1);
      expect(await tiles.sizeBytes(), 1500);

      await tiles.clear();
      expect(await tiles.sizeBytes(), 0);
      expect(
        Directory(p.join(support.path, 'map_tiles')).existsSync(),
        isFalse,
      );
      // Other files in the support folder are left alone.
      expect(support.existsSync(), isTrue);
    });
  });

  group("D03-180: a tile the store can't write (a full disk)", () {
    /// A file where zoom [z]'s folder goes, so creating the tile's folder
    /// throws a FileSystemException, as a write does on a full disk.
    void blockZoom(int z) =>
        File(p.join(support.path, 'map_tiles', layer.id, '$z'))
            .createSync(recursive: true);

    test("S03-28 AC3 (D03-180): fetchAndStore reports a tile it couldn't "
        'write as failed (TileWriteFailed since S04-23), and it is neither held nor read', () async {
      blockZoom(16);
      final server = FakeServer(bytes: tileBytes(3));
      final tiles = store(server.client);
      expect(
        await tiles.fetchAndStore(layer, 16, 5, 6),
        const TileWriteFailed(),
      );
      expect(server.requests, hasLength(1));
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
      expect(await tiles.read(layer.id, 16, 5, 6), isNull);
      // Zoom 15 isn't blocked: written and counted.
      expect(await tiles.fetchAndStore(layer, 15, 5, 6), const TileStored(100));
      expect(await tiles.holds(layer.id, 15, 5, 6), isTrue);
    });

    test(
      "S03-28 AC3 (D03-180): a rename that fails (the tile's name taken by "
      'a folder) is a failed save too, with no temporary file left',
      () async {
        Directory(tileFile(16, 5, 6).path).createSync(recursive: true);
        final server = FakeServer();
        final tiles = store(server.client);
        expect(
          await tiles.fetchAndStore(layer, 16, 5, 6),
          const TileWriteFailed(),
        );
        expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
        final names = tileFile(
          16,
          5,
          6,
        ).parent.listSync().map((e) => p.basename(e.path));
        expect(names, ['6'], reason: 'only the folder in the way');
      },
    );

    test("S03-8 AC12 (D03-180): viewing a tile it can't write still shows "
        'it this time, as fetched; it is not held, and the next view asks '
        'again', () async {
      blockZoom(16);
      final server = FakeServer(bytes: tileBytes(4));
      final tiles = store(server.client);
      final first = await tiles.tile(layer, 16, 5, 6);
      expect(first.bytes, tileBytes(4));
      expect(first.fetch, TileFetch.succeeded);
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
      expect(await tiles.read(layer.id, 16, 5, 6), isNull);

      final second = await tiles.tile(layer, 16, 5, 6);
      expect(second.bytes, tileBytes(4));
      expect(second.fetch, TileFetch.succeeded, reason: 'not from the store');
      expect(server.requests, hasLength(2));

      // Offline, it is blank: nothing was kept.
      final offline = OfflineClient();
      final blank = await store(offline.client).tile(layer, 16, 5, 6);
      expect(blank.bytes, isNull);
      expect(blank.fetch, TileFetch.failed);
    });

    test('S03-28 AC3 (D03-180): the map and a save asking for a tile it '
        "can't write at once: one request, the map shows it, the save "
        'counts it as failed', () async {
      blockZoom(16);
      final server = FakeServer(bytes: tileBytes(5));
      final tiles = store(server.client);
      final viewed = tiles.tile(layer, 16, 5, 6);
      final saved = tiles.fetchAndStore(layer, 16, 5, 6);
      expect((await viewed).bytes, tileBytes(5));
      expect(await saved, const TileWriteFailed());
      expect(server.requests, hasLength(1));
    });

    test('S03-8 AC13, O13 (D03-180): sizeBytes and the start-up trim count '
        "only tiles on disk, never one that couldn't be written", () async {
      blockZoom(16);
      final server = FakeServer(bytes: tileBytes(1, length: 500));
      final tiles = store(server.client, maxBytes: 600);
      await tiles.tile(layer, 16, 1, 1);
      expect(
        await tiles.fetchAndStore(layer, 16, 1, 2),
        const TileWriteFailed(),
      );
      expect(await tiles.fetchAndStore(layer, 15, 1, 1), const TileStored(500));
      // The blocker is an empty file; only zoom 15's tile is on disk.
      expect(await tiles.sizeBytes(), 500);
      await tiles.trimToCap();
      expect(await tiles.holds(layer.id, 15, 1, 1), isTrue);
      expect(await tiles.sizeBytes(), 500);
    });
  });
}
