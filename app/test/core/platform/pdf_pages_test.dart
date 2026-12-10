// S06-15: the attached PDFs' reader behind its interface (core/platform/
// pdf_pages.dart; D10). Until `pdfrx` is in the app the provider gives
// `NoPdfPages`, which reads no PDF and puts nothing in, so every attached
// PDF stays listed as "Sent separately" (the story's fallback, O64).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/attached_pdfs.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

void main() {
  test('S06-15: the provider gives the reader with no PDFium; it counts no '
      'PDF and puts no pages in, and writes nothing', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final pages = container.read(pdfPagesProvider);
    expect(pages, isA<NoPdfPages>());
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
}
