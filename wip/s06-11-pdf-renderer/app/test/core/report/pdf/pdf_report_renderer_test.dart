// S06-11: the PDF of the form's pages with `pdf` (core/report/pdf/): the
// pages drawn item by item on Letter pages in the bundled fonts (AC2), the
// widths drawn equal FontMetrics' (AC3), the worst case within 20 s (AC4),
// the real renderer stopped and timed out (AC5) and the file's properties
// (AC6). Design 6.5, 6.7, 6.8; D52, D53, D55.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/exact_width_font.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';
import 'package:wildlife_plan_tracker/core/report/render_isolate.dart';

import '../../../support/forms/form_fonts.dart';
import '../../../support/forms/form_render_job.dart';
import '../../../support/forms/worst_case_form.dart';
import '../../../support/import_rules.dart';
import '../../../support/pdf_bytes.dart';

/// Owner's details that must never reach the file's properties.
const owner = {
  'pwd888.part1.owner_name': 'Mary O’Brien',
  'pwd888.part1.mailing_address': '1407 County Road 312',
  'pwd888.part1.city_state_zip': 'Lampasas, TX 76550',
  'pwd888.part1.account_number': 'R-000123-4567',
  'pwd888.part1.phone': '512-555-0144',
};

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pdf_renderer_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<PdfBytes> build(Map<String, String> values, [String? name]) async {
    final path = '${dir.path}/report.pdf';
    final job = formRenderJob(values, name ?? 'Home Ranch');
    final report = await const PdfReportRenderer().render(job, path);
    final bytes = File(path).readAsBytesSync();
    expect(report.bytes, bytes.length);
    expect(report.pageCount, job.form.pageCount);
    return PdfBytes(bytes);
  }

  group('S06-11 AC2: the form\'s pages, drawn', () {
    test('S06-11 AC2: the blank form is nine Letter pages, as the layout '
        'has them, in the five bundled fonts, each embedded', () async {
      final pdf = await build(const {});
      expect(pdf.bytes.sublist(0, 5), '%PDF-'.codeUnits);
      expect(pdf.pageObjects, 9);
      expect(pdf.mediaBoxes, hasLength(9));
      for (final box in pdf.mediaBoxes) {
        expect(box, [0, 0, 612, 792]);
      }
      final names = {
        for (final file in FormFontFile.values)
          FontMetrics.parse(File(file.asset).readAsBytesSync()).names[6]!,
      };
      expect(names, {
        'LiberationSans',
        'LiberationSans-Bold',
        'LiberationSans-Italic',
        'LiberationSans-BoldItalic',
        'LiberationSerif',
      });
      // Each font is named by its Type0 font and its CID font.
      expect(pdf.baseFonts.toSet(), names);
      // Each font program is one stream, named by its descriptor.
      final programs = {
        for (final m in RegExp(
          r'/FontFile2\s+(\d+)\s+0\s+R',
        ).allMatches(pdf.text))
          m[1],
      };
      expect(programs, hasLength(5));
      expect(pdf.hasKey('FontFile3'), isFalse);
      expect(pdf.hasKey('FontFile'), isFalse);
    });

    test('S06-11 AC2: the embedded fonts are the bundled files, one for each '
        'file the pages print in', () {
      final job = formRenderJob();
      final drawn = drawReport(job);
      expect(drawn.form.fonts.keys.toSet(), FormFontFile.values.toSet());
      expect(drawn.document.fonts, hasLength(5));
      for (final MapEntry(key: file, value: font) in drawn.form.fonts.entries) {
        expect(font, isA<ExactWidthTtfFont>());
        expect(
          font.font.bytes.buffer.asUint8List(
            font.font.bytes.offsetInBytes,
            font.font.bytes.lengthInBytes,
          ),
          File(file.asset).readAsBytesSync(),
          reason: file.fileName,
        );
      }
    });

    test('S06-11 AC2: a form whose answers grow it has as many pages as its '
        'layout', () async {
      final values = {
        'pwd888.part5.attachments': List.filled(60, 'A line').join('\n'),
        'pwd888.habitat.grazing_management.additional': List.filled(
          70,
          'Another line',
        ).join('\n'),
      };
      final laid = layoutForm(bundledForm(), values, bundledFormFonts());
      expect(laid.pageCount, greaterThan(9));
      final pdf = await build(values);
      expect(pdf.pageObjects, laid.pageCount);
      expect(pdf.mediaBoxes, hasLength(laid.pageCount));
    });

    test('S06-11 AC2: every placed item is drawn where the layout put it, in '
        'its order: each text on its baseline, each rule, side, band and '
        'box edge as a filled rectangle, the logo in its box', () async {
      final values = {...owner, 'pwd888.part2.census': 'yes'};
      final job = formRenderJob(values);
      final drawn = drawReport(job, compress: false);
      final out = PdfStream();
      await drawn.document.write(out);
      final pdf = PdfBytes(out.output());
      final texts = <List<double>>[];
      final rects = <List<double>>[];
      var logos = 0;
      for (final page in job.form.pages) {
        for (final item in page.items) {
          switch (item) {
            case PlacedText(:final text) when text.isNotEmpty:
              texts.add([item.x, 792 - item.y]);
            case PlacedBox():
              final l = item.line;
              rects
                ..add([item.x, 792 - item.y - l, item.width, l])
                ..add([item.x, 792 - item.y - item.height, item.width, l])
                ..add([item.x, 792 - item.y - item.height, l, item.height])
                ..add([
                  item.x + item.width - l,
                  792 - item.y - item.height,
                  l,
                  item.height,
                ]);
            case PlacedRule():
              rects.add([
                item.x0,
                792 - item.y - item.thickness,
                item.x1 - item.x0,
                item.thickness,
              ]);
            case PlacedUpright():
              rects.add([
                item.x,
                792 - item.bottom,
                item.thickness,
                item.bottom - item.top,
              ]);
            case PlacedBand():
              rects.add([
                item.x0,
                792 - item.bottom,
                item.x1 - item.x0,
                item.bottom - item.top,
              ]);
            case PlacedLogo():
              logos++;
            case PlacedText() || PlacedBlank():
              break;
          }
        }
      }
      List<List<double>> numbers(String op, int count) => [
        for (final m in RegExp(
          '${List.filled(count, r'(-?[\d.]+) ').join()}$op ',
        ).allMatches(pdf.text))
          [for (var i = 1; i <= count; i++) double.parse(m[i]!)],
      ];
      void same(List<List<double>> drawn, List<List<double>> placed) {
        expect(drawn, hasLength(placed.length));
        for (var i = 0; i < placed.length; i++) {
          for (var k = 0; k < placed[i].length; k++) {
            expect(drawn[i][k], closeTo(placed[i][k], 1e-4), reason: '$i');
          }
        }
      }

      same(numbers('Td', 2), texts);
      same(numbers('re', 4), rects);
      expect(RegExp(r']TJ ').allMatches(pdf.text), hasLength(texts.length));
      expect(RegExp(r' Do Q ').allMatches(pdf.text), hasLength(logos));
      expect(logos, 1);
      // The checked box's X and the owner's name are among the texts.
      final x = job.form.pages.first.items.whereType<PlacedText>().where(
        (t) => t.role == PlacedTextRole.check,
      );
      expect(x, hasLength(1));
    });

    test('S06-11 AC2: the form\'s pages use none of pdf\'s rows, columns, '
        'tables or page lists: the drawing imports package:pdf/pdf.dart '
        'only, never its widgets', () {
      final source = File('lib/core/report/pdf/pdf_form_pages.dart')
          .readAsStringSync();
      final imports = RegExp(
        r'''^import '(package:pdf/[^']+)';''',
        multiLine: true,
      ).allMatches(source).map((m) => m[1]).toList();
      expect(imports, ['package:pdf/pdf.dart']);
      for (final word in [
        'widgets',
        'MultiPage',
        'Table',
        'Row(',
        'Column(',
        'pw.',
      ]) {
        expect(withoutComments(source).contains(word), isFalse, reason: word);
      }
    });
  });

  group('S06-11 AC3: the widths drawn are FontMetrics\'', () {
    const samples = [
      'Wildlife Management Annual Report for the Year(s)',
      'Part I.  Owner Information',
      'Mary O’Brien, 1407 County Road 312 – “Home Ranch”',
      'Lampasas, TX 76550 · R-000123-4567 · 42.5 acres; É é ñ ü',
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789',
      r'!"#$%&()*+,-./:;<=>?@[\]^_`{|}~',
      'X',
    ];
    const sizes = [8.0, 9.0, 10.0, 11.0, 12.0, 14.0];

    test('S06-11 AC3: sample strings in each of the five faces, at each size '
        'the form uses: the width pdf draws (its /W widths) and measures '
        'equals FontMetrics\' width', () async {
      final fonts = bundledFormFonts();
      for (final file in FormFontFile.values) {
        final document = PdfDocument();
        final bytes = File(file.asset).readAsBytesSync();
        final font = ExactWidthTtfFont(document, bytes);
        final g = PdfPage(document).getGraphics();
        for (final (i, sample) in samples.indexed) {
          g.drawString(font, 11, sample, 10, 10.0 + i * 12);
        }
        await document.write(PdfStream());
        final widths = [
          for (final w in font.widthsObject.params.values)
            double.parse(w.toString()),
        ];
        final cmap = font.unicodeCMap.cmap;
        expect(widths, hasLength(cmap.length));
        final metrics = fonts[file];
        for (final sample in samples) {
          for (final size in sizes) {
            final drawn =
                sample.runes
                    .map((r) => widths[cmap.indexOf(r)])
                    .fold(0.0, (a, b) => a + b) *
                size /
                1000;
            final expected = metrics.width(sample, size);
            expect(
              drawn,
              closeTo(expected, 1e-6 * sample.length),
              reason: '${file.fileName} $size "$sample"',
            );
            expect(
              font.stringMetrics(sample).advanceWidth * size,
              closeTo(expected, 1e-9 * sample.length),
              reason: '${file.fileName} $size "$sample"',
            );
          }
        }
      }
    });

    test('S06-11 AC3: every character the form\'s labels print, in its own '
        'face, is drawn at FontMetrics\' width', () {
      final fonts = bundledFormFonts();
      final drawn = drawReport(formRenderJob());
      for (final page in drawn.form.document.pdfPageList.pages) {
        expect(page.pageFormat.width, 612);
      }
      for (final text
          in formRenderJob().form.pages
              .expand((p) => p.items)
              .whereType<PlacedText>()) {
        final font = drawn.form.font(text.file);
        expect(
          font.stringMetrics(text.text).advanceWidth * text.type.size,
          closeTo(fonts[text.file].width(text.text, text.type.size), 1e-6),
          reason: text.text,
        );
      }
    });
  });

  group('S06-11 AC4: the worst case', () {
    test('S06-11 AC4: S06-10\'s worst-case form renders, in the render '
        'isolate, within 20 seconds', () async {
      final form = bundledForm();
      final (:values, stepped: _) = worstCaseFormValues(form);
      final job = formRenderJob(values);
      final path = '${dir.path}/worst.pdf';
      final clock = Stopwatch()..start();
      final run = await RenderRun.start(const PdfReportRenderer(), job, path);
      final outcome = await run.outcome;
      clock.stop();
      expect(outcome, isA<RenderDone>());
      final report = (outcome as RenderDone).report;
      // ignore: avoid_print
      print(
        'S06-11 AC4: ${report.pageCount} pages, ${report.bytes} bytes, '
        'rendered in ${clock.elapsedMilliseconds} ms',
      );
      expect(clock.elapsed, lessThan(const Duration(seconds: 20)));
      expect(report.pageCount, job.form.pageCount);
      expect(
        PdfBytes(File(path).readAsBytesSync()).pageObjects,
        job.form.pageCount,
      );
    });
  });

  group('S06-11 AC5: the pdf renderer in the render isolate', () {
    test('S06-11 AC5: "Stop" ends a real render of the worst case and leaves '
        'no file; so does a time limit, as a failed build', () async {
      final (:values, stepped: _) = worstCaseFormValues(bundledForm());
      final job = formRenderJob(values);
      final path = '${dir.path}/stopped.pdf';
      final stopped = await RenderRun.start(
        const PdfReportRenderer(),
        job,
        path,
      );
      stopped.stop();
      expect(await stopped.outcome, isA<RenderStopped>());
      expect(File(path).existsSync(), isFalse);

      final timed = await RenderRun.start(
        const PdfReportRenderer(),
        job,
        path,
        timeLimit: const Duration(milliseconds: 1),
      );
      final outcome = await timed.outcome;
      expect(outcome, isA<RenderFailed>());
      expect((outcome as RenderFailed).timedOut, isTrue);
      expect(File(path).existsSync(), isFalse);
      expect(dir.listSync(), isEmpty);
    });
  });

  group('S06-11 AC6: the built PDF\'s properties', () {
    test('S06-11 AC6: the title, creator, producer and subject are design '
        '6.8\'s, and nothing else is set but the date', () async {
      final pdf = await build(owner);
      expect(pdf.strings('Title'), [
        '2026 Wildlife Management Annual Report - Home Ranch',
      ]);
      expect(pdf.strings('Creator'), ['Wildlife Plan Tracker 0.6.0']);
      expect(pdf.strings('Producer'), ['Wildlife Plan Tracker 0.6.0']);
      expect(pdf.strings('Subject'), [
        'TPWD form PWD 888-W7000 (07/08), filled in and printed by Wildlife '
            'Plan Tracker, with supporting records. Not a TPWD publication.',
      ]);
      expect(pdf.strings('CreationDate'), hasLength(1));
      expect(pdf.hasKey('Author'), isFalse);
      expect(pdf.hasKey('Keywords'), isFalse);
      expect(pdf.hasKey('Metadata'), isFalse);
    });

    test('S06-11 AC6: with the owner\'s name, address, account number and '
        'phone on the form, none of them is in the properties, or anywhere '
        'in the file as text', () async {
      final pdf = await build(owner, 'Mary’s Place');
      expect(pdf.strings('Title'), [
        '2026 Wildlife Management Annual Report - Mary’s Place',
      ]);
      final properties = [
        for (final key in ['Title', 'Creator', 'Producer', 'Subject'])
          ...pdf.strings(key),
      ].join('\n');
      for (final value in owner.values) {
        expect(properties.contains(value), isFalse, reason: value);
        expect(pdf.text.contains(value), isFalse, reason: value);
      }
      expect(pdf.inflatedStreams, greaterThan(0));
    });
  });
}
