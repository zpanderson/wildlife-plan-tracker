// S06-15 with PDFium (core/platform/pdf_pages.dart's PdfiumPdfPages): AC5
// first, whether PDFium loads under `flutter test`; then AC1, a rendered
// report's empty pages swapped for an attached PDF's own, read back with
// PDFium, and AC2, a damaged file. A PDF that needs a password isn't made
// here (`pdf` writes no encryption): QA checks one by hand.
//
// BUNDLE (2026-12-10): never run; it needs pdfrx and pdfrx_engine in the
// app. When AC5's test fails, PDFium doesn't load here: record that in the
// handoff, and S06-11 AC7's read-back stays QA's recorded check.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx_engine/pdfrx_engine.dart' as engine;
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../support/forms/form_fonts.dart';
import '../../support/report_copy_fakes.dart';
import '../../support/report_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  final pages = PdfiumPdfPages();

  setUp(() => dir = Directory.systemTemp.createTempSync('pdfium_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// A PDF of [count] pages, page k saying "Attached page k".
  Future<String> attachedPdf(String name, int count) async {
    final document = pw.Document();
    for (var k = 1; k <= count; k++) {
      document.addPage(pw.Page(build: (_) => pw.Text('Attached page $k')));
    }
    final file = File('${dir.path}/$name.pdf')
      ..writeAsBytesSync(await document.save());
    return file.path;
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

  test('S06-15 AC1: the attached PDF\'s pages, unchanged, take the empty '
      'pages\' place; the report\'s other pages and bookmarks stay', () async {
    final brush = planPractice('brush', Activity.habitatControl);
    final report = reportOf(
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
    addTearDown(before.dispose);
    addTearDown(after.dispose);
    expect(after.pages, hasLength(rendered.pageCount));
    for (var i = 0; i < rendered.pageCount; i++) {
      final text = await after.pages[i].loadSearchText(ensureLoaded: true);
      final k = i + 1 - place.firstPage + 1;
      if (k >= 1 && k <= place.pageCount) {
        expect(text?.trim(), 'Attached page $k', reason: 'page ${i + 1}');
      } else {
        expect(
          text,
          await before.pages[i].loadSearchText(ensureLoaded: true),
          reason: 'page ${i + 1}',
        );
      }
    }
    expect(
      (await after.loadOutline()).map((node) => node.title),
      (await before.loadOutline()).map((node) => node.title),
    );
    expect(File('$target.part').existsSync(), isFalse);
  });
}
