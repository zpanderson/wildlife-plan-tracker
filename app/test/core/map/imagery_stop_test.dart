// S04-24: a save stops when it can't go on (a tile that can't be written,
// or maxFailedInARow failed requests in a row), and the result carries one
// stop reason. The real store and downloader, with a server whose answers
// the test gives one at a time, in the order it chooses, so "the order
// requests finish" is the test's. A temporary folder; no network.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'tile_store_test.dart' show layer, tileBytes;

/// What the server answers a held request with.
sealed class Answer {
  const Answer();
}

/// A tile (100 bytes).
final class Tile extends Answer {
  const Tile();
}

/// "None there".
final class NotFound extends Answer {
  const NotFound();
}

/// No connection.
final class Fails extends Answer {
  const Fails();
}

const tile = Tile();
const notFound = NotFound();
const fails = Fails();

/// A server that holds every request until the test answers it.
class HeldServer {
  final _held = <({String path, Completer<http.Response> answer})>[];
  final paths = <String>[];

  int get requests => paths.length;
  int get open => _held.length;

  http.Client get client => MockClient((request) {
    paths.add(request.url.path);
    final answer = Completer<http.Response>();
    _held.add((path: request.url.path, answer: answer));
    return answer.future;
  });

  /// Answers the held request at [index] (0 the oldest, -1 the newest).
  void answer(Answer what, {int index = 0}) {
    final i = index < 0 ? _held.length + index : index;
    final held = _held.removeAt(i);
    switch (what) {
      case Tile():
        held.answer.complete(
          http.Response.bytes(
            tileBytes(7),
            200,
            headers: {'content-type': 'image/jpeg'},
          ),
        );
      case NotFound():
        held.answer.complete(http.Response('Not found', 404));
      case Fails():
        held.answer.completeError(
          http.ClientException('No connection', Uri.parse(held.path)),
        );
    }
  }
}

/// A plan of [count] zoom-16 tiles.
ImageryPlan planOf(int count) => ImageryPlan(
  layer: layer,
  tiles: TilePlan(
    tiles: [for (var i = 0; i < count; i++) TileId(16, 100 + i, 200)],
    minZoom: 16,
    deepestZoom: 16,
    maxNativeZoom: 16,
  ),
);

/// Waits, on the real event loop (the store writes real files), until
/// [condition] holds; fails after 10 seconds.
Future<void> waitFor(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail('Timed out');
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

/// Gives a request every chance to start that shouldn't.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  late Directory support;
  final now = DateTime.utc(2026, 12, 4, 15);

  setUp(() => support = Directory.systemTemp.createTempSync('imagery_stop'));
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client) => TileStore(
    client: client,
    supportFolder: () async => support,
    clock: () => now,
  );

  File tileFile(TileId t) => File(
    p.join(support.path, 'map_tiles', layer.id, '${t.z}', '${t.x}', '${t.y}'),
  );

  /// A save of [plan] on [server], with its progress reports.
  ({Future<ImagerySaveResult> result, List<ImageryProgress> reports}) start(
    HeldServer server,
    ImageryPlan plan, {
    StopSignal? stop,
  }) {
    final reports = <ImageryProgress>[];
    final result = TileStoreDownloader(store(server.client))
        .save(plan, onProgress: reports.add, stop: stop);
    return (result: result, reports: reports);
  }

  /// Answers the request at [index] and waits for the save to count it.
  Future<void> answer(
    HeldServer server,
    List<ImageryProgress> reports,
    Answer what, {
    int index = 0,
  }) async {
    final before = reports.length;
    server.answer(what, index: index);
    await waitFor(() => reports.length > before);
  }

  group("S04-24 AC1: a tile that can't be written stops the save", () {
    test("S04-24 AC1: after the first tile that can't be written, no "
        'further request starts; the save ends when the open one does, '
        'with the storage reason', () async {
      // Zoom 16's folder can't be made, as a write fails on a full disk.
      File(p.join(support.path, 'map_tiles', layer.id, '16'))
          .createSync(recursive: true);
      final server = HeldServer();
      final plan = planOf(10);
      final save = start(server, plan);
      await waitFor(() => server.open == 2);

      await answer(server, save.reports, tile);
      await settle();
      expect(server.requests, 2, reason: 'no request after the failure');
      expect(server.open, 1);

      server.answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(result.stopped, isTrue);
      expect(result.failed, 2);
      expect(result.fetched, 0);
      expect(server.requests, 2);
    });

    test('S04-24 AC1: tiles stored before the failure are kept and counted, '
        'and a failed request before it changes nothing', () async {
      final server = HeldServer();
      final plan = planOf(10);
      final save = start(server, plan);
      await waitFor(() => server.open == 2);
      await answer(server, save.reports, tile);
      await answer(server, save.reports, fails);
      await waitFor(() => server.open == 2);
      // The disk fills now: zoom 16's next tile folder can't be made.
      final next = plan.tiles.tiles[server.requests - 2];
      File(p.join(support.path, 'map_tiles', layer.id, '16', '${next.x}'))
          .createSync(recursive: true);
      await answer(server, save.reports, tile);
      await settle();
      final asked = server.requests;
      server.answer(notFound);
      final result = await save.result;
      expect(server.requests, asked);
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(result.fetched, 2, reason: 'one stored, one none there');
      expect(result.failed, 2, reason: 'one request, one write');
      expect(result.bytesSaved, 100);
      expect(tileFile(plan.tiles.tiles.first).existsSync(), isTrue);
    });
  });

  group('S04-24 AC2: $maxFailedInARow failed requests in a row stop it', () {
    test('S04-24 AC2: after 20 failures in a row no further request starts; '
        'it ends with the connection reason when the open one ends', () async {
      final server = HeldServer();
      final plan = planOf(60);
      final save = start(server, plan);
      await waitFor(() => server.open == 2);
      for (var i = 0; i < maxFailedInARow - 1; i++) {
        await answer(server, save.reports, fails);
      }
      await waitFor(() => server.open == 2);
      expect(server.requests, maxFailedInARow + 1, reason: 'still going');
      await answer(server, save.reports, fails);
      await settle();
      expect(server.requests, maxFailedInARow + 1, reason: 'none after');
      expect(server.open, 1);

      // The one open when it stopped: a tile, which is stored and kept.
      server.answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(result.failed, maxFailedInARow);
      expect(result.fetched, 1);
      expect(result.bytesSaved, 100);
      expect(server.requests, maxFailedInARow + 1);
    });

    test(
      'S04-24 AC2: 19 failures, a 404 and 19 more: it doesn\'t stop',
      () async {
        final server = HeldServer();
        final plan = planOf(45);
        final save = start(server, plan);
        final script = [
          ...List.filled(19, fails),
          notFound,
          ...List.filled(19, fails),
          ...List.filled(6, tile),
        ];
        for (final what in script) {
          await waitFor(() => server.open > 0);
          await answer(server, save.reports, what);
        }
        final result = await save.result;
        expect(result.stopReason, isNull);
        expect(result.stopped, isFalse);
        expect(server.requests, 45);
        expect(result.failed, 38);
        expect(result.fetched, 7);
      },
    );

    test('S04-24 AC2: a stored tile resets the count too', () async {
      final server = HeldServer();
      final save = start(server, planOf(40));
      for (final what in [
        ...List.filled(19, fails),
        tile,
        ...List.filled(19, fails),
        tile,
      ]) {
        await waitFor(() => server.open > 0);
        await answer(server, save.reports, what);
      }
      final result = await save.result;
      expect(result.stopReason, isNull);
      expect(result.failed, 38);
    });

    test('S04-24 AC2: counted in the order requests finish: the first '
        'request, answered after 20 later ones failed, doesn\'t reset the '
        'count in time', () async {
      final server = HeldServer();
      final plan = planOf(60);
      final save = start(server, plan);
      await waitFor(() => server.open == 2);
      // The first request stays open; the newer ones fail as they come.
      for (var i = 0; i < maxFailedInARow; i++) {
        await waitFor(() => server.open == 2);
        await answer(server, save.reports, fails, index: -1);
      }
      await settle();
      expect(server.open, 1);
      expect(server.requests, maxFailedInARow + 1);
      server.answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(result.fetched, 1);
      expect(tileFile(plan.tiles.tiles.first).existsSync(), isTrue);
    });

    test('S04-24 AC2: the first request answered after 19 later ones failed '
        'resets the count, so the next failure is the first again', () async {
      final server = HeldServer();
      final plan = planOf(45);
      final save = start(server, plan);
      await waitFor(() => server.open == 2);
      for (var i = 0; i < maxFailedInARow - 1; i++) {
        await waitFor(() => server.open == 2);
        await answer(server, save.reports, fails, index: -1);
      }
      await waitFor(() => server.open == 2);
      // The oldest, open all along, answers now.
      await answer(server, save.reports, notFound);
      for (var i = 0; i < maxFailedInARow - 1; i++) {
        await waitFor(() => server.open > 0);
        await answer(server, save.reports, fails);
      }
      while (save.reports.last.done < 45) {
        await waitFor(() => server.open > 0);
        await answer(server, save.reports, tile);
      }
      final result = await save.result;
      expect(result.stopReason, isNull);
      expect(result.failed, 38);
    });

    test(
      'S04-24 AC2: with no connection at all (every request throws at '
      'once), it stops after about 20 requests, not the whole plan',
      () async {
        var asked = 0;
        final client = MockClient((request) async {
          asked++;
          throw http.ClientException('No connection', request.url);
        });
        final result = await TileStoreDownloader(store(client))
            .save(planOf(500));
        expect(result.stopReason, ImagerySaveStop.connection);
        expect(asked, inInclusiveRange(maxFailedInARow, maxFailedInARow + 1));
        expect(result.failed, asked);
      },
    );
  });

  group('S04-24 AC4: what a stopped save stored stays', () {
    for (final reason in ImagerySaveStop.values) {
      test('S04-24 AC4: stopped by ${reason.name}: what was stored stays, and '
          'saving again fetches only what is missing', () async {
        final plan = planOf(30);
        final server = HeldServer();
        final stop = StopSignal();
        final save = start(server, plan, stop: stop);
        await waitFor(() => server.open == 2);
        // 3 tiles stored first.
        for (var i = 0; i < 3; i++) {
          await waitFor(() => server.open == 2);
          await answer(server, save.reports, tile);
        }
        await waitFor(() => server.open == 2);
        switch (reason) {
          case ImagerySaveStop.user:
            stop.stop();
            server
              ..answer(fails)
              ..answer(fails);
          case ImagerySaveStop.storage:
            // The disk is full from here on.
            File(
              p.join(support.path, 'map_tiles', layer.id, '16', '${100 + 3}'),
            ).createSync(recursive: true);
            File(
              p.join(support.path, 'map_tiles', layer.id, '16', '${100 + 4}'),
            ).createSync(recursive: true);
            server
              ..answer(tile)
              ..answer(tile);
          case ImagerySaveStop.connection:
            for (var i = 0; i < maxFailedInARow; i++) {
              await waitFor(() => server.open > 0);
              await answer(server, save.reports, fails);
            }
            await waitFor(() => server.open == 0 || server.open == 1);
            if (server.open == 1) server.answer(fails);
        }
        final result = await save.result;
        expect(result.stopReason, reason);
        expect(result.fetched, 3);
        final stored = [
          for (final t in plan.tiles.tiles)
            if (tileFile(t).existsSync()) t,
        ];
        expect(stored, plan.tiles.tiles.take(3).toList());

        // Room and signal again: only the missing tiles are asked for.
        for (final blocker in [103, 104]) {
          final f = File(
            p.join(support.path, 'map_tiles', layer.id, '16', '$blocker'),
          );
          if (f.existsSync()) f.deleteSync();
        }
        final asked = <String>[];
        final again = MockClient((request) async {
          asked.add(request.url.path);
          return http.Response.bytes(
            tileBytes(7),
            200,
            headers: {'content-type': 'image/jpeg'},
          );
        });
        final second = await TileStoreDownloader(store(again)).save(plan);
        expect(second.alreadyStored, 3);
        expect(second.fetched, 27);
        expect(second.stopReason, isNull);
        expect(asked, hasLength(27));
      });
    }
  });

  group('S04-24 AC5: ImagerySaveResult carries one stop reason', () {
    test('S04-24 AC5: the reasons are the user, storage and the '
        'connection', () {
      expect(ImagerySaveStop.values, [
        ImagerySaveStop.user,
        ImagerySaveStop.storage,
        ImagerySaveStop.connection,
      ]);
      const done = ImagerySaveResult(
        total: 1,
        alreadyStored: 0,
        fetched: 1,
        failed: 0,
        bytesSaved: 100,
      );
      expect(done.stopReason, isNull);
      expect(done.stopped, isFalse);
      for (final reason in ImagerySaveStop.values) {
        final stopped = ImagerySaveResult(
          total: 1,
          alreadyStored: 0,
          fetched: 0,
          failed: 0,
          bytesSaved: 0,
          stopReason: reason,
        );
        expect(stopped.stopReason, reason);
        expect(stopped.stopped, isTrue);
      }
    });

    test('S04-24 AC5: "Stop" gives the user reason; a save that ran to the '
        'end gives none', () async {
      final server = HeldServer();
      final stop = StopSignal();
      final save = start(server, planOf(10), stop: stop);
      await waitFor(() => server.open == 2);
      stop.stop();
      server
        ..answer(tile)
        ..answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.user);
      expect(server.requests, 2);

      final whole = await TileStoreDownloader(
        store(
          MockClient(
            (_) async => http.Response.bytes(
              tileBytes(7),
              200,
              headers: {'content-type': 'image/jpeg'},
            ),
          ),
        ),
      ).save(planOf(10));
      expect(whole.stopReason, isNull);
    });

    test('S04-24 AC5: "Stop" asked before a write fails keeps the user '
        'reason', () async {
      File(p.join(support.path, 'map_tiles', layer.id, '16'))
          .createSync(recursive: true);
      final server = HeldServer();
      final stop = StopSignal();
      final save = start(server, planOf(10), stop: stop);
      await waitFor(() => server.open == 2);
      stop.stop();
      server
        ..answer(tile)
        ..answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.user);
    });
  });

  group('S04-24 AC3: the saver while "Stop" waits', () {
    test(
      'S04-24 AC3: "Stop" marks the save as stopping until it ends; '
      'progress meanwhile keeps it so; a second "Stop" changes nothing',
      () async {
        final server = HeldServer();
        final container = ProviderContainer(
          overrides: [
            imageryDownloaderProvider.overrideWithValue(
              TileStoreDownloader(store(server.client)),
            ),
          ],
        );
        addTearDown(container.dispose);
        final saver = container.read(imagerySaverProvider.notifier);
        expect(saver.start('home', planOf(10)), isTrue);
        await waitFor(() => server.open == 2);
        expect(container.read(imagerySaverProvider)!.stopping, isFalse);

        saver.stop();
        expect(container.read(imagerySaverProvider)!.stopping, isTrue);
        expect(container.read(imagerySaverProvider)!.running, isTrue);
        saver.stop();
        expect(container.read(imagerySaverProvider)!.stopping, isTrue);

        server.answer(tile);
        await waitFor(
          () => container.read(imagerySaverProvider)!.progress.done == 1,
        );
        expect(container.read(imagerySaverProvider)!.stopping, isTrue);
        expect(container.read(imagerySaverProvider)!.running, isTrue);
        await settle();
        expect(server.requests, 2);

        server.answer(tile);
        await waitFor(
          () => container.read(imagerySaverProvider)!.result != null,
        );
        final saving = container.read(imagerySaverProvider)!;
        expect(saving.stopping, isFalse);
        expect(saving.result!.stopReason, ImagerySaveStop.user);
      },
    );
  });
}
