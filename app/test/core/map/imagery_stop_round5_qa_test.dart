// QA round 5 (v0.4.0): S04-24, a save that stops when it can't go on.
// Probes with the real store and downloader and a server the test answers
// one request at a time: which reason wins when a failed write and the
// 20th failed request meet, "Stop" before a failure on the plan's last
// tiles, a failed write neither adding to nor resetting the count, the
// last tile, a plan of exactly 19 and 20 failures, 404s only, a captive
// portal and a server error that never ends. A temporary folder; no
// network.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'imagery_stop_test.dart'
    show Answer, HeldServer, fails, planOf, settle, tile, waitFor;
import 'tile_store_test.dart' show layer, tileBytes;

void main() {
  late Directory support;
  final now = DateTime.utc(2026, 12, 4, 15);

  setUp(() => support = Directory.systemTemp.createTempSync('imagery_qa_r5'));
  tearDown(() => support.deleteSync(recursive: true));

  TileStore store(http.Client client) => TileStore(
    client: client,
    supportFolder: () async => support,
    clock: () => now,
  );

  /// Zoom 16 column [x]'s folder can't be made, as a write fails on a
  /// full disk.
  void blockColumn(int x) =>
      File(p.join(support.path, 'map_tiles', layer.id, '16', '$x'))
          .createSync(recursive: true);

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

  /// Fails 19 requests in a row, each the newest open one, so the oldest
  /// request (the plan's first tile) stays open.
  Future<void> fail19(HeldServer server, List<ImageryProgress> reports) async {
    for (var i = 0; i < maxFailedInARow - 1; i++) {
      await waitFor(() => server.open == 2);
      await answer(server, reports, fails, index: -1);
    }
    await waitFor(() => server.open == 2);
  }

  group('QA S04-24 AC1 AC2: which reason, in the order requests finish', () {
    test('QA S04-24 AC1: 19 failures, then a write that fails, then the '
        'open request fails too (the 20th failed request): the storage '
        'reason, and no further request', () async {
      // The plan's first tile (column 100) can't be written.
      blockColumn(100);
      final server = HeldServer();
      final save = start(server, planOf(40));
      await waitFor(() => server.open == 2);
      await fail19(server, save.reports);
      final asked = server.requests;
      // The oldest open request is the plan's first tile: its write fails.
      await answer(server, save.reports, tile);
      await settle();
      expect(server.requests, asked, reason: 'nothing after the failure');
      server.answer(fails);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(result.failed, maxFailedInARow + 1);
      expect(result.fetched, 0);
      expect(server.requests, asked);
    });

    test('QA S04-24 AC2: 19 failures, then the 20th, then the open write '
        'fails: the connection reason', () async {
      blockColumn(100);
      final server = HeldServer();
      final save = start(server, planOf(40));
      await waitFor(() => server.open == 2);
      await fail19(server, save.reports);
      final asked = server.requests;
      await answer(server, save.reports, fails, index: -1);
      await settle();
      expect(server.requests, asked);
      server.answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(result.failed, maxFailedInARow + 1);
    });

    // Reading 7 (a failed write neither adds to nor resets the count) has
    // no outcome of its own: the failed write ends the save with storage
    // whatever the count is.
    test('QA S04-24 AC1 AC2 (reading 7): 19 failures, a stored tile (which '
        'resets the count), then a write that fails: the storage '
        'reason', () async {
      // Column 120 can't be written; the others can.
      blockColumn(120);
      final server = HeldServer();
      final plan = planOf(40);
      final save = start(server, plan);
      // 19 failures, each the oldest open, so the plan's tiles go in
      // order: 100 to 118.
      for (var i = 0; i < maxFailedInARow - 1; i++) {
        await waitFor(() => server.open == 2);
        await answer(server, save.reports, fails);
      }
      await waitFor(() => server.open == 2);
      // 119 is stored, which resets the count; 120's write fails.
      await answer(server, save.reports, tile);
      await waitFor(() => server.open == 2);
      await answer(server, save.reports, tile);
      await settle();
      server.answer(fails);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(result.fetched, 1);
      expect(result.failed, maxFailedInARow - 1 + 2);
    });
  });

  group('QA S04-24 AC5: the stop reason at the plan\'s end', () {
    test('QA S04-24 AC5 (reading 5): "Stop" tapped while the plan\'s last 2 '
        'tiles are open, then both writes fail: the user\'s reason, though '
        'every tile was tried', () async {
      blockColumn(100);
      blockColumn(101);
      final server = HeldServer();
      final stop = StopSignal();
      final save = start(server, planOf(2), stop: stop);
      await waitFor(() => server.open == 2);
      stop.stop();
      server
        ..answer(tile)
        ..answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.user);
      expect(result.failed, 2);
      expect(result.alreadyStored + result.fetched + result.failed, 2);
    });

    test('QA S04-24 AC5: "Stop" tapped after a write failed keeps the '
        'storage reason', () async {
      blockColumn(100);
      final server = HeldServer();
      final stop = StopSignal();
      final save = start(server, planOf(10), stop: stop);
      await waitFor(() => server.open == 2);
      await answer(server, save.reports, tile);
      stop.stop();
      server.answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.storage);
    });

    test('QA S04-24 AC1 (the last tile): a plan of 1 tile whose write fails '
        'gives the storage reason', () async {
      blockColumn(100);
      final server = HeldServer();
      final save = start(server, planOf(1));
      await waitFor(() => server.open == 1);
      server.answer(tile);
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(result.failed, 1);
    });

    test('QA S04-24 AC2 (the last tile): a plan of exactly 20 tiles that all '
        'fail gives the connection reason; 19 give none (the "except" '
        'message)', () async {
      var asked = 0;
      final offline = MockClient((request) async {
        asked++;
        throw http.ClientException('No connection', request.url);
      });
      final twenty = await TileStoreDownloader(store(offline))
          .save(planOf(maxFailedInARow));
      expect(twenty.stopReason, ImagerySaveStop.connection);
      expect(twenty.failed, maxFailedInARow);
      expect(asked, maxFailedInARow);

      final nineteen = await TileStoreDownloader(store(offline))
          .save(planOf(maxFailedInARow - 1));
      expect(nineteen.stopReason, isNull);
      expect(nineteen.failed, maxFailedInARow - 1);
    });
  });

  group('QA S04-24 AC2: what counts as a failed request', () {
    test('QA S04-24 AC2: 60 tiles the server has none of (404s) never stop '
        'the save', () async {
      final client = MockClient(
        (request) async => http.Response('Not found', 404),
      );
      final result = await TileStoreDownloader(store(client)).save(planOf(60));
      expect(result.stopReason, isNull);
      expect(result.fetched, 60);
      expect(result.failed, 0);
    });

    test('QA S04-24 AC2: a captive portal (every answer an HTML page '
        'labeled image/jpeg) stops the save with the connection reason '
        'after 20 or 21 requests, and stores nothing', () async {
      var asked = 0;
      final client = MockClient((request) async {
        asked++;
        return http.Response(
          '<html>Sign in to Wi-Fi</html>',
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      });
      final tiles = store(client);
      final result = await TileStoreDownloader(tiles).save(planOf(500));
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(asked, inInclusiveRange(maxFailedInARow, maxFailedInARow + 1));
      expect(await tiles.sizeBytes(), 0);
    });

    test('QA S04-24 AC2 (as built): a server answering 503 to every request '
        'also stops it with the connection reason', () async {
      final client = MockClient(
        (request) async => http.Response.bytes(
          tileBytes(1),
          503,
          headers: {'content-type': 'image/jpeg'},
        ),
      );
      final result = await TileStoreDownloader(store(client)).save(planOf(80));
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(result.failed, inInclusiveRange(20, 21));
    });

    test('QA S04-24 AC2: failures that alternate with 404s never stop '
        'it', () async {
      var n = 0;
      final client = MockClient((request) async {
        if ((n++).isEven) {
          throw http.ClientException('No connection', request.url);
        }
        return http.Response('Not found', 404);
      });
      final result = await TileStoreDownloader(store(client)).save(planOf(80));
      expect(result.stopReason, isNull);
      expect(result.failed + result.fetched, 80);
    });
  });

  // Changed on 2026-12-04 (S04-42 AC7, O41): this test recorded that on a
  // hanging network the save stopped only after maxFailedInARow requests,
  // 10 rounds of the 20 s timeout (about 200 s). The owner chose a time
  // limit beside the count: a save also stops when maxSaveSilence (60 s)
  // passes with no answer, and ends when the open requests do, so at most
  // 80 s after the last answer (S04-42 AC1). S04-42's fake-time tests
  // (`imagery_save_silence_test.dart`) show it ending at 60 s.
  test('QA S04-24 AC2 (timing, for the owner): with the store\'s 20 s '
      'timeout and 2 requests at a time, 20 hanging requests would take 10 '
      'rounds of the timeout; since S04-42 (O41) a hanging save ends within '
      'AC1\'s bound of 80 s', () {
    // On Wi-Fi with no internet behind it, each request waits the whole
    // timeout. The count alone would stop the save after 200 s.
    final rounds = (maxFailedInARow / maxConcurrentTileRequests).ceil();
    expect(rounds, 10);
    expect(tileRequestTimeout * rounds, const Duration(seconds: 200));
    // The time limit comes first: 60 s with no answer, then at most one
    // request's timeout for the open ones to end.
    expect(maxSaveSilence, const Duration(seconds: 60));
    final bound = maxSaveSilence + tileRequestTimeout;
    expect(bound, const Duration(seconds: 80));
    expect(bound, lessThan(tileRequestTimeout * rounds));
    // Before the limit, 3 rounds of 2 requests fail: fewer than the count.
    final roundsBeforeLimit =
        maxSaveSilence.inSeconds ~/ tileRequestTimeout.inSeconds;
    expect(roundsBeforeLimit * maxConcurrentTileRequests, 6);
    expect(
      roundsBeforeLimit * maxConcurrentTileRequests,
      lessThan(maxFailedInARow),
    );
  });
}
