// What a text recognizer read on drawn pages of the PWD-885, kept so that
// ordinary tests can run the scan reader on it (S14-8; plan-reading design
// 6.7). Only an Android emulator can run ML Kit, so
// integration_test/text_recognition_test.dart draws the pages there and
// prints a recording of each in the log; a test draws the same page again for its
// pixels. Every answer is invented.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';

import 'plan_page_answers.dart';

/// A set of invented answers: [inventedAnswers]' own settings.
typedef ScanAnswers = ({int seed, double filled, double wrapping, bool long});

Map<String, String> scanAnswers(PlanForm form, ScanAnswers set) =>
    inventedAnswers(
      form,
      seed: set.seed,
      filled: set.filled,
      wrapping: set.wrapping,
      long: set.long,
    );

/// A page to draw and how: `planPagePicture`'s own settings.
final class ScanPage {
  const ScanPage(
    this.answers,
    this.number, {
    this.dpi = 200,
    this.tilt = 0,
    this.shade = 0,
    this.blur = 0,
  });

  final ScanAnswers answers;

  /// The drawn page, from 1. Long answers push the form down, so it isn't
  /// always TPWD's page of that number.
  final int number;
  final double dpi;
  final double tilt;
  final double shade;
  final double blur;

  /// On its side or upside down.
  bool get isTurned => tilt.abs() > 45;

  bool get isFlat => tilt == 0 && shade == 0 && blur == 0 && dpi == 200;

  @override
  String toString() =>
      'seed ${answers.seed} page $number'
      '${dpi == 200 ? '' : ', $dpi dpi'}'
      '${tilt == 0 ? '' : ', tilt $tilt'}'
      '${shade == 0 ? '' : ', shade $shade'}'
      '${blur == 0 ? '' : ', blur $blur'}';
}

/// What was read on one page.
final class ScanRecording {
  const ScanRecording({
    required this.page,
    required this.answers,
    required this.width,
    required this.height,
    required this.milliseconds,
    required this.lines,
    required this.ink,
  });

  final ScanPage page;

  /// The whole form's answers, by their fields' keys, as they were drawn:
  /// a recording stays right when the invented answers change.
  final Map<String, String> answers;

  final int width;
  final int height;
  final int milliseconds;
  final List<PageLine> lines;

  /// How dark each box on the page was on the device, from 0 to 1, by its
  /// field's number, so a test can tell that it draws the same page.
  final Map<int, double> ink;
}

/// What begins a recording's lines in the log.
const scanRecordingTag = 'S14-8 rec';

const _lineLength = 900;

/// [recording], the [index]th, as lines for the log: gzipped JSON in
/// base64. Gzip's checksum shows a line that was lost or cut.
List<String> scanRecordingLines(int index, ScanRecording recording) {
  final ScanRecording(:page, :answers, :lines, :ink) = recording;
  final text = base64.encode(
    gzip.encode(
      utf8.encode(
        jsonEncode({
          'set': [
            page.answers.seed,
            page.answers.filled,
            page.answers.wrapping,
            page.answers.long,
          ],
          'page': page.number,
          'as': [page.dpi, page.tilt, page.shade, page.blur],
          'size': [recording.width, recording.height],
          'ms': recording.milliseconds,
          'answers': answers,
          'ink': {
            for (final MapEntry(:key, :value) in ink.entries)
              '$key': (value * 1000).round(),
          },
          'lines': [
            for (final line in lines)
              [
                line.text,
                ..._placed(line.corners, line.confidence),
                [
                  for (final word in line.words)
                    [word.text, ..._placed(word.corners, word.confidence)],
                ],
              ],
          ],
        }),
      ),
    ),
  );
  final parts = (text.length / _lineLength).ceil();
  return [
    for (var i = 0; i < parts; i++)
      '$scanRecordingTag $index ${i + 1}/$parts '
          '${text.substring(i * _lineLength, min(text.length, (i + 1) * _lineLength))}',
  ];
}

/// A confidence in thousandths, or null, then the corners' numbers.
List<int?> _placed(List<Point<int>> corners, double? confidence) => [
  confidence == null ? null : (confidence * 1000).round(),
  for (final corner in corners) ...[corner.x, corner.y],
];

/// The recordings in [log], whatever else is on or between its lines, in
/// their order. Throws a [FormatException] for one that isn't whole.
List<ScanRecording> parseScanRecordings(String log) {
  final parts = <int, Map<int, String>>{};
  final counts = <int, int>{};
  for (final found in _part.allMatches(log)) {
    final index = int.parse(found[1]!);
    (parts[index] ??= {})[int.parse(found[2]!)] = found[4]!;
    counts[index] = int.parse(found[3]!);
  }
  return [
    for (final index in parts.keys.toList()..sort())
      _parse(
        [
          for (var i = 1; i <= counts[index]!; i++)
            parts[index]![i] ??
                (throw FormatException('Recording $index has no part $i')),
        ].join(),
      ),
  ];
}

final _part = RegExp(
  '$scanRecordingTag (\\d+) (\\d+)/(\\d+) ([A-Za-z0-9+/=]+)',
);

ScanRecording _parse(String text) {
  final read = jsonDecode(
    utf8.decode(gzip.decode(base64.decode(text))),
  ) as Map<String, Object?>;
  final [seed as int, filled as num, wrapping as num, long as bool] =
      read['set']! as List<Object?>;
  final [dpi as num, tilt as num, shade as num, blur as num] =
      read['as']! as List<Object?>;
  final [width as int, height as int] = read['size']! as List<Object?>;
  return ScanRecording(
    page: ScanPage(
      (
        seed: seed,
        filled: filled.toDouble(),
        wrapping: wrapping.toDouble(),
        long: long,
      ),
      read['page']! as int,
      dpi: dpi.toDouble(),
      tilt: tilt.toDouble(),
      shade: shade.toDouble(),
      blur: blur.toDouble(),
    ),
    answers: (read['answers']! as Map<String, Object?>).cast(),
    width: width,
    height: height,
    milliseconds: read['ms']! as int,
    ink: {
      for (final MapEntry(:key, :value)
          in (read['ink']! as Map<String, Object?>).entries)
        int.parse(key): (value! as int) / 1000,
    },
    lines: [
      for (final line
          in (read['lines']! as List<Object?>).cast<List<Object?>>())
        PageLine(
          text: line.first! as String,
          confidence: _confidence(line),
          corners: _corners(line),
          words: [
            for (final word
                in (line.last! as List<Object?>).cast<List<Object?>>())
              PageWord(
                text: word.first! as String,
                confidence: _confidence(word),
                corners: _corners(word),
              ),
          ],
        ),
    ],
  );
}

double? _confidence(List<Object?> placed) {
  final thousandths = placed[1] as int?;
  return thousandths == null ? null : thousandths / 1000;
}

List<Point<int>> _corners(List<Object?> placed) => [
  for (var i = 2; i < 10; i += 2)
    Point(placed[i]! as int, placed[i + 1]! as int),
];
