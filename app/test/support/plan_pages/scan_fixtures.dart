// What ML Kit read on an Android emulator on drawn pages of the PWD-885
// (S14-8), for the scan reader's tests: the words and their places, without
// what the reader doesn't use. Every answer is invented.
//
// Seed 801's pages are the ones the reader's numbers were set on
// (core/domain/plan_reading/scan_limits.dart), and seed 802's only checked
// them. Seeds 803 and 804 were first read by the emulator, where 803's page 4
// showed how the page's size has to be told. They all came from runs of
// integration_test/text_recognition_test.dart.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scan_row_finder.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';

import '../plan_answer_fixtures.dart';
import 'plan_page_layout.dart';
import 'plan_page_pictures.dart';
import 'scan_figures.dart';
import 'scan_recording.dart';

const tunedSeed = 801;
const checkedSeed = 802;
const emulatorSeeds = [803, 804];

final scanRecordings = parseScanRecordings(
  File('test/core/domain/plan_reading/fixtures/scan_recordings.txt')
      .readAsStringSync(),
);

/// The recording of page [number] of [seed]'s answers, flat unless
/// [blur]red.
ScanRecording scanRecording(int seed, int number, {double blur = 0}) =>
    scanRecordings.singleWhere(
      (recording) =>
          recording.page.answers.seed == seed &&
          recording.page.number == number &&
          (blur == 0
              ? recording.page.isFlat
              : recording.page.blur == blur && recording.page.tilt == 0),
    );

/// [recording]'s page, drawn again, as the reader is given it.
Future<PagePicture> scanPicture(
  ScanRecording recording,
  PlanPageFonts fonts,
) async {
  final ScanPage(:number, :dpi, :tilt, :shade, :blur) = recording.page;
  final picture = await planPagePicture(
    layOutPlan(planForm, recording.answers, fonts),
    number,
    dpi: dpi,
    tilt: tilt,
    shade: shade,
    blur: blur,
  );
  // Black, white and gray, so red and blue are the same.
  return PagePicture(
    width: picture.width,
    height: picture.height,
    bgra: picture.rgba,
  );
}

final scanFormRows = ScanFormRows(planForm);

/// What the reader makes of [recording].
Future<ScannedPlanPage> readRecording(
  ScanRecording recording,
  PlanPageFonts fonts,
) async => readScannedPage(
  planForm,
  scanFormRows,
  await scanPicture(recording, fonts),
  recording.lines,
);

/// How well [read] is what was drawn on [recording]'s page.
ScanFigures recordingFigures(
  ScanRecording recording,
  PlanPageFonts fonts,
  ScannedPlanPage read,
) => scanFigures(
  layOutPlan(planForm, recording.answers, fonts),
  recording.page.number,
  read,
);

/// [picture] and [lines] as they are when the page is turned clockwise by
/// [quarters] quarter turns: the words as they were read upright, at the
/// turned places.
({PagePicture picture, List<PageLine> lines}) turnedPage(
  PagePicture picture,
  List<PageLine> lines,
  int quarters,
) {
  if (quarters == 0) return (picture: picture, lines: lines);
  final PagePicture(:width, :height) = picture;
  final from = Uint32List.sublistView(picture.bgra);
  final to = Uint32List(from.length);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      to[x * height + height - 1 - y] = from[y * width + x];
    }
  }
  List<Point<int>> turned(List<Point<int>> corners) => [
    for (final corner in corners) Point(height - corner.y, corner.x),
  ];
  return turnedPage(
    PagePicture(width: height, height: width, bgra: Uint8List.sublistView(to)),
    [
      for (final line in lines)
        PageLine(
          text: line.text,
          corners: turned(line.corners),
          confidence: line.confidence,
          words: [
            for (final word in line.words)
              PageWord(
                text: word.text,
                corners: turned(word.corners),
                confidence: word.confidence,
              ),
          ],
        ),
    ],
    quarters - 1,
  );
}
