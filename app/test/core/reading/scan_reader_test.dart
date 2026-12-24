// S14-8: reading a scan page by page, from its pictures to what the plan
// says (core/reading/scan_reader.dart).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/page_text_recognizer.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';
import 'package:wildlife_plan_tracker/core/reading/plan_reader.dart';
import 'package:wildlife_plan_tracker/core/reading/scan_reader.dart';

import '../../support/page_text_fakes.dart';
import '../../support/pdf_page_fakes.dart';
import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/scan_fixtures.dart';

const _pdf = PlanSourceFile(name: 'Plan.pdf', path: '/store/plan.pdf');
const _photo = PlanSourceFile(name: 'Page 3.JPG', path: '/store/page.jpg');
const _empty = PageTextRead([]);

ScanReader _reader({
  int? pages,
  FakePagePictures? pictures,
  required PageTextRecognizer recognizer,
  ScannedPagePlacer placePage = placeScannedPage,
}) {
  final pagePictures = pictures ?? FakePagePictures();
  return ScanReader(
    form: () async => planForm,
    lists: () async => planLists,
    today: () => DateTime(2026, 12, 24),
    pdfPages: FakePdfPages(
      counts: {if (pages != null) 'plan.pdf': PdfPagesCounted(pages)},
    ),
    pdfPictures: pagePictures,
    photos: pagePictures,
    recognizer: recognizer,
    placePage: placePage,
  );
}

Future<PlanReading?> _read(
  ScanReader reader,
  PlanSourceFile file, {
  void Function(int page, int of)? onPage,
  bool Function()? isStopped,
}) => reader.read(
  file,
  onPage: onPage ?? (_, _) {},
  isStopped: isStopped ?? () => false,
);

/// Gives each page only once it is told to.
class _SlowRecognizer implements PageTextRecognizer {
  final waiting = <Completer<PageTextResult>>[];

  @override
  Future<PageTextResult> recognize(_) {
    waiting.add(Completer());
    return waiting.last.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('S14-8: a scanned PDF is read page by page, in an isolate, to what '
      'the plan says', () async {
    final fonts = PlanPageFonts.fromFiles();
    final recordings = [
      scanRecording(tunedSeed, 1),
      scanRecording(tunedSeed, 2),
      scanRecording(tunedSeed, 3, blur: 1),
    ];
    final pictures = FakePagePictures({
      for (final (i, recording) in recordings.indexed)
        i + 1: PagePictured(await scanPicture(recording, fonts)),
    });
    final recognizer = FakePageTextRecognizer([
      for (final recording in recordings) PageTextRead(recording.lines),
    ]);
    final pages = <(int, int)>[];
    final reading = await _read(
      _reader(pages: 3, pictures: pictures, recognizer: recognizer),
      _pdf,
      onPage: (page, of) => pages.add((page, of)),
    );
    expect(pages, [(1, 3), (2, 3), (3, 3)]);
    expect(reading!.outcome, PlanReadOutcome.read);
    expect(reading.readBy, PlanReadBy.scan);
    expect(reading.answered, greaterThan(20));
    expect(reading.pagesNotRead, [
      (page: 3, of: 3, problem: PlanPageProblem.unclear, photo: null),
    ]);
  });

  test('S14-8: a photo is one page, which never throws', () async {
    Future<PlanPageProblem?> problem(
      PageTextResult text, [
      PagePictureResult? picture,
    ]) async {
      final reader = _reader(
        pictures: FakePagePictures({1: ?picture}),
        recognizer: FakePageTextRecognizer([text]),
      );
      final page = await reader.readPhoto(_photo, isStopped: () => false);
      return page!.problem;
    }

    expect(await problem(_empty), PlanPageProblem.notTheForm);
    expect(await problem(const PageTextNotRead('no')), PlanPageProblem.failed);
    expect(
      await problem(
        _empty,
        const PageNotPictured(PageNotPicturedReason.damaged),
      ),
      PlanPageProblem.failed,
    );
  });

  test('S14-8: a photo reader only says that a photo is a scan', () async {
    const reader = PhotoPlanReader();
    for (final (name, reads) in [
      ('Page 1.jpg', true),
      ('PAGE.JPEG', true),
      ('a.png', true),
      ('a.heic', true),
      ('a.tiff', false),
      ('Plan.pdf', false),
      ('Plan.docx', false),
      ('jpg', false),
    ]) {
      expect(
        reader.reads(PlanSourceFile(name: name, path: '')),
        reads,
        reason: name,
      );
    }
    expect((await reader.read(_photo)).outcome, PlanReadOutcome.scan);
  });

  test('S14-8: a page that fails is said, and a file that does gives '
      'nothing', () async {
    // Page 1 has no picture, and the recognizer fails on page 2.
    final reading = await _read(
      _reader(
        pages: 2,
        pictures: FakePagePictures(const {
          1: PageNotPictured(PageNotPicturedReason.damaged),
        }),
        recognizer: FakePageTextRecognizer(const [PageTextNotRead('no')]),
      ),
      _pdf,
    );
    expect(reading!.outcome, PlanReadOutcome.unreadable);
    expect(
      reading.pagesNotRead.map((page) => page.problem),
      everyElement(PlanPageProblem.failed),
    );
    // Not a PDF that opens.
    final damaged = await _read(
      _reader(recognizer: FakePageTextRecognizer(const [])),
      _pdf,
    );
    expect(damaged!.outcome, PlanReadOutcome.unreadable);
    // Placing the page fails: nothing is thrown.
    final broken = await _read(
      _reader(
        pages: 1,
        recognizer: FakePageTextRecognizer(const [_empty]),
        placePage: (_, _, _) async => throw StateError('no'),
      ),
      _pdf,
    );
    expect(broken!.outcome, PlanReadOutcome.unreadable);
  });

  test('S14-8: once stopped, no other page is asked for', () async {
    final pictures = FakePagePictures();
    var stopped = false;
    final reading = await _read(
      _reader(
        pages: 9,
        pictures: pictures,
        recognizer: FakePageTextRecognizer(List.filled(9, _empty)),
        placePage: (_, _, _) async {
          stopped = pictures.asked.length == 2;
          return const ScannedPlanPage();
        },
      ),
      _pdf,
      isStopped: () => stopped,
    );
    expect(reading, isNull);
    expect(pictures.asked, [1, 2]);
  });

  test('S14-8: two scans take turns, so one page is in memory', () async {
    final slow = _SlowRecognizer();
    final pictures = FakePagePictures();
    final reader = _reader(
      pictures: pictures,
      recognizer: slow,
      placePage: (_, _, _) async => const ScannedPlanPage(),
    );
    final both = [
      for (var i = 0; i < 2; i++)
        reader.readPhoto(_photo, isStopped: () => false),
    ];
    await pumpEventQueue();
    expect(pictures.asked, hasLength(1));
    slow.waiting.first.complete(_empty);
    await pumpEventQueue();
    expect(pictures.asked, hasLength(2));
    slow.waiting.last.complete(_empty);
    await Future.wait(both);
  });
}
