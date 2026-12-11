// QA's tests of the year's PDF build (core/data/report_build_service.dart;
// S06-13 AC1, AC2; reports design 6.8, steps 2 to 4).
//
// QA Sprint 6 round 6 (2026-12-10): the report copies are made before the
// render and are gone after it however the build ends, with the app's own
// copies maker (`ReportPhotoCopies.make` over a cache folder), the
// renderer in the isolate `RenderRun` spawns noting what the cache held
// while it ran.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/report_photo_copies.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../support/form_discard_helpers.dart' show refuseWrites;
import '../../support/report_build_fakes.dart';
import '../../support/report_copy_fakes.dart';
import 'data_test_helpers.dart';

/// What [_NotingRenderer] does after noting the cache.
enum _Then { write, wait, fail }

/// A renderer that, in the render isolate, first writes to [notes] the
/// build folders under [cache]`/report_copies` (one name a line), then
/// writes a small PDF, waits an hour, or fails, as [then] says.
final class _NotingRenderer implements ReportRenderer {
  const _NotingRenderer(this.cache, this.notes, this.then);

  final String cache;
  final String notes;
  final _Then then;

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    final copies = Directory(p.join(cache, 'report_copies'));
    final folders = copies.existsSync()
        ? [
            for (final entity in copies.listSync())
              if (entity is Directory) p.basename(entity.path),
          ]
        : const <String>[];
    File(notes).writeAsStringSync(folders.join('\n'));
    File(path).writeAsStringSync('%PDF-1.7 QA\n');
    switch (then) {
      case _Then.write:
        return RenderedReport(pageCount: job.form.pageCount, bytes: 12);
      case _Then.wait:
        await Future<void>.delayed(const Duration(hours: 1));
        return const RenderedReport(pageCount: 1, bytes: 1);
      case _Then.fail:
        throw StateError('QA: the render failed');
    }
  }
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late Directory root;
  late Directory cache;
  late Directory work;
  late TestData data;
  late LocalFileStore store;
  late Property ranch;
  late String notes;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s06_13_r6_');
    root = Directory(p.join(tmp.path, 'app'))..createSync();
    cache = Directory(p.join(tmp.path, 'cache'))..createSync();
    work = Directory(p.join(cache.path, 'report-builds'));
    notes = p.join(tmp.path, 'notes.txt');
    data = TestData();
    store = LocalFileStore(() async => root);
    ranch = await data.property('Home Ranch');
    await data.activePlan(ranch.id, startYear: 2025);
  });

  tearDown(() async {
    await data.close();
    await tmp.delete(recursive: true);
  });

  /// The app's copies maker on the store, over the test's cache folder.
  ReportCopiesMaker appCopies() => ReportPhotoCopies(
    store: store,
    copyMaker: HeaderJpegCopyMaker(),
    sizes: HeaderSizeReader(),
    cacheFolder: () async => cache,
  ).make;

  ReportBuildService service(
    _Then then, {
    ReportCopiesMaker? copies,
    Duration timeLimit = const Duration(minutes: 3),
  }) => testReportBuildService(
    data.db,
    store: store,
    work: work,
    renderer: _NotingRenderer(cache.path, notes, then),
    clock: data.stamps.clock,
    timeLimit: timeLimit,
    copies: copies ?? appCopies(),
  );

  /// The build folders the renderer saw, or null when it never ran.
  List<String>? seen() {
    final file = File(notes);
    if (!file.existsSync()) return null;
    final text = file.readAsStringSync();
    return text.isEmpty ? const [] : text.split('\n');
  }

  /// The build folders under the cache's `report_copies` now.
  List<String> copyFolders() {
    final dir = Directory(p.join(cache.path, 'report_copies'));
    if (!dir.existsSync()) return const [];
    return [for (final e in dir.listSync()) p.basename(e.path)];
  }

  Future<void> expectNothingKept() async {
    expect(await data.db.select(data.db.reports).get(), isEmpty);
    expect(await data.db.select(data.db.fileStates).get(), isEmpty);
    expect(filesUnder(root), isEmpty);
    expect(filesUnder(work), isEmpty);
  }

  /// Waits until the renderer has noted the cache (the render runs).
  Future<void> rendering() async {
    for (var i = 0; i < 1000 && seen() == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(seen(), isNotNull, reason: 'the render started');
  }

  group('QA S06-13 AC1, AC2 (round 6): the report copies, made before the '
      'render and gone after it', () {
    test('QA S06-13 AC1 (round 6): with the app\'s copies maker, the build\'s '
        'copies folder (report_copies/build_…) is there while the render '
        'runs, and gone once the PDF is kept', () async {
      final outcome = await service(_Then.write)
          .start(reportBuildRequest(ranch.id))
          .outcome;
      expect(outcome, isA<ReportBuilt>());
      expect(seen(), hasLength(1));
      expect(seen()!.single, startsWith('build_'));
      expect(copyFolders(), isEmpty);
      expect(await data.db.select(data.db.reports).get(), hasLength(1));
      expect(filesUnder(work), isEmpty);
    });

    test('QA S06-13 AC2 (round 6): "Stop" while the render runs: the copies '
        'were there during it and are gone; nothing kept', () async {
      final build = service(_Then.wait).start(reportBuildRequest(ranch.id));
      await rendering();
      expect(copyFolders(), hasLength(1));
      build.stop();
      expect(await build.outcome, isA<ReportBuildStopped>());
      expect(seen(), hasLength(1));
      expect(copyFolders(), isEmpty);
      await expectNothingKept();
    });

    test('QA S06-13 AC2 (round 6): a render that fails, and one that reaches '
        'the time limit: the copies were there during it and are gone; '
        'nothing kept', () async {
      final failed = await service(_Then.fail)
          .start(reportBuildRequest(ranch.id))
          .outcome;
      expect((failed as ReportBuildFailed).timedOut, isFalse);
      expect(seen(), hasLength(1));
      expect(copyFolders(), isEmpty);
      await expectNothingKept();

      File(notes).deleteSync();
      final timedOut = await service(
        _Then.wait,
        timeLimit: const Duration(milliseconds: 500),
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect((timedOut as ReportBuildFailed).timedOut, isTrue);
      expect(seen(), hasLength(1));
      expect(copyFolders(), isEmpty);
      await expectNothingKept();
    });

    test('QA S06-13 AC2 (round 6): a render that succeeds but whose rows '
        "can't be written (reports, then file_states): failed, the copies "
        'gone, the moved file deleted, nothing kept', () async {
      for (final table in ['reports', 'file_states']) {
        await refuseWrites(data.db, table);
        final outcome = await service(_Then.write)
            .start(reportBuildRequest(ranch.id))
            .outcome;
        expect(outcome, isA<ReportBuildFailed>(), reason: table);
        expect(seen(), hasLength(1), reason: table);
        expect(copyFolders(), isEmpty, reason: table);
        await expectNothingKept();
        await data.db.customStatement(
          'DROP TRIGGER s04_22_refuse_insert_$table',
        );
        await data.db.customStatement(
          'DROP TRIGGER s04_22_refuse_update_$table',
        );
        File(notes).deleteSync();
      }
    });

    test('QA S06-13 AC2 (round 6): "Stop" while the copies are being made: '
        'stopped, the render never starts, the copies are gone, nothing '
        'kept', () async {
      final making = Completer<void>();
      final gate = Completer<void>();
      final real = appCopies();
      Future<ReportCopies> held(
        YearReport report, {
        required String propertyId,
        bool Function()? stopped,
      }) async {
        final made = await real(
          report,
          propertyId: propertyId,
          stopped: stopped,
        );
        making.complete();
        await gate.future;
        return made;
      }

      final build = service(
        _Then.write,
        copies: held,
      ).start(reportBuildRequest(ranch.id));
      await making.future;
      expect(copyFolders(), hasLength(1));
      build.stop();
      gate.complete();
      expect(await build.outcome, isA<ReportBuildStopped>());
      expect(seen(), isNull, reason: 'the render never ran');
      expect(copyFolders(), isEmpty);
      await expectNothingKept();
    });

    test('QA S06-13 AC2 (round 6): a copies maker that throws: failed, the '
        'render never starts, nothing kept', () async {
      Future<ReportCopies> throwing(
        YearReport report, {
        required String propertyId,
        bool Function()? stopped,
      }) async => throw const FileSystemException('QA: no cache folder');

      final outcome = await service(
        _Then.write,
        copies: throwing,
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuildFailed>());
      expect((outcome as ReportBuildFailed).timedOut, isFalse);
      expect(seen(), isNull);
      await expectNothingKept();
    });
  });
}
