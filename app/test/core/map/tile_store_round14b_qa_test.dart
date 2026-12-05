// QA round 14b, the D03-180 re-check (S03-28 AC3 and AC4; S03-8 AC12 and
// AC13; O13): a tile the store can't write, failed at each step of the
// write (the folder, the temporary file, the rename, the file times), on
// its own, during a save, on the map, with the map and a save at once, and
// against the cap. The failures are injected with `IOOverrides`, so they
// fail exactly where a full disk would, whoever runs the tests (root
// ignores file permissions). `http`'s MockClient and a temporary folder; no
// network.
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
import 'package:wildlife_plan_tracker/core/map/tile_source.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'tile_store_test.dart' show layer, tileBytes;

/// The steps of the store's write that a full disk can fail.
enum Step { write, rename, setLastModified, setLastAccessed, deleteTemp }

/// "No space left on device" (ENOSPC), as Android reports a full disk.
FileSystemException fullDisk(String path) => FileSystemException(
  'Cannot write file',
  path,
  const OSError('No space left on device', 28),
);

/// File operations that fail when [fails] says so; everything else goes to
/// the real file.
final class FaultyIO extends IOOverrides {
  FaultyIO(this.fails);

  /// Whether [step] on the file at [path] fails now. Tests change it to
  /// "free space".
  bool Function(Step step, String path) fails;

  @override
  File createFile(String path) => FaultyFile(super.createFile(path), this);
}

class FaultyFile implements File {
  FaultyFile(this._real, this._io);

  final File _real;
  final FaultyIO _io;

  void _check(Step step) {
    if (_io.fails(step, _real.path)) throw fullDisk(_real.path);
  }

  @override
  String get path => _real.path;
  @override
  Directory get parent => _real.parent;
  @override
  Uri get uri => _real.uri;
  @override
  bool get isAbsolute => _real.isAbsolute;
  @override
  Future<bool> exists() => _real.exists();
  @override
  bool existsSync() => _real.existsSync();
  @override
  Future<FileStat> stat() => _real.stat();
  @override
  FileStat statSync() => _real.statSync();
  @override
  Future<int> length() => _real.length();
  @override
  int lengthSync() => _real.lengthSync();
  @override
  Future<Uint8List> readAsBytes() => _real.readAsBytes();
  @override
  Uint8List readAsBytesSync() => _real.readAsBytesSync();
  @override
  Future<DateTime> lastModified() => _real.lastModified();

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    if (path.endsWith('.tmp')) _check(Step.deleteTemp);
    await _real.delete(recursive: recursive);
    return this;
  }

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async {
    if (_io.fails(Step.write, path)) {
      // A full disk: half the tile reaches the file, then the write fails.
      await _real.writeAsBytes(bytes.sublist(0, bytes.length ~/ 2));
      throw fullDisk(path);
    }
    await _real.writeAsBytes(bytes, mode: mode, flush: flush);
    return this;
  }

  @override
  Future<File> rename(String newPath) async {
    _check(Step.rename);
    return _real.rename(newPath);
  }

  @override
  Future<void> setLastModified(DateTime time) async {
    _check(Step.setLastModified);
    await _real.setLastModified(time);
  }

  @override
  Future<void> setLastAccessed(DateTime time) async {
    _check(Step.setLastAccessed);
    await _real.setLastAccessed(time);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('FaultyFile: ${invocation.memberName}');
}

/// The zoom of a tile file or of its temporary file.
int? zoomOf(String path) {
  final parts = p.split(path);
  final i = parts.indexOf('map_tiles');
  if (i < 0 || parts.length < i + 5) return null;
  return int.tryParse(parts[i + 2]);
}

GeoPoint gp(double lat, double lng) => GeoPoint(lat, lng);

/// S03-6 AC5's rectangle at zoom 15 and 16 only: 4 + 9 tiles.
ImageryPlan plan13() => ImageryPlan(
  layer: layer,
  tiles: planTiles(
    AreaGeometry([
      AreaPart([
        gp(30.00, -98.00),
        gp(30.00, -97.99),
        gp(30.01, -97.99),
        gp(30.01, -98.00),
      ]),
    ]),
    maxNativeZoom: 16,
    minZoom: 15,
  ),
);

/// A tile server whose tiles differ in size (so a byte count can't come out
/// right by chance), recording each request's path.
class SizedServer {
  final paths = <String>[];

  /// The size of the tile at [path]: 100 to 790 bytes.
  static int sizeOf(String path) =>
      100 + (path.codeUnits.fold(0, (a, b) => a + b) % 70) * 10;

  http.Client get client => MockClient((request) async {
    paths.add(request.url.path);
    return http.Response.bytes(
      tileBytes(9, length: sizeOf(request.url.path)),
      200,
      headers: {'content-type': 'image/jpeg'},
    );
  });
}

/// The `z/y/x` URL ending of [t], as the layer's template writes it.
String urlEnd(TileId t) => '/tile/${t.z}/${t.y}/${t.x}';

Future<void> waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Timed out');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

// 2026-12-04, S04-23 AC1: fetchAndStore returns a TileSaveResult instead
// of `int?`: where these tests expected null for a tile that couldn't be
// written they now expect TileWriteFailed, and a size is TileStored(size).
void main() {
  late Directory support;
  var now = DateTime.utc(2026, 12, 3, 15);

  setUp(() {
    support = Directory.systemTemp.createTempSync('tile_store_qa14b');
    now = DateTime.utc(2026, 12, 3, 15);
  });
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client, {int maxBytes = maxTileStoreBytes}) =>
      TileStore(
        client: client,
        supportFolder: () async => support,
        clock: () => now,
        maxBytes: maxBytes,
      );

  File tileFile(int z, int x, int y) =>
      File(p.join(support.path, 'map_tiles', layer.id, '$z', '$x', '$y'));

  Directory tilesFolder() => Directory(p.join(support.path, 'map_tiles'));

  List<String> temporaries() => [
    if (tilesFolder().existsSync())
      for (final e in tilesFolder().listSync(recursive: true))
        if (e is File && e.path.endsWith('.tmp')) p.basename(e.path),
  ];

  /// The bytes of the tiles on disk, temporary files left out.
  int tileBytesOnDisk() => [
    if (tilesFolder().existsSync())
      for (final e in tilesFolder().listSync(recursive: true))
        if (e is File && !e.path.endsWith('.tmp')) e.lengthSync(),
  ].fold(0, (a, b) => a + b);

  /// Runs [body] with [io]'s faults.
  Future<T> withFaults<T>(FaultyIO io, Future<T> Function() body) =>
      IOOverrides.runWithIOOverrides(body, io);

  group('QA D03-180: each step of the write that can fail', () {
    test("QA S03-28 AC3 (D03-180): the tile's own folder can't be made (a "
        'file in the place of zoom 16, column 5): failed, not held, no '
        'temporary file', () async {
      File(p.join(support.path, 'map_tiles', layer.id, '16', '5'))
          .createSync(recursive: true);
      final server = SizedServer();
      final tiles = store(server.client);
      expect(
        await tiles.fetchAndStore(layer, 16, 5, 6),
        const TileWriteFailed(),
      );
      expect(server.paths, ['/tile/16/6/5']);
      expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
      expect(await tiles.read(layer.id, 16, 5, 6), isNull);
      expect(temporaries(), isEmpty);
      // Another column of the same zoom is written.
      expect(
        await tiles.fetchAndStore(layer, 16, 4, 6),
        TileStored(SizedServer.sizeOf('/tile/16/6/4')),
      );
      expect(await tiles.holds(layer.id, 16, 4, 6), isTrue);
    });

    test('QA S03-28 AC3 (D03-180): the temporary file fails half-written '
        '(ENOSPC): failed, not held, the half-written file removed, nothing '
        'counted in the size', () async {
      final io = FaultyIO((step, path) => step == Step.write);
      await withFaults(io, () async {
        final server = SizedServer();
        final tiles = store(server.client);
        expect(
          await tiles.fetchAndStore(layer, 16, 5, 6),
          const TileWriteFailed(),
        );
        expect(server.paths, hasLength(1));
        expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
        expect(await tiles.read(layer.id, 16, 5, 6), isNull);
        expect(tileFile(16, 5, 6).existsSync(), isFalse);
        expect(temporaries(), isEmpty);
        expect(await tiles.sizeBytes(), 0);
      });
    });

    test(
      'QA S03-28 AC3 (D03-180): the rename fails after the temporary '
      'file is whole: failed, not held, the temporary file removed',
      () async {
        final io = FaultyIO((step, path) => step == Step.rename);
        await withFaults(io, () async {
          final tiles = store(SizedServer().client);
          expect(
            await tiles.fetchAndStore(layer, 16, 5, 6),
            const TileWriteFailed(),
          );
          expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
          expect(tileFile(16, 5, 6).existsSync(), isFalse);
          expect(temporaries(), isEmpty);
          expect(await tiles.sizeBytes(), 0);
        });
      },
    );

    test(
      'QA S03-28 AC3 (D03-180): the rename fails and the temporary file '
      "can't be removed either: failed and not held; the next start-up's "
      'trim removes the leftover, and with room the tile is stored',
      () async {
        var full = true;
        final io = FaultyIO(
          (step, path) =>
              full && (step == Step.rename || step == Step.deleteTemp),
        );
        await withFaults(io, () async {
          final server = SizedServer();
          final tiles = store(server.client);
          expect(
            await tiles.fetchAndStore(layer, 16, 5, 6),
            const TileWriteFailed(),
          );
          expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
          expect(temporaries(), hasLength(1));
          expect(tileBytesOnDisk(), 0);
          // The leftover is in the size until the trim (observation 301).
          final size = SizedServer.sizeOf('/tile/16/6/5');
          expect(await tiles.sizeBytes(), size);

          full = false;
          await tiles.trimToCap();
          expect(temporaries(), isEmpty);
          expect(await tiles.sizeBytes(), 0);
          expect(await tiles.fetchAndStore(layer, 16, 5, 6), TileStored(size));
          expect(await tiles.holds(layer.id, 16, 5, 6), isTrue);
          expect(server.paths, hasLength(2));
        });
      },
    );

    for (final step in [Step.setLastModified, Step.setLastAccessed]) {
      test(
        'QA S03-28 AC3 (D03-180): only ${step.name} fails, after the '
        'rename: the tile is on disk, so it is stored, held and counted',
        () async {
          final io = FaultyIO((s, path) => s == step);
          await withFaults(io, () async {
            final tiles = store(SizedServer().client);
            final size = SizedServer.sizeOf('/tile/16/6/5');
            expect(
              await tiles.fetchAndStore(layer, 16, 5, 6),
              TileStored(size),
            );
            expect(await tiles.holds(layer.id, 16, 5, 6), isTrue);
            expect(await tiles.read(layer.id, 16, 5, 6), hasLength(size));
            expect(temporaries(), isEmpty);
            expect(await tiles.sizeBytes(), size);
          });
        },
      );
    }

    test('QA S03-8 AC12 (D03-180): with the file times not set, the stored '
        'tile still shows offline, from the store', () async {
      final io = FaultyIO(
        (s, path) => s == Step.setLastModified || s == Step.setLastAccessed,
      );
      await withFaults(io, () async {
        await store(SizedServer().client).tile(layer, 16, 5, 6);
        final offline = MockClient(
          (r) async => throw http.ClientException('No connection', r.url),
        );
        final shown = await store(offline).tile(layer, 16, 5, 6);
        expect(shown.bytes, hasLength(SizedServer.sizeOf('/tile/16/6/5')));
        expect(shown.fetch, TileFetch.notTried);
      });
    });
  });

  group('QA S03-8 AC12 (D03-180): viewing a tile the store can\'t write', () {
    test('QA S03-8 AC12 (D03-180): a tile whose write fails shows once, '
        'as fetched; it is not held, the next view asks again, and once '
        'there is room it is stored and then shown with no request', () async {
      var full = true;
      final io = FaultyIO((step, path) => full && step == Step.write);
      await withFaults(io, () async {
        final server = SizedServer();
        final tiles = store(server.client);
        final first = await tiles.tile(layer, 16, 5, 6);
        expect(first.bytes, isNotNull);
        expect(first.fetch, TileFetch.succeeded);
        expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
        expect(temporaries(), isEmpty);

        final second = await tiles.tile(layer, 16, 5, 6);
        expect(second.fetch, TileFetch.succeeded);
        expect(server.paths, hasLength(2));

        full = false;
        await tiles.tile(layer, 16, 5, 6);
        expect(server.paths, hasLength(3));
        expect(await tiles.holds(layer.id, 16, 5, 6), isTrue);
        final fourth = await tiles.tile(layer, 16, 5, 6);
        expect(fourth.fetch, TileFetch.notTried);
        expect(server.paths, hasLength(3));
      });
    });

    test(
      'QA S03-8 AC12 (D03-180): a stale stored tile whose background '
      "refresh can't be written keeps the old tile, held and shown",
      () async {
        final old = tileBytes(3);
        final file = tileFile(16, 5, 6)
          ..createSync(recursive: true)
          ..writeAsBytesSync(old)
          ..setLastModifiedSync(now.subtract(const Duration(days: 40)));
        final io = FaultyIO((step, path) => step == Step.write);
        await withFaults(io, () async {
          final server = SizedServer();
          final tiles = store(server.client);
          final shown = await tiles.tile(layer, 16, 5, 6);
          expect(shown.bytes, old);
          expect(shown.fetch, TileFetch.notTried);
          await tiles.settled();
          expect(server.paths, hasLength(1), reason: 'refreshed in background');
          expect(await tiles.holds(layer.id, 16, 5, 6), isTrue);
          expect(file.readAsBytesSync(), old);
          expect(temporaries(), isEmpty);
        });
      },
    );
  });

  group('QA S03-28 AC3 (D03-180): the map and a save at once', () {
    /// A server that holds its answers until [release].
    ({http.Client client, List<String> paths, void Function() release})
    gated() {
      final gate = Completer<void>();
      final paths = <String>[];
      return (
        client: MockClient((request) async {
          paths.add(request.url.path);
          await gate.future;
          return http.Response.bytes(
            tileBytes(5),
            200,
            headers: {'content-type': 'image/jpeg'},
          );
        }),
        paths: paths,
        release: gate.complete,
      );
    }

    for (final saveFirst in [true, false]) {
      final order = saveFirst ? 'the save first' : 'the map first';
      test("QA S03-28 AC3 (D03-180): a tile that can't be written, $order: "
          'one request, the map shows it, the save counts it failed', () async {
        final io = FaultyIO((step, path) => step == Step.rename);
        await withFaults(io, () async {
          final server = gated();
          final tiles = store(server.client);
          final Future<TileResult> viewed;
          final Future<TileSaveResult> saved;
          if (saveFirst) {
            saved = tiles.fetchAndStore(layer, 16, 5, 6);
            viewed = tiles.tile(layer, 16, 5, 6);
          } else {
            viewed = tiles.tile(layer, 16, 5, 6);
            saved = tiles.fetchAndStore(layer, 16, 5, 6);
          }
          await waitFor(() => server.paths.isNotEmpty);
          await Future<void>.delayed(const Duration(milliseconds: 50));
          server.release();
          expect((await viewed).bytes, tileBytes(5));
          expect((await viewed).fetch, TileFetch.succeeded);
          expect(await saved, const TileWriteFailed());
          expect(server.paths, hasLength(1));
          expect(await tiles.holds(layer.id, 16, 5, 6), isFalse);
          expect(temporaries(), isEmpty);
        });
      });

      test('QA S03-28 AC3 (D03-180): a tile stored but its times not set, '
          '$order: one request, the save counts its bytes', () async {
        final io = FaultyIO((step, path) => step == Step.setLastModified);
        await withFaults(io, () async {
          final server = gated();
          final tiles = store(server.client);
          final Future<TileResult> viewed;
          final Future<TileSaveResult> saved;
          if (saveFirst) {
            saved = tiles.fetchAndStore(layer, 16, 5, 6);
            viewed = tiles.tile(layer, 16, 5, 6);
          } else {
            viewed = tiles.tile(layer, 16, 5, 6);
            saved = tiles.fetchAndStore(layer, 16, 5, 6);
          }
          await waitFor(() => server.paths.isNotEmpty);
          await Future<void>.delayed(const Duration(milliseconds: 50));
          server.release();
          expect((await viewed).bytes, tileBytes(5));
          expect(await saved, const TileStored(100));
          expect(server.paths, hasLength(1));
          expect(await tiles.holds(layer.id, 16, 5, 6), isTrue);
        });
      });
    }
  });

  group('QA S03-28 AC3, AC4 (D03-180): a save on a disk that fills', () {
    /// The disk fills after [room] tiles: each write after that fails.
    FaultyIO fillsAfter(int room) {
      var left = room;
      return FaultyIO((step, path) {
        if (step != Step.write) return false;
        if (left <= 0) return true;
        left--;
        return false;
      });
    }

    // 2026-12-04, S04-24 AC1: a write that fails now stops the save, so the
    // first lost write and the request still open (if any) end it: 5
    // fetched, 1 or 2 failed and the rest never asked for, where it was 5
    // and 8.
    test('QA S03-28 AC3 (D03-180): the disk fills after 5 tiles: 5 fetched '
        'and 1 or 2 failed, then it stops; at every progress report the bytes '
        'saved are at most the bytes on disk and sizeBytes(), and at the '
        'end they equal sizeBytes()', () async {
      await withFaults(fillsAfter(5), () async {
        final server = SizedServer();
        final tiles = store(server.client);
        final plan = plan13();
        final progress = <ImageryProgress>[];
        final onDisk = <int>[];
        final sizes = <Future<int>>[];
        final result = await TileStoreDownloader(tiles).save(
          plan,
          onProgress: (p) {
            progress.add(p);
            onDisk.add(tileBytesOnDisk());
            sizes.add(tiles.sizeBytes());
          },
        );
        expect(result.fetched, 5);
        expect(result.failed, inInclusiveRange(1, 2));
        expect(server.paths, hasLength(5 + result.failed));
        expect(result.alreadyStored, 0);
        expect(result.stopReason, ImagerySaveStop.storage);

        final held = [
          for (final t in plan.tiles.tiles)
            if (await tiles.holds(layer.id, t.z, t.x, t.y)) t,
        ];
        expect(held, hasLength(5));
        final heldBytes = held
            .map((t) => SizedServer.sizeOf(urlEnd(t)))
            .fold(0, (a, b) => a + b);
        expect(result.bytesSaved, heldBytes);

        final sizesRead = await Future.wait(sizes);
        for (var i = 0; i < progress.length; i++) {
          expect(progress[i].bytesSaved, lessThanOrEqualTo(onDisk[i]));
          expect(progress[i].bytesSaved, lessThanOrEqualTo(sizesRead[i]));
        }
        expect(
          progress.last,
          ImageryProgress(
            done: 5 + result.failed,
            total: 13,
            failed: result.failed,
            bytesSaved: heldBytes,
          ),
        );
        expect(await tiles.sizeBytes(), result.bytesSaved);
        expect(temporaries(), isEmpty);
      });
    });

    // 2026-12-04, S04-24 AC1: the first save stops after 1 or 2 failed
    // writes; the 8 tiles not held are those and the ones never asked for.
    test('QA S03-28 AC3 (D03-180): with space freed, saving again fetches '
        'only the 8 not held, and ends with every tile held', () async {
      var room = 5;
      final io = FaultyIO((step, path) {
        if (step != Step.write) return false;
        if (room <= 0) return true;
        room--;
        return false;
      });
      await withFaults(io, () async {
        final plan = plan13();
        final first = SizedServer();
        final before = await TileStoreDownloader(store(first.client))
            .save(plan);
        expect(before.failed, inInclusiveRange(1, 2));
        expect(before.stopReason, ImagerySaveStop.storage);
        final missing = {
          for (final t in plan.tiles.tiles)
            if (!await store(first.client).holds(layer.id, t.z, t.x, t.y))
              urlEnd(t),
        };
        expect(missing, hasLength(8));

        room = 1000;
        final again = SizedServer();
        final tiles = store(again.client);
        final after = await TileStoreDownloader(tiles).save(plan);
        expect(again.paths.toSet(), missing);
        expect(again.paths, hasLength(8));
        expect(after.alreadyStored, 5);
        expect(after.fetched, 8);
        expect(after.failed, 0);
        expect(
          after.bytesSaved,
          missing.map(SizedServer.sizeOf).fold(0, (a, b) => a + b),
        );
        for (final t in plan.tiles.tiles) {
          expect(await tiles.holds(layer.id, t.z, t.x, t.y), isTrue);
        }
        expect(await tiles.sizeBytes(), before.bytesSaved + after.bytesSaved);
      });
    });

    for (final step in Step.values.where((s) => s != Step.deleteTemp)) {
      final lost = step == Step.write || step == Step.rename;
      // 2026-12-04, S04-24 AC1: a lost write stops the save, so 1 or 2
      // zoom-16 tiles (those open) fail, not all 9.
      test(
        'QA S03-28 AC3 (D03-180): a save where ${step.name} fails for '
        'zoom 16 ${lost ? 'stops, 1 or 2 failed' : 'counts none failed'}',
        () async {
          final io = FaultyIO((s, path) => s == step && zoomOf(path) == 16);
          await withFaults(io, () async {
            final tiles = store(SizedServer().client);
            final result = await TileStoreDownloader(tiles).save(plan13());
            expect(result.failed, lost ? inInclusiveRange(1, 2) : 0);
            expect(result.stopReason, lost ? ImagerySaveStop.storage : isNull);
            expect(result.fetched, lost ? 4 : 13);
            expect(await tiles.sizeBytes(), result.bytesSaved);
            expect(temporaries(), isEmpty);
          });
        },
      );
    }

    // 2026-12-04, S04-24 AC1: a full disk now stops the save with the
    // storage reason and message, where AC4's message counted 8 tiles.
    test('QA S03-28 AC4 (D03-180): the saver, the disk filling after 5 '
        'tiles: it stops with the storage reason, and the saved size is '
        'what is on disk', () async {
      await withFaults(fillsAfter(5), () async {
        final tiles = store(SizedServer().client);
        final container = ProviderContainer(
          overrides: [
            imageryDownloaderProvider.overrideWithValue(
              TileStoreDownloader(tiles),
            ),
          ],
        );
        addTearDown(container.dispose);
        final sizes = <int>[];
        container.listen(
          imagerySaverProvider,
          (_, next) => sizes.add(next?.progress.bytesSaved ?? 0),
        );
        expect(
          container.read(imagerySaverProvider.notifier).start('home', plan13()),
          isTrue,
        );
        await waitFor(
          () => container.read(imagerySaverProvider)?.result != null,
        );
        final saving = container.read(imagerySaverProvider)!;
        final result = saving.result!;
        expect(result.failed, inInclusiveRange(1, 2));
        expect(result.stopReason, ImagerySaveStop.storage);
        expect(saving.progress.bytesSaved, await tiles.sizeBytes());
        expect(sizes.every((s) => s <= result.bytesSaved), isTrue);
      });
    });

    test('QA S03-28 AC4 (D03-180): the saver, with only the file times '
        'failing: nothing failed, "Imagery saved for offline use"', () async {
      final io = FaultyIO(
        (s, path) => s == Step.setLastModified || s == Step.setLastAccessed,
      );
      await withFaults(io, () async {
        final tiles = store(SizedServer().client);
        final container = ProviderContainer(
          overrides: [
            imageryDownloaderProvider.overrideWithValue(
              TileStoreDownloader(tiles),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.read(imagerySaverProvider.notifier).start('home', plan13());
        await waitFor(
          () => container.read(imagerySaverProvider)?.result != null,
        );
        final result = container.read(imagerySaverProvider)!.result!;
        expect(result.failed, 0);
        expect(result.fetched, 13);
        expect(result.bytesSaved, await tiles.sizeBytes());
      });
    });
  });

  group('QA O13, S03-8 AC13 (D03-180): holds and the cap', () {
    test('QA O13 (D03-180): after a save whose zoom-16 writes fail, holds '
        'answers for exactly the tiles on disk, and the trim to a cap '
        'counts only them', () async {
      // 3 tiles viewed a day earlier, at zoom 14 (not in the plan).
      final viewedAt = now.subtract(const Duration(days: 1));
      for (var y = 0; y < 3; y++) {
        tileFile(14, 1, y)
          ..createSync(recursive: true)
          ..writeAsBytesSync(tileBytes(2))
          ..setLastModifiedSync(viewedAt)
          ..setLastAccessedSync(viewedAt);
      }
      final io = FaultyIO((s, path) => s == Step.write && zoomOf(path) == 16);
      await withFaults(io, () async {
        final server = SizedServer();
        final plan = plan13();
        final result = await TileStoreDownloader(store(server.client))
            .save(plan);
        // 2026-12-04, S04-24 AC1: the first lost write stops the save, so
        // 1 or 2 zoom-16 tiles fail, not 9; none of zoom 16 is held.
        expect(result.failed, inInclusiveRange(1, 2));
        final saved = result.bytesSaved;
        expect(await store(server.client).sizeBytes(), 300 + saved);

        // A cap that fits exactly what is on disk: nothing is removed.
        await store(server.client, maxBytes: 300 + saved).trimToCap();
        for (var y = 0; y < 3; y++) {
          expect(await store(server.client).holds(layer.id, 14, 1, y), isTrue);
        }

        // A cap 1 byte under: the oldest viewed tile goes, the saved stay.
        final capped = store(server.client, maxBytes: 300 + saved - 1);
        await capped.trimToCap();
        expect(await capped.sizeBytes(), 200 + saved);
        for (final t in plan.tiles.tiles) {
          expect(
            await capped.holds(layer.id, t.z, t.x, t.y),
            t.z == 15,
            reason: 'zoom 15 written, zoom 16 not',
          );
        }
      });
      expect(maxTileStoreBytes, 500 * 1000 * 1000);
    });
  });
}
