// QA of Sprint 14, round 3 (S14-7, S14-8): files a landowner could attach,
// through the app's own picture code and readers. Only the recognizer is a
// fake: it gives what ML Kit read on the emulator. Every answer is invented.
import 'dart:async';
import 'dart:io';
import 'dart:math' show Point;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart' show getCrc32;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/reading/pdf_plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/scan_reader.dart';

import '../../support/page_text_fakes.dart';
import '../../support/pdf_password.dart';
import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/plan_page_pdf.dart';
import '../../support/plan_pages/scan_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final folder = Directory.systemTemp.createTempSync('scan_qa');
  final pdf = PdfiumPdfPages(cacheFolder: () async => folder);
  final fonts = PlanPageFonts.fromFiles();
  tearDownAll(() => folder.deleteSync(recursive: true));

  PlanSourceFile write(String name, List<int> bytes) {
    final file = File('${folder.path}/$name')..writeAsBytesSync(bytes);
    return PlanSourceFile(name: name, path: file.path);
  }

  ScanReader reader(PageTextRecognizer recognizer) => ScanReader(
    form: () async => planForm,
    lists: () async => planLists,
    today: () => DateTime(2026, 12, 24),
    pdfPages: pdf,
    pdfPictures: pdf,
    photos: const EnginePhotoPagePictures(),
    recognizer: recognizer,
  );

  Future<PlanReading> attached(PlanSourceFile file) => PdfPlanReader(
    form: () async => planForm,
    lists: () async => planLists,
    today: () => DateTime(2026, 12, 24),
    text: pdf,
  ).read(file);

  final plan = [for (var n = 1; n <= 10; n++) scanRecording(tunedSeed, n)];
  final laidOut = layOutPlan(planForm, plan.first.answers, fonts);
  // PDFium draws the spaces in an empty field as bars, which a printed page
  // doesn't have.
  final drawn = PlanPages(laidOut.form, laidOut.fonts, laidOut.answers, [
    for (final page in laidOut.pages)
      [
        for (final mark in page)
          if (mark is! PlanText || mark.text.trim().isNotEmpty) mark,
      ],
  ]);
  FakePageTextRecognizer recorded() => FakePageTextRecognizer([
    for (final page in plan) PageTextRead(page.lines),
  ]);

  Future<PlanReading> scan(PlanSourceFile file, PageTextRecognizer by) async =>
      (await reader(by).read(file, onPage: (_, _) {}, isStopped: () => false))!;

  for (final as in ScannedAs.values) {
    test('QA S14-8, round 3: a scan with the scanner\'s hidden text '
        '(${as.name}) is offered as a scan, then read with nothing '
        'ticked', () async {
      final file = write(
        '${as.name}.pdf',
        await planPagesPdf(drawn, scannedAs: as),
      );
      expect((await attached(file)).outcome, PlanReadOutcome.scan);
      final reading = await scan(file, recorded());
      expect(reading.outcome, PlanReadOutcome.read);
      expect(reading.pagesNotRead, isEmpty);
      expect(reading.answered, greaterThan(80));
      expect(reading.readBy, PlanReadBy.scan);
    });
  }

  test('QA S14-8, round 3: an empty, a cut and a locked PDF say they can\'t '
      'be read, before a scan is offered', () async {
    final whole = await planPagesPdf(drawn, scannedAs: ScannedAs.whole);
    for (final file in [
      write('empty.pdf', const []),
      write('cut.pdf', whole.sublist(0, whole.length ~/ 2)),
      write('locked.pdf', passwordPdf()),
    ]) {
      expect(
        readingLine(await attached(file)),
        "This file couldn't be read. It may be damaged or need a password. "
        "It's kept with your plan.",
        reason: file.name,
      );
    }
  });

  test('QA S14-8, round 3: a PDF of 40 pages, 30 of them maps and letters, '
      'is read, and says which pages aren\'t the form', () async {
    final file = write(
      'forty.pdf',
      await planPagesPdf(
        PlanPages(drawn.form, drawn.fonts, drawn.answers, [
          for (var i = 0; i < 4; i++) ...drawn.pages,
        ]),
        scannedAs: ScannedAs.whole,
      ),
    );
    final asked = <int>[];
    final reading = (await reader(
      FakePageTextRecognizer([
        for (final page in plan) PageTextRead(page.lines),
        ...List.filled(30, const PageTextRead([])),
      ]),
    ).read(file, onPage: (n, _) => asked.add(n), isStopped: () => false))!;
    expect(asked, [for (var n = 1; n <= 40; n++) n]);
    expect(reading.outcome, PlanReadOutcome.read);
    expect(reading.pagesNotRead, hasLength(30));
    expect(readingLine(reading), contains('39 and 40 don\'t look like'));
  });

  test('QA S14-7, round 3: an empty, a cut and an enormous photo can\'t be '
      'read, and the plan\'s other photos are', () async {
    final whole = await _png(await scanPicture(plan.first, fonts));
    final huge = Uint8List.fromList(whole);
    // The size in the PNG's header, then the header's checksum.
    ByteData.sublistView(huge)
      ..setUint32(16, 30000)
      ..setUint32(20, 30000)
      ..setUint32(29, getCrc32(huge.sublist(12, 29)));
    final photos = reader(
      FakePageTextRecognizer([PageTextRead(plan.first.lines)]),
    );
    for (final (name, bytes, problem) in [
      ('empty.jpg', Uint8List(0), PlanPageProblem.failed),
      ('cut.png', whole.sublist(0, 30), PlanPageProblem.failed),
      ('huge.png', huge, PlanPageProblem.failed),
      ('whole.png', whole, null),
    ]) {
      final page = await photos.readPhoto(
        write(name, bytes),
        isStopped: () => false,
      );
      expect(page!.problem, problem, reason: name);
    }
  });

  // A phone held flat over a page can store the wrong turn, and a scanner
  // can be fed a page the wrong way. The words are as the recognizer gave
  // them upright, at the turned places.
  test('QA S14-8 D14-5: a page of the plan that is turned gives the upright '
      "one's answers", () async {
    final page = plan.first;
    final upright = await scanPicture(page, fonts);
    PlanReading said(int quarters) {
      final turned = turnedPage(upright, page.lines, quarters);
      return readPhotographedPlan(
        planForm,
        [
          (
            name: 'IMG_1.jpg',
            page: readScannedPage(
              planForm,
              scanFormRows,
              turned.picture,
              turned.lines,
            ),
          ),
        ],
        lists: planLists,
        today: DateTime(2026, 12, 24),
      );
    }

    final answered = said(0).answered;
    expect(answered, greaterThan(20));
    for (final quarters in [1, 2, 3]) {
      expect(said(quarters).answered, answered, reason: '$quarters');
    }
  });

  // A plan often has a map attached, whose names run along roads and fences.
  test('QA S14-8 D14-8, round 4: a map with words in two directions is to be '
      "turned only if it's a page of the form", () async {
    PageLine words(String text, int x, int y, {bool isDown = false}) {
      final long = text.length * 14;
      final corners = isDown
          ? [
              Point(x, y),
              Point(x, y + long),
              Point(x - 28, y + long),
              Point(x - 28, y),
            ]
          : [
              Point(x, y),
              Point(x + long, y),
              Point(x + long, y + 28),
              Point(x, y + 28),
            ];
      return PageLine(
        text: text,
        corners: corners,
        confidence: 0.9,
        words: [PageWord(text: text, corners: corners, confidence: 0.9)],
      );
    }

    final page = readScannedPage(
      planForm,
      scanFormRows,
      await scanPicture(plan.first, fonts),
      [
        words('Creek', 200, 200),
        words('Pasture', 300, 500),
        words('Highway', 900, 500, isDown: true),
        words('Fence', 1200, 700, isDown: true),
      ],
    );
    expect(page.problem, PlanPageProblem.turned);
    expect(
      pagesNotReadTexts([
        (page: 11, of: 11, photo: null, problem: page.problem!),
      ]),
      [
        "Page 11 couldn't be read. If it's a page of TPWD's plan form, turn it "
            'the right way up and add it again.',
      ],
    );
  });
}

/// [picture] as a photo's file.
Future<Uint8List> _png(PagePicture picture) async {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    picture.bgra,
    picture.width,
    picture.height,
    ui.PixelFormat.bgra8888,
    done.complete,
  );
  final image = await done.future;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
