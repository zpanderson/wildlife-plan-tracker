// The scan reader on what ML Kit read on drawn pages (S14-8; plan-reading
// design 6.6 and section 9's bar). Its figures are printed; which seed is which
// is in scan_fixtures.dart.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_ticks.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scan_boxes.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scan_page_words.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scan_row_finder.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/pdf_report_renderer.dart';

import '../../../support/forms/form_render_job.dart';
import '../../../support/pdfium_words.dart';
import '../../../support/plan_answer_fixtures.dart';
import '../../../support/plan_pages/plan_page_layout.dart';
import '../../../support/plan_pages/scan_figures.dart';
import '../../../support/plan_pages/scan_fixtures.dart';
import '../../../support/plan_pages/scan_recording.dart';

/// [text] as recognized on one level line, each letter 12 pixels wide.
PageLine _typed(String text, int left, int top) {
  List<Point<int>> corners(int from, int to) => [
    Point(left + from * 12, top),
    Point(left + to * 12, top),
    Point(left + to * 12, top + 29),
    Point(left + from * 12, top + 29),
  ];
  return PageLine(
    text: text,
    corners: corners(0, text.length),
    confidence: 0.9,
    words: [
      for (final word in RegExp(r'\S+').allMatches(text))
        PageWord(
          text: word[0]!,
          corners: corners(word.start, word.end),
          confidence: 0.9,
        ),
    ],
  );
}

/// [text] as recognized on a page at 200 dots an inch, from [x] and over
/// [baseline] in points.
PageLine _word(String text, double x, double baseline) {
  Point<int> at(double x, double y) =>
      Point((x * 200 / 72).round(), (y * 200 / 72).round());
  final right = x + text.length * 5;
  final corners = [
    at(x, baseline - 8.9),
    at(right, baseline - 8.9),
    at(right, baseline + 1.7),
    at(x, baseline + 1.7),
  ];
  return PageLine(
    text: text,
    corners: corners,
    confidence: 0.9,
    words: [PageWord(text: text, corners: corners, confidence: 0.9)],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = PlanPageFonts.fromFiles();
  late final Map<ScanRecording, ScannedPlanPage> read;

  setUpAll(() async {
    read = {
      for (final recording in scanRecordings)
        recording: await readRecording(recording, fonts),
    };
  });

  /// The figures of the pages of [seed] that [which] picks, printed.
  ScanFigures figures(
    int seed,
    String name,
    bool Function(ScanPage page) which,
  ) {
    final sum = ScanFigures();
    var pages = 0;
    read.forEach((recording, page) {
      if (recording.page.answers.seed != seed || !which(recording.page)) {
        return;
      }
      expect(page.problem, isNull, reason: '${recording.page}');
      sum.add(recordingFigures(recording, fonts, page));
      pages++;
    });
    expect(pages, greaterThan(0));
    printOnFailure('$name: $sum\n${sum.wrong.join('\n')}');
    // The report quotes these.
    // ignore: avoid_print
    print(
      'S14-8, seed $seed, $name, $pages pages: $sum'
      '${[for (final wrong in sum.wrong) '\n  wrong: ${wrong.replaceAll('\n', ' / ')}'].join()}',
    );
    return sum;
  }

  bool isTilted(ScanPage page) =>
      page.tilt != 0 && page.shade == 0 && page.blur == 0;

  for (final seed in [tunedSeed, checkedSeed, ...emulatorSeeds]) {
    test('S14-8 bar: on flat pages no box is wrong, at most 5% can\'t be '
        'told, and 80% of one-line values are exact (seed $seed)', () {
      final flat = figures(seed, 'flat', (page) => page.isFlat);
      expect(flat.boxes.wrong, 0);
      expect(flat.boxes.unread, lessThanOrEqualTo(flat.boxes.all * 0.05));
      expect(flat.oneLine.right, greaterThanOrEqualTo(flat.oneLine.all * 0.8));
      // An empty blank never gives words.
      expect(flat.empty.wrong, 0);
    });

    test('S14-8 bar: on tilted pages no box is wrong (seed $seed)', () {
      final tilted = figures(seed, 'tilted', isTilted);
      expect(tilted.boxes.wrong, 0);
      expect(tilted.boxes.unread, lessThanOrEqualTo(tilted.boxes.all * 0.05));
      expect(tilted.empty.wrong, 0);
    });

    test('S14-8 bar: in a shadow, a little soft or small, no box is wrong '
        '(seed $seed)', () {
      final other = figures(
        seed,
        'shaded, soft or small',
        (page) => !page.isFlat && !isTilted(page) && page.blur < 0.8,
      );
      expect(other.boxes.wrong, 0);
      expect(other.empty.wrong, 0);
    });

    test('S14-8 bar: a blurred page gives nothing (seed $seed)', () {
      final blurred = {
        for (final MapEntry(key: recording, value: page) in read.entries)
          if (recording.page.answers.seed == seed && recording.page.blur >= 0.8)
            '${recording.page}': page,
      };
      expect(blurred, isNotEmpty);
      blurred.forEach((name, page) {
        expect(page.problem, PlanPageProblem.unclear, reason: name);
        expect(page.fields, isEmpty, reason: name);
      });
    });
  }

  ScannedPlanPage flat(int number) => read[scanRecording(tunedSeed, number)]!;
  PlanReading reading(List<ScannedPlanPage> pages) => readScannedPlan(
    planForm,
    pages,
    lists: planLists,
    today: DateTime(2026, 12, 24),
  );

  test('S14-8 bar: a whole form\'s ten pages are one plan, and every value '
      'in it starts unticked', () {
    final plan = reading([for (var n = 1; n <= 10; n++) flat(n)]);
    expect(plan.outcome, PlanReadOutcome.read);
    expect(plan.readBy, PlanReadBy.scan);
    expect(plan.pagesNotRead, isEmpty);
    // Its only blank has a lone "y", which the recognizer didn't see: the
    // ink there says that the blank isn't empty.
    expect(
      plan.partsNotRead.single.title,
      startsWith('I certify that the above information'),
    );
    expect(plan.values, isNotEmpty);
    expect(plan.practices, isNotEmpty);
    for (final certainty in [
      for (final value in plan.values) value.certainty,
      for (final practice in plan.practices) ...[
        practice.certainty,
        ?practice.amount?.certainty,
      ],
    ]) {
      expect(certainty, isNot(ReadCertainty.exact));
    }
    // Everything ticked in it was ticked on the form.
    final answers = scanRecording(tunedSeed, 1).answers;
    for (final practice in plan.practices) {
      final ticked = practice.items.any(
        (item) => planForm.fields.any(
          (field) => field.item == item && answers.containsKey(field.key),
        ),
      );
      expect(ticked, isTrue, reason: '$practice');
    }
  });

  test('S14-8: any part of a page says how large the page is', () {
    // On some pages every long label is after a box, whose tick pulls it.
    for (final recording in scanRecordings.where((r) => r.page.isFlat)) {
      final lines = scanLines(
        recording.lines,
        ScanFrame(turn: 0, scale: 72 / 200),
        1,
      );
      final part = (lines.length * 0.4).round();
      for (var first = 0; first + part <= lines.length; first += 7) {
        final size = scanScale(
          scanFormRows,
          lines.sublist(first, first + part),
        );
        expect(
          size?.scale,
          closeTo(1, 0.02),
          reason: '${recording.page} from line $first',
        );
      }
    }
  });

  test('S14-8 D14-5: a page turned a quarter, a half or three quarters is '
      'read as the upright one is', () async {
    for (final recording in [
      scanRecording(tunedSeed, 6),
      scanRecording(checkedSeed, 5),
      // Turned a little too.
      scanRecordings.singleWhere(
        (r) => '${r.page}' == 'seed ${emulatorSeeds.last} page 6, tilt 5.0',
      ),
    ]) {
      final picture = await scanPicture(recording, fonts);
      final upright = recordingFigures(recording, fonts, read[recording]!);
      for (final quarters in [1, 2, 3]) {
        final turned = turnedPage(picture, recording.lines, quarters);
        final page = readScannedPage(
          planForm,
          scanFormRows,
          turned.picture,
          turned.lines,
        );
        final reason = '${recording.page}, $quarters quarters: ${page.problem}';
        final figures = recordingFigures(recording, fonts, page);
        expect(figures.boxes.right, upright.boxes.right, reason: reason);
        expect(figures.boxes.wrong, 0, reason: reason);
        expect(figures.empty.wrong, 0, reason: reason);
        expect(
          figures.oneLine.right,
          closeTo(upright.oneLine.right, 1),
          reason: reason,
        );
      }
    }
  });

  test('S14-8 D14-5: a page whose words don\'t say which way up it is looks '
      'turned, and isn\'t called another form', () async {
    final recording = scanRecording(tunedSeed, 6);
    final picture = await scanPicture(recording, fonts);
    PlanPageProblem? problem(List<PageLine> lines) =>
        readScannedPage(planForm, scanFormRows, picture, lines).problem;
    final down = turnedPage(picture, recording.lines, 1).lines;
    expect(
      problem([
        for (final (i, line) in recording.lines.indexed)
          i.isEven ? line : down[i],
      ]),
      PlanPageProblem.turned,
    );
    // However few they are.
    expect(
      problem([recording.lines[0], recording.lines[2], down[1]]),
      PlanPageProblem.turned,
    );
    // Boxes round words that run down, with corners as if they ran across.
    PageWord boxed(PageWord word) => PageWord(
      text: word.text,
      confidence: word.confidence,
      corners: [for (var i = 0; i < 4; i++) word.corners[(i + 3) % 4]],
    );
    expect(
      problem([
        for (final line in down)
          PageLine(
            text: line.text,
            confidence: line.confidence,
            corners: [for (var i = 0; i < 4; i++) line.corners[(i + 3) % 4]],
            words: [...line.words.map(boxed)],
          ),
      ]),
      PlanPageProblem.turned,
    );
  });

  test('S14-8: a photo of one page says nothing of the others', () {
    final plan = reading([flat(3)]);
    expect(plan.outcome, PlanReadOutcome.read);
    expect(plan.partsNotRead, isEmpty);
    expect(plan.partsPartlyRead, isEmpty);
    expect(plan.practices, isNotEmpty);
  });

  test('S14-8: with a page too unclear, the rest is read and its parts are '
      'said to be missing', () {
    final blurred = read[scanRecording(tunedSeed, 3, blur: 1)]!;
    final plan = reading([flat(1), flat(2), blurred, flat(4)]);
    expect(plan.outcome, PlanReadOutcome.read);
    expect(plan.pagesNotRead, [
      (page: 3, of: 4, problem: PlanPageProblem.unclear, photo: null),
    ]);
    // The app can't know what was on it.
    expect([...plan.partsNotRead, ...plan.partsPartlyRead], isNotEmpty);
    expect(plan.values, isNotEmpty);
  });

  test('S14-8: a page that is there twice gives no values, only its words', () {
    final once = joinScannedPages(planForm, [flat(1), flat(2)]);
    final twice = joinScannedPages(planForm, [flat(1), flat(1), flat(2)]);
    final first = flat(1).fields.keys.toSet();
    expect(once.fields.map((f) => f.number), containsAll(first));
    expect(
      twice.fields.map((f) => f.number).toSet().intersection(first),
      isEmpty,
    );
    expect(
      twice.loose.map((l) => l.text),
      contains('Eastern bluebird, wood duck'),
    );
  });

  group('S14-8: photos of a plan\'s pages', () {
    PlanPhoto photo(String name, ScannedPlanPage page) =>
        (name: name, page: page);
    Map<int, String> fields(List<PlanPhoto> photos) => {
      for (final answer in joinPhotos(planForm, photos).fields)
        answer.number: answer.text,
    };
    List<PlanPhoto> all(Iterable<int> numbers) => [
      for (final n in numbers) photo('$n.jpg', flat(n)),
    ];

    test('S14-8: in any order they are the same plan', () {
      final inOrder = fields(all([for (var n = 1; n <= 10; n++) n]));
      expect(inOrder.length, greaterThan(450));
      expect(fields(all([7, 2, 10, 1, 5, 9, 3, 8, 6, 4])), inOrder);
      expect(inOrder, {
        for (final answer in joinScannedPages(planForm, [
          for (var n = 1; n <= 10; n++) flat(n),
        ]).fields)
          answer.number: answer.text,
      });
    });

    test('S14-8: a page photographed twice is there once, from the clearer '
        'photo', () {
      final tilted = read.entries
          .singleWhere(
            (e) => '${e.key.page}' == 'seed $tunedSeed page 6, tilt 4.0',
          )
          .value;
      final clear = flat(6);
      expect(clear.clarity, isNot(tilted.clarity));
      final better = clear.clarity > tilted.clarity ? clear : tilted;
      for (final photos in [
        [photo('a', clear), photo('b', tilted)],
        [photo('b', tilted), photo('a', clear)],
      ]) {
        final joined = joinPhotos(planForm, photos);
        final texts = {for (final f in joined.fields) f.number: f.text};
        expect(texts.length, joined.fields.length);
        better.fields.forEach((number, text) {
          if (text.isNotEmpty) expect(texts[number], text);
        });
        expect(joined.fields.length, greaterThanOrEqualTo(60));
      }
    });

    ScannedPlanPage page(
      Map<String, String> answers, {
      double clarity = 0.9,
      ({int first, int last}) rows = (first: 0, last: 20),
    }) => ScannedPlanPage(
      fields: {
        for (final MapEntry(:key, :value) in answers.entries)
          planForm.fieldByKey(key)!.number: value,
      },
      rows: rows,
      clarity: clarity,
    );

    test('S14-8: where two photos of a page differ, the answer says to '
        'check it, and nothing is lost', () {
      final soft = page({
        'part2.total_acreage': '2125',
        'part2.high_fence.yes': 'X',
        'part1.owner_name': 'PAT  Example',
        'part1.tract_name': 'North',
      }, clarity: 0.8);
      final sharp = page({
        'part2.total_acreage': '212.5',
        'part2.high_fence.yes': '',
        'part1.owner_name': 'Pat Example',
      });
      final plan = readPhotographedPlan(
        planForm,
        [photo('soft.jpg', soft), photo('sharp.jpg', sharp)],
        lists: planLists,
        today: DateTime(2026, 12, 24),
      );
      final values = {
        for (final value in plan.values) value.target: (value.value, value.why),
      };
      const differ =
          'Two photos of this page give different answers. Check it against '
          'your plan.';
      const picture = 'Read from a picture. Check it against your plan.';
      expect(values[PlanField.propertyTotalAcres], ('212.5', differ));
      // Ticked in one photo only: kept, to look at.
      expect(values[PlanField.propertyHighFence]!.$2, differ);
      // Only capitals and spaces differ.
      expect(values[PlanField.ownerName], ('Pat Example', picture));
      // Only one photo could tell.
      expect(values[PlanField.propertyName], ('North', picture));
    });

    test('S14-8: a photo of the next page is not another of this one', () {
      final joined = joinPhotos(planForm, [
        photo('2', page({}, rows: (first: 20, last: 45))),
        photo('1', page({'part1.owner_name': 'Pat Example'})),
      ]);
      expect(joined.disagreeing, isEmpty);
      expect(joined.fields.single.text, 'Pat Example');
    });

    test('S14-8: a photo that wasn\'t read is named', () {
      final plan = readPhotographedPlan(
        planForm,
        [
          ...all([1, 2]),
          photo('IMG_3.jpg', read[scanRecording(tunedSeed, 3, blur: 1)]!),
          photo(
            'map.jpg',
            const ScannedPlanPage(problem: PlanPageProblem.notTheForm),
          ),
        ],
        lists: planLists,
        today: DateTime(2026, 12, 24),
      );
      expect(plan.outcome, PlanReadOutcome.read);
      expect(pagesNotReadTexts(plan.pagesNotRead), [
        '"IMG_3.jpg" is too unclear to read. Retake it flat, in good light, '
            'filling the frame.',
        '"map.jpg" doesn\'t look like TPWD\'s plan form, so it wasn\'t read.',
      ]);
    });
  });

  test('S14-8: why nothing was read, when no page was', () {
    const unclear = ScannedPlanPage(problem: PlanPageProblem.unclear);
    const other = ScannedPlanPage(problem: PlanPageProblem.notTheForm);
    const failed = ScannedPlanPage(problem: PlanPageProblem.failed);
    expect(reading([other]).outcome, PlanReadOutcome.otherForm);
    expect(reading([other, unclear]).outcome, PlanReadOutcome.unclear);
    expect(reading([other, unclear]).pagesNotRead, hasLength(2));
    expect(reading([other, failed]).outcome, PlanReadOutcome.unreadable);
  });

  group('S14-8: a page that isn\'t the form', () {
    final picture = PagePicture(
      width: 1700,
      height: 2200,
      bgra: Uint8List(1700 * 2200 * 4)..fillRange(0, 1700 * 2200 * 4, 255),
    );
    List<PageLine> typed(List<String> lines) => [
      for (final (i, line) in lines.indexed) _typed(line, 200, 200 + i * 45),
    ];

    test('S14-8: a clear letter isn\'t called unclear', () {
      final page = readScannedPage(
        planForm,
        scanFormRows,
        picture,
        typed([
          for (var i = 0; i < 12; i++)
            'Dear neighbor, the invented fence by the creek needs mending',
        ]),
      );
      expect(page.problem, PlanPageProblem.notTheForm);
    });

    test('S14-8: nor is the empty back of a page, or a clear title', () {
      for (final lines in [
        const <PageLine>[],
        typed(['Map of the invented ranch']),
      ]) {
        final page = readScannedPage(planForm, scanFormRows, picture, lines);
        expect(page.problem, PlanPageProblem.notTheForm);
      }
    });

    test('S14-8: a page with some of the form\'s wording that can\'t be '
        'placed isn\'t called another form', () {
      PlanPageProblem? withLabels(int count) => readScannedPage(
        planForm,
        scanFormRows,
        picture,
        typed([
          for (var i = 0; i < 8; i++)
            'Dear neighbor, the invented fence by the creek needs mending',
          ...const [
            'Prescribed control of vegetation',
            'Riparian management and enhancement',
            'Habitat Protection for species of concern',
          ].take(count),
        ]),
      ).problem;
      expect(withLabels(1), PlanPageProblem.notTheForm);
      expect(withLabels(3), PlanPageProblem.unsure);
    });

    test('S14-8: no page of TPWD\'s annual report is read, though most have '
        'the plan form\'s wording', () async {
      final folder = Directory.systemTemp.createTempSync('pwd888');
      addTearDown(() => folder.deleteSync(recursive: true));
      final path = '${folder.path}/pwd888.pdf';
      await const PdfReportRenderer().render(
        formRenderJob({'pwd888.part1.owner_name': 'Pat Example'}),
        path,
      );
      final pages = pdfiumWords(path);
      expect(pages, hasLength(9));
      PlanPageProblem? problem(
        PdfiumPage page, {
        String number = '888',
        bool hasFoot = true,
      }) => readScannedPage(planForm, scanFormRows, picture, [
        for (final word in page.words)
          if (hasFoot || word.y < 725)
            _word(word.text.replaceAll('888', number), word.x, word.y),
      ]).problem;
      for (final (i, page) in pages.indexed) {
        expect(problem(page), PlanPageProblem.notTheForm, reason: '${i + 1}');
        // Its number was read, but not which.
        if (i > 0) {
          expect(
            problem(page, number: '8B8'),
            PlanPageProblem.unsure,
            reason: '${i + 1}',
          );
        }
      }
      // The first page has its title too.
      expect(problem(pages.first, hasFoot: false), PlanPageProblem.notTheForm);
    });

    test('S14-8: TPWD\'s annual report is told by its number', () {
      final recording = scanRecording(tunedSeed, 2);
      final lines = [
        for (final line in recording.lines)
          PageLine(
            text: line.text,
            corners: line.corners,
            confidence: line.confidence,
            words: [
              for (final word in line.words)
                PageWord(
                  text: word.text.replaceAll('885', '888'),
                  corners: word.corners,
                  confidence: word.confidence,
                ),
            ],
          ),
      ];
      expect(
        readScannedPage(planForm, scanFormRows, picture, lines).problem,
        PlanPageProblem.notTheForm,
      );
    });
  });

  test('S14-8: a box is told only when its border is there and its ink is '
      'little or much', () {
    bool? told(double side, double ink) => BoxInk(
      side: side,
      ink: ink,
      place: const FormRect(0, 0, 8, 8),
    ).isTicked;
    expect(told(0.7, 0), isFalse);
    expect(told(0.7, 0.04), isFalse);
    expect(told(0.7, 0.08), isNull);
    expect(told(0.7, 0.12), isTrue);
    expect(told(0.1, 0), isNull);
    expect(told(0.1, 0.3), isNull);
  });

  test('S14-8: a mark is a tick as a Word file\'s is', () {
    final marks = {
      for (final page in read.values)
        for (final MapEntry(key: number, value: text) in page.fields.entries)
          if (planForm.fields[number - 1].kind == PlanFormFieldKind.box) text,
    };
    expect(marks, {'', 'X'});
    expect(isTick('X'), isTrue);
  });

  test('S14-8: wording is compared by letters a recognizer doesn\'t mix '
      'up', () {
    expect(scanWording('Part Il. 1O'), scanWording('Part II. l0'));
    expect(
      isLikeWording(scanWording('ofice'), scanWording('post office,')),
      isTrue,
    );
    expect(isLikeWording(scanWording('No'), scanWording('Yes')), isFalse);
  });
}
