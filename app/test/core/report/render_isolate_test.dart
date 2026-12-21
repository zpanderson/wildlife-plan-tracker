// S06-11 AC5: a render runs in a spawned isolate; "Stop" ends it and leaves
// no file; a time limit ends it as a failed build and leaves no file
// (core/report/render_isolate.dart; design 6.8, step 3; D53). The renderers
// here are fakes that write part of a file and then finish, wait, spin or
// throw; the `pdf` renderer's own run is in pdf/pdf_report_renderer_test.
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/report/render_isolate.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../support/forms/form_render_job.dart';

/// Writes the isolate it runs in, by name, and the job's page count.
final class _Writes implements ReportRenderer {
  const _Writes();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    final text = '${Isolate.current.debugName} ${job.form.pageCount}';
    File(path).writeAsStringSync(text);
    return RenderedReport(pageCount: job.form.pageCount, bytes: text.length);
  }
}

/// Writes part of a file, then waits an hour.
final class _Waits implements ReportRenderer {
  const _Waits();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    File(path).writeAsStringSync('%PDF-1.7 half');
    await Future<void>.delayed(const Duration(hours: 1));
    return const RenderedReport(pageCount: 1, bytes: 1);
  }
}

/// Writes part of a file, then never returns from a loop (no awaits).
final class _Spins implements ReportRenderer {
  const _Spins();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    final file = File(path).openSync(mode: FileMode.writeOnly)
      ..writeStringSync('%PDF-1.7 half')
      ..flushSync();
    var n = 0;
    while (n >= 0) {
      n = (n + 1) % 1000;
    }
    file.closeSync();
    return const RenderedReport(pageCount: 1, bytes: 1);
  }
}

/// Writes part of a file, then throws.
final class _Throws implements ReportRenderer {
  const _Throws();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    File(path).writeAsStringSync('%PDF-1.7 half');
    throw StateError('The fake renderer failed');
  }
}

/// Writes part of a file, then fails outside its own future: an error the
/// render leaves uncaught, which ends the isolate.
final class _ThrowsUncaught implements ReportRenderer {
  const _ThrowsUncaught();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    File(path).writeAsStringSync('%PDF-1.7 half');
    Timer.run(() => throw StateError('Uncaught in the render'));
    await Future<void>.delayed(const Duration(hours: 1));
    return const RenderedReport(pageCount: 1, bytes: 1);
  }
}

void main() {
  late Directory dir;
  late String path;
  final job = formRenderJob();

  setUp(() {
    dir = Directory.systemTemp.createTempSync('render_isolate_test');
    path = '${dir.path}/report.pdf';
  });

  tearDown(() => dir.deleteSync(recursive: true));

  /// Waits until the renderer has started writing.
  Future<void> fileAppears() async {
    for (var i = 0; i < 500 && !File(path).existsSync(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(File(path).existsSync(), isTrue, reason: 'the render started');
  }

  group('S06-11 AC5: the render isolate', () {
    test(
      'S06-11 AC5: a render runs in a spawned isolate, not the caller\'s, '
      'is sent the job whole, and leaves its file when it finishes',
      () async {
        final run = await RenderRun.start(const _Writes(), job, path);
        final outcome = await run.outcome;
        expect(outcome, isA<RenderDone>());
        final report = (outcome as RenderDone).report;
        expect(report.pageCount, 9);
        final written = File(path).readAsStringSync();
        expect(written, 'report render 9');
        expect(Isolate.current.debugName, isNot('report render'));
        expect(report.bytes, written.length);
        // "Stop" after the end changes nothing.
        run.stop();
        expect(File(path).existsSync(), isTrue);
      },
    );

    test('S06-11 AC5: "Stop" ends a render that is waiting, and leaves no '
        'file', () async {
      final clock = Stopwatch()..start();
      final run = await RenderRun.start(const _Waits(), job, path);
      await fileAppears();
      run
        ..stop()
        ..stop();
      expect(await run.outcome, isA<RenderStopped>());
      expect(File(path).existsSync(), isFalse);
      expect(dir.listSync(), isEmpty);
      expect(clock.elapsed, lessThan(const Duration(seconds: 30)));
    });

    test('S06-11 AC5: "Stop" ends a render busy in a loop that never '
        'yields, and leaves no file', () async {
      final run = await RenderRun.start(const _Spins(), job, path);
      await fileAppears();
      run.stop();
      expect(await run.outcome, isA<RenderStopped>());
      expect(File(path).existsSync(), isFalse);
    });

    test('S06-11 AC5: the time limit ends a render as a failed build '
        '(timed out), and leaves no file', () async {
      for (final renderer in const [_Waits(), _Spins()]) {
        final clock = Stopwatch()..start();
        final run = await RenderRun.start(
          renderer,
          job,
          path,
          timeLimit: const Duration(milliseconds: 500),
        );
        final outcome = await run.outcome;
        expect(outcome, isA<RenderFailed>(), reason: '$renderer');
        expect((outcome as RenderFailed).timedOut, isTrue);
        expect(
          clock.elapsed,
          greaterThanOrEqualTo(const Duration(milliseconds: 500)),
        );
        expect(clock.elapsed, lessThan(const Duration(seconds: 30)));
        expect(File(path).existsSync(), isFalse, reason: '$renderer');
        // "Stop" after the time limit changes nothing.
        run.stop();
        expect(await run.outcome, same(outcome));
      }
    });

    test('S06-11 AC5: a renderer that throws is a failed build, not timed '
        'out, with its error, and leaves no file', () async {
      final run = await RenderRun.start(const _Throws(), job, path);
      final outcome = await run.outcome;
      expect(outcome, isA<RenderFailed>());
      expect((outcome as RenderFailed).timedOut, isFalse);
      expect(outcome.error, contains('The fake renderer failed'));
      expect(File(path).existsSync(), isFalse);
    });

    test("D07-7: a renderer that throws gives its stack trace's text too, "
        'naming where it threw, for the screen\'s "Details"', () async {
      final run = await RenderRun.start(const _Throws(), job, path);
      final outcome = await run.outcome as RenderFailed;
      expect(outcome.error, contains('The fake renderer failed'));
      expect(outcome.stackTrace, contains('render_isolate_test.dart'));
    });

    test('D07-7: an error the renderer leaves uncaught ends the render at '
        'once as failed, not timed out, with its text and stack trace, and '
        'leaves no file', () async {
      final clock = Stopwatch()..start();
      final run = await RenderRun.start(const _ThrowsUncaught(), job, path);
      final outcome = await run.outcome;
      expect(outcome, isA<RenderFailed>());
      outcome as RenderFailed;
      expect(outcome.timedOut, isFalse);
      expect(outcome.error, contains('Uncaught in the render'));
      expect(outcome.stackTrace, contains('render_isolate_test.dart'));
      expect(clock.elapsed, lessThan(const Duration(seconds: 30)));
      expect(File(path).existsSync(), isFalse);
    });

    test('S06-11 AC5: the time limit is one constant, 3 minutes by '
        'default (Gaps 10)', () {
      expect(renderTimeLimit, const Duration(minutes: 3));
    });
  });
}
