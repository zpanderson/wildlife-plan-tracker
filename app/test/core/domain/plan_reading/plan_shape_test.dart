// S14-3: which of the form's fields a Word file's answers are, and what is
// written outside them (core/domain/plan_reading/plan_shape.dart; D96).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_reading.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_shape.dart';

import '../../../support/plan_answer_fixtures.dart';

const filled = {
  'part1.owner_name': 'Pat Example',
  'part2.total_acreage': '212.5',
  'part2.cropland': 'X',
  'part3.deer': 'X',
  'habitat.prescribed_burning.checked': 'X',
  'habitat.prescribed_burning.acres': '40',
  'census.spotlight.checked': 'X',
  'preparer.company': 'Example Wildlife Services',
};

Iterable<String?> wordsOf(PlacedAnswers placed) =>
    placed.loose.map((l) => '${l.words.part?.key}: ${l.words.text}');

void main() {
  int number(String key) => planForm.fieldByKey(key)!.number;

  void expectPlaced(PlacedAnswers placed, {Set<String> except = const {}}) {
    for (final MapEntry(:key, :value) in filled.entries) {
      expect(
        placed.texts[number(key)],
        except.contains(key) ? isNull : value,
        reason: key,
      );
    }
  }

  test('S14-3: the unchanged form gives all 556 fields by number, and '
      'nothing outside them', () {
    final placed = placeAnswers(planForm, wordAnswers(filled))!;
    expect(placed.texts, hasLength(556));
    expect(placed.texts.values.where((t) => t.isNotEmpty), hasLength(8));
    expectPlaced(placed);
    expect(placed.loose, isEmpty);
    expect(placed.besideOther, isEmpty);
    expect(placed.partsNotRead, isEmpty);
  });

  test('S14-3: wording with other spacing, quotes and case is still the '
      "form's", () {
    final placed = placeAnswers(
      planForm,
      wordAnswers(
        filled,
        wording: {
          4: "ACCOUNT NUMBER:Owner's  Name :",
          18: 'Total\u00a0acreage',
        },
      ),
    )!;
    expectPlaced(placed);
    expect(placed.loose, isEmpty);
  });

  test('S14-3: a part with a field deleted is not read; every other part is, '
      'by its own fields', () {
    // Each part in turn loses each kind of field: first, middle and last.
    for (final (deleted, part) in [
      (4, 'part1'),
      (10, 'part1'),
      (11, 'part2'),
      (17, 'part2'),
      (37, 'part2'),
      (38, 'part3'),
      (112, 'part8.habitat'),
      (209, 'part8.habitat'),
      (543, 'part8.census'),
      (556, 'preparer'),
    ]) {
      final placed = placeAnswers(
        planForm,
        wordAnswers(filled, deleted: {deleted}),
      )!;
      final reason = '$deleted';
      expect(placed.partsNotRead.map((p) => p.key), [part], reason: reason);
      final lost = {
        for (final key in filled.keys)
          if (planForm.fieldByKey(key)!.part == part) key,
      };
      expectPlaced(placed, except: lost);
      // What was in it is still there to show, once, and none of the form's
      // own wording is taken for the person's.
      expect(wordsOf(placed), [
        for (final key in lost)
          if (number(key) != deleted) '$part: ${filled[key]}',
      ], reason: reason);
      expect(placed.besideOther, isEmpty, reason: reason);
    }
  });

  test('S14-3: whichever of the 556 fields is deleted, only its part is not '
      'read, and no other answer moves', () {
    // Every other field says its own number.
    final own = {for (final f in planForm.fields) f.key: 'n${f.number}'};
    for (var n = 1; n <= planForm.fields.length; n++) {
      final placed = placeAnswers(planForm, wordAnswers(own, deleted: {n}))!;
      final part = planForm.fields[n - 1].part;
      expect(placed.partsNotRead.map((p) => p.key), [part], reason: '$n');
      expect(placed.texts, {
        for (final f in planForm.fields)
          if (f.part != part) f.number: 'n${f.number}',
      }, reason: '$n');
    }
  });

  test("S14-3: a part not read shows its answers with the form's wording for "
      'them', () {
    final placed = placeAnswers(planForm, wordAnswers(filled, deleted: {12}))!;
    expect(
      [
        for (final l in placed.loose)
          (l.words.label, l.words.text, l.words.ticked),
      ],
      [('Total Acreage:', '212.5', false), ('Cropland', 'X', true)],
    );
  });

  test('S14-3: several parts can be changed, and a field can be added', () {
    final placed = placeAnswers(
      planForm,
      wordAnswers(filled, deleted: {5, 40, 455}),
    )!;
    expect(placed.partsNotRead.map((p) => p.key), [
      'part1',
      'part3',
      'part8.census',
    ]);
    expect(placed.texts[18], '212.5');
    expect(placed.texts[552], 'Example Wildlife Services');

    final word = wordAnswers(filled);
    final added = PlanAnswers(
      readBy: PlanReadBy.word,
      after: word.after,
      fields: [
        ...word.fields.take(20),
        const PlanAnswer(number: 21, text: 'new', before: 'Another blank:'),
        ...word.fields.skip(20),
      ],
    );
    final more = placeAnswers(planForm, added)!;
    expect(more.partsNotRead.map((p) => p.key), ['part2']);
    expect(more.texts[number('part3.deer')], 'X');
    expect(wordsOf(more), contains('part2: new'));
    expect(wordsOf(more), contains('part2: Another blank:'));
  });

  test("S14-3: a part whose wording isn't the form's is not read", () {
    final placed = placeAnswers(
      planForm,
      wordAnswers(filled, wording: {18: 'Wildlife acreage:'}),
    )!;
    expect(placed.partsNotRead.map((p) => p.key), ['part2']);
    expect(placed.texts, isNot(contains(18)));
  });

  test('S14-3: text typed outside the fields is found under its part, and '
      'the fields on both sides of it are marked', () {
    final placed = placeAnswers(
      planForm,
      wordAnswers(
        filled,
        wording: {
          18: 'Total Acreage:See the attached deed (page 2).',
          // Between two parts: one before the heading, one after.
          38:
              'Call first! III. Species targeted for management. (List all '
              'that apply. Attach additional page(s) if needed) ✓ all',
          557: 'Señor Example wrote this.',
        },
      ),
    )!;
    expect(placed.partsNotRead, isEmpty);
    expectPlaced(placed);
    expect(wordsOf(placed), [
      'part2: See the attached deed (page 2).',
      'part2: Call first!',
      'part3: ✓ all',
      'preparer: Señor Example wrote this.',
    ]);
    expect(placed.besideOther, {17, 18, 37, 38, 556});
  });

  test("S14-3: a file without the form's title is another form", () {
    PlanAnswers titled(String title) =>
        wordAnswers(filled, wording: {1: title});
    expect(
      placeAnswers(
        planForm,
        titled(
          '1-D-1 Open Space Agricultural Valuation Wildlife Management '
          'Annual Report for the Year',
        ),
      ),
      isNull,
    );
    expect(
      placeAnswers(
        planForm,
        const PlanAnswers(readBy: PlanReadBy.word, fields: []),
      ),
      isNull,
    );
  });

  test('S14-3: a Word file of much other text, or many fields, is placed '
      'without delay', () {
    final watch = Stopwatch()..start();
    final placed = placeAnswers(
      planForm,
      wordAnswers(filled, wording: {18: 'Total Acreage: ${'word ' * 200000}'}),
    )!;
    expect(placed.texts[18], '212.5');
    final many = PlanAnswers(
      readBy: PlanReadBy.word,
      after: planForm.title.join(' '),
      fields: [
        for (var n = 1; n <= 20000; n++)
          PlanAnswer(number: n, text: 'x', before: 'Yes'),
      ],
    );
    expect(placeAnswers(planForm, many)!.partsNotRead, hasLength(18));
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
  });

  test("S14-3: a PDF's or a scan's fields are the form's own numbers; one "
      'not read is missing, not empty', () {
    for (final readBy in [PlanReadBy.pdf, PlanReadBy.scan]) {
      final placed = placeAnswers(
        planForm,
        foundAnswers(
          readBy,
          filled,
          unread: {18},
          loose: const [
            PlanLooseText('near the creek', after: 13),
            PlanLooseText('page 4'),
            PlanLooseText('  '),
          ],
        ),
      )!;
      expectPlaced(placed, except: {'part2.total_acreage'});
      expect(placed.texts[19], '');
      expect(wordsOf(placed), ['part2: near the creek', 'null: page 4']);
    }
  });

  test('S14-6: a part none of whose fields was read is a part not read', () {
    final placed = placeAnswers(
      planForm,
      foundAnswers(
        PlanReadBy.pdf,
        const {},
        unread: {
          for (final field in planForm.fields)
            if (field.part == 'part4' ||
                field.part == 'part3' && field.key != 'part3.deer')
              field.number,
        },
      ),
    )!;
    expect(placed.partsNotRead.map((part) => part.key), ['part4']);
  });

  test('S14-3: words of a ticked box say the box, and other words what was '
      'typed', () {
    expect(
      const ReadWords(text: 'X', label: 'Drum', ticked: true).toString(),
      '[x] Drum',
    );
    expect(const ReadWords(text: '2', label: '#').toString(), '# "2"');
  });
}
