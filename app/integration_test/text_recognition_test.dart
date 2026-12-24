// S14-7: ML Kit's text recognizer on Android (CI's emulator job,
// `.github/workflows/ci.yml`'s android-report), which the host can't run.
// The first test is the one that matters: does ML Kit run on the emulator
// and read a page this test draws? The second goes the way a scan will, by
// a photo and a PDF, so a fault in either shows apart from ML Kit's.
//
// The last test reads drawn pages of the PWD-885 as the app reads a scan
// (S14-8) and holds what comes to the reader's bar, on answers its numbers
// were neither set nor checked on. It also prints what ML Kit read, whole,
// for tests that need no emulator (test/support/plan_pages/
// scan_recording.dart).
//
// Every word is invented. Each result is printed before it is checked, on
// lines that begin "S14-7:".
//
// Run on a device or emulator, from app/:
//   flutter test integration_test/text_recognition_test.dart -d <device>
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugPrint, debugPrintDone;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:wildlife_plan_tracker/core/catalog/plan_form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/reading/scan_reader.dart';

import '../test/support/plan_pages/plan_page_layout.dart';
import '../test/support/plan_pages/plan_page_pictures.dart';
import '../test/support/plan_pages/scan_figures.dart';
import '../test/support/plan_pages/scan_recording.dart';
import '../test/support/plan_pages/scan_recording_pages.dart';

/// What the page says, and how far down it each line starts, in pixels.
const _lines = [
  ('Invented Wildlife Plan', 200.0),
  ('Owner: Pat Example', 500.0),
  ('Total acres: 212.5', 800.0),
  ('White-tailed deer and turkey', 1100.0),
];

/// A Letter page at 200 dots an inch, its lines 32 pixels high (11.5
/// points), as a form's are.
const _width = 1700;
const _height = 2200;
const _left = 200.0;
const _textSize = 32.0;

Future<ui.Image> _drawPage() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
  for (final (text, top) in _lines) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: _textSize))
      ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF000000)))
      ..addText(text);
    canvas.drawParagraph(
      builder.build()..layout(const ui.ParagraphConstraints(width: 1300)),
      ui.Offset(_left, top),
    );
  }
  final drawing = recorder.endRecording();
  final image = await drawing.toImage(_width, _height);
  drawing.dispose();
  return image;
}

/// Reads [picture], prints what came and how long it took, and gives the
/// lines.
Future<List<PageLine>> _recognize(String what, PagePicture picture) async {
  final clock = Stopwatch()..start();
  final result = await const MlKitPageTextRecognizer().recognize(picture);
  debugPrint(
    'S14-7: $what, ${picture.width} x ${picture.height}, '
    '${clock.elapsedMilliseconds} ms',
  );
  switch (result) {
    case PageTextNotRead(:final error):
      debugPrint('S14-7: $what NOT READ: $error');
      fail('ML Kit did not read $what: $error');
    case PageTextRead(:final lines):
      for (final line in lines) {
        debugPrint(
          'S14-7: $what read "${line.text}", confidence '
          '${line.confidence?.toStringAsFixed(2)}, corners '
          '${[for (final corner in line.corners) (corner.x, corner.y)]}, '
          'words ${[for (final word in line.words) '${word.text} ${word.confidence?.toStringAsFixed(2)}']}',
        );
      }
      return lines;
  }
}

/// [text]'s letters and digits. How well it reads is S14-8's to measure; a
/// stray mark or space doesn't fail this.
String _plain(String text) =>
    text.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

void _expectEveryLine(List<PageLine> lines) => expect([
  for (final line in lines) _plain(line.text),
], unorderedEquals([for (final (text, _) in _lines) _plain(text)]));

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('S14-7: ML Kit reads a drawn page on Android: its words, each '
      'line with its place and confidence', (tester) async {
    final image = await _drawPage();
    // Black on white, so the order of the colors doesn't matter.
    final data = await image.toByteData();
    image.dispose();
    final picture = PagePicture(
      width: _width,
      height: _height,
      bgra: data!.buffer.asUint8List(),
    );
    final lines = await _recognize('drawn page', picture);
    // Again, for the time a page takes once ML Kit has started.
    await _recognize('drawn page again', picture);

    _expectEveryLine(lines);
    for (final (text, top) in _lines) {
      final line = lines.singleWhere(
        (line) => _plain(line.text) == _plain(text),
      );
      expect(line.confidence, inInclusiveRange(0, 1), reason: text);
      expect(line.words, isNotEmpty, reason: text);
      expect(line.corners.first.x, closeTo(_left, 20), reason: text);
      expect(line.corners.first.y, closeTo(top, 30), reason: text);
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('S14-7: the same page is read from a photo file and from a '
      'PDF', (tester) async {
    final folder = await (await getTemporaryDirectory()).createTemp('s14_7_');
    addTearDown(() => folder.delete(recursive: true));

    final image = await _drawPage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final photo = File('${folder.path}/page.png');
    await photo.writeAsBytes(png!.buffer.asUint8List());

    final document = pw.Document()
      ..addPage(
        pw.Page(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(72),
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              for (final (text, _) in _lines)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 90),
                  child: pw.Text(text),
                ),
            ],
          ),
        ),
      );
    final pdf = File('${folder.path}/page.pdf');
    await pdf.writeAsBytes(await document.save());

    for (final (what, open) in [
      ('photo', () => const EnginePhotoPagePictures().photo(photo.path)),
      ('PDF page', () => PdfiumPdfPages().pdfPage(pdf.path, 1)),
    ]) {
      final result = await open();
      debugPrint('S14-7: $what opened: $result');
      expect(result, isA<PagePictured>(), reason: what);
      _expectEveryLine(
        await _recognize(what, (result as PagePictured).picture),
      );
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('S14-8 bar: scans of answers the reader has not seen are read '
      'with no box wrong', (tester) async {
    final clock = Stopwatch()..start();
    final form = parsePlanForm(
      await rootBundle.loadString('assets/forms/pwd_885.json'),
    );
    final fonts = PlanPageFonts({
      for (final file in FormFontFile.values)
        file: Uint8List.sublistView(await rootBundle.load(file.asset)),
    });
    final drawn = <ScanAnswers, (Map<String, String>, PlanPages)>{};
    final notRead = <String>[];
    final flat = ScanFigures();
    final others = ScanFigures();
    final turned = ScanFigures();
    var blurred = 0;
    var recorded = 0;
    for (final (index, page) in scanRecordingPages.indexed) {
      // The step has a limit of its own, and what is printed must be whole.
      if (clock.elapsed > _recordingTime) {
        debugPrint(
          'S14-8: out of time, not recorded: '
          '${scanRecordingPages.skip(index).join('; ')}',
        );
        break;
      }
      final (answers, pages) = drawn[page.answers] ??= () {
        final answers = scanAnswers(form, page.answers);
        return (answers, layOutPlan(form, answers, fonts));
      }();
      final picture = await planPagePicture(
        pages,
        page.number,
        dpi: page.dpi,
        tilt: page.tilt,
        shade: page.shade,
        blur: page.blur,
      );
      // Grays only, so the order of the colors doesn't matter.
      final asked = clock.elapsedMilliseconds;
      final pixels = PagePicture(
        width: picture.width,
        height: picture.height,
        bgra: picture.rgba,
      );
      final result = await const MlKitPageTextRecognizer().recognize(pixels);
      final took = clock.elapsedMilliseconds - asked;
      switch (result) {
        case PageTextNotRead(:final error):
          debugPrint('S14-8: $index, $page NOT READ: $error');
          notRead.add('$page');
        case PageTextRead(:final lines):
          debugPrint('S14-8: $index, $page, ${lines.length} lines, $took ms');
          scanRecordingLines(
            index,
            ScanRecording(
              page: page,
              answers: answers,
              width: picture.width,
              height: picture.height,
              milliseconds: took,
              lines: lines,
              ink: {
                for (final box
                    in pages.pages[page.number - 1].whereType<PlanBox>())
                  box.field.number: picture.ink(box.place),
              },
            ),
          ).forEach(debugPrint);
          // Nobody knew how ML Kit gives the words of a turned page.
          if (page.isTurned) {
            for (final line in lines.take(12)) {
              debugPrint(
                'S14-8 turned: $page: $line, words '
                '${[for (final word in line.words) '$word'].join(', ')}',
              );
            }
          }
          recorded++;
          final read = await placeScannedPage(form, pixels, lines);
          if (page.blur >= 0.8) {
            debugPrint('S14-8 figures: $page: ${read.problem}');
            expect(read.problem, PlanPageProblem.unclear, reason: '$page');
            blurred++;
            break;
          }
          final figures = scanFigures(pages, page.number, read);
          debugPrint(
            'S14-8 figures: $page: ${read.problem ?? figures}'
            '${[for (final wrong in figures.wrong) '\nS14-8 wrong: ${wrong.replaceAll('\n', ' / ')}'].join()}',
          );
          (page.isFlat
                  ? flat
                  : page.isTurned
                  ? turned
                  : others)
              .add(figures);
      }
    }
    debugPrint(
      'S14-8: recorded $recorded of ${scanRecordingPages.length} pages in '
      '${clock.elapsed.inSeconds} s',
    );
    debugPrint('S14-8 figures: all flat pages: $flat');
    debugPrint('S14-8 figures: all tilted, shaded or soft pages: $others');
    debugPrint('S14-8 figures: all turned pages: $turned');
    await debugPrintDone;
    expect(notRead, isEmpty);
    expect(flat.boxes.wrong + others.boxes.wrong + turned.boxes.wrong, 0);
    expect(flat.boxes.unread, lessThanOrEqualTo(flat.boxes.all * 0.05));
    expect(flat.oneLine.right, greaterThanOrEqualTo(flat.oneLine.all * 0.8));
    // A turned page reads as an upright one does (D14-5).
    expect(turned.boxes.unread, lessThanOrEqualTo(turned.boxes.all * 0.05));
    expect(
      turned.oneLine.right,
      greaterThanOrEqualTo(turned.oneLine.all * 0.8),
    );
    expect(turned.boxes.all, greaterThan(100));
    expect(flat.boxes.all, greaterThan(200));
    expect(others.boxes.all, greaterThan(200));
    expect(blurred, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 10)));
}

/// After this no page is started. With the emulator's start and the tests
/// before, it keeps the step within its limit in ci.yml.
const _recordingTime = Duration(minutes: 8);
