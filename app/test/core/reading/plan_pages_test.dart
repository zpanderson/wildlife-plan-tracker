// The drawn pages of the PWD-885 (S14-5) that S14-6 and S14-8 read back:
// test/support/plan_pages/. The answers are invented.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';

import '../../support/pdfium_words.dart';
import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_pages/plan_page_layout.dart';
import '../../support/plan_pages/plan_page_pdf.dart';
import '../../support/plan_pages/plan_page_pictures.dart';

final _fonts = PlanPageFonts.fromFiles();

PlanPages _draw(Map<String, String> answers) =>
    layOutPlan(planForm, answers, _fonts);

const _address =
    '100 Example Road, Unit 4, behind the second gate past the old invented '
    'schoolhouse, Box 17';
const _acres = 'habitat.prescribed_burning.acres';
const _goals = 'part4.goals';

String _sentences(int count) => [
  for (var i = 1; i <= count; i++)
    'Sentence $i of an invented answer about managing the test tract.',
].join(' ');

/// The page and baseline of the first words that are [text].
({int page, double y}) _find(PlanPages pages, String text) {
  for (final (i, page) in pages.pages.indexed) {
    for (final mark in page.whereType<PlanText>()) {
      if (mark.text.trim() == text) return (page: i + 1, y: mark.baseline);
    }
  }
  throw StateError('Not drawn: $text');
}

PlanBox _box(PlanPages pages, String key) => pages.pages
    .expand((page) => page)
    .whereType<PlanBox>()
    .singleWhere((box) => box.field.key == key);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  setUpAll(() => folder = Directory.systemTemp.createTempSync('plan_pages'));
  tearDownAll(() => folder.deleteSync(recursive: true));

  Future<List<PdfiumPage>> read(
    PlanPages pages, [
    PlanTextOrder order = PlanTextOrder.byCell,
  ]) async {
    final file = File('${folder.path}/pages.pdf')
      ..writeAsBytesSync(await planPagesPdf(pages, order: order));
    return pdfiumWords(file.path);
  }

  group('S14-5: the PDF', () {
    test('the blank form has its wording where the data file has it', () async {
      final pages = _draw({});
      expect(pages.answers, isEmpty);
      final read_ = await read(pages);
      expect(read_, hasLength(10));
      for (final anchor in planForm.anchors) {
        final words = [...read_[anchor.page - 1].words];
        for (final (i, word) in anchor.text.split(' ').indexed) {
          final place = anchor.place;
          expect(
            words.where(
              (w) =>
                  w.text == word &&
                  w.x > place.left - 1.5 &&
                  w.x < place.right &&
                  w.y > place.top &&
                  w.y < place.bottom + 0.5 &&
                  (i > 0 || (w.x - place.left).abs() < 1.5),
            ),
            isNotEmpty,
            reason: 'page ${anchor.page}: "$word" of "${anchor.text}"',
          );
        }
      }
    });

    test('every box and blank is in its place on the blank form', () {
      final pages = _draw({});
      final boxes = pages.pages.expand((page) => page).whereType<PlanBox>();
      final rules = pages.pages.expand((page) => page).whereType<PlanRule>();
      int count(PlanFormFieldKind kind) =>
          planForm.fields.where((field) => field.kind == kind).length;
      expect(boxes, hasLength(count(PlanFormFieldKind.box)));
      expect(rules, hasLength(count(PlanFormFieldKind.blank)));
      for (final PlanBox(:field, :place) in boxes) {
        expect(place.left, field.place!.left);
        expect(place.top, closeTo(field.place!.top, 0.001));
        expect(place.bottom, closeTo(field.place!.bottom, 0.001));
      }
    });

    test('the same answers give the same bytes', () async {
      const answers = {'part1.owner_name': 'Pat Example', _goals: 'Quail.'};
      final once = await planPagesPdf(_draw(answers));
      // A clock in the file would show.
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      expect(await planPagesPdf(_draw(answers)), once);
    });

    test('every page has the footer and its number', () async {
      for (final (i, page) in (await read(_draw({}))).indexed) {
        final foot = page.words.where((w) => w.y > 740).map((w) => w.text);
        expect(foot, ['PWD', '885-W7000', '(07/08)', '${i + 1}', '.']);
      }
    });

    test('an answer is typed in its blank, and a mark in its box', () async {
      final pages = _draw({
        'part1.owner_name': 'Pat Example',
        'part2.high_fence.no': 'X',
      });
      final words = (await read(pages)).first.words;
      final name = words.singleWhere((w) => w.text == 'Example');
      final blank = planForm.fieldByKey('part1.owner_name')!.place!;
      expect(name.x, inInclusiveRange(blank.left, blank.right));
      expect(name.y, inInclusiveRange(blank.top, blank.bottom));
      final mark = words.singleWhere((w) => w.text == 'X');
      final box = planForm.fieldByKey('part2.high_fence.no')!.place!;
      expect(mark.x, inInclusiveRange(box.left + 1, box.right - 5));
      expect(mark.y, inInclusiveRange(box.top + 7, box.bottom - 1));
    });
  });

  group('S14-5: long answers', () {
    test('wrap in their cell, and come back with their lines', () {
      final answers = {
        'part1.mailing_address': _address,
        'part2.timberlands.acres': 'Example Ranch Services',
        _acres: 'Jan-Feb, unquestionablyinvented',
        _goals: 'First.\nSecond.',
      };
      final drawn = _draw(answers).answers;
      expect({
        for (final answer in drawn.values) answer.field.key: answer.text,
      }, answers);
      List<String> lines(String key) => [
        for (final line in drawn[planForm.fieldByKey(key)!.number]!.lines)
          line.text,
      ];
      expect(lines('part1.mailing_address').join(' '), _address);
      expect(lines('part1.mailing_address'), hasLength(2));
      // As LibreOffice breaks it in the same cell.
      expect(lines('part2.timberlands.acres'), [
        'Example',
        'Ranch',
        'Services',
      ]);
      expect(lines(_acres), ['Jan-Feb,', 'unquestionablyi', 'nvented']);
      expect(lines(_goals), ['First.', 'Second.']);
    });

    test('push what is after them down, and nothing before', () {
      final blank = _draw({});
      final pages = _draw({_acres: 'Eastern bluebird, wood duck, and quail'});
      final answer = pages.answers.values.single;
      expect(answer.lines, hasLength(3));
      final pushed = answer.lines.last.baseline - answer.lines.first.baseline;
      // Two lines of 11 pt type.
      expect(pushed, closeTo(2 * 12.65, 0.01));
      double moved(String text) => _find(pages, text).y - _find(blank, text).y;
      expect(moved('Grazing'), 0);
      expect(moved('burned:'), closeTo(pushed, 0.2));
      expect(moved('Reseeding)'), closeTo(moved('burned:'), 0.001));
      // The label is on the answer's last line.
      expect(_find(pages, 'burned:').y, closeTo(answer.lines.last.baseline, 1));
      expect(pages.pages, hasLength(10));
    });

    test('have their label between their lines in Part I', () {
      final pages = _draw({'part1.mailing_address': _address});
      final lines = pages.answers.values.single.lines;
      final label = _find(pages, 'mailing').y;
      expect(label, greaterThan(lines.first.baseline + 4));
      expect(label, lessThan(lines.last.baseline - 4));
    });

    test('push the end of their page onto the next, whole rows at a time, '
        'and the pages after follow on', () {
      final pages = _draw({_goals: _sentences(16)});
      final last = _find(pages, 'co-op/association,');
      expect(last.page, 3);
      // Part VIII starts TPWD's page 3 and here comes after it.
      final next = _find(pages, 'VIII.');
      expect(next.page, 3);
      expect(next.y, greaterThan(last.y));
      final onPage3 = pages.pages[2].whereType<PlanBox>().toList();
      final member = [
        _box(pages, 'part7.management_association.yes'),
        _box(pages, 'part7.management_association.no'),
      ];
      expect(onPage3.contains(member[0]), onPage3.contains(member[1]));
      for (final page in pages.pages) {
        final body = page.whereType<PlanText>().where((t) => t.size != 12);
        for (final text in body) {
          expect(text.baseline < 720 || text.baseline > 740, isTrue);
        }
      }
    });

    test('go on over the next page when they are longer than one', () {
      final pages = _draw({_goals: _sentences(150)});
      final lines = pages.answers.values.single.lines;
      expect(lines.map((line) => line.page).toSet(), {2, 3, 4});
      expect(lines.map((line) => line.text).join(' '), _sentences(150));
      for (var i = 1; i < lines.length; i++) {
        expect(
          lines[i].page > lines[i - 1].page ||
              lines[i].baseline > lines[i - 1].baseline,
          isTrue,
        );
      }
      // Nothing is lost at a page's foot.
      for (final line in lines) {
        expect(line.baseline, inInclusiveRange(82, 716));
      }
      final next = _find(pages, 'Qualifying');
      expect(next.page, 4);
      expect(next.y, greaterThan(lines.last.baseline));
    });
  });

  group('S14-5: the order of the PDF\'s words', () {
    const answers = {
      'part6.harvest_3.year': 'Every other year',
      'part6.harvest_3.bucks': 'about twelve in a good year',
    };
    Future<List<String>> order(PlanTextOrder order) async {
      final words = (await read(
        _draw(answers),
        order,
      ))[1].words.map((w) => w.text).toList();
      final last = words.indexOf('Population', words.indexOf('twelve'));
      return words.sublist(words.lastIndexOf('Does:', last - 4) + 1, last);
    }

    test(
      'by cell: a label, then all its answer, as LibreOffice writes it',
      () async {
        expect(await order(PlanTextOrder.byCell), [
          ...['Year:', 'Every', 'other', 'year'],
          ...['Bucks:', 'about', 'twelve', 'in', 'a', 'good', 'year'],
          'Does:',
        ]);
      },
    );

    test('by line: two answers\' lines are mixed, their first over the '
        'labels', () async {
      expect(await order(PlanTextOrder.byLine), [
        ...['Every', 'other', 'about', 'twelve', 'in'],
        ...['Year:', 'year', 'Bucks:', 'a', 'good', 'year', 'Does:'],
      ]);
    });

    test('both have the same words in the same places', () async {
      String all(List<PdfiumPage> pages) => [
        for (final (i, page) in pages.indexed)
          ...page.words.map((word) => '$i $word').toList()..sort(),
      ].join('\n');
      final pages = _draw(answers);
      expect(
        all(await read(pages, PlanTextOrder.byLine)),
        all(await read(pages)),
      );
    });
  });

  test('S14-5: an answer that can\'t be drawn is refused', () {
    for (final answers in [
      {'no.such_key': 'X'},
      {'part1.help_3': 'X'},
      {'part1.owner_name': ' '},
      {'part1.owner_name': '\u6728'},
      {'part2.high_fence.no': 'yes, it is'},
    ]) {
      expect(() => _draw(answers), throwsArgumentError, reason: '$answers');
    }
  });

  group('S14-5: the pictures', () {
    final pages = _draw({'part2.high_fence.no': 'X'});

    /// How dark the inside of [key]'s box is, 0 to 1, past its border.
    double ink(PlanPicture picture, String key) {
      final FormRect(:left, :top, :right, :bottom) = _box(pages, key).place;
      var dark = 0.0;
      var count = 0;
      const k = 200 / 72;
      for (var y = ((top + 1.2) * k).ceil(); y < (bottom - 1.2) * k; y++) {
        for (var x = ((left + 1.2) * k).ceil(); x < (right - 1.2) * k; x++) {
          dark += 1 - picture.rgba[(y * picture.width + x) * 4] / 255;
          count++;
        }
      }
      return dark / count;
    }

    /// The red of the pixel at [x], [y], each from 0 to 1.
    int red(PlanPicture picture, double x, double y) =>
        picture.rgba[((y * (picture.height - 1)).round() * picture.width +
                (x * (picture.width - 1)).round()) *
            4];

    /// The largest step between two pixels side by side.
    int sharpest(Uint8List rgba) {
      var most = 0;
      for (var i = 4; i < rgba.length; i += 4) {
        final step = (rgba[i] - rgba[i - 4]).abs();
        if (step > most) most = step;
      }
      return most;
    }

    test(
      'a ticked box has ink inside its border, and an empty one none',
      () async {
        final picture = await planPagePicture(pages, 1);
        expect((picture.width, picture.height), (1700, 2200));
        expect(ink(picture, 'part2.high_fence.no'), greaterThan(0.1));
        expect(ink(picture, 'part2.high_fence.yes'), 0);
        // The border itself, in the middle of the empty box's left edge.
        final box = _box(pages, 'part2.high_fence.yes').place;
        final edge =
            picture.rgba[(((box.top + box.bottom) / 2 * 200 / 72).round() *
                        picture.width +
                    ((box.left + 0.25) * 200 / 72).floor()) *
                4];
        expect(edge, lessThan(160));
      },
    );

    test('the same page gives the same bytes', () async {
      Future<PlanPicture> draw() => planPagePicture(
        pages,
        1,
        dpi: 100,
        tilt: 3,
        shade: 0.3,
        blur: 0.4,
        png: true,
      );
      expect((await draw()).rgba, (await draw()).rgba);
      expect((await draw()).png, (await draw()).png);
    });

    test('tilted, the whole page is there on a desk', () async {
      final picture = await planPagePicture(pages, 1, dpi: 100, tilt: 5);
      expect((picture.width, picture.height), (943, 1170));
      expect(red(picture, 0, 0), 0x8C);
      expect(red(picture, 1, 1), 0x8C);
      expect(red(picture, 0.5, 0.05), 255);
    });

    test('shading darkens it to the right', () async {
      final picture = await planPagePicture(pages, 1, dpi: 100, shade: 0.3);
      expect(red(picture, 0, 0.02), greaterThan(250));
      expect(red(picture, 0.5, 0.02), closeTo(217, 3));
      expect(red(picture, 1, 0.02), closeTo(178, 3));
    });

    test('blur softens every edge', () async {
      final sharp = await planPagePicture(pages, 1, dpi: 100);
      final soft = await planPagePicture(pages, 1, dpi: 100, blur: 2);
      expect(sharpest(sharp.rgba), greaterThan(150));
      expect(sharpest(soft.rgba), lessThan(40));
    });
  });
}
