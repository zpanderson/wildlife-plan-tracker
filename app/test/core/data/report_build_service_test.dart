// S06-13 AC1 to AC3: a build runs design 6.8's steps and keeps the PDF
// with its `reports` and `file_states` rows (core/data/report_build_service
// .dart; RPT-1, RPT-5, D12, D51); a build that is stopped, fails or reaches
// the time limit leaves no row and no file; a second build adds a second
// row and file. The renderers are S06-13's fakes, run in the isolate
// `RenderRun` spawns, and once `pdf`'s own (S06-11).
//
// S06-23: "Stop" is read before each photo copy, so a build stopped while
// the copies are made ends once the copy in progress does.
//
// S06-24: putting the attached PDFs' pages in is told to stop by "Stop" and
// by the time limit, and leaves no file either way.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/report_photo_copies.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart' show newId;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart'
    show TileId;
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_advice.dart'
    show mailSizeLimitBytes;
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/map/map_page_imagery.dart';
import 'package:wildlife_plan_tracker/core/platform/display_copy_maker.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/render_isolate.dart'
    show renderTimeLimit;
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../support/census_helpers.dart';
import '../../support/form_discard_helpers.dart' show refuseWrites;
import '../../support/forms/form_fonts.dart';
import '../../support/pdf_bytes.dart';
import '../../support/pdf_page_fakes.dart';
import '../../support/report_build_fakes.dart';
import '../../support/report_copy_fakes.dart';
import '../../support/report_fixtures.dart';
import '../../support/report_map_fixtures.dart';
import '../../support/test_app.dart' show diskReferences, diskSpeciesCatalog;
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
    PdfPages? pdfPages,
    MapTilesGetter? mapTiles,
  }) => testReportBuildService(
    data.db,
    store: store,
    work: work,
    renderer: renderer,
    clock: data.stamps.clock,
    timeLimit: timeLimit ?? const Duration(minutes: 3),
    copies: copies,
    mapTiles: mapTiles,
    attachedPdfs: pdfPages == null
        ? null
        : ReportAttachedPdfs(store: store, pages: pdfPages),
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

  /// An entry of Feb 3, 2026 with a PDF receipt this phone holds (its
  /// `file_states` row and its file in the store, at the place its ids
  /// make); the document's id.
  Future<String> entryWithPdf() async {
    final entry = await data.entries.add(
      EntryFields(
        propertyId: ranch.id,
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2026, 2, 3),
        description: 'Cleared a trail',
      ),
    );
    final document = await data.writer.insert(
      data.db.documents,
      DocumentsCompanion(
        propertyId: Value(ranch.id),
        logEntryId: Value(entry.id),
        kind: const Value(DocumentKind.receipt),
        fileName: const Value('receipt.pdf'),
        localPath: const Value('documents/somewhere-else.pdf'),
      ),
      data.stamps.stamp,
    );
    await data.db.customStatement(
      'INSERT INTO file_states (id, created_at, created_by, updated_at, '
      'updated_by, file_id, kind, has_original) VALUES (?, ?, ?, ?, ?, ?, '
      '?, 1)',
      [
        newId(),
        '2026-03-14T10:30:15.123Z',
        'user-1',
        '2026-03-14T10:30:15.123Z',
        'user-1',
        document.id,
        'document',
      ],
    );
    final key = FileKey(
      kind: FileKind.document,
      propertyId: ranch.id,
      rowId: document.id,
      extension: 'pdf',
    );
    File(p.join(root.path, key.relativePath))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('%PDF-1.7\n');
    return document.id;
  }

  group('S06-15: attached PDFs as pages in the build', () {
    /// [pdf]'s pages' words, each run of white space one space.
    String words(PdfBytes pdf) =>
        pdf.pageTexts.join(' ').replaceAll(RegExp(r'\s+'), ' ');

    /// The kept file of the only reports row, read.
    Future<(Report, PdfBytes)> kept() async {
      final row = (await reportRows()).single;
      final bytes = File(p.join(root.path, 'reports/${ranch.id}/${row.id}.pdf'))
          .readAsBytesSync();
      expect(row.sizeBytes, bytes.length);
      expect(row.contentHash, sha256.convert(bytes).toString());
      return (row, PdfBytes(bytes));
    }

    test('S06-15 AC1: the PDF\'s pages are counted before the render, from '
        'the place its ids make (AC3), and the render leaves them after the '
        'documents list; they are put in, and the row counts them', () async {
      final documentId = await entryWithPdf();
      final none = await service(
        renderer: const PdfReportRenderer(),
        pdfPages: const NoPdfPages(),
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(none, isA<ReportBuilt>(), reason: _why(none));
      final (plainRow, plain) = await kept();
      expect(words(plain), contains('Sent separately'));
      await data.db.delete(data.db.reports).go();
      await data.db.customStatement(
        "DELETE FROM file_states WHERE kind = 'report'",
      );

      final pages = FakePdfPages(
        counts: {'$documentId.pdf': const PdfPagesCounted(4)},
      );
      final outcome = await service(
        renderer: const PdfReportRenderer(),
        pdfPages: pages,
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      final (row, pdf) = await kept();
      final place = p.join(root.path, 'documents/${ranch.id}/$documentId.pdf');
      expect(pages.counted, [place]);
      expect(row.pageCount, plainRow.pageCount + 4);
      expect(row.pageCount, pdf.pageObjects);
      expect(jsonDecode(row.sections), jsonDecode(plainRow.sections));
      final asked = pages.inserts.single;
      expect(asked.source, p.join(work.path, '${row.id}.pdf'));
      expect(asked.target, p.join(work.path, '${row.id}.pages.pdf'));
      expect(asked.inserts, [
        PdfPagesInsert(
          place,
          AttachedPagesPlace(
            documentId: documentId,
            firstPage: plainRow.pageCount + 1,
            pageCount: 4,
          ),
        ),
      ]);
      // The list doesn't say "Sent separately" for it; its pages are last.
      expect(words(pdf), isNot(contains('Sent separately')));
      expect(
        [
          for (final page in pdf.pages.skip(plainRow.pageCount))
            pdf.pageText(page),
        ],
        ['', '', '', ''],
      );
      expect(filesUnder(work), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('S06-15 AC2, AC3 (F7): when the pages can\'t be put in, the file is '
        'rendered again with the PDF listed as "Sent separately", and the '
        'build is kept; a PDF that can\'t be counted never reaches the '
        'render', () async {
      final documentId = await entryWithPdf();
      final pages = FakePdfPages(
        counts: {'$documentId.pdf': const PdfPagesCounted(2)},
      )..insertSucceeds = false;
      final outcome = await service(
        renderer: const PdfReportRenderer(),
        pdfPages: pages,
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      final (row, pdf) = await kept();
      expect(pages.inserts, hasLength(1));
      expect(words(pdf), contains('Sent separately'));
      expect(row.pageCount, pdf.pageObjects);
      expect([
        for (final page in pdf.pages) pdf.pageText(page),
      ], isNot(contains('')));
      expect(filesUnder(work), isEmpty);

      // A password: listed, no insert asked for, and the build kept.
      await data.db.delete(data.db.reports).go();
      final locked = FakePdfPages(
        counts: {
          '$documentId.pdf': const PdfPagesNotRead(PdfNotReadReason.password),
        },
      );
      final second = await service(
        renderer: const PdfReportRenderer(),
        pdfPages: locked,
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(second, isA<ReportBuilt>(), reason: _why(second));
      expect(locked.inserts, isEmpty);
      final (_, lockedPdf) = await kept();
      expect(words(lockedPdf), contains('Sent separately'));
    }, timeout: const Timeout(Duration(minutes: 3)));
  });

  group('S06-24: an insert of attached PDFs\' pages that is told to stop', () {
    /// No `reports` or report `file_states` row, no file under the store's
    /// `reports/` and none in the work folder (the attached PDF stays in
    /// the store's `documents/`).
    Future<void> expectNoReportKept() async {
      expect(await reportRows(), isEmpty);
      expect([
        for (final state in await fileStates())
          if (state.kind == 'report') state,
      ], isEmpty);
      expect(filesUnder(Directory(p.join(root.path, 'reports'))), isEmpty);
      expect(filesUnder(work), isEmpty);
    }

    test('S06-24 AC2: an insert that writes its target only after the time '
        'limit has passed is told to stop, leaves no <id>.pages.pdf once it '
        'ends, and the build is rendered again with the PDF listed "Sent '
        'separately" (F7)', () async {
      final documentId = await entryWithPdf();
      final pages = FakePdfPages(
        counts: {'$documentId.pdf': const PdfPagesCounted(2)},
      )..writesLateAfter = const Duration(seconds: 4);
      final outcome = await service(
        renderer: const _PlacingRenderer(),
        pdfPages: pages,
        timeLimit: const Duration(seconds: 3),
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      expect(pages.writtenLate, isEmpty, reason: 'kept before the write');
      final row = (await reportRows()).single;
      final kept = File(p.join(root.path, 'reports/${ranch.id}/${row.id}.pdf'))
          .readAsStringSync();
      // Rendered twice: with the PDF's pages left for it, then without.
      expect(kept, contains('attached: none'));
      expect(pages.inserts, hasLength(1));
      final target = pages.inserts.single.target;
      expect(target, p.join(work.path, '${row.id}.pages.pdf'));

      await pages.lastInsertEnded;
      expect(pages.writtenLate, [target]);
      expect(pages.stoppedReads, [false, true]);
      for (var i = 0; i < 500 && File(target).existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(filesUnder(work), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 1)));

    test('S06-24 AC3: "Stop" while the attached PDFs\' pages are being put '
        'in: the insert ends at its next check, and the build ends stopped '
        'with no file in the work folder or the store and no row', () async {
      final documentId = await entryWithPdf();
      final pages = FakePdfPages(
        counts: {'$documentId.pdf': const PdfPagesCounted(2)},
      )..runsUntilStopped = true;
      final build = service(
        renderer: const _PlacingRenderer(),
        pdfPages: pages,
      ).start(reportBuildRequest(ranch.id));
      for (var i = 0; i < 1000 && pages.stoppedReads.length < 3; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(pages.stoppedReads, hasLength(greaterThanOrEqualTo(3)));
      expect(pages.stoppedReads, everyElement(isFalse));
      build.stop();
      final outcome = await build.outcome.timeout(const Duration(seconds: 10));
      expect(outcome, isA<ReportBuildStopped>(), reason: _why(outcome));
      await pages.lastInsertEnded;
      // It ended at the check after "Stop", which read true.
      expect(pages.stoppedReads.last, isTrue);
      expect(pages.stoppedReads.where((read) => read == true), hasLength(1));
      expect(pages.inserts, hasLength(1));
      await expectNoReportKept();
    }, timeout: const Timeout(Duration(minutes: 1)));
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

    test('D07-7: a renderer that fails: the failure names the render step, '
        "the renderer's error and its stack trace", () async {
      final outcome =
          await build(renderer: const ThrowingRenderer()) as ReportBuildFailed;
      expect(outcome.step, ReportBuildStep.render);
      expect('${outcome.error}', contains('The fake renderer failed'));
      expect(outcome.stackTrace, contains('report_build_fakes.dart'));
    });

    test('D07-7: a step before the render that throws (the copies): the '
        'failure names that step, the error and its stack trace; no row, '
        'no file', () async {
      Future<ReportCopies> failing(
        YearReport report, {
        required String propertyId,
        bool Function()? stopped,
      }) async => throw const FileSystemException('No cache folder');
      final outcome = await build(copies: failing) as ReportBuildFailed;
      expect(outcome.timedOut, isFalse);
      expect(outcome.step, ReportBuildStep.copies);
      expect(outcome.error, isA<FileSystemException>());
      expect(outcome.stackTrace, isNotEmpty);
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

  group('S06-23: "Stop" between photo copies', () {
    late Directory cache;
    late String marker;
    late List<ReportPhoto> photos;

    setUp(() {
      cache = Directory(p.join(tmp.path, 'cache'));
      marker = p.join(tmp.path, 'rendered');
      // 60 photos of one entry, each with its display copy in the store.
      photos = [
        for (var n = 1; n <= 60; n++)
          ReportPhoto(
            id: '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}',
            entryId: 'e1',
            position: n,
            origin: PhotoOrigin.camera,
            mimeType: 'image/jpeg',
            includeInReport: true,
            addedOn: DateTime.utc(2026, 2, 3),
            isOnPhone: true,
          ),
      ];
      for (final photo in photos) {
        final key = FileKey(
          kind: FileKind.photoDisplay,
          propertyId: ranch.id,
          rowId: photo.id,
          extension: 'jpg',
        );
        File(p.join(root.path, key.relativePath))
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(headerJpeg(2048, 1536, payload: 64));
      }
    });

    /// The app's copies maker with [maker], over the cache folder, making
    /// the copies of a year with the 60 photos (the build's own year has
    /// none in the database), with the build's "Stop" passed on.
    ReportCopiesMaker sixtyPhotos(DisplayCopyMaker maker) {
      final brush = planPractice('brush', Activity.habitatControl);
      final year = reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        photos: photos,
      );
      final copies = ReportPhotoCopies(
        store: store,
        copyMaker: maker,
        sizes: HeaderSizeReader(),
        cacheFolder: () async => cache,
      );
      return (report, {required propertyId, stopped}) =>
          copies.make(year, propertyId: propertyId, stopped: stopped);
    }

    /// The build folders under the cache's `report_copies`.
    List<String> copyFolders() {
      final dir = Directory(p.join(cache.path, 'report_copies'));
      if (!dir.existsSync()) return const [];
      return [for (final e in dir.listSync()) p.basename(e.path)];
    }

    test('S06-23 AC1: a build making the copies of a year with 60 photos, '
        '"Stop" tapped after the third copy has started: no copy is started '
        'after the one in progress, the build ends stopped ("Stopped. No PDF '
        'was saved.") once that copy ends, no render, no row, and the '
        'copies\' folder is gone (S06-13 AC2)', () async {
      final held = HeldCopyMaker(holdAt: 3);
      final running = service(
        renderer: _MarkingRenderer(marker),
        copies: sixtyPhotos(held),
      ).start(reportBuildRequest(ranch.id));
      await held.holding;
      expect(copyFolders(), hasLength(1));
      running.stop();
      var ended = false;
      unawaited(running.outcome.then((_) => ended = true));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(ended, isFalse, reason: 'the copy in progress ends first');

      held.release();
      expect(await running.outcome, isA<ReportBuildStopped>());
      expect(held.started.map(p.basename), [
        for (final photo in photos.take(3)) 'photo_${photo.id}.jpg',
      ]);
      expect(File(marker).existsSync(), isFalse, reason: 'never rendered');
      expect(copyFolders(), isEmpty);
      expect(await reportRows(), isEmpty);
      expect(await fileStates(), isEmpty);
      expect(filesUnder(root).where((f) => f.startsWith('reports/')), isEmpty);
      expect(filesUnder(work), isEmpty);
    });

    test('S06-23 AC2: a build that isn\'t stopped makes every copy, the same '
        'files in the same order (S06-12 AC5, AC6), renders with them and '
        'keeps the PDF; the copies\' folder is gone after', () async {
      final maker = HeldCopyMaker();
      final outcome = await service(
        renderer: _MarkingRenderer(marker),
        copies: sixtyPhotos(maker),
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      expect(maker.started.map(p.basename), [
        for (final photo in photos) 'photo_${photo.id}.jpg',
        for (final photo in photos) 'thumbnail_${photo.id}.jpg',
      ]);
      // The render had all 120 copies, each there while it ran.
      final row = (await reportRows()).single;
      final kept = File(p.join(root.path, 'reports/${ranch.id}/${row.id}.pdf'))
          .readAsStringSync();
      final images = const LineSplitter().convert(kept)[6].split(';');
      expect(images, hasLength(120));
      expect(images.every((copy) => copy.endsWith(' true')), isTrue);
      expect(File(marker).existsSync(), isTrue);
      expect(copyFolders(), isEmpty);
    });
  });

  group('S07-13 AC11: a year with 50 harvest records and a photo each', () {
    test("S07-13 AC11: pdf's renderer builds the package with the Census "
        'section within the build\'s time limit; its time and size are '
        'printed for the handoff', () async {
      final census = CensusData(data.db);
      final photos = PhotoRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      for (var i = 0; i < 50; i++) {
        final record = await census.census.add(
          EntryFields(
            propertyId: ranch.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
            description: 'Harvest record',
            performedBy: 'Hunter ${i + 1}',
            notes: 'Taken at Stand ${i % 7 + 1}.',
          ),
          HarvestFields(
            speciesKey: i.isEven ? 'white_tailed_deer' : 'feral_hog',
            sex: i % 3 == 0 ? HarvestSexes.female : HarvestSexes.male,
            ageYears: 3.5,
            weightLb: 142,
            measurements: const {
              HarvestMeasureKeys.pointsLeft: 4,
              HarvestMeasureKeys.pointsRight: 4,
              HarvestMeasureKeys.insideSpreadIn: 16.25,
            },
          ),
        );
        final rows = await photos.addAll([
          PreparedPhoto(
            id: newId(),
            propertyId: ranch.id,
            origin: PhotoOrigin.camera,
            fileName: 'IMG_$i.jpg',
            type: PhotoType.jpeg,
            sizeBytes: 3000000,
            contentHash: i.toRadixString(16).padLeft(64, 'b'),
            size: PixelSize(4032, 3024),
            displaySizeBytes: 600000,
            galleryCopy: GalleryCopyState.saved,
          ),
        ], entryId: record.entry.id);
        final key = FileKey(
          kind: FileKind.photoDisplay,
          propertyId: ranch.id,
          rowId: rows.single.id,
          extension: 'jpg',
        );
        File(p.join(root.path, key.relativePath))
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(headerJpeg(2048, 1536, payload: 600000));
      }
      // Report copies of about 250 KB (design's estimate) and thumbnails.
      final copies = ReportPhotoCopies(
        store: store,
        copyMaker: HeaderJpegCopyMaker(bytesFor: (long) => long * 200),
        sizes: HeaderSizeReader(),
        cacheFolder: () async => Directory(p.join(tmp.path, 'cache')),
      ).make;
      final clock = Stopwatch()..start();
      final outcome =
          await service(
                renderer: const PdfReportRenderer(),
                copies: copies,
                timeLimit: renderTimeLimit,
              )
              .start(
                ReportBuildRequest(
                  propertyId: ranch.id,
                  year: 2026,
                  form: bundledForm(),
                  fonts: bundledFormFonts(),
                  today: DateTime.utc(2026, 3, 14),
                  species: diskSpeciesCatalog(),
                  references: diskReferences(),
                ),
              )
              .outcome;
      clock.stop();
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      final row = (await reportRows()).single;
      expect(jsonDecode(row.sections), [
        'form',
        'cover',
        'work',
        'census',
        'photos',
      ]);
      // ignore: avoid_print
      print(
        'S07-13 AC11: 50 harvest records with a photo each: built in '
        '${clock.elapsedMilliseconds} ms, ${row.pageCount} pages, '
        '${row.sizeBytes} bytes',
      );
      expect(clock.elapsed, lessThan(renderTimeLimit));
      expect(row.sizeBytes, lessThan(mailSizeLimitBytes));
      expect(filesUnder(work), isEmpty);
    }, timeout: const Timeout(Duration(minutes: 4)));
  });

  group("S13-3: the map page's tiles", () {
    /// The JPEG pictures of the one built file.
    Future<List<Uint8List>> jpegsBuilt(MapTilesGetter? mapTiles) async {
      final outcome = await service(
        renderer: const PdfReportRenderer(),
        mapTiles: mapTiles,
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuilt>(), reason: _why(outcome));
      final pdf = PdfBytes(
        File(p.join(root.path, filesUnder(root).single)).readAsBytesSync(),
      );
      return [
        for (final image in pdf.images.values)
          if (image.head.contains('/DCTDecode')) image.data!,
      ];
    }

    MapPageTiles tilesOf(ReportMap map) {
      final bytes = <TileId, Uint8List>{
        for (final (i, tile) in ranchImagery().tilesFor(map).indexed)
          tile: headerJpeg(256, 256, payload: 64, seed: i + 1),
      };
      return MapPageTiles(ranchImagery(bytes.keys), bytes);
    }

    test('S13-3: they are got before the render and are in the PDF', () async {
      await data.properties.setBoundary(ranch.id, ranchBoundary);
      ReportMap? asked;
      final jpegs = await jpegsBuilt((map, {stopped}) async {
        asked = map;
        return tilesOf(map);
      });
      expect(asked!.boundary, isNotNull);
      expect(jpegs, hasLength(ranchImagery().tilesFor(asked!).length));
    });

    test('S13-3: with none to be had, the report is built all the '
        'same', () async {
      await data.properties.setBoundary(ranch.id, ranchBoundary);
      expect(await jpegsBuilt((_, {stopped}) async => null), isEmpty);
    });

    test('S13-3: a year with nothing on the map asks for none', () async {
      var asked = 0;
      await jpegsBuilt((_, {stopped}) async {
        asked++;
        return null;
      });
      expect(asked, 0);
    });

    test('S13-3: "Stop" while they are got ends the build: they are told, '
        'and nothing is kept', () async {
      await data.properties.setBoundary(ranch.id, ranchBoundary);
      final asked = Completer<void>();
      final running = service(
        mapTiles: (map, {stopped}) async {
          asked.complete();
          await stopped;
          return null;
        },
      ).start(reportBuildRequest(ranch.id));
      await asked.future;
      running.stop();
      expect(
        await running.outcome.timeout(const Duration(seconds: 10)),
        isA<ReportBuildStopped>(),
      );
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

/// A renderer that marks, at [marker], that a render started, then writes
/// as [WritingRenderer] does.
final class _MarkingRenderer implements ReportRenderer {
  const _MarkingRenderer(this.marker);

  final String marker;

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    File(marker).writeAsStringSync('rendered');
    return const WritingRenderer().render(job, path);
  }
}

/// Writes a small file, as [WritingRenderer] does, saying which attached
/// PDFs' pages it left places for ("attached: none" without), and leaves
/// those places right after the form's pages (S06-24's builds: fast, so a
/// time limit of seconds is the insert's).
final class _PlacingRenderer implements ReportRenderer {
  const _PlacingRenderer();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    final blocks = [...?job.sections?.attachedPages];
    final places = <AttachedPagesPlace>[];
    var next = job.form.pageCount + 1;
    for (final block in blocks) {
      places.add(
        AttachedPagesPlace(
          documentId: block.documentId,
          firstPage: next,
          pageCount: block.pageCount,
        ),
      );
      next += block.pageCount;
    }
    final text =
        '%PDF-1.7\nattached: '
        '${places.isEmpty ? 'none' : places.map((p) => p.documentId).join(',')}'
        '\n';
    File(path).writeAsStringSync(text);
    return RenderedReport(
      pageCount: next - 1,
      bytes: text.length,
      attached: places,
    );
  }
}

/// What a failed build said, for a failure's message.
String? _why(ReportBuildOutcome outcome) =>
    outcome is ReportBuildFailed ? '${outcome.error}' : null;
