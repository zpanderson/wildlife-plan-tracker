// QA round 18 (S04-42, O41): the save's 60 s with no answer, on the
// developer's fake time. The timer's start and restarts, and that none is
// left running on the paths the developer's tests don't take: an error, a
// "Stop" during the "already stored?" check, a second save with the same
// downloader; an answer at the same instant as the limit; and the limit
// reached while the plan's last request is open.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'imagery_save_silence_test.dart';
import 'imagery_stop_test.dart' show planOf;

void main() {
  group('QA S04-42 AC4: no timer outlives a save', () {
    test('QA S04-42 AC4: a request that throws (the store never should) '
        'still leaves no timer: the other worker goes on until the limit '
        'stops it, and the save ends with the error', () async {
      final time = FakeTime();
      final store = MemoryStore(
        time,
        server: (asked) =>
            asked.startedAt == Duration.zero &&
                asked.tile == planOf(30).tiles.tiles.first
            ? Future.error(StateError('broken store'))
            : null,
      );
      Object? error;
      Duration? endedAt;
      unawaited(
        time
            .run(
              () => TileStoreDownloader(
                store,
                startTimer: time.silence,
              ).save(planOf(30)),
            )
            .then<void>(
              (_) {},
              onError: (Object e) {
                error = e;
                endedAt = time.now;
              },
            ),
      );
      await time.elapseTo(s(200));
      await time.settle();
      expect(error, isA<StateError>());
      // The worker left hangs at 0, 20 and 40 s; the limit stops it at 60 s.
      expect(endedAt, s(60));
      expect(
        [for (final r in store.requests) r.startedAt.inSeconds],
        [0, 0, 20, 40],
      );
      expect(time.silenceTimers, isNotEmpty);
      expect(time.active, isEmpty, reason: 'no timer left');
    });

    test('QA S04-42 AC4: "Stop" during the "already stored?" check makes no '
        'request and starts no timer', () async {
      final time = FakeTime();
      final store = MemoryStore(time, server: hang, holdsTakes: s(1));
      final stop = StopSignal();
      final save = Save(time, store, planOf(30), stop: stop);
      await time.elapseTo(s(10));
      stop.stop();
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.user);
      expect(store.requests, isEmpty);
      expect(time.silenceTimers, isEmpty);
      expect(save.endedAt, s(30), reason: 'the check runs to its end');
      expect(time.active, isEmpty);
    });

    test('QA S04-42 AC4: a second save with the same downloader starts its '
        'own 60 s at its own first request', () async {
      final time = FakeTime();
      final store = MemoryStore(time, server: hang);
      final downloader = TileStoreDownloader(store, startTimer: time.silence);
      Future<(ImagerySaveResult, Duration)> run() async {
        final result = await time.run(() => downloader.save(planOf(10)));
        return (result, time.now);
      }

      final first = run();
      await time.elapseTo(s(100));
      final (firstResult, firstEnd) = await first;
      expect(firstResult.stopReason, ImagerySaveStop.connection);
      expect(firstEnd, s(60));
      expect(time.active, isEmpty);

      // The second save starts at 100 s; its limit is at 160 s, not 60 s.
      final second = run();
      await time.elapseTo(s(159));
      expect(store.requests.last.startedAt, s(140));
      await time.elapseTo(s(300));
      final (secondResult, secondEnd) = await second;
      expect(secondResult.stopReason, ImagerySaveStop.connection);
      expect(secondEnd, s(160));
      expect(time.silenceTimers, hasLength(2));
      expect(time.active, isEmpty);
    });
  });

  group('QA S04-42: the developer\'s readings', () {
    test('QA S04-42 (reading): an answer due at the same instant as the '
        'limit comes too late: the limit\'s timer was started first', () async {
      final time = FakeTime();
      // Nothing is answered until a request started at 40 s is answered
      // after 20 s, at 60 s: the limit's own instant (and its own timeout's,
      // whose timer starts after the answer's).
      final fifth = planOf(30).tiles.tiles[4];
      final store = MemoryStore(
        time,
        server: (asked) =>
            asked.tile == fifth ? Future.delayed(s(20), () => stored) : null,
      );
      final save = Save(time, store, planOf(30));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(save.endedAt, s(60));
      // The answer still counts: the tile is stored, and no request starts
      // after the limit.
      expect(store.requests[4].startedAt, s(40));
      expect(store.requests[4].result, stored);
      expect(result.fetched, 1);
      expect(store.requests.every((r) => r.startedAt < s(60)), isTrue);
      expect(store.requests, hasLength(6));
    });

    test('QA S04-42 (reading): the limit reached while the plan\'s last '
        'request is open: the save ends with the connection reason when it '
        'answers, the late tile is kept, and requests failed before it, so '
        'the message is right', () async {
      final time = FakeTime();
      final tiles = planOf(8).tiles.tiles;
      final store = MemoryStore(
        time,
        server: (asked) {
          if (asked.tile == tiles[0]) {
            return Future.delayed(s(1), () => stored);
          }
          // A quick failure, so the last tile starts at 45 s.
          if (asked.tile == tiles[6]) {
            return Future.delayed(s(4), () => requestFailed);
          }
          // The last tile is answered at 63 s: after the limit (61 s) and
          // within the store's timeout.
          if (asked.tile == tiles[7]) {
            return Future.delayed(s(18), () => stored);
          }
          return null;
        },
      );
      final save = Save(time, store, planOf(8));
      final result = await save.finish();
      expect(
        [for (final r in store.requests) r.startedAt.inSeconds],
        [0, 0, 1, 20, 21, 40, 41, 45],
      );
      expect(store.requests.last.tile, tiles.last);
      expect(store.requests.last.endedAt, s(63));
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(save.endedAt, s(63));
      expect(result.fetched, 2);
      expect(result.failed, 6);
      expect(save.reports.last.done, 8);
      expect(time.active, isEmpty);
    });

    test('QA S04-42 AC1, AC2: an answer at 59 s moves the limit to 119 s; '
        'failures in between don\'t', () async {
      final time = FakeTime();
      final store = MemoryStore(
        time,
        server: (asked) => asked.startedAt == s(40)
            ? Future.delayed(s(19), () => noneThere)
            : null,
      );
      final save = Save(time, store, planOf(60));
      final result = await save.finish();
      expect(store.lastAnswer, s(59));
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(store.requests.every((r) => r.startedAt < s(119)), isTrue);
      expect(store.requests.any((r) => r.startedAt >= s(99)), isTrue);
      expect(save.endedAt! - store.lastAnswer!, lessThanOrEqualTo(s(80)));
      expect(time.active, isEmpty);
    });
  });

  test('QA S04-42 AC5: the store keeps the map\'s 20 s timeout as its '
      'default', () {
    expect(tileRequestTimeout, const Duration(seconds: 20));
  });
}
