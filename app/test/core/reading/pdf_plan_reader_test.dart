// S14-6: the plan reader for PDFs (core/reading/pdf_plan_reader.dart): what
// comes of each kind of file. How well it reads one is in
// test/core/domain/plan_reading/plan_text_answers_test.dart.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/reading/pdf_plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/plan_reader.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../support/forms/form_render_job.dart';
import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/plan_page_pdf.dart';

/// A reader of PDFs that gives [answer], or an error.
final class _FakeText implements PdfText {
  const _FakeText(this.answer);

  final PdfTextRead? answer;

  @override
  Future<PdfTextRead> read(String path, {required int maxPages}) async =>
      answer ?? (throw StateError('No reader'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  setUpAll(() => folder = Directory.systemTemp.createTempSync('pdf_plan'));
  tearDownAll(() => folder.deleteSync(recursive: true));

  PdfPlanReader reader([PdfText? text]) => PdfPlanReader(
    form: () async => planForm,
    lists: () async => planLists,
    today: () => DateTime.utc(2026, 12, 23),
    text: text ?? PdfiumPdfPages(cacheFolder: () async => folder),
  );

  Future<PlanReading> read(List<int> bytes) {
    final file = File('${folder.path}/plan.pdf')..writeAsBytesSync(bytes);
    return reader().read(PlanSourceFile(name: 'plan.pdf', path: file.path));
  }

  test('S14-6: it reads PDFs, by their name', () {
    bool reads(String name) =>
        reader().reads(PlanSourceFile(name: name, path: '/x'));
    expect(reads('Plan 2027.PDF'), isTrue);
    expect(reads('plan.pdf'), isTrue);
    expect(reads('plan.docx'), isFalse);
    expect(reads('pdf'), isFalse);
  });

  test('S14-6: a filled plan form gives its values and practices', () async {
    final reading = await read(
      await planPagesPdf(
        layOutPlan(planForm, {
          'part1.year': '2027',
          'part1.owner_name': 'Pat Example',
          'part1.mailing_address':
              '100 Example Road, Unit 4, behind the second gate past the old '
              'invented schoolhouse, Box 17',
          'part1.majority_county': 'Llano',
          'part2.total_acreage': '212.5',
          'habitat.prescribed_burning.checked': 'X',
          'habitat.prescribed_burning.acres': '40',
        }, PlanPageFonts.fromFiles()),
      ),
    );
    expect(reading.outcome, PlanReadOutcome.read);
    expect(reading.readBy, PlanReadBy.pdf);
    expect(reading.answered, 7);
    expect(
      {
        for (final value in reading.values)
          value.target: (value.shown, value.certainty),
      },
      {
        PlanField.planStartYear: ('2027', ReadCertainty.exact),
        PlanField.planEndYear: ('2027', ReadCertainty.exact),
        PlanField.ownerName: ('Pat Example', ReadCertainty.exact),
        // Over two lines: shown, and never ticked.
        PlanField.ownerMailingStreet: (
          '100 Example Road, Unit 4, behind the second gate past the old '
              'invented schoolhouse, Box 17',
          ReadCertainty.unsure,
        ),
        PlanField.propertyCounty: ('Llano', ReadCertainty.exact),
        PlanField.propertyTotalAcres: ('212.5', ReadCertainty.exact),
      },
    );
    expect(reading.practices.single.amount!.value, 40);
  });

  test('S14-6: the PWD-888 as a PDF is another form', () async {
    final path = '${folder.path}/pwd888.pdf';
    await const PdfReportRenderer().render(
      formRenderJob({'pwd888.part1.owner_name': 'Pat Example'}),
      path,
    );
    final reading = await reader().read(
      PlanSourceFile(name: 'pwd888.pdf', path: path),
    );
    expect(reading.outcome, PlanReadOutcome.otherForm);
    expect(reading.values, isEmpty);
  });

  test('S14-6: a PDF of pictures is a scan, with a scanner\'s text on it or '
      'without', () async {
    for (final words in [
      '',
      'Wildlife Management Plan for the Year(s)\n' * 9,
    ]) {
      final document = pw.Document();
      for (var i = 0; i < 2; i++) {
        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.letter,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Stack(
              children: [
                pw.Image(
                  pw.RawImage(bytes: Uint8List(4 * 4 * 4), width: 4, height: 4),
                  width: 612,
                  height: 792,
                  fit: pw.BoxFit.fill,
                ),
                pw.Text(words),
              ],
            ),
          ),
        );
      }
      final reading = await read(await document.save());
      expect(reading.outcome, PlanReadOutcome.scan, reason: words);
    }
  });

  test('D14-3: words over a scanner\'s pictures are never read as typed, '
      'however it stores the page', () async {
    final pages = layOutPlan(planForm, {
      'part1.year': '2027',
      'part1.owner_name': 'Pat Example',
      'part1.account_number': 'LIano Tract',
    }, PlanPageFonts.fromFiles());
    expect(
      (await read(await planPagesPdf(pages))).outcome,
      PlanReadOutcome.read,
    );
    for (final as in ScannedAs.values) {
      final reading = await read(await planPagesPdf(pages, scannedAs: as));
      expect(reading.outcome, PlanReadOutcome.scan, reason: as.name);
      expect(reading.values, isEmpty, reason: as.name);
    }
  });

  test('S14-6: a file that can\'t be opened is unreadable, and nothing is '
      'thrown', () async {
    expect(
      (await read('Not a PDF'.codeUnits)).outcome,
      PlanReadOutcome.unreadable,
    );
    for (final answer in [
      const PdfTextNotRead(PdfNotReadReason.password),
      const PdfTextNotRead(PdfNotReadReason.unavailable),
      null,
    ]) {
      final reading = await reader(_FakeText(answer))
          .read(const PlanSourceFile(name: 'plan.pdf', path: '/none.pdf'));
      expect(reading.outcome, PlanReadOutcome.unreadable);
    }
  });
}
