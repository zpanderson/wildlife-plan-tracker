// S06-15: the attached PDFs' reader behind its interface (core/platform/
// pdf_pages.dart; D10): the provider gives PDFium's; `NoPdfPages` reads no
// PDF and puts nothing in, so every attached PDF stays listed as "Sent
// separately" (O64), and PDFium's reader does the same when PDFium doesn't
// load.
// PDFium itself is tested in pdf_pages_pdfium_test.dart.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

void main() {
  test('S06-15: the provider gives PDFium\'s reader', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(pdfPagesProvider), isA<PdfiumPdfPages>());
  });

  test('S06-15: the reader with no PDFium counts no PDF, puts no pages in, '
      'and writes nothing', () async {
    const pages = NoPdfPages();
    expect(
      await pages.count('/nowhere/receipt.pdf'),
      const PdfPagesNotRead(PdfNotReadReason.unavailable),
    );
    final dir = Directory.systemTemp.createTempSync('pdf_pages_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final source = File('${dir.path}/report.pdf')..writeAsStringSync('%PDF');
    expect(
      await pages.insert(
        source: source.path,
        target: '${dir.path}/with-pages.pdf',
        inserts: const [
          PdfPagesInsert(
            '/nowhere/receipt.pdf',
            AttachedPagesPlace(documentId: 'd1', firstPage: 12, pageCount: 2),
          ),
        ],
      ),
      isFalse,
    );
    expect(dir.listSync().map((f) => f.path), [source.path]);
  });

  test('S06-15 AC2: when PDFium doesn\'t load, PDFium\'s reader counts no '
      'PDF and puts no pages in, so the build goes on with them "Sent '
      'separately"', () async {
    var asked = 0;
    final pages = PdfiumPdfPages(
      cacheFolder: () async {
        asked++;
        throw const FileSystemException('No cache folder');
      },
    );
    expect(
      await pages.count('/nowhere/receipt.pdf'),
      const PdfPagesNotRead(PdfNotReadReason.unavailable),
    );
    expect(
      await pages.insert(
        source: '/nowhere/report.pdf',
        target: '/nowhere/with-pages.pdf',
        inserts: const [],
      ),
      isFalse,
    );
    expect(asked, 1, reason: 'loaded once, not at every call');
  });

  test("S14-7: when PDFium doesn't load, a scan's page is unavailable, and "
      "the provider gives PDFium's reader", () async {
    final pages = PdfiumPdfPages(
      cacheFolder: () async => throw const FileSystemException('No folder'),
    );
    expect(
      await pages.pdfPage('/nowhere/plan.pdf', 1),
      const PageNotPictured(PageNotPicturedReason.unavailable),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(pdfPagePicturesProvider), isA<PdfiumPdfPages>());
  });
}
