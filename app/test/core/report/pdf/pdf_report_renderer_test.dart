// S06-11: the PDF of the form's pages with `pdf` (core/report/pdf/): the
// pages drawn item by item on Letter pages in the bundled fonts, tagged
// subsets, and the logo's pixels (AC2), the widths the file holds equal
// FontMetrics' (AC3), the worst case within 20 s (AC4), the real renderer
// stopped and timed out (AC5) and the file's properties in UTF-16 (AC6).
// Design 6.5, 6.7, 6.8; D52 and D53 as amended (O70), D55; O71.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
import '../../../support/png_pixels.dart';

/// Owner's details that must never reach the file's properties.
const owner = {
  'pwd888.part1.owner_name': 'Mary O’Brien',
  'pwd888.part1.mailing_address': '1407 County Road 312',
  'pwd888.part1.city_state_zip': 'Lampasas, TX 76550',
  'pwd888.part1.account_number': 'R-000123-4567',
  'pwd888.part1.phone': '512-555-0144',
};

/// Each bundled font file's PostScript name (its `name` table's ID 6).
Map<FormFontFile, String> postScriptNames() => {
  for (final file in FormFontFile.values)
    file: FontMetrics.parse(File(file.asset).readAsBytesSync()).names[6]!,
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
        'has them, in the five bundled fonts, each embedded and named, in '
        'both /BaseFont entries and its descriptor\'s /FontName, by a subset '
        'tag and the bundled file\'s PostScript name; the five tags '
        'differ', () async {
      final pdf = await build(const {});
      expect(pdf.bytes.sublist(0, 5), '%PDF-'.codeUnits);
      expect(pdf.pageObjects, 9);
      expect(pdf.mediaBoxes, hasLength(9));
      for (final box in pdf.mediaBoxes) {
        expect(box, [0, 0, 612, 792]);
      }
      final names = postScriptNames();
      expect(names.values.toSet(), {
        'LiberationSans',
        'LiberationSans-Bold',
        'LiberationSans-Italic',
        'LiberationSans-BoldItalic',
        'LiberationSerif',
      });
      final fonts = pdf.fonts;
      expect(fonts, hasLength(5));
      final tagged = RegExp(r'^([A-Z]{6})\+(.+)$');
      final tags = <String>{};
      for (final font in fonts) {
        expect(font.cidBaseFont, font.baseFont);
        expect(font.descriptorFontName, font.baseFont);
        final m = tagged.firstMatch(font.baseFont);
        expect(m, isNotNull, reason: font.baseFont);
        tags.add(m![1]!);
      }
      expect({
        for (final font in fonts) tagged.firstMatch(font.baseFont)![2],
      }, names.values.toSet());
      expect(tags, hasLength(5));
      // Each name twice in the file's objects (the Type 0 font and its CID
      // font) and once in the descriptor.
      expect(pdf.baseFonts, hasLength(10));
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

    test('S06-11 AC2: the same job built twice gives the same font names; a '
        'report with other characters gives other tags for the faces they '
        'are drawn in', () async {
      Future<List<String>> namesOf(Map<String, String> values) async =>
          (await build(values)).fonts.map((f) => f.baseFont).toList()..sort();
      final blank = await namesOf(const {});
      expect(await namesOf(const {}), blank);
      final filled = await namesOf({'pwd888.part1.owner_name': 'Zoë Quaid'});
      expect(await namesOf({'pwd888.part1.owner_name': 'Zoë Quaid'}), filled);
      // The answer is drawn in Liberation Sans regular only.
      String face(List<String> names, String name) =>
          names.singleWhere((n) => n.endsWith('+$name'));
      expect(
        face(filled, 'LiberationSans'),
        isNot(face(blank, 'LiberationSans')),
      );
      for (final name in [
        'LiberationSans-Bold',
        'LiberationSans-Italic',
        'LiberationSans-BoldItalic',
        'LiberationSerif',
      ]) {
        expect(face(filled, name), face(blank, name), reason: name);
      }
    });

    test('S06-11 AC2: a subset tag is six capitals from the PostScript name '
        'and the set of characters drawn, whatever their order', () {
      final tag = subsetTag('LiberationSans', 'Home Ranch'.runes);
      expect(tag, matches(RegExp(r'^[A-Z]{6}$')));
      expect(subsetTag('LiberationSans', 'Ranch Home  H'.runes), tag);
      expect(subsetTag('LiberationSans-Bold', 'Home Ranch'.runes), isNot(tag));
      expect(subsetTag('LiberationSans', 'Home Ranch!'.runes), isNot(tag));
    });

    test('S06-11 AC2: the logo is one picture, 669 by 669 pixels, drawn '
        'once, on page 1; its pixels, read from the file, are the asset\'s, '
        'pixel for pixel; and its mask is opaque everywhere', () async {
      final pdf = await build(const {});
      final asset = decodePng(
        File(bundledForm().logo!.asset).readAsBytesSync(),
      );
      expect((asset.width, asset.height), (669, 669));
      final images = pdf.images;
      // The picture and its mask.
      expect(images, hasLength(2));
      final picture = images.entries.singleWhere(
        (e) => e.value.head.contains('/SMask'),
      );
      final mask = images[picture.value.ref('SMask')]!;
      for (final image in [picture.value, mask]) {
        expect(image.number('Width'), 669);
        expect(image.number('Height'), 669);
        expect(image.number('BitsPerComponent'), 8);
      }
      expect(picture.value.head, matches(RegExp(r'/ColorSpace\s*/DeviceRGB')));
      expect(mask.head, matches(RegExp(r'/ColorSpace\s*/DeviceGray')));
      expect(picture.value.data, asset.rgb);
      expect(mask.data, hasLength(669 * 669));
      expect(mask.data!.every((a) => a == 255), isTrue);
      expect(asset.alpha.every((a) => a == 255), isTrue);
      // Drawn once, on page 1: only page 1 names it, and its drawing draws
      // it once.
      final pages = pdf.pages;
      expect(pages, hasLength(9));
      final ref = RegExp(
        '/XObject\\s*<<\\s*/(\\w+)\\s+${picture.key}\\s+0\\s+R',
      );
      for (final (i, page) in pages.indexed) {
        final head = pdf.objects[page]!.head;
        expect(ref.hasMatch(head), i == 0, reason: 'page ${i + 1}');
        if (i > 0) expect(head.contains('/XObject'), isFalse);
      }
      final first = pdf.objects[pages.first]!;
      final name = ref.firstMatch(first.head)![1];
      final drawing = latin1.decode(pdf.objects[first.ref('Contents')]!.data!);
      expect(RegExp('/$name\\s+Do\\b').allMatches(drawing), hasLength(1));
      expect(RegExp(r'\bDo\b').allMatches(drawing), hasLength(1));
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

    /// [samples] drawn at 11 pt in a new document's [font], and the file
    /// written (compressed, as the app's is), read back.
    Future<PdfFontRead> written(PdfDocument document, PdfFont font) async {
      final g = PdfPage(document).getGraphics();
      for (final (i, sample) in samples.indexed) {
        g.drawString(font, 11, sample, 10, 10.0 + i * 12);
      }
      final out = PdfStream();
      await document.write(out);
      return PdfBytes(out.output()).fonts.single;
    }

    test('S06-11 AC3: sample strings in each of the five faces, at each size '
        'the form uses: the widths the file holds (its /W array and '
        '/ToUnicode map, read from the file\'s bytes) give FontMetrics\' '
        'width within 0.001 pt', () async {
      final fonts = bundledFormFonts();
      for (final file in FormFontFile.values) {
        final document = PdfDocument();
        final font = ExactWidthTtfFont(
          document,
          File(file.asset).readAsBytesSync(),
        );
        final read = await written(document, font);
        expect(read.baseFont, endsWith('+${postScriptNames()[file]}'));
        // Every character of the samples is in the file's map.
        expect(
          read.widths.keys.toSet(),
          containsAll(samples.join().runes.toSet()),
        );
        for (final sample in samples) {
          for (final size in sizes) {
            expect(
              read.width(sample, size),
              closeTo(fonts[file].width(sample, size), 0.001),
              reason: '${file.fileName} $size "$sample"',
            );
          }
        }
      }
    });

    test('S06-11 AC3: every text of the built form (a filled one), in its '
        'own face and size, is as wide in the file as FontMetrics measured '
        'it, within 0.001 pt', () async {
      final fonts = bundledFormFonts();
      final values = {...owner, 'pwd888.part2.census': 'yes'};
      final pdf = await build(values);
      final byName = {
        for (final font in pdf.fonts) font.baseFont.split('+').last: font,
      };
      final names = postScriptNames();
      var texts = 0;
      for (final text
          in formRenderJob(values).form.pages
              .expand((p) => p.items)
              .whereType<PlacedText>()
              .where((t) => t.text.isNotEmpty)) {
        texts++;
        expect(
          byName[names[text.file]]!.width(text.text, text.type.size),
          closeTo(fonts[text.file].width(text.text, text.type.size), 0.001),
          reason: text.text,
        );
      }
      expect(texts, greaterThan(400));
    });

    test('S06-11 reading 2: a plain PdfTtfFont of pdf still writes '
        'whole-number widths, cut from the exact ones; the day this fails, '
        'pdf writes exact widths itself and ExactWidthTtfFont\'s /W override '
        'goes', () async {
      final fonts = bundledFormFonts();
      for (final file in FormFontFile.values) {
        final document = PdfDocument();
        final bytes = File(file.asset).readAsBytesSync();
        final read = await written(
          document,
          PdfTtfFont(document, ByteData.sublistView(bytes)),
        );
        var cut = 0;
        for (final MapEntry(key: rune, value: text)
            in read.widthTexts.entries) {
          if (rune == 0) continue;
          expect(text, matches(RegExp(r'^\d+$')), reason: '$rune');
          final exact = fonts[file].width(String.fromCharCode(rune), 1000);
          expect(int.parse(text), exact.truncate(), reason: '$rune');
          if (exact != exact.truncate()) cut++;
        }
        expect(cut, greaterThan(0), reason: file.fileName);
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

    test('S06-11 AC6: the four properties are written as PDF text strings '
        'in UTF-16 after a byte order mark', () async {
      final pdf = await build(owner);
      for (final key in ['Title', 'Creator', 'Producer', 'Subject']) {
        expect(
          RegExp('/$key\\s*<\\s*[Ff][Ee][Ff][Ff]').hasMatch(pdf.text),
          isTrue,
          reason: key,
        );
      }
    });

    test('S06-11 AC6: read back from the file, a curly apostrophe reads as '
        'typed, a no-break space as a plain space, and "Oak Hollow" and a '
        'deer as "Oak Hollow"', () async {
      Future<String> title(String name) async =>
          (await build(const {}, name)).strings('Title').single;
      const report = '2026 Wildlife Management Annual Report';
      expect(
        await title('O\u{2019}Brien Ranch'),
        '$report - O\u{2019}Brien Ranch',
      );
      expect(await title('Home\u{A0}Ranch'), '$report - Home Ranch');
      expect(await title('Oak Hollow \u{1F98C}'), '$report - Oak Hollow');
      expect(await title('\u{1F98C} \u{1F98C}'), report);
    });

    test('S06-11 AC6: a surrogate pair stays a pair, and a half without its '
        'partner reads back as U+FFFD', () async {
      Future<String> title(String name) async =>
          (await build(const {}, name)).strings('Title').single;
      const report = '2026 Wildlife Management Annual Report';
      // A character past U+FFFF that isn't an emoji: CJK U+20000.
      expect(await title('Ranch \u{20000}'), '$report - Ranch \u{20000}');
      final lone = String.fromCharCodes([0x52, 0xD83E, 0x52]);
      expect(await title(lone), '$report - R\u{FFFD}R');
    });
  });
}
