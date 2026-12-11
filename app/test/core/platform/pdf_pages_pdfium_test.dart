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

  test('S06-15 (as built, the handoff\'s reading 4): with attached pages put '
      'in, the producer is "PDFium", not the app\'s', () async {
    // PDFium's page import sets the file's /Producer to "PDFium", and
    // PDFium has no call that sets it back. The renderer's file says the
    // app (S06-11 AC6); the file with attached pages doesn't.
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
    final wrote = PdfBytes(File(source).readAsBytesSync()).strings('Producer');
    expect(wrote, hasLength(1));
    expect(wrote.single, startsWith('Wildlife Plan Tracker'));
    expect(PdfBytes(File(target).readAsBytesSync()).strings('Producer'), [
      'PDFium',
    ]);
  });
}
