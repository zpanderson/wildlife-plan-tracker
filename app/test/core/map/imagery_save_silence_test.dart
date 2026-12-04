// S04-42 (O41): a save also stops when maxSaveSilence (60 s) passes with no
// answer from the server. Everything runs on fake time: the save runs in a
// zone whose timers are the test's, so the store's 20 s timeout and the
// save's 60 s are both fake, and the downloader's timer seam is given the
// same fake. No wall-clock waits beyond letting the event loop settle.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import 'imagery_stop_test.dart' show planOf, waitFor;
import 'tile_store_test.dart' show layer;

/// A timer on [FakeTime].
final class FakeTimer implements Timer {
  FakeTimer._(this.due, this._order, this._callback, this.tag);

  /// When it fires, as time since the fake clock started.
  final Duration due;
  final int _order;
  final void Function() _callback;

  /// "silence" for the save's time limit (the downloader's seam).
  final String? tag;
  var _active = true;

  @override
  bool get isActive => _active;

  @override
  int get tick => _active ? 0 : 1;

  @override
  void cancel() => _active = false;

  void _fire() {
    if (!_active) return;
    _active = false;
    _callback();
  }
}

/// Fake time: [now] moves only when [elapse] moves it, firing each due
/// timer in order (by due time, then the order they were started), and
/// letting the event loop settle after each.
final class FakeTime {
  Duration now = Duration.zero;
  final timers = <FakeTimer>[];
  var _order = 0;

  /// The save's time-limit timers, started through the downloader's seam.
  Iterable<FakeTimer> get silenceTimers =>
      timers.where((t) => t.tag == 'silence');

  Iterable<FakeTimer> get active => timers.where((t) => t.isActive);

  /// Starts a timer firing [callback] after [duration].
  Timer startTimer(Duration duration, void Function() callback, {String? tag}) {
    final timer = FakeTimer._(now + duration, _order++, callback, tag);
    timers.add(timer);
    return timer;
  }

  /// The downloader's seam.
  Timer silence(Duration duration, void Function() callback) =>
      startTimer(duration, callback, tag: 'silence');

  /// Runs [body] where every timer (the store's timeout, `Future.delayed`)
  /// is a [FakeTimer].
  R run<R>(R Function() body) => runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      createTimer: (self, parent, zone, duration, callback) =>
          startTimer(duration, zone.bindCallback(callback)),
      createPeriodicTimer: (self, parent, zone, duration, callback) =>
          throw UnsupportedError('No periodic timers in a save'),
    ),
  );

  /// Lets the event loop run what is ready (microtasks; no file work).
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Moves time on by [duration].
  Future<void> elapse(Duration duration) => elapseTo(now + duration);

  /// Moves time on to [target], firing every timer due by then.
  Future<void> elapseTo(Duration target) async {
    await settle();
    while (true) {
      final due = [
        for (final timer in timers)
          if (timer.isActive && timer.due <= target) timer,
      ];
      if (due.isEmpty) break;
      due.sort((a, b) {
        final byDue = a.due.compareTo(b.due);
        return byDue != 0 ? byDue : a._order.compareTo(b._order);
      });
      final next = due.first;
      if (next.due > now) now = next.due;
      next._fire();
      await settle();
    }
    if (target > now) now = target;
  }
}

/// One request the [MemoryStore] got.
final class Asked {
  Asked(this.tile, this.startedAt);

  final TileId tile;
  final Duration startedAt;
  final _answer = Completer<TileSaveResult>();
  Duration? endedAt;
  TileSaveResult? result;

  bool get open => endedAt == null;

  /// Answers it now, as a server would.
  void answer(TileSaveResult result) => _answer.complete(result);
}

const stored = TileStored(100);
const noneThere = TileNoneThere();
const requestFailed = TileRequestFailed();
const writeFailed = TileWriteFailed();

/// A store in memory with the real store's request timeout
/// ([tileRequestTimeout]): a request that gets no answer within it fails.
/// [server] answers each request (a future result), or leaves it open
/// (null) for the test to answer or for the timeout. No files.
class MemoryStore extends TileStore {
  MemoryStore(
    this.time, {
    this.server,
    Iterable<TileId> held = const [],
    this.holdsTakes = Duration.zero,
  }) : held = {...held},
       super(
         client: MockClient((_) async => http.Response('', 500)),
         supportFolder: () async => Directory.systemTemp,
         clock: () => DateTime.utc(2026, 12, 4, 15),
       );

  final FakeTime time;
  final Future<TileSaveResult>? Function(Asked asked)? server;

  /// How long each "already stored?" check takes, on fake time.
  final Duration holdsTakes;
  final Set<TileId> held;
  final requests = <Asked>[];

  List<Asked> get open => [
    for (final r in requests)
      if (r.open) r,
  ];

  /// The last request answered (stored or none there), when.
  Duration? get lastAnswer {
    Duration? last;
    for (final r in requests) {
      if (r.result is TileStored || r.result is TileNoneThere) {
        if (last == null || r.endedAt! > last) last = r.endedAt;
      }
    }
    return last;
  }

  @override
  Future<bool> holds(String layerId, int z, int x, int y) async {
    if (holdsTakes > Duration.zero) await Future<void>.delayed(holdsTakes);
    return held.contains(TileId(z, x, y));
  }

  @override
  Future<TileSaveResult> fetchAndStore(
    BaseLayer layer,
    int z,
    int x,
    int y,
  ) async {
    final asked = Asked(TileId(z, x, y), time.now);
    requests.add(asked);
    final result = await (server?.call(asked) ?? asked._answer.future).timeout(
      tileRequestTimeout,
      onTimeout: () => requestFailed,
    );
    asked
      ..endedAt = time.now
      ..result = result;
    if (result is TileStored) held.add(asked.tile);
    return result;
  }
}

/// A running save on fake time.
final class Save {
  Save(this.time, this.store, ImageryPlan plan, {this.stop}) {
    result = time.run(
      () => TileStoreDownloader(
        store,
        startTimer: time.silence,
      ).save(plan, onProgress: reports.add, stop: stop),
    );
    result.then((_) => endedAt = time.now);
  }

  final FakeTime time;
  final MemoryStore store;
  final StopSignal? stop;
  final reports = <ImageryProgress>[];
  late final Future<ImagerySaveResult> result;
  Duration? endedAt;

  bool get ended => endedAt != null;

  /// Moves time on until the save ends, at most [limit].
  Future<ImagerySaveResult> finish({
    Duration limit = const Duration(hours: 1),
  }) async {
    while (true) {
      await time.settle();
      if (ended || time.now >= limit) break;
      final next = [
        for (final t in time.timers)
          if (t.isActive) t.due,
      ];
      if (next.isEmpty) break;
      next.sort();
      await time.elapseTo(next.first);
    }
    expect(ended, isTrue, reason: 'the save never ended');
    return result;
  }
}

/// [seconds] as a [Duration].
Duration s(int seconds) => Duration(seconds: seconds);

/// A server that never answers: each request waits the store's timeout.
Future<TileSaveResult>? hang(Asked asked) => null;

void main() {
  group('S04-42 AC1: 60 s with no answer stops the save', () {
    test('S04-42 AC1: on a network that never answers, the save starts no '
        'request after 60 s and ends with the connection reason, at 60 s '
        '(not about 200 s)', () async {
      final time = FakeTime();
      final store = MemoryStore(time, server: hang);
      final save = Save(time, store, planOf(60));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      // 2 at a time, 20 s each: 3 rounds before the limit.
      expect(
        [for (final r in store.requests) r.startedAt.inSeconds],
        [0, 0, 20, 20, 40, 40],
      );
      expect(save.endedAt, s(60));
      expect(result.failed, 6);
      expect(result.fetched, 0);
      expect(
        result.failed,
        lessThan(maxFailedInARow),
        reason:
            'the count '
            'alone would have stopped it only after 200 s',
      );
    });

    test('S04-42 AC1: with the real store and its 20 s timeout, a hanging '
        'server stops the save at 60 s', () async {
      final support = Directory.systemTemp.createTempSync('save_silence');
      addTearDown(() => support.deleteSync(recursive: true));
      final time = FakeTime();
      var requests = 0;
      final client = MockClient((request) {
        requests++;
        // Never answers; the store's timeout ends it.
        return Completer<http.Response>().future;
      });
      final store = TileStore(
        client: client,
        supportFolder: () async => support,
        clock: () => DateTime.utc(2026, 12, 4, 15),
      );
      expect(store.timeout, s(20));
      ImagerySaveResult? result;
      Duration? endedAt;
      unawaited(
        time
            .run(
              () => TileStoreDownloader(
                store,
                startTimer: time.silence,
              ).save(planOf(60)),
            )
            .then((r) {
              result = r;
              endedAt = time.now;
            }),
      );
      // The "already stored?" check reads real files first.
      await waitFor(() => requests == 2);
      for (var i = 0; i < 6 && result == null; i++) {
        await time.elapse(s(20));
        await waitFor(() => result != null || requests == 2 * (i + 2));
      }
      await waitFor(() => result != null);
      expect(result!.stopReason, ImagerySaveStop.connection);
      expect(endedAt, s(60));
      expect(requests, 6);
      expect(result!.failed, 6);
      expect(time.active, isEmpty, reason: 'no timer left');
    });

    test('S04-42 AC1: it ends at most 80 s after the last answer: a request '
        'started just before the limit is waited for', () async {
      final time = FakeTime();
      // The first request is answered after 1 s; nothing else ever is.
      final store = MemoryStore(
        time,
        server: (asked) =>
            asked.startedAt == Duration.zero &&
                asked.tile == planOf(60).tiles.tiles.first
            ? Future.delayed(s(1), () => stored)
            : null,
      );
      final save = Save(time, store, planOf(60));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(store.lastAnswer, s(1));
      // No request starts once 60 s have passed since the last answer.
      for (final r in store.requests) {
        expect(r.startedAt, lessThan(s(61)), reason: '${r.tile}');
      }
      // One started at 60 s (59 s after the answer) and was waited for.
      expect(store.requests.last.startedAt, s(60));
      expect(save.endedAt, s(80));
      expect(save.endedAt! - store.lastAnswer!, lessThanOrEqualTo(s(80)));
      expect(result.fetched, 1);
      expect(result.bytesSaved, 100);
    });

    test('S04-42 AC1: maxSaveSilence is 60 s, a named constant beside '
        'maxFailedInARow', () {
      expect(maxSaveSilence, const Duration(seconds: 60));
      expect(maxFailedInARow, 20);
    });
  });

  group('S04-42 AC2: an answer starts the 60 s again; a failure doesn\'t', () {
    test('S04-42 AC2: a server that answers one request every 50 s and lets '
        'the others hang never stops on time', () async {
      final time = FakeTime();
      final store = MemoryStore(time);
      final save = Save(time, store, planOf(30));
      var answers = 0;
      while (!save.ended) {
        await time.elapse(s(50));
        if (save.ended) break;
        final open = store.open;
        expect(open, isNotEmpty, reason: 'at ${time.now}');
        open.first.answer(stored);
        answers++;
        await time.settle();
      }
      final result = await save.result;
      expect(result.stopReason, isNull);
      expect(store.requests, hasLength(30), reason: 'the whole plan');
      expect(result.fetched, answers);
      expect(result.failed, 30 - answers);
      expect(save.endedAt!, greaterThan(s(200)));
    });

    test('S04-42 AC2: a server whose first answer would come at 70 s has '
        'stopped the save at 60 s', () async {
      final time = FakeTime();
      final store = MemoryStore(time);
      final save = Save(time, store, planOf(30));
      await time.elapseTo(s(59));
      expect(save.ended, isFalse);
      final asked = store.requests.length;
      await time.elapseTo(s(70));
      expect(save.ended, isTrue);
      expect(store.open, isEmpty, reason: 'nothing left to answer');
      final result = await save.result;
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(store.requests, hasLength(asked), reason: 'none after 60 s');
      expect(save.endedAt, s(60));
    });

    test('S04-42 AC2: a server that answers every request after 15 s (slow, '
        'within the timeout) finishes the plan with no stop', () async {
      final time = FakeTime();
      final store = MemoryStore(
        time,
        server: (asked) => Future.delayed(s(15), () => stored),
      );
      final save = Save(time, store, planOf(40));
      final result = await save.finish();
      expect(result.stopReason, isNull);
      expect(result.fetched, 40);
      expect(result.failed, 0);
      expect(save.endedAt, s(300), reason: '20 rounds of 15 s');
      expect(store.held, hasLength(40));
    });

    test(
      'S04-42 AC2: a 404 ("none there") after 15 s is an answer too',
      () async {
        final time = FakeTime();
        var n = 0;
        final store = MemoryStore(
          time,
          server: (asked) =>
              Future.delayed(s(15), () => n++ % 3 == 0 ? stored : noneThere),
        );
        final result = await Save(time, store, planOf(30)).finish();
        expect(result.stopReason, isNull);
        expect(result.fetched, 30);
      },
    );

    test(
      'S04-42 AC2: failed requests don\'t start the 60 s again: failing '
      'every 10 s, it stops on time at 60 s, before 20 fail in a row',
      () async {
        // No connection, another status or a body that isn't an image: the
        // store gives each as a failed request (S04-23).
        final time = FakeTime();
        final store = MemoryStore(
          time,
          server: (asked) => Future.delayed(s(10), () => requestFailed),
        );
        final save = Save(time, store, planOf(60));
        final result = await save.finish();
        expect(result.stopReason, ImagerySaveStop.connection);
        expect(save.endedAt, s(60));
        // 2 every 10 s for 60 s: 12, fewer than maxFailedInARow.
        expect(result.failed, 12);
        expect(store.requests, hasLength(12));
      },
    );

    test('S04-42 AC2: an answer just before the limit starts the 60 s '
        'again from that answer', () async {
      final time = FakeTime();
      final store = MemoryStore(time);
      final save = Save(time, store, planOf(60));
      await time.elapse(s(50));
      store.open.first.answer(noneThere);
      await time.settle();
      // 50 + 60 = 110: still going at 109 s.
      await time.elapseTo(s(109));
      expect(save.ended, isFalse);
      final asked = store.requests.length;
      await time.elapseTo(s(110));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(
        store.requests.where((r) => r.startedAt >= s(110)),
        isEmpty,
        reason: 'none after the limit',
      );
      expect(store.requests.length, asked);
      expect(save.endedAt, lessThanOrEqualTo(s(130)));
    });
  });

  group('S04-42 AC3: S04-24\'s other stops are unchanged', () {
    test('S04-42 AC3: a failed write stops at once with the storage '
        'reason', () async {
      final time = FakeTime();
      final store = MemoryStore(
        time,
        server: (asked) =>
            store0(asked) == 0 ? Future.delayed(s(5), () => writeFailed) : null,
      );
      final save = Save(time, store, planOf(30));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(store.requests, hasLength(2), reason: 'no request after it');
      // The other open request waits its timeout; the time limit at 60 s
      // isn't reached.
      expect(save.endedAt, s(20));
    });

    test('S04-42 AC3: 20 failed requests in a row stop with the connection '
        'reason before the time limit; any answer resets that count', () async {
      final time = FakeTime();
      final fast = MemoryStore(
        time,
        server: (asked) => Future.delayed(s(1), () => requestFailed),
      );
      final save = Save(time, fast, planOf(60));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      // 2 fail each second: the 19th and 20th both at 10 s. The worker of
      // the 19th started one more request before the 20th came, which ends
      // at 11 s (S04-24: "it stops after 20 or 21"), long before 60 s.
      expect(fast.requests, hasLength(maxFailedInARow + 1));
      expect(result.failed, maxFailedInARow + 1);
      expect(save.endedAt, s(11));

      final time2 = FakeTime();
      var n = 0;
      final reset = MemoryStore(
        time2,
        server: (asked) =>
            Future.delayed(s(1), () => n++ == 19 ? noneThere : requestFailed),
      );
      final again = await Save(time2, reset, planOf(39)).finish();
      expect(again.stopReason, isNull, reason: '19, a 404 and 19 more');
      expect(again.failed, 38);
      expect(again.fetched, 1);
    });

    test('S04-42 AC3: "Stop" asked first keeps the user\'s reason when the '
        'time limit passes later', () async {
      final time = FakeTime();
      final store = MemoryStore(time, server: hang);
      final stop = StopSignal();
      final save = Save(time, store, planOf(60), stop: stop);
      await time.elapseTo(s(50));
      stop.stop();
      // The open requests (started at 40 s) end at 60 s, when the limit
      // fires too.
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.user);
      expect(save.endedAt, s(60));
      expect(store.requests, hasLength(6));
    });

    test('S04-42 AC3: the time limit reached first keeps the connection '
        'reason when "Stop" is tapped or a write fails after it', () async {
      // The first request is answered at 1 s; the limit is reached at
      // 61 s, with one request open until 80 s.
      Future<TileSaveResult>? firstAnswered(Asked asked) =>
          asked.tile == planOf(60).tiles.tiles.first
          ? Future.delayed(s(1), () => stored)
          : null;

      final time = FakeTime();
      final stop = StopSignal();
      final store = MemoryStore(time, server: firstAnswered);
      final save = Save(time, store, planOf(60), stop: stop);
      await time.elapseTo(s(70));
      expect(save.ended, isFalse);
      stop.stop();
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(save.endedAt, s(80));

      final time2 = FakeTime();
      final store2 = MemoryStore(time2, server: firstAnswered);
      final save2 = Save(time2, store2, planOf(60));
      await time2.elapseTo(s(70));
      expect(save2.ended, isFalse);
      store2.open.single.answer(writeFailed);
      final result2 = await save2.finish();
      expect(result2.stopReason, ImagerySaveStop.connection);
      expect(save2.endedAt, s(70));
    });

    test('S04-42 AC3: a write that fails first keeps the storage reason '
        'when the time limit passes later', () async {
      final time = FakeTime();
      final store = MemoryStore(time);
      final save = Save(time, store, planOf(60));
      // At 50 s a write fails; the other request (started at 40 s) is
      // open until 60 s, when the limit is reached too.
      await time.elapseTo(s(50));
      store.open.last.answer(writeFailed);
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.storage);
      expect(save.endedAt, s(60));
    });
  });

  group('S04-42 AC4: when the 60 s run', () {
    test('S04-42 AC4: they don\'t run during the check of what is already '
        'stored; they start with the first request', () async {
      final time = FakeTime();
      // 60 tiles, each check taking 1 s: the first request starts at 60 s.
      final store = MemoryStore(time, server: hang, holdsTakes: s(1));
      final save = Save(time, store, planOf(60));
      final result = await save.finish();
      expect(store.requests.first.startedAt, s(60));
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(save.endedAt, s(120), reason: '60 s after the first request');
      expect(store.requests, hasLength(6));
    });

    test('S04-42 AC4: a save with nothing missing makes no request and '
        'never stops on time', () async {
      final time = FakeTime();
      final plan = planOf(10);
      final store = MemoryStore(time, held: plan.tiles.tiles);
      final save = Save(time, store, plan);
      await time.elapse(s(120));
      expect(save.ended, isTrue);
      final result = await save.result;
      expect(result.stopReason, isNull);
      expect(result.alreadyStored, 10);
      expect(store.requests, isEmpty);
      expect(time.silenceTimers, isEmpty, reason: 'no timer started');
    });

    test('S04-42 AC4: once a save ends, for any reason, no timer is left '
        'running', () async {
      Future<void> check(
        String name,
        Future<TileSaveResult>? Function(Asked)? server, {
        StopSignal? stop,
        Future<void> Function(FakeTime time, MemoryStore store)? during,
        ImagerySaveStop? reason,
      }) async {
        final time = FakeTime();
        final store = MemoryStore(time, server: server);
        final save = Save(time, store, planOf(12), stop: stop);
        await during?.call(time, store);
        final result = await save.finish();
        expect(result.stopReason, reason, reason: name);
        expect(time.silenceTimers, isNotEmpty, reason: name);
        expect(
          time.silenceTimers.where((t) => t.isActive),
          isEmpty,
          reason: name,
        );
        expect(time.active, isEmpty, reason: name);
      }

      await check('whole plan', (asked) => Future.delayed(s(5), () => stored));
      await check('on time', hang, reason: ImagerySaveStop.connection);
      await check(
        'storage',
        (asked) => Future.delayed(s(5), () => writeFailed),
        reason: ImagerySaveStop.storage,
      );
      final stop = StopSignal();
      await check(
        'user',
        (asked) => Future.delayed(s(5), () => stored),
        stop: stop,
        during: (time, store) async {
          await time.elapse(s(12));
          stop.stop();
        },
        reason: ImagerySaveStop.user,
      );
      final time = FakeTime();
      final store = MemoryStore(
        time,
        server: (asked) => Future.delayed(s(1), () => requestFailed),
      );
      final save = Save(time, store, planOf(40));
      final result = await save.finish();
      expect(result.stopReason, ImagerySaveStop.connection);
      expect(time.silenceTimers.where((t) => t.isActive), isEmpty);
      expect(time.active, isEmpty);
    });
  });

  group('S04-42 AC5: the map\'s view is unchanged', () {
    test('S04-42 AC5: tileRequestTimeout is still 20 s, and the store '
        'uses it', () {
      expect(tileRequestTimeout, const Duration(seconds: 20));
      final store = TileStore(
        client: MockClient((_) async => http.Response('', 404)),
        supportFolder: () async => Directory.systemTemp,
        clock: () => DateTime.utc(2026, 12, 4),
      );
      expect(store.timeout, tileRequestTimeout);
    });

    test('S04-42 AC5: the store has no time limit of its own: one request '
        'after another, each waits its whole 20 s, past 60 s', () async {
      final support = Directory.systemTemp.createTempSync('save_silence_v');
      addTearDown(() => support.deleteSync(recursive: true));
      final time = FakeTime();
      final client = MockClient((request) => Completer<http.Response>().future);
      final store = TileStore(
        client: client,
        supportFolder: () async => support,
        clock: () => DateTime.utc(2026, 12, 4, 15),
      );
      final ends = <Duration>[];
      for (var i = 0; i < 5; i++) {
        TileSaveResult? result;
        unawaited(
          time
              .run(() => store.fetchAndStore(layer, 16, 100 + i, 200))
              .then((r) => result = r),
        );
        await waitFor(() => time.active.isNotEmpty);
        await time.elapse(s(20));
        await waitFor(() => result != null);
        expect(result, requestFailed);
        ends.add(time.now);
      }
      expect(ends, [s(20), s(40), s(60), s(80), s(100)]);
    });

    test('S04-42 AC5: tile_store.dart knows nothing of the save\'s time '
        'limit', () {
      final source = File('lib/core/map/tile_store.dart').readAsStringSync();
      expect(source, isNot(contains('maxSaveSilence')));
      expect(source, isNot(contains('imagery_downloader')));
      expect(source, contains('this.timeout = tileRequestTimeout'));
    });
  });
}

/// The index of [asked] among the requests of its store's plan: 0 for the
/// plan's first tile.
int store0(Asked asked) => asked.tile.x - 100;
