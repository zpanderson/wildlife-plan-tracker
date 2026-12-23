// The recordings of what ML Kit reads on drawn pages (S14-8):
// test/support/plan_pages/scan_recording.dart.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';

import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/plan_page_pictures.dart';
import '../../support/plan_pages/scan_recording.dart';
import '../../support/plan_pages/scan_recording_pages.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = PlanPageFonts.fromFiles();

  const corners = [Point(1, 2), Point(30, 4), Point(29, 16), Point(0, 14)];
  ScanRecording recording(int words) => ScanRecording(
    page: const ScanPage(
      (seed: 5, filled: 0.3, wrapping: 0.4, long: true),
      2,
      tilt: -2,
      shade: 0.3,
    ),
    answers: const {'part1.owner_name': 'Pat “Example” №'},
    width: 1700,
    height: 2200,
    milliseconds: 9078,
    ink: const {14: 0, 15: 0.187},
    lines: [
      for (var i = 0; i < words; i++)
        PageLine(
          text: 'Owner ${i * i * 7919}',
          corners: corners,
          confidence: i.isEven ? 0.85 : null,
          words: [
            PageWord(text: 'Owner', corners: corners, confidence: i / words),
          ],
        ),
    ],
  );

  String logged(List<String> lines) => [
    for (final line in lines)
      'Build a report\tRecognize\t2026-12-23T22:59:23.4400Z $line\r',
    '2026-12-23T22:59:24Z 00:19 +1: another line',
  ].join('\n');

  test('S14-8: a recording comes back from a log as it was', () {
    final first = recording(2);
    final second = recording(900);
    final lines = [
      ...scanRecordingLines(0, first),
      ...scanRecordingLines(1, second),
    ];
    expect(lines.length, greaterThan(4));
    expect(lines.every((line) => line.length < 1000), isTrue);
    final read = parseScanRecordings(logged(lines));
    expect(read, hasLength(2));
    for (final (i, was) in [first, second].indexed) {
      final now = read[i];
      expect('${now.page}', '${was.page}');
      expect(now.page.answers, was.page.answers);
      expect(now.answers, was.answers);
      expect((now.width, now.height), (1700, 2200));
      expect(now.milliseconds, 9078);
      expect(now.ink, was.ink);
      expect('${now.lines}', '${was.lines}');
      expect(now.lines.last.words.single.text, 'Owner');
      expect(
        now.lines.last.words.single.confidence,
        closeTo(was.lines.last.words.single.confidence!, 0.0005),
      );
    }
  });

  test('S14-8: a recording with a line lost or changed is refused', () {
    final lines = scanRecordingLines(0, recording(900));
    expect(
      () => parseScanRecordings(logged([...lines]..removeAt(1))),
      throwsFormatException,
    );
    final changed = lines[1].replaceRange(400, 404, 'AAAA');
    expect(
      () => parseScanRecordings(logged([...lines]..[1] = changed)),
      throwsFormatException,
    );
  });

  test('S14-8: every page to record is a page of its answers, and none is '
      'there twice', () {
    final counts = <ScanAnswers, int>{};
    for (final page in scanRecordingPages) {
      final count = counts[page.answers] ??= layOutPlan(
        planForm,
        scanAnswers(planForm, page.answers),
        fonts,
      ).pages.length;
      expect(page.number, inInclusiveRange(1, count), reason: '$page');
    }
    expect({
      for (final page in scanRecordingPages) '$page',
    }, hasLength(scanRecordingPages.length));
  });

  test(
    'S14-8: the ink in a drawn box is known however the page is turned',
    () async {
      final pages = layOutPlan(planForm, {'part2.high_fence.no': 'X'}, fonts);
      double ink(PlanPicture picture, String key) => picture.ink(
        pages.pages.first
            .whereType<PlanBox>()
            .singleWhere((box) => box.field.key == key)
            .place,
      );
      for (final tilt in [0.0, 6.0, -4.0]) {
        final picture = await planPagePicture(pages, 1, tilt: tilt);
        expect(ink(picture, 'part2.high_fence.no'), greaterThan(0.12));
        expect(ink(picture, 'part2.high_fence.yes'), lessThan(0.01));
      }
    },
  );
}
