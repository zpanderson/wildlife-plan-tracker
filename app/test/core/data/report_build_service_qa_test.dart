// QA's tests of the year's PDF build (core/data/report_build_service.dart;
// S06-13 AC1, AC2; reports design 6.8, steps 2 to 4).
//
// QA Sprint 6 round 6 (2026-12-10): the report copies are made before the
// render and are gone after it however the build ends, with the app's own
// copies maker (`ReportPhotoCopies.make` over a cache folder), the
// renderer in the isolate `RenderRun` spawns noting what the cache held
// while it ran.
//
// QA Sprint 6 round 8 (2026-12-11): S06-15, a build with the app's own
// reader of attached PDFs, PDFium's (`PdfiumPdfPages`), from the rows to
// the kept file.
import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/report_photo_copies.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart' show newId;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import '../../support/form_discard_helpers.dart' show refuseWrites;
import '../../support/pdf_password.dart';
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

  group('QA S06-15 AC1, AC2, AC3 (round 8): a build with PDFium\'s reader, '
      'from the rows to the kept file', () {
    setUpAll(TestWidgetsFlutterBinding.ensureInitialized);

    /// An entry of Feb 3, 2026 with a document named [name] on this phone
    /// for each of [files] (its `file_states` row, and [bytes] at the place
    /// its ids make in the store); the documents' ids, in order.
    Future<List<String>> entryWith(Map<String, List<int>> files) async {
      final entry = await data.entries.add(
        EntryFields(
          propertyId: ranch.id,
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 2, 3),
          description: 'Cleared a trail',
        ),
      );
      final ids = <String>[];
      for (final MapEntry(key: name, value: bytes) in files.entries) {
        final document = await data.writer.insert(
          data.db.documents,
          DocumentsCompanion(
            propertyId: Value(ranch.id),
            logEntryId: Value(entry.id),
            kind: const Value(DocumentKind.receipt),
            fileName: Value(name),
            // Never read (D12): the file's place is made from the ids.
            localPath: const Value('documents/somewhere-else.pdf'),
          ),
          data.stamps.stamp,
        );
        await data.db.customStatement(
          'INSERT INTO file_states (id, created_at, created_by, updated_at, '
          'updated_by, file_id, kind, has_original) VALUES (?, ?, ?, ?, ?, '
          '?, ?, 1)',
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
          ..writeAsBytesSync(bytes);
        ids.add(document.id);
      }
      return ids;
    }

    Future<ReportBuildOutcome> buildWith(PdfPages pages) =>
        testReportBuildService(
          data.db,
          store: store,
          work: work,
          renderer: const PdfReportRenderer(),
          clock: data.stamps.clock,
          timeLimit: const Duration(minutes: 3),
          attachedPdfs: ReportAttachedPdfs(store: store, pages: pages),
        ).start(reportBuildRequest(ranch.id)).outcome;

    /// The only reports row and its kept file's path.
    Future<(Report, String)> kept() async {
      final row = (await data.db.select(data.db.reports).get()).single;
      final path = p.join(root.path, 'reports/${ranch.id}/${row.id}.pdf');
      final bytes = File(path).readAsBytesSync();
      expect(row.sizeBytes, bytes.length);
      expect(row.contentHash, sha256.convert(bytes).toString());
      return (row, path);
    }

    /// Each page's text, white space runs as one space.
    Future<List<String>> textsOf(engine.PdfDocument pdf) async => [
      for (final page in pdf.pages)
        ((await page.loadSearchText(ensureLoaded: true)) ?? '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim(),
    ];

    test(
      'QA S06-15 AC1, AC2, AC3 (round 8): a 3-page PDF, a locked PDF and '
      'a cut PDF: the 3 pages follow the documents list unchanged and are '
      'counted by the row and "Page n of N"; the other two are listed '
      '"Sent separately"; the build is kept and leaves no work file',
      () async {
        final receipt = pw.Document();
        for (var k = 1; k <= 3; k++) {
          receipt.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a5,
              build: (_) => pw.Text('Receipt page $k'),
            ),
          );
        }
        final whole = await receipt.save();
        await entryWith({
          'receipt.pdf': whole,
          'locked.pdf': passwordPdf(),
          'cut.pdf': whole.sublist(0, whole.length ~/ 2),
        });

        final plain = await buildWith(const NoPdfPages());
        expect(plain, isA<ReportBuilt>());
        final (plainRow, _) = await kept();
        await data.db.delete(data.db.reports).go();
        await data.db.customStatement(
          "DELETE FROM file_states WHERE kind = 'report'",
        );

        final cache = Directory(p.join(tmp.path, 'pdfium'))..createSync();
        final outcome = await buildWith(
          PdfiumPdfPages(cacheFolder: () async => cache),
        );
        expect(outcome, isA<ReportBuilt>());
        final (row, path) = await kept();
        expect(row.pageCount, plainRow.pageCount + 3);
        final pdf = await engine.PdfDocument.openFile(path);
        addTearDown(pdf.dispose);
        expect(pdf.pages, hasLength(row.pageCount));
        final texts = await textsOf(pdf);
        final n = row.pageCount;
        expect(texts.sublist(n - 3), [
          'Receipt page 1',
          'Receipt page 2',
          'Receipt page 3',
        ]);
        for (final page in pdf.pages.sublist(n - 3)) {
          expect(page.width, closeTo(PdfPageFormat.a5.width, 0.01));
        }
        // The documents list, on the page before them: the receipt without
        // "Sent separately", the locked and the cut PDFs with it; its footer
        // counts the attached pages.
        final list = texts[n - 4];
        expect(list, contains('Supporting documents'));
        expect(list, contains('Page ${n - 3} of $n'));
        String line(String name) {
          final at = list.indexOf(name);
          expect(at, isNonNegative, reason: name);
          final next = list.indexOf('.pdf', at + name.length);
          return list.substring(at, next < 0 ? list.length : next);
        }

        expect(line('receipt.pdf'), isNot(contains('Sent separately')));
        expect(line('locked.pdf'), contains('Sent separately'));
        expect(line('cut.pdf'), contains('Sent separately'));
        // Every page of the app's has its footer's count of N.
        for (var k = 9; k < n - 3; k++) {
          expect(
            texts[k],
            contains('Page ${k + 1} of $n'),
            reason: 'page ${k + 1}',
          );
        }
        expect(filesUnder(work), isEmpty);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  // QA Sprint 6 round 9 (2026-12-11): S06-23 AC1 and AC2 with the year's
  // 60 photos as rows in the database (three entries of 20, the most an
  // entry takes), read by the build's own `buildYearReport` and handed by
  // the service to the app's `ReportPhotoCopies.make`. The developer's
  // tests hand `make` a `YearReport` of their own; these close the step
  // from the rows to the copies.
  group('QA S06-23 AC1, AC2 (round 9): 60 photos stored on the year\'s '
      'entries', () {
    /// Stores 60 camera JPEGs on three entries of 2026 (20 each), each with
    /// its display copy in the store; the photos' ids, in the entries'
    /// order and each entry's positions.
    Future<List<String>> sixtyPhotos() async {
      final photos = PhotoRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      final ids = <String>[];
      for (var e = 0; e < 3; e++) {
        final entry = await data.entries.add(
          EntryFields(
            propertyId: ranch.id,
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 2, 3 + e),
            description: 'Cleared trail ${e + 1}',
          ),
        );
        final prepared = [
          for (var n = 0; n < 20; n++)
            PreparedPhoto(
              id: newId(),
              propertyId: ranch.id,
              origin: PhotoOrigin.camera,
              fileName: 'IMG_${e * 20 + n + 1}.jpg',
              type: PhotoType.jpeg,
              sizeBytes: 3000000,
              contentHash: (e * 20 + n).toRadixString(16).padLeft(64, 'a'),
              size: PixelSize(2048, 1536),
              displaySizeBytes: 64,
              galleryCopy: GalleryCopyState.saved,
            ),
        ];
        final rows = await photos.addAll(prepared, entryId: entry.id);
        for (final row in rows) {
          final key = FileKey(
            kind: FileKind.photoDisplay,
            propertyId: ranch.id,
            rowId: row.id,
            extension: 'jpg',
          );
          File(p.join(root.path, key.relativePath))
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(headerJpeg(2048, 1536, payload: 64));
          ids.add(row.id);
        }
      }
      expect(ids, hasLength(60));
      return ids;
    }

    ReportCopiesMaker copiesWith(HeldCopyMaker maker) => ReportPhotoCopies(
      store: store,
      copyMaker: maker,
      sizes: HeaderSizeReader(),
      cacheFolder: () async => cache,
    ).make;

    test('QA S06-23 AC1 (round 9): "Stop" while the third of 60 stored '
        'photos is copied: no fourth copy starts, the build waits for the '
        'third, then ends stopped; no render, no row, no file, the '
        'copies\' folder gone', () async {
      final ids = await sixtyPhotos();
      final held = HeldCopyMaker(holdAt: 3);
      final build = service(
        _Then.write,
        copies: copiesWith(held),
      ).start(reportBuildRequest(ranch.id));
      await held.holding;
      expect(copyFolders(), hasLength(1));
      build.stop();
      var ended = false;
      unawaited(build.outcome.then((_) => ended = true));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(ended, isFalse, reason: 'the copy in progress ends first');
      expect(held.started, hasLength(3));

      held.release();
      expect(await build.outcome, isA<ReportBuildStopped>());
      final started = [for (final t in held.started) p.basename(t)];
      expect(started, hasLength(3), reason: '$started');
      expect(started.toSet(), hasLength(3));
      for (final name in started) {
        expect(name, startsWith('photo_'));
        expect(
          ids,
          contains(name.substring(6, name.length - 4)),
          reason: '$name is a stored photo',
        );
      }
      expect(seen(), isNull, reason: 'the render never ran');
      expect(copyFolders(), isEmpty);
      // The display copies are the store's own files; nothing else kept.
      expect(await data.db.select(data.db.reports).get(), isEmpty);
      expect(
        filesUnder(root).where((f) => !f.contains('photo')),
        isEmpty,
        reason: '${filesUnder(root)}',
      );
      expect(filesUnder(work), isEmpty);
    });

    test('QA S06-23 AC1 (round 9): "Stop" while the first copy is made: '
        'that copy alone, then stopped', () async {
      await sixtyPhotos();
      final held = HeldCopyMaker(holdAt: 1);
      final build = service(
        _Then.write,
        copies: copiesWith(held),
      ).start(reportBuildRequest(ranch.id));
      await held.holding;
      build.stop();
      held.release();
      expect(await build.outcome, isA<ReportBuildStopped>());
      expect(held.started, hasLength(1));
      expect(seen(), isNull);
      expect(copyFolders(), isEmpty);
    });

    test('QA S06-23 AC2 (round 9): not stopped, the 60 stored photos are '
        'copied, then their thumbnails, each once; the render sees the '
        'folder and the PDF is kept', () async {
      final ids = await sixtyPhotos();
      final maker = HeldCopyMaker();
      final outcome = await service(
        _Then.write,
        copies: copiesWith(maker),
      ).start(reportBuildRequest(ranch.id)).outcome;
      expect(outcome, isA<ReportBuilt>());
      final started = [for (final t in maker.started) p.basename(t)];
      final photos = started.where((n) => n.startsWith('photo_')).toList();
      expect(photos, [for (final id in ids) 'photo_$id.jpg']);
      expect(started.take(60), photos, reason: 'the photos first');
      expect(started.skip(60).every((n) => n.startsWith('thumbnail_')), isTrue);
      expect(seen(), hasLength(1));
      expect(copyFolders(), isEmpty);
      expect(await data.db.select(data.db.reports).get(), hasLength(1));
    });
  });
}
