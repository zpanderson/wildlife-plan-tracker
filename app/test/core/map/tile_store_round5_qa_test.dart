// QA round 5 (v0.4.0): S04-23, the tile store's results and its check of a
// tile's first bytes. Probes: a cut-short JPEG, an empty body, an HTML
// error page served as image/jpeg, a JPEG with no content type, a PNG
// served or stored where JPEGs come from, the 4-byte PNG check, a legacy
// non-image that the save's "already stored?" check still counts, and the
// map's delete of such a file racing a save that writes the same tile.
// `http`'s MockClient, a temporary folder and `IOOverrides`; no network.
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

import 'tile_store_results_test.dart' show pngBytes;
import 'tile_store_round14b_qa_test.dart' show FaultyFile, FaultyIO;
import 'tile_store_test.dart' show FakeServer, OfflineClient, layer, tileBytes;

/// A whole (if tiny) JPEG's start: SOI, then an APP0 "JFIF" segment, with
/// no end of image: the body of a tile cut short mid-transfer.
final cutShortJpeg = Uint8List.fromList([
  0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, //
]);

/// An HTML error page, as a proxy or CDN serves it.
final errorPage = Uint8List.fromList(
  '<!DOCTYPE html><html><head><title>502 Bad Gateway</title></head>'
          '<body><h1>Bad Gateway</h1></body></html>'
      .codeUnits,
);

/// File operations that pass through, except that a delete of a tile (not
/// a temporary file) and the stamping of a tile wait for the test.
final class GatedIO extends IOOverrides {
  final _pass = FaultyIO((_, _) => false);

  /// The tile delete waits for this, when set.
  Completer<void>? holdDelete;

  /// Completes when a tile delete is waiting.
  final deleteWaiting = Completer<void>();

  /// The stamping of a written tile waits for this, when set.
  Completer<void>? holdStamp;

  /// Completes when a stamp is waiting.
  final stampWaiting = Completer<void>();

  @override
  File createFile(String path) => GatedFile(super.createFile(path), this);
}

class GatedFile extends FaultyFile {
  GatedFile(File real, this._gates) : super(real, _gates._pass);

  final GatedIO _gates;

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    final hold = _gates.holdDelete;
    if (!path.endsWith('.tmp') && hold != null) {
      if (!_gates.deleteWaiting.isCompleted) _gates.deleteWaiting.complete();
      await hold.future;
    }
    return super.delete(recursive: recursive);
  }

  @override
  Future<void> setLastModified(DateTime time) async {
    final hold = _gates.holdStamp;
    if (hold != null) {
      if (!_gates.stampWaiting.isCompleted) _gates.stampWaiting.complete();
      await hold.future;
    }
    return super.setLastModified(time);
  }
}

void main() {
  late Directory support;
  final now = DateTime.utc(2026, 12, 4, 15);

  setUp(() => support = Directory.systemTemp.createTempSync('tile_qa_r5'));
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client) => TileStore(
    client: client,
    supportFolder: () async => support,
    clock: () => now,
  );

  File tileFile(int z, int x, int y) =>
      File(p.join(support.path, 'map_tiles', layer.id, '$z', '$x', '$y'));

  void keep(int z, int x, int y, List<int> bytes) => tileFile(z, x, y)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes);

  List<String> filesOnDisk() {
    final folder = Directory(p.join(support.path, 'map_tiles'));
    if (!folder.existsSync()) return const [];
    return [
      for (final e in folder.listSync(recursive: true))
        if (e is File) p.relative(e.path, from: folder.path),
    ];
  }

  ImageryPlan planOf(List<TileId> tiles) => ImageryPlan(
    layer: layer,
    tiles: TilePlan(
      tiles: tiles,
      minZoom: 16,
      deepestZoom: 16,
      maxNativeZoom: 16,
    ),
  );

  group('QA S04-23 AC2: bodies at the edges of the first-bytes check', () {
    test(
      'QA S04-23 AC2: an empty 200 body served as image/jpeg is a failed '
      'request; nothing is written, and the view is blank and failed',
      () async {
        final server = FakeServer(bytes: Uint8List(0));
        final tiles = store(server.client);
        expect(
          await tiles.fetchAndStore(layer, 16, 5, 6),
          const TileRequestFailed(),
        );
        final viewed = await tiles.tile(layer, 16, 5, 6);
        expect(viewed.bytes, isNull);
        expect(viewed.fetch, TileFetch.failed);
        expect(filesOnDisk(), isEmpty);
      },
    );

    for (final status in [200, 500, 502]) {
      test(
        'QA S04-23 AC2: an HTML error page served as image/jpeg with '
        'status $status is a failed request, and nothing is written',
        () async {
          final server = FakeServer(bytes: errorPage, status: status);
          final tiles = store(server.client);
          expect(
            await tiles.fetchAndStore(layer, 16, 5, 6),
            const TileRequestFailed(),
          );
          expect((await tiles.tile(layer, 16, 5, 6)).bytes, isNull);
          expect(filesOnDisk(), isEmpty);
        },
      );
    }

    test('QA S04-23 AC2 (as built): a JPEG cut short after its first bytes '
        'is stored and shown: the check reads only the first bytes, so it '
        "can't tell a cut-short tile", () async {
      final server = FakeServer(bytes: cutShortJpeg);
      final tiles = store(server.client);
      expect(
        await tiles.fetchAndStore(layer, 16, 5, 6),
        TileStored(cutShortJpeg.length),
      );
      expect(tileFile(16, 5, 6).readAsBytesSync(), cutShortJpeg);
      expect(await tiles.read(layer.id, 16, 5, 6), cutShortJpeg);
    });

    test('QA S04-23 AC2 (reading 1): a real JPEG with no content type, or '
        'with application/octet-stream, is still refused; "IMAGE/JPEG" in '
        'capitals is taken', () async {
      for (final headers in [
        <String, String>{},
        {'content-type': 'application/octet-stream'},
        {'content-type': 'text/html'},
      ]) {
        final server = FakeServer(bytes: tileBytes(3), headers: headers);
        expect(
          await store(server.client).fetchAndStore(layer, 16, 5, 6),
          const TileRequestFailed(),
          reason: '$headers',
        );
        expect(filesOnDisk(), isEmpty, reason: '$headers');
      }
      final upper = FakeServer(
        bytes: tileBytes(3),
        headers: {'content-type': 'IMAGE/JPEG'},
      );
      expect(
        await store(upper.client).fetchAndStore(layer, 16, 5, 6),
        const TileStored(100),
      );
    });

    test('QA S04-23 AC2 (reading 2): PNG is checked on its first 4 bytes: '
        '89 50 4E 47 followed by anything is taken, and 3 of them are '
        'not', () {
      expect(isTileImage(const [0x89, 0x50, 0x4E, 0x47]), isTrue);
      expect(isTileImage(const [0x89, 0x50, 0x4E, 0x47, 0, 0, 0, 0]), isTrue);
      expect(isTileImage(const [0x89, 0x50, 0x4E]), isFalse);
      expect(isTileImage(const [0xFF, 0xD8, 0xFF]), isTrue);
      expect(isTileImage(const [0xFF, 0xD8]), isFalse);
      expect(isTileImage(const []), isFalse);
      // A UTF-8 byte order mark before a page, and a page with spaces
      // first, are refused.
      expect(isTileImage([0xEF, 0xBB, 0xBF, ...'<html>'.codeUnits]), isFalse);
      expect(isTileImage('  <html>'.codeUnits), isFalse);
    });

    test('QA S04-23 AC2: a PNG served as image/jpeg (a ".jpg" tile address) '
        'is stored and shown', () async {
      final server = FakeServer(bytes: pngBytes(5));
      final tiles = store(server.client);
      expect(await tiles.fetchAndStore(layer, 16, 5, 6), const TileStored(120));
      final viewed = await tiles.tile(layer, 16, 5, 6);
      expect(viewed.bytes, pngBytes(5));
    });
  });

  group('QA S04-23 AC3: stored files', () {
    test('QA S04-23 AC3: a valid PNG kept where a JPEG tile goes (the store '
        "names files with no extension) is read and shown, isn't deleted, "
        'and asks nothing', () async {
      keep(16, 5, 6, pngBytes(2));
      final offline = OfflineClient();
      final tiles = store(offline.client);
      expect((await tiles.tile(layer, 16, 5, 6)).bytes, pngBytes(2));
      expect(await tiles.read(layer.id, 16, 5, 6), pngBytes(2));
      expect(offline.requests, 0);
      expect(tileFile(16, 5, 6).existsSync(), isTrue);
      expect(filesOnDisk(), [p.join(layer.id, '16', '5', '6')]);
    });

    test('QA S04-23 AC3 (reading 3): a legacy non-image still counts as '
        'stored for a save (holds() checks only the size), so the save '
        "doesn't fetch it; once the map has read and deleted it, the next "
        'save does', () async {
      keep(16, 1, 1, errorPage);
      final plan = planOf(const [TileId(16, 1, 1), TileId(16, 1, 2)]);
      final server = FakeServer(bytes: tileBytes(4));
      final tiles = store(server.client);
      final first = await TileStoreDownloader(tiles).save(plan);
      expect(first.alreadyStored, 1);
      expect(first.fetched, 1);
      expect(server.requests, hasLength(1));
      expect(tileFile(16, 1, 1).readAsBytesSync(), errorPage);

      // Offline, the map reads it: deleted, blank.
      final viewed = await store(OfflineClient().client).tile(layer, 16, 1, 1);
      expect(viewed.bytes, isNull);
      expect(tileFile(16, 1, 1).existsSync(), isFalse);

      final second = await TileStoreDownloader(tiles).save(plan);
      expect(second.alreadyStored, 1);
      expect(second.fetched, 1);
      expect(tileFile(16, 1, 1).readAsBytesSync(), tileBytes(4));
    });

    test('QA S04-23 AC3: an empty stored file is left (not deleted when '
        'read), is not held, and the view fetches and replaces it', () async {
      keep(16, 5, 6, const []);
      final server = FakeServer(bytes: tileBytes(6));
      final tiles = store(server.client);
      expect(await tiles.read(layer.id, 16, 5, 6), isNull);
      expect(tileFile(16, 5, 6).existsSync(), isTrue);
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
      expect((await tiles.tile(layer, 16, 5, 6)).bytes, tileBytes(6));
      expect(tileFile(16, 5, 6).readAsBytesSync(), tileBytes(6));
    });

    test('QA S04-23 AC3 (race, as built): the map deletes a legacy '
        "non-image after reading it; if a save's write of the same tile "
        'lands in between, the new tile is deleted, though the save '
        'counted it as stored and the view shows it', () async {
      keep(16, 5, 6, errorPage);
      final release = Completer<void>();
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        await release.future;
        return http.Response.bytes(
          tileBytes(9),
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      });
      final io = GatedIO()
        ..holdDelete = Completer<void>()
        ..holdStamp = Completer<void>();
      await IOOverrides.runWithIOOverrides(() async {
        final tiles = store(client);
        // The map's view reads the bad file and is about to delete it.
        final view = tiles.tile(layer, 16, 5, 6);
        await io.deleteWaiting.future;
        // Meanwhile a save fetches the tile and renames it into place, and
        // is about to stamp it.
        final save = tiles.fetchAndStore(layer, 16, 5, 6);
        release.complete();
        await io.stampWaiting.future;
        expect(tileFile(16, 5, 6).readAsBytesSync(), tileBytes(9));
        // The view's delete goes ahead, then the save finishes.
        io.holdDelete!.complete();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        io.holdStamp!.complete();
        expect(await save, const TileStored(100));
        final viewed = await view;
        expect(viewed.bytes, tileBytes(9));
        expect(requests, 1, reason: 'the view joined the save\'s request');
        // The tile is gone: not held, blank offline.
        expect(tileFile(16, 5, 6).existsSync(), isFalse);
        expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
      }, io);
    });
  });
}
