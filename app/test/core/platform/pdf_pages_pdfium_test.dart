// S06-15 with PDFium (core/platform/pdf_pages.dart's PdfiumPdfPages): AC5
// first, whether PDFium loads under `flutter test`; then AC1, a rendered
// report's empty pages swapped for an attached PDF's own, read back with
// PDFium, and AC2, a damaged file and one that needs a password (written by
// `test/support/pdf_password.dart`, since `pdf` writes no encryption).
//
// PDFium is the library pdfium_dart's build hook fetches for the host
// (`flutter test` builds it with the tests). The adapter is given a cache
// folder, since `path_provider` has no implementation under `flutter test`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../support/forms/form_fonts.dart';
import '../../support/pdf_bytes.dart';
import '../../support/pdf_password.dart';
import '../../support/report_copy_fakes.dart';
import '../../support/report_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  final cache = Directory.systemTemp.createTempSync('pdfium_cache');
  final pages = PdfiumPdfPages(cacheFolder: () async => cache);

  setUp(() => dir = Directory.systemTemp.createTempSync('pdfium_test'));
  tearDown(() => dir.deleteSync(recursive: true));
  tearDownAll(() => cache.deleteSync(recursive: true));

  /// A PDF of [count] pages, page k saying "Attached page k", on A5 paper
  /// (the report's pages are Letter).
  Future<String> attachedPdf(String name, int count) async {
    final document = pw.Document();
    for (var k = 1; k <= count; k++) {
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          build: (_) => pw.Text('Attached page $k'),
        ),
      );
    }
    final file = File('${dir.path}/$name.pdf')
      ..writeAsBytesSync(await document.save());
    return file.path;
  }

  /// A year with one work entry and its receipt, a PDF on the phone (d1).
  YearReport receiptReport() {
    final brush = planPractice('brush', Activity.habitatControl);
    return reportOf(
      practices: [brush],
      entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
      documents: [
        ReportDocument(
          id: 'd1',
          entryId: 'e1',
          kind: DocumentKind.receipt,
          fileName: 'receipt.pdf',
          addedOn: DateTime.utc(2026, 3, 5),
          isOnPhone: true,
        ),
      ],
    );
  }

  test('S06-15 AC5: PDFium loads under flutter test and counts a PDF\'s '
      'pages', () async {
    expect(
      await pages.count(await attachedPdf('two', 2)),
      const PdfPagesCounted(2),
    );
  });

  test('S06-15 AC2: a damaged file, or one that isn\'t a PDF, is damaged; '
      'the build goes on', () async {
    final whole = File(await attachedPdf('whole', 1)).readAsBytesSync();
    final cut = File('${dir.path}/cut.pdf')
      ..writeAsBytesSync(whole.sublist(0, whole.length ~/ 3));
    final text = File('${dir.path}/text.pdf')..writeAsStringSync('Not a PDF');
    for (final file in [cut, text]) {
      expect(
        await pages.count(file.path),
        const PdfPagesNotRead(PdfNotReadReason.damaged),
        reason: file.path,
      );
    }
  });

  test('S06-15 AC2: a PDF that needs a password is password, and its pages '
      'are never put in; the build goes on', () async {
    final locked = File('${dir.path}/locked.pdf')
      ..writeAsBytesSync(passwordPdf());
    expect(
      await pages.count(locked.path),
      const PdfPagesNotRead(PdfNotReadReason.password),
    );
    // Counted once by mistake as one page, it is still not put in, and no
    // file is left.
    final source = '${dir.path}/rendered.pdf';
    final rendered = await const PdfReportRenderer().render(
      reportRenderJob(
        receiptReport(),
        bundledFormFonts(),
        attachedPdfs: {'d1': 1},
      ),
      source,
    );
    final target = '${dir.path}/with-pages.pdf';
    expect(
      await pages.insert(
        source: source,
        target: target,
        inserts: [PdfPagesInsert(locked.path, rendered.attached.single)],
      ),
      isFalse,
    );
    expect(File(target).existsSync(), isFalse);
    expect(File('$target.part').existsSync(), isFalse);
    // The reader still works after it (the build goes on).
    expect(
      await pages.count(await attachedPdf('after', 2)),
      const PdfPagesCounted(2),
    );
  });

  test('S06-15 AC1: the attached PDF\'s pages, unchanged, take the empty '
      'pages\' place; the report\'s other pages, its bookmarks and its '
      'properties stay', () async {
    final report = receiptReport();
    final source = '${dir.path}/rendered.pdf';
    final rendered = await const PdfReportRenderer().render(
      reportRenderJob(report, bundledFormFonts(), attachedPdfs: {'d1': 3}),
      source,
    );
    final place = rendered.attached.single;
    final attached = await attachedPdf('receipt', 3);
    final target = '${dir.path}/with-pages.pdf';
    expect(
      await pages.insert(
        source: source,
        target: target,
        inserts: [PdfPagesInsert(attached, place)],
      ),
      isTrue,
    );

    final before = await engine.PdfDocument.openFile(source);
    final after = await engine.PdfDocument.openFile(target);
    final own = await engine.PdfDocument.openFile(attached);
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    addTearDown(own.dispose);
    expect(after.pages, hasLength(rendered.pageCount));
    expect(place.firstPage, greaterThan(1));
    for (var i = 0; i < rendered.pageCount; i++) {
      final page = after.pages[i];
      final text = await page.loadSearchText(ensureLoaded: true);
      final k = i + 1 - place.firstPage + 1;
      if (k >= 1 && k <= place.pageCount) {
        final was = own.pages[k - 1];
        expect(text?.trim(), 'Attached page $k', reason: 'page ${i + 1}');
        expect(
          text,
          await was.loadSearchText(ensureLoaded: true),
          reason: 'page ${i + 1}',
        );
        expect(
          (page.width, page.height),
          (was.width, was.height),
          reason: 'page ${i + 1} keeps its own size',
        );
        expect(page.width, closeTo(PdfPageFormat.a5.width, 0.01));
      } else {
        final was = before.pages[i];
        expect(
          text,
          await was.loadSearchText(ensureLoaded: true),
          reason: 'page ${i + 1}',
        );
        expect((page.width, page.height), (was.width, was.height));
      }
    }
    // Every bookmark keeps its title and the page it opens.
    List<String> marks(List<engine.PdfOutlineNode> nodes) => [
      for (final node in nodes) ...[
        '${node.title} -> ${node.dest?.pageNumber}',
        ...marks(node.children),
      ],
    ];
    final bookmarks = marks(await before.loadOutline());
    expect(bookmarks, isNotEmpty);
    expect(marks(await after.loadOutline()), bookmarks);
    // The properties (S06-11 AC6) are the rendered file's, but for the
    // producer (the next test).
    final wrote = PdfBytes(File(source).readAsBytesSync());
    final kept = PdfBytes(File(target).readAsBytesSync());
    for (final key in ['Title', 'Creator', 'Subject']) {
      expect(kept.strings(key), wrote.strings(key), reason: key);
      expect(kept.strings(key), isNotEmpty, reason: key);
    }
    expect(File('$target.part').existsSync(), isFalse);
  });

  test(
    'S06-15 (as built, observation 22; the handoff\'s reading 4): with '
    'attached pages put in, the producer is "PDFium", not the app\'s',
    () async {
      // PDFium's page import sets the file's /Producer to "PDFium", and
      // PDFium has no call that sets it back. The renderer's file says the
      // app (S06-11 AC6); the file with attached pages doesn't. QA Sprint 6
      // round 8 (2026-12-11) named it observation 22 (T3), for the analyst
      // and the architect: S06-11 AC6 and "Texts and labels" (the creator
      // and producer "Wildlife Plan Tracker 0.6.0") don't hold for such a
      // file. The fix, or a reworded AC6, deletes or renames this test.
      final source = '${dir.path}/rendered.pdf';
      final rendered = await const PdfReportRenderer().render(
        reportRenderJob(
          receiptReport(),
          bundledFormFonts(),
          attachedPdfs: {'d1': 1},
        ),
        source,
      );
      final target = '${dir.path}/with-pages.pdf';
      expect(
        await pages.insert(
          source: source,
          target: target,
          inserts: [
            PdfPagesInsert(
              await attachedPdf('receipt', 1),
              rendered.attached.single,
            ),
          ],
        ),
        isTrue,
      );
      final wrote = PdfBytes(File(source).readAsBytesSync())
          .strings('Producer');
      expect(wrote, hasLength(1));
      expect(wrote.single, startsWith('Wildlife Plan Tracker'));
      expect(PdfBytes(File(target).readAsBytesSync()).strings('Producer'), [
        'PDFium',
      ]);
    },
  );

  // QA Sprint 6 round 8 (2026-12-11): the adapter with PDFium on the cases
  // the criteria imply: several PDFs in one build, each with pages of its
  // own size; a PDF with only an owner password (it opens without one, so
  // it isn't "needs a password"); a filled form field; and the failures
  // that must leave no file.
  group('QA S06-15 (round 8): PDFium on several PDFs and the edge cases', () {
    /// A PDF named [name] whose page k says [texts]`[k]`, on [format].
    Future<String> pdfOf(
      String name,
      List<String> texts, {
      PdfPageFormat format = PdfPageFormat.a5,
    }) async {
      final document = pw.Document();
      for (final text in texts) {
        document.addPage(
          pw.Page(pageFormat: format, build: (_) => pw.Text(text)),
        );
      }
      final file = File('${dir.path}/$name.pdf')
        ..writeAsBytesSync(await document.save());
      return file.path;
    }

    /// A report whose documents are PDFs d1 to d[count] on this phone.
    YearReport pdfsReport(int count) {
      final brush = planPractice('brush', Activity.habitatControl);
      return reportOf(
        practices: [brush],
        entries: [workEntry('e1', DateTime.utc(2026, 2, 3), practice: brush)],
        documents: [
          for (var k = 1; k <= count; k++)
            ReportDocument(
              id: 'd$k',
              entryId: 'e1',
              kind: DocumentKind.receipt,
              fileName: 'receipt $k.pdf',
              addedOn: DateTime.utc(2026, 3, k),
              isOnPhone: true,
            ),
        ],
      );
    }

    test(
      'QA S06-15 AC1, AC2 (round 8): four PDFs in one build (2 A5 pages, '
      '3 landscape A4 pages, one with only an owner password, one with a '
      'filled form field) each fill their own place, in the list\'s '
      'order, with their own text and size; the report\'s pages stay',
      () async {
        final ownerOnly = File('${dir.path}/owner-only.pdf')
          ..writeAsBytesSync(passwordPdf(userPassword: ''));
        final form = pw.Document()
          ..addPage(
            pw.Page(
              build: (_) => pw.Column(
                children: [
                  pw.Text('Form page'),
                  pw.SizedBox(
                    width: 200,
                    height: 20,
                    child: pw.TextField(name: 'owner', value: 'Filled value'),
                  ),
                ],
              ),
            ),
          );
        final formPath = '${dir.path}/form.pdf';
        File(formPath).writeAsBytesSync(await form.save());
        final files = [
          await pdfOf('a', ['A one', 'A two']),
          await pdfOf('b', [
            'B one',
            'B two',
            'B three',
          ], format: PdfPageFormat.a4.landscape),
          ownerOnly.path,
          formPath,
        ];
        final counts = [2, 3, 1, 1];
        for (final (k, path) in files.indexed) {
          expect(
            await pages.count(path),
            PdfPagesCounted(counts[k]),
            reason: path,
          );
        }
        final source = '${dir.path}/rendered.pdf';
        final rendered = await const PdfReportRenderer().render(
          reportRenderJob(
            pdfsReport(4),
            bundledFormFonts(),
            attachedPdfs: {for (final (k, n) in counts.indexed) 'd${k + 1}': n},
          ),
          source,
        );
        final places = rendered.attached;
        expect(
          [for (final p in places) p.documentId],
          ['d1', 'd2', 'd3', 'd4'],
        );
        expect([for (final p in places) p.pageCount], counts);
        // Back to back, the last on the file's last page.
        for (var k = 1; k < places.length; k++) {
          expect(
            places[k].firstPage,
            places[k - 1].firstPage + places[k - 1].pageCount,
          );
        }
        expect(
          places.last.firstPage + places.last.pageCount - 1,
          rendered.pageCount,
        );
        final target = '${dir.path}/with-pages.pdf';
        expect(
          await pages.insert(
            source: source,
            target: target,
            inserts: [
              for (final (k, place) in places.indexed)
                PdfPagesInsert(files[k], place),
            ],
          ),
          isTrue,
        );
        final before = await engine.PdfDocument.openFile(source);
        final after = await engine.PdfDocument.openFile(target);
        addTearDown(before.dispose);
        addTearDown(after.dispose);
        expect(after.pages, hasLength(rendered.pageCount));
        final expected = <int, (String, double, double)>{};
        for (final (k, place) in places.indexed) {
          final own = await engine.PdfDocument.openFile(files[k]);
          addTearDown(own.dispose);
          for (var i = 0; i < place.pageCount; i++) {
            final page = own.pages[i];
            expected[place.firstPage + i] = (
              (await page.loadSearchText(ensureLoaded: true))?.trim() ?? '',
              page.width,
              page.height,
            );
          }
        }
        expect(expected[places[2].firstPage]!.$1, passwordPdfText);
        // PDFium's page text leaves out a field's value (it is the field's
        // appearance, not page text); QA read it back with pdftotext.
        expect(expected[places[3].firstPage]!.$1, 'Form page');
        for (var n = 1; n <= rendered.pageCount; n++) {
          final page = after.pages[n - 1];
          final text = (await page.loadSearchText(ensureLoaded: true))?.trim();
          if (expected[n] case (final want, final w, final h)) {
            expect(text, want, reason: 'page $n');
            expect((page.width, page.height), (w, h), reason: 'page $n');
          } else {
            final was = before.pages[n - 1];
            expect(
              text,
              (await was.loadSearchText(ensureLoaded: true))?.trim(),
              reason: 'page $n',
            );
            expect((page.width, page.height), (was.width, was.height));
          }
        }
        expect(File('$target.part').existsSync(), isFalse);
      },
    );

    test('QA S06-15 AC1, AC2 (round 8): an attached PDF whose pages aren\'t '
        'its place\'s count, a place past the file\'s end, a missing or '
        'damaged attached file, and a missing rendered file each give false '
        'and leave no file; the reader goes on after them', () async {
      final source = '${dir.path}/rendered.pdf';
      final rendered = await const PdfReportRenderer().render(
        reportRenderJob(
          pdfsReport(1),
          bundledFormFonts(),
          attachedPdfs: {'d1': 2},
        ),
        source,
      );
      final place = rendered.attached.single;
      final two = await pdfOf('two', ['One', 'Two']);
      final three = await pdfOf('three', ['One', 'Two', 'Three']);
      final cut = File('${dir.path}/cut.pdf')
        ..writeAsBytesSync(File(two).readAsBytesSync().sublist(0, 200));
      final target = '${dir.path}/with-pages.pdf';
      final cases = <String, (String, List<PdfPagesInsert>)>{
        'three pages for two': (source, [PdfPagesInsert(three, place)]),
        'a place past the end': (
          source,
          [
            PdfPagesInsert(
              two,
              AttachedPagesPlace(
                documentId: 'd1',
                firstPage: rendered.pageCount,
                pageCount: 2,
              ),
            ),
          ],
        ),
        'a place before page 1': (
          source,
          [
            PdfPagesInsert(
              two,
              const AttachedPagesPlace(
                documentId: 'd1',
                firstPage: 0,
                pageCount: 2,
              ),
            ),
          ],
        ),
        'a missing attached file': (
          source,
          [PdfPagesInsert('${dir.path}/gone.pdf', place)],
        ),
        'a damaged attached file': (source, [PdfPagesInsert(cut.path, place)]),
        'a missing rendered file': (
          '${dir.path}/never-rendered.pdf',
          [PdfPagesInsert(two, place)],
        ),
      };
      for (final MapEntry(key: why, value: (from, inserts)) in cases.entries) {
        expect(
          await pages.insert(source: from, target: target, inserts: inserts),
          isFalse,
          reason: why,
        );
        expect(File(target).existsSync(), isFalse, reason: why);
        expect(File('$target.part').existsSync(), isFalse, reason: why);
      }
      expect(
        await pages.insert(
          source: source,
          target: target,
          inserts: [PdfPagesInsert(two, place)],
        ),
        isTrue,
      );
    });

    test('QA S06-15 AC2 (round 8): an empty file, a PDF header alone, a '
        'missing file and a folder are damaged, never a count', () async {
      final empty = File('${dir.path}/empty.pdf')..writeAsBytesSync([]);
      final header = File('${dir.path}/header.pdf')
        ..writeAsStringSync('%PDF-1.7\n');
      final folder = Directory('${dir.path}/folder.pdf')..createSync();
      for (final path in [
        empty.path,
        header.path,
        '${dir.path}/gone.pdf',
        folder.path,
      ]) {
        expect(
          await pages.count(path),
          const PdfPagesNotRead(PdfNotReadReason.damaged),
          reason: path,
        );
      }
    });
  });
}
