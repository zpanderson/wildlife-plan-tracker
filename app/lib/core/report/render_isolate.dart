/// A render in a spawned isolate, with "Stop" and a time limit (S06-11
/// AC5; design 6.8, step 3; D53).
///
/// [RenderRun.start] spawns an isolate that calls the renderer. "Stop"
/// ([RenderRun.stop]) kills it, and so does the time limit; either way, and
/// when the renderer fails, the file it was writing is deleted once the
/// isolate has gone, so nothing half-written is left.
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'report_renderer.dart';

/// How long a build may render before it is stopped as failed (the
/// analyst's, Gaps 10: 3 minutes; S06-12 AC7's device check may change it).
/// Tests inject a short one.
const renderTimeLimit = Duration(minutes: 3);

/// How a render ended.
sealed class RenderOutcome {
  const RenderOutcome();
}

/// The file is written.
final class RenderDone extends RenderOutcome {
  const RenderDone(this.report);

  final RenderedReport report;
}

/// "Stop" ended it; no file is left.
final class RenderStopped extends RenderOutcome {
  const RenderStopped();
}

/// It failed, or the time limit ended it ([timedOut]); no file is left.
final class RenderFailed extends RenderOutcome {
  const RenderFailed({required this.timedOut, this.error, this.stackTrace});

  /// Whether the time limit ended it.
  final bool timedOut;

  /// What went wrong, when the renderer said: the error's text (D07-7: the
  /// screen's "Details" show it, made safe to share).
  final String? error;

  /// Where it went wrong: the stack trace's text, when there is one.
  final String? stackTrace;
}

/// One render, running in its own isolate.
final class RenderRun {
  RenderRun._(this._path, this._port);

  final String _path;

  /// Where the isolate's result and then its exit (null) arrive, in order.
  final ReceivePort _port;
  Isolate? _isolate;
  Timer? _timer;
  final _outcome = Completer<RenderOutcome>();

  /// What the isolate sent: a [RenderedReport], or an error's text and its
  /// stack trace's.
  Object? _result;

  /// Why it is being ended, once it is: stopped, or the time limit.
  RenderOutcome? _ending;

  /// Whether the isolate has gone.
  var _gone = false;

  /// Starts rendering [job] with [renderer] into [path] in a spawned
  /// isolate, ended as failed after [timeLimit].
  static Future<RenderRun> start(
    ReportRenderer renderer,
    RenderJob job,
    String path, {
    Duration timeLimit = renderTimeLimit,
  }) async {
    final port = ReceivePort();
    final run = RenderRun._(path, port);
    port.listen((message) {
      switch (message) {
        case null:
          run._exited();
        // An error the renderer left uncaught (`onError`): its text and its
        // stack trace's, as the isolate dies of it.
        case [final String? error, final String? stack]:
          run._result ??= (error ?? 'Unknown error', stack ?? '');
        default:
          run._result ??= message;
      }
    });
    try {
      run._isolate = await Isolate.spawn(
        _renderEntry,
        (port.sendPort, renderer, job, path),
        onExit: port.sendPort,
        onError: port.sendPort,
        errorsAreFatal: true,
        debugName: 'report render',
      );
    } on Object catch (e, stack) {
      port.close();
      await run._finish(
        RenderFailed(timedOut: false, error: '$e', stackTrace: '$stack'),
      );
      return run;
    }
    if (!run._gone) {
      run._timer = Timer(
        timeLimit,
        () => run._end(const RenderFailed(timedOut: true)),
      );
    }
    return run;
  }

  /// How it ended: completes once the isolate has gone and, unless it is
  /// [RenderDone], the file has been deleted.
  Future<RenderOutcome> get outcome => _outcome.future;

  /// "Stop": ends the render and leaves no file. Does nothing once it has
  /// ended.
  void stop() => _end(const RenderStopped());

  void _end(RenderOutcome why) {
    if (_ending != null || _gone) return;
    _ending = why;
    _timer?.cancel();
    _isolate?.kill(priority: Isolate.immediate);
  }

  /// The isolate has gone: its result, if it sent one, came first (one
  /// port keeps the order).
  void _exited() {
    _gone = true;
    _port.close();
    _timer?.cancel();
    final result = _result;
    unawaited(
      _finish(switch (_ending) {
        final RenderOutcome ending => ending,
        null when result is RenderedReport => RenderDone(result),
        null when result is (String, String) => RenderFailed(
          timedOut: false,
          error: result.$1,
          stackTrace: result.$2,
        ),
        null => const RenderFailed(
          timedOut: false,
          error: 'The render ended with no result',
        ),
      }),
    );
  }

  Future<void> _finish(RenderOutcome outcome) async {
    if (outcome is! RenderDone) {
      try {
        final file = File(_path);
        if (file.existsSync()) await file.delete();
      } on FileSystemException {
        // The outcome stands; the caller writes in its own temporary folder.
      }
    }
    if (!_outcome.isCompleted) _outcome.complete(outcome);
  }
}

/// The spawned isolate's entry: renders, then sends the [RenderedReport]
/// or the error's and its stack trace's text and exits at once, so nothing
/// the renderer left running keeps the isolate alive.
Future<void> _renderEntry(
  (SendPort, ReportRenderer, RenderJob, String) message,
) async {
  final (reply, renderer, job, path) = message;
  Object result;
  try {
    result = await renderer.render(job, path);
  } on Object catch (e, stack) {
    result = ('$e', '$stack');
  }
  Isolate.exit(reply, result);
}
