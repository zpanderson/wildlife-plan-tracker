// S06-13 AC1 to AC3: a build runs design 6.8's steps and keeps the PDF
// with its `reports` and `file_states` rows (core/data/report_build_service
// .dart; RPT-1, RPT-5, D12, D51); a build that is stopped, fails or reaches
// the time limit leaves no row and no file; a second build adds a second
// row and file. The renderers are S06-13's fakes, run in the isolate
// `RenderRun` spawns, and once `pdf`'s own (S06-11).
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../support/form_discard_helpers.dart' show refuseWrites;
import '../../support/pdf_bytes.dart';
import '../../support/report_build_fakes.dart';
import 'data_test_helpers.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late Directory root;
  late Directory work;
  late TestData data;
  late LocalFileStore store;
  late Property ranch;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s06_13_');
    root = Directory(p.join(tmp.path, 'app'))..createSync();
    work = Directory(p.join(tmp.path, 'cache', 'report-builds'));
    data = TestData();
    store = LocalFileStore(() async => root);
    ranch = await data.property('Home Ranch');
  });

  tearDown(() async {
    await data.close();
    await tmp.delete(recursive: true);
  });

  ReportBuildService service({
    ReportRenderer renderer = const WritingRenderer(),
    Duration? timeLimit,
    ReportCopiesMaker? copies,
  }) => testReportBuildService(
    data.db,
    store: store,
    work: work,
    renderer: renderer,
    clock: data.stamps.clock,
    timeLimit: timeLimit ?? const Duration(minutes: 3),
    copies: copies,
  );

  Future<ReportBuildOutcome> build({
    ReportRenderer renderer = const WritingRenderer(),
    String? propertyId,
    ReportCopiesMaker? copies,
  }) => service(
    renderer: renderer,
    copies: copies,
  ).start(reportBuildRequest(propertyId ?? ranch.id)).outcome;

  Future<List<Report>> reportRows() => data.db.select(data.db.reports).get();
  Future<List<FileState>> fileStates() =>
      data.db.select(data.db.fileStates).get();

  /// Nothing was kept: no row, no file in the store or the work folder.
  Future<void> expectNothingKept() async {
    expect(await reportRows(), isEmpty);
    expect(await fileStates(), isEmpty);
    expect(filesUnder(root), isEmpty);
    expect(filesUnder(work), isEmpty);
  }

  group('S06-13 AC1: a build that succeeds', () {
    test('S06-13 AC1: one new reports row (year, plan version, app version, '
        'form revision, sections, pages, size, hash), a file_states row of '
        'kind report, and the file at reports/<propertyId>/<id>.pdf; the '
        'render ran in a spawned isolate, with the evidence sections and the '
        'report copies made before it, into a temporary file; the copies '
        'and the temporary file are gone', () async {
      final plan = await data.activePlan(ranch.id, startYear: 2025);
      final copies = FolderCopies(Directory(p.join(tmp.path, 'cache')));
      final outcome = await build(copies: copies.call);
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      final built = (outcome as ReportBuilt).report;

      final row = (await reportRows()).single;
      expect(row.id, built.id);
      expect(row.id, isUuidV4);
      expect(row.propertyId, ranch.id);
      expect(row.year, 2026);
      expect(row.planVersionId, plan.id);
      expect(row.appVersion, '0.6.0+7');
      expect(row.formRevision, '07/08');
      // O68: every report prints the form, and its sections start with
      // it; then the cover (RPT-11) and, with a plan, the summary.
      expect(jsonDecode(row.sections), ['form', 'cover', 'summary']);
      expect(row.pageCount, 9);
      expect(row.deletedAt, isNull);
      expect(row.filedOn, isNull);
      expect(row.createdBy, 'local:test-user');

      final path = 'reports/${ranch.id}/${row.id}.pdf';
      expect(filesUnder(root), [path]);
      final bytes = File(p.join(root.path, path)).readAsBytesSync();
      expect(row.sizeBytes, bytes.length);
      expect(row.contentHash, sha256.convert(bytes).toString());
      expect(outcome.pageCount, 9);
      expect(outcome.sizeBytes, bytes.length);

      // Rendered by the spawned isolate, into a temporary file in the work
      // folder named by the new id, which is gone.
      final lines = utf8.decode(bytes).split('\n');
      expect(lines[0], '%PDF-1.7');
      expect(lines[1], 'report render');
      expect(lines[2], p.join(work.path, '${row.id}.pdf'));
      expect(lines[3], '9');
      expect(lines[4], '2026 Wildlife Management Annual Report - Home Ranch');
      expect(lines[5], 'form,cover,summary');
      // The copy was there while the render ran, and is gone with its
      // folder.
      final copy = p.join(copies.folders.single.path, 'photo_p1.jpg');
      expect(lines[6], '$copy true');
      expect(copies.folders.single.existsSync(), isFalse);
      expect(filesUnder(work), isEmpty);

      final state = (await fileStates()).single;
      expect(state.fileId, row.id);
      expect(state.kind, 'report');
      expect(state.hasOriginal, isTrue);
      expect(state.hasDisplay, isFalse);
      expect(state.uploadState, 'queued');
      expect(state.createdAt, row.createdAt);
    });

    test('S06-13 AC1: with no plan in effect for the year, the row\'s plan '
        'version is null', () async {
      await build();
      expect((await reportRows()).single.planVersionId, isNull);
    });

    test('S06-13 AC1: the two rows are written in one transaction: when the '
        "file_states row can't be written, there is no reports row and the "
        'file is gone', () async {
      await refuseWrites(data.db, 'file_states');
      final outcome = await build();
      expect(outcome, isA<ReportBuildFailed>());
      expect((outcome as ReportBuildFailed).timedOut, isFalse);
      await expectNothingKept();
    });

    test("S06-13 AC1: pdf's renderer builds the whole package: the form's "
        '9 pages, then the cover and the summary, in a PDF whose pages, size '
        'and hash are the row\'s', () async {
      await data.activePlan(ranch.id, startYear: 2025);
      final outcome = await build(renderer: const PdfReportRenderer());
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      final row = (await reportRows()).single;
      final bytes = File(p.join(root.path, 'reports/${ranch.id}/${row.id}.pdf'))
          .readAsBytesSync();
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      expect(jsonDecode(row.sections), ['form', 'cover', 'summary']);
      expect(row.pageCount, greaterThan(9));
      expect(row.pageCount, PdfBytes(bytes).pageObjects);
      expect(row.sizeBytes, bytes.length);
      expect(row.contentHash, sha256.convert(bytes).toString());
      expect(filesUnder(work), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));
  });

  group('S06-13 AC2: a build that is stopped, fails or times out', () {
    test('S06-13 AC2: the report copies made for a build are gone however '
        'it ends: stopped, failed, timed out', () async {
      final copies = FolderCopies(Directory(p.join(tmp.path, 'cache')));
      final stopped = service(
        renderer: const WaitingRenderer(),
        copies: copies.call,
      ).start(reportBuildRequest(ranch.id));
      for (var i = 0; i < 500 && filesUnder(work).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      stopped.stop();
      expect(await stopped.outcome, isA<ReportBuildStopped>());
      expect(
        await build(renderer: const ThrowingRenderer(), copies: copies.call),
        isA<ReportBuildFailed>(),
      );
      final timedOut = await service(
        renderer: const WaitingRenderer(),
        timeLimit: const Duration(milliseconds: 500),
        copies: copies.call,
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect((timedOut as ReportBuildFailed).timedOut, isTrue);
      expect(copies.folders, hasLength(3));
      for (final folder in copies.folders) {
        expect(folder.existsSync(), isFalse, reason: folder.path);
      }
      await expectNothingKept();
    });

    test('S06-13 AC2: "Stop" while the render runs: stopped, no row, no '
        'file, the temporary one included', () async {
      final running = service(renderer: const WaitingRenderer())
          .start(reportBuildRequest(ranch.id));
      for (var i = 0; i < 500 && filesUnder(work).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(filesUnder(work), hasLength(1), reason: 'the render started');
      running
        ..stop()
        ..stop();
      expect(await running.outcome, isA<ReportBuildStopped>());
      await expectNothingKept();
    });

    test('S06-13 AC2: "Stop" before the render starts: stopped, and nothing '
        'is rendered or kept', () async {
      final running = service().start(reportBuildRequest(ranch.id));
      running.stop();
      expect(await running.outcome, isA<ReportBuildStopped>());
      await expectNothingKept();
    });

    test('S06-13 AC2: a renderer that fails: failed (not timed out), no '
        'row, no file', () async {
      final outcome = await build(renderer: const ThrowingRenderer());
      expect(outcome, isA<ReportBuildFailed>());
      expect((outcome as ReportBuildFailed).timedOut, isFalse);
      await expectNothingKept();
    });

    test('S06-13 AC2: the time limit: failed and timed out, no row, no '
        'file', () async {
      final outcome = await service(
        renderer: const WaitingRenderer(),
        timeLimit: const Duration(milliseconds: 500),
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuildFailed>());
      expect((outcome as ReportBuildFailed).timedOut, isTrue);
      await expectNothingKept();
    });

    test("S06-13 AC2: a property that doesn't exist, or a reports row that "
        "can't be written: failed, no row, no file", () async {
      final missing = await build(
        propertyId: '00000000-0000-4000-8000-000000000000',
      );
      expect(missing, isA<ReportBuildFailed>());
      await expectNothingKept();

      await refuseWrites(data.db, 'reports');
      expect(await build(), isA<ReportBuildFailed>());
      await expectNothingKept();
    });
  });

  group('S06-13 AC3: a second build of the same year', () {
    test('S06-13 AC3: a second row and file are added; the first row and '
        'file are unchanged', () async {
      final first = (await build() as ReportBuilt).report;
      final firstRow = (await reportRows()).single;
      final firstPath = 'reports/${ranch.id}/${first.id}.pdf';
      final firstBytes = File(p.join(root.path, firstPath)).readAsBytesSync();

      data.stamps.advance(const Duration(minutes: 5));
      final second = (await build() as ReportBuilt).report;
      expect(second.id, isNot(first.id));
      final rows = {for (final r in await reportRows()) r.id: r};
      expect(rows, hasLength(2));
      expect(rows[first.id], firstRow);
      expect(
        filesUnder(root),
        unorderedEquals([firstPath, 'reports/${ranch.id}/${second.id}.pdf']),
      );
      expect(File(p.join(root.path, firstPath)).readAsBytesSync(), firstBytes);
      expect(await fileStates(), hasLength(2));
      // The list shows the newer first.
      final listed = await ReportRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      ).getYear(ranch.id, 2026);
      expect(listed.map((r) => r.id), [second.id, first.id]);
    });
  });
}

/// What a failed build said, for a failure's message.
String? _why(ReportBuildOutcome outcome) =>
    outcome is ReportBuildFailed ? '${outcome.error}' : null;
