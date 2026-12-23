// S14-6: a filled PWD-885's answers from a PDF's text, by place
// (core/domain/plan_reading/plan_text_answers.dart; plan-reading design 6.5;
// D100). The pages are drawn (S14-5) with invented answers, written as a PDF
// and read with PDFium. The bar: no wrong value, no wrong tick and no empty
// field filled; what isn't sure is left unread.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/page_text.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_text_answers.dart';

import '../../../support/plan_answer_fixtures.dart';
import '../../../support/plan_pages/plan_page_answers.dart';
import '../../../support/plan_pages/plan_page_layout.dart';
import '../../../support/plan_pages/plan_page_pdf.dart';
import '../../../support/plan_pages/plan_page_text.dart';

/// How a set of answers was read.
final class _Score {
  int exact = 0;
  int toCheck = 0;
  int unread = 0;

  /// Values that aren't the answer, and empty fields with a value.
  final wrong = <String>[];

  void add(PlanPages pages, Map<int, String> read, String set) {
    for (final field in planForm.fields) {
      final text = read[field.number];
      final answer = pages.answers[field.number];
      final lines = [
        for (final line in answer?.lines ?? const <PlanAnswerLine>[])
          if (line.text.trim().isNotEmpty) line.text.trim(),
      ].join('\n');
      if (text == null) {
        if (answer != null) unread++;
      } else if (text != lines) {
        wrong.add('$set ${field.key}: "$text", not "$lines"');
      } else if (answer != null) {
        answer.wrapped ? toCheck++ : exact++;
      }
    }
  }

  @override
  String toString() =>
      '$exact read exactly, $toCheck shown to check, $unread left unread, '
      '${wrong.length} wrong';
}

PlanAnswers _answers(List<PageText> pages) =>
    (readPlanText(planForm, pages) as PlanTextAnswers).answers;

Map<int, String> _byNumber(PlanAnswers answers) => {
  for (final answer in answers.fields) answer.number: answer.text,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fonts = PlanPageFonts.fromFiles();
  late Directory folder;
  setUpAll(() => folder = Directory.systemTemp.createTempSync('plan_text'));
  tearDownAll(() => folder.deleteSync(recursive: true));

  PlanPages draw(Map<String, String> answers) =>
      layOutPlan(planForm, answers, fonts);

  Future<List<PageText>> pagesOf(Map<String, String> answers) =>
      planPagesText(draw(answers), folder);

  /// What is read of [key], or null when it is left unread.
  String? textOf(PlanAnswers answers, String key) =>
      _byNumber(answers)[planForm.fieldByKey(key)!.number];

  group('S14-6: the drawn set', () {
    test('no wrong value, no wrong tick and no empty field filled, in both '
        'orders; wrapped answers start unticked', () async {
      final all = _Score();
      for (var seed = 1; seed <= 8; seed++) {
        final long = seed.isEven;
        final answers = inventedAnswers(
          planForm,
          seed: seed,
          filled: const [0.1, 0.3, 0.6, 0.9][seed % 4],
          long: long,
        );
        final pages = draw(answers);
        // The same answers as a Word file gives them: exactly.
        final word = readWord(answers);
        final sure = {
          for (final value in word.values)
            if (value.certainty == ReadCertainty.exact)
              '${value.target.column} ${value.value}',
          for (final practice in word.practices)
            if (practice.certainty == ReadCertainty.exact)
              '${practice.catalogKey}',
          for (final practice in word.practices)
            if (practice.amount?.certainty == ReadCertainty.exact)
              '${practice.catalogKey} ${practice.amount!.value}',
        };
        for (final order in PlanTextOrder.values) {
          final set = 'set $seed, ${order.name}';
          final read = _answers(
            await planPagesText(pages, folder, order: order),
          );
          final score = _Score()..add(pages, _byNumber(read), set);
          all.add(pages, _byNumber(read), set);
          printOnFailure('$set: $score');

          final reading = readAnswers(read);
          for (final value in reading.values) {
            if (value.certainty != ReadCertainty.exact) continue;
            final answer = pages.answers[value.field.number]!;
            expect(answer.wrapped, isFalse, reason: '$set $value');
            expect(
              sure,
              contains('${value.target.column} ${value.value}'),
              reason: set,
            );
          }
          for (final practice in reading.practices) {
            if (practice.certainty == ReadCertainty.exact) {
              expect(sure, contains('${practice.catalogKey}'), reason: set);
            }
            if (practice.amount case final amount?
                when amount.certainty == ReadCertainty.exact) {
              expect(
                sure,
                contains('${practice.catalogKey} ${amount.value}'),
                reason: set,
              );
            }
          }
        }
      }
      // The figures S14-9 takes to the screen's words.
      // ignore: avoid_print
      print('S14-6, 8 drawn sets in both orders: $all');
      expect(all.wrong, isEmpty);
      // Not the bar, but what it does today: a change that leaves drawn
      // answers unread should be meant.
      expect(all.unread, 0);
      expect(all.exact, greaterThan(3000));
      expect(all.toCheck, greaterThan(300));
    });

    test('the blank form reads as empty, every field of it', () async {
      final answers = _answers(await pagesOf({}));
      expect(answers.fields, hasLength(516));
      expect(answers.fields.where((answer) => answer.text != ''), isEmpty);
      expect(answers.loose, isEmpty);
      final reading = readAnswers(answers);
      expect(reading.answered, 0);
      expect(reading.values, isEmpty);
      expect(reading.practices, isEmpty);
      expect(reading.alsoWritten, isEmpty);
      expect(reading.partsNotRead, isEmpty);
    });

    test(
      'a page cut anywhere, inside a row too, gives no wrong value',
      () async {
        final score = _Score();
        for (var seed = 11; seed <= 16; seed++) {
          final pages = draw(
            inventedAnswers(planForm, seed: seed, filled: 0.6, long: true),
          );
          final random = Random(seed);
          final cut = [
            for (final page in await planPagesText(pages, folder))
              ...() {
                final gaps = gapsOf(page);
                return cutPage(page, gaps[random.nextInt(gaps.length)]);
              }(),
          ];
          score.add(pages, _byNumber(_answers(cut)), 'set $seed');
        }
        printOnFailure('$score');
        expect(score.wrong, isEmpty);
        expect(score.unread, lessThan(score.exact ~/ 50));
      },
    );

    test(
      'a page of another size, set off to the side, reads the same',
      () async {
        final pages = draw(inventedAnswers(planForm, seed: 21, filled: 0.6));
        final text = await planPagesText(pages, folder);
        for (final (scale, across) in [
          (0.94, 18.0),
          (1.2, 5.0),
          (1.0, -20.0),
        ]) {
          final score = _Score()
            ..add(
              pages,
              _byNumber(
                _answers([
                  for (final page in text)
                    movedLetters(
                      page,
                      (_) => true,
                      scale: scale,
                      across: across,
                      down: 20,
                    ),
                ]),
              ),
              'at $scale',
            );
          expect(score.wrong, isEmpty);
          expect(score.unread, 0, reason: 'at $scale');
        }
      },
    );
  });

  group('S14-6: what can\'t be placed fills nothing, and its neighbors are '
      'left unread:', () {
    const year = 'part6.harvest_2.year';
    const bucks = 'part6.harvest_2.bucks';
    const before = 'part6.harvest_1.year';
    const after = 'part6.harvest_3.year';
    const target = 'part6.target_density';
    const filled = {
      before: '2024',
      year: '2025',
      bucks: '3',
      after: '2026',
      target: '10',
    };

    /// The form's place of [key]'s answer on the second page.
    FormRect at(String key) => planForm.fieldByKey(key)!.place!;

    Future<PlanAnswers> second(PageText Function(PageText page) change) async {
      final pages = await pagesOf(filled);
      return _answers([pages[0], change(pages[1]), ...pages.skip(2)]);
    }

    test('words on a row, in none of its blanks', () async {
      final answers = await second(
        (page) => withTyped(page, 'about', 210, at(year).bottom - 2.4),
      );
      expect(textOf(answers, year), isNull);
      expect(textOf(answers, bucks), isNull);
      expect(textOf(answers, before), '2024');
      expect(textOf(answers, after), '2026');
      // Nothing written is lost: it is shown.
      expect([
        for (final loose in answers.loose) loose.text,
      ], unorderedEquals(['about', '2025', '3']));
    });

    test('words between two rows', () async {
      final answers = await second(
        (page) => withTyped(page, 'see map', 300, at(target).bottom + 5),
      );
      expect(textOf(answers, target), isNull);
      expect(textOf(answers, 'part6.target_sex_ratio'), isNull);
      expect(textOf(answers, before), '2024');
    });

    test('a raised or smaller part of an answer', () async {
      final answers = await second(
        (page) => withTyped(page, 'st', 160, at(year).bottom - 6.5),
      );
      expect(textOf(answers, year), isNull);
      expect(textOf(answers, target), '10');
    });

    test('an answer written over', () async {
      final answers = await second(
        (page) =>
            withTyped(page, '9', at(year).left + 8, at(year).bottom - 2.4),
      );
      expect(textOf(answers, year), isNull);
      expect(textOf(answers, target), '10');
    });

    test('a letter the file has no name for', () async {
      final answers = await second(
        (page) => withLetters(page, [
          for (final PageLetter(:text, :place) in page.letters)
            PageLetter(
              text == '5' && place.left < at(year).right ? '\uE123' : text,
              place,
            ),
        ]),
      );
      expect(textOf(answers, year), isNull);
      expect(textOf(answers, after), '2026');
    });

    test('a row that is gone, whose place its neighbors can\'t show', () async {
      final answers = await second(
        (page) => withoutBand(page, at(year).top - 1, at(year).bottom + 1),
      );
      // Three rows say "Year: Bucks: Does:", and two are left: which?
      for (final key in [before, year, bucks, after]) {
        expect(textOf(answers, key), isNull, reason: key);
      }
      expect(textOf(answers, target), '10');
      expect(readAnswers(answers).partsNotRead, isEmpty);
    });

    test('a page that is gone', () async {
      final pages = await pagesOf(filled);
      final answers = _answers([pages[0], ...pages.skip(2)]);
      expect(textOf(answers, year), isNull);
      expect(textOf(answers, 'part1.owner_name'), '');
      expect(readAnswers(answers).partsNotRead.map((part) => part.key), [
        'part4',
        'part5',
        'part6',
        'part7',
      ]);
    });

    test('a page that is a picture among pages with text', () async {
      final pages = await pagesOf(filled);
      final answers = _answers([
        pages[0],
        PageText(
          width: 612,
          height: 792,
          letters: pages[1].letters,
          isPicture: true,
        ),
        ...pages.skip(2),
      ]);
      expect(textOf(answers, year), isNull);
      expect(textOf(answers, 'part1.owner_name'), '');
    });

    test('two copies of the form in one file', () async {
      final pages = await pagesOf(filled);
      final answers = _answers([...pages, ...await pagesOf({})]);
      expect(answers.fields, isEmpty);
    });
  });

  group('S14-6: as word processors set it:', () {
    // Seen in LibreOffice's PDFs of filled copies of TPWD's Word file.
    const feed = 'food.feeders_minerals.mineral_type';
    const feeders = 'food.feeders_minerals.feeders';

    test('where the page ends inside a row, the rest of an answer under its '
        'label is not the next row\'s', () async {
      for (final next in ['Eastern bluebird, wood duck', '3', null]) {
        final drawn = draw({
          feed: 'Trap and remove when sign is seen',
          feeders: ?next,
        });
        final lines = drawn.answers[planForm.fieldByKey(feed)!.number]!.lines;
        expect(lines, hasLength(2));
        final pages = await planPagesText(drawn, folder);
        final page = lines.first.page - 1;
        final last = lines.last.baseline;
        final pitch = last - lines.first.baseline;
        // The row's own line goes up to the answer's first; then the page
        // ends under its second.
        final hung = movedLetters(
          pages[page],
          (place) =>
              place.top > last - 9 &&
              place.bottom < last + 4 &&
              place.left < lines.last.x - 1,
          down: -pitch,
        );
        final answers = _answers([
          ...pages.take(page),
          ...cutPage(hung, last + 4),
          ...pages.skip(page + 1),
        ]);
        expect(textOf(answers, feed), isNull, reason: '$next');
        expect(textOf(answers, feeders), isNull, reason: '$next');
      }
    });

    test('ticks that pull their labels to the left, up to a tab stop back, '
        'and touch the words beside them', () async {
      const species = ['deer', 'turkey', 'quail', 'songbirds', 'bats'];
      final pages = await pagesOf({
        for (final name in species) 'part3.$name': name == 'quail' ? 'x' : 'X',
      });
      final row = planForm.fieldByKey('part3.deer')!.place!;
      bool isRow(FormRect place) =>
          place.top > row.top - 2 && place.bottom < row.bottom + 2;
      // Each tick's label, and all after it, 4 to the left; the last also a
      // tab stop of 36.
      var page = pages.first;
      for (final name in species) {
        final box = planForm.fieldByKey('part3.$name')!.place!;
        final moved = 4.0 * species.indexOf(name);
        page = movedLetters(
          page,
          (place) => isRow(place) && place.left > box.right - moved,
          across: -4,
        );
      }
      final bats = planForm.fieldByKey('part3.bats')!.place!;
      page = movedLetters(
        page,
        (place) => isRow(place) && place.left > bats.left - 18,
        across: -20,
      );
      final answers = _answers([page, ...pages.skip(1)]);
      final read = {
        for (final field in planForm.fields)
          if (field.part == 'part3' && field.kind == PlanFormFieldKind.box)
            if (textOf(answers, field.key) case final text? when text != '')
              field.key: text,
      };
      expect(read, {
        'part3.deer': 'X',
        'part3.turkey': 'X',
        'part3.quail': 'x',
        'part3.songbirds': 'X',
        'part3.bats': 'X',
      });
    });

    test('a list\'s number printed twice is the form\'s', () async {
      final pages = await pagesOf({});
      final heading = planForm.anchors.singleWhere(
        (anchor) => anchor.text == '1. HABITAT CONTROL',
      );
      final answers = _answers([
        ...pages.take(2),
        withTyped(
          pages[2],
          '1.',
          heading.place.left - 20,
          heading.place.bottom - 0.2,
        ),
        ...pages.skip(3),
      ]);
      expect(answers.fields, hasLength(516));
      expect(answers.loose, isEmpty);
    });

    test('an empty line between two paragraphs stays in the answer', () async {
      final answers = _answers(
        await pagesOf({'part4.goals': 'More quail.\n\nLess cedar.'}),
      );
      expect(textOf(answers, 'part4.goals'), 'More quail.\nLess cedar.');
    });
  });

  group('S14-6: what is no filled form with text', () {
    test('almost no text, or only a scanner\'s, is a scan', () async {
      final pages = await pagesOf({'part1.owner_name': 'Pat Example'});
      PageText picture(PageText page) => PageText(
        width: page.width,
        height: page.height,
        letters: page.letters,
        isPicture: true,
      );
      PageText stamped(PageText page) => withTyped(
        withLetters(page, const []),
        'Scanned with an example app',
        72,
        760,
      );
      expect(readPlanText(planForm, const []), isA<PlanTextIsScan>());
      for (final change in [picture, stamped]) {
        expect(
          readPlanText(planForm, [for (final page in pages) change(page)]),
          isA<PlanTextIsScan>(),
        );
        // A typed letter before the scanned form.
        expect(
          readPlanText(planForm, [
            withTyped(pages[4], 'Dear Example County', 72, 60),
            for (final page in pages) change(page),
          ]),
          isA<PlanTextIsScan>(),
        );
      }
    });

    test('a file without the title or the footer is another form', () async {
      final pages = await pagesOf({});
      // The title is on the first page.
      expect(
        readPlanText(planForm, pages.skip(1).toList()),
        isA<PlanTextOtherForm>(),
      );
      expect(
        readPlanText(planForm, [
          for (final page in pages) withoutBand(page, 735, 800),
        ]),
        isA<PlanTextOtherForm>(),
      );
    });
  });
}
