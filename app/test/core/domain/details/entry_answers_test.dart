// S10-2: which questions show, which answers count and which a save keeps
// (docs/design/log-details.md 6.2).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';

import '../../../support/report_fixtures.dart' show bundledWorkDetails;

DetailQuestion _question(
  String key,
  DetailKind? kind, {
  List<String> options = const [],
  (String, Set<String>)? when,
}) => DetailQuestion(
  setKey: 'water',
  key: key,
  kind: kind,
  label: key,
  ask: DetailAsk.first,
  options: [for (final o in options) DetailOption(key: o, label: o)],
  showWhen: when == null
      ? null
      : DetailCondition(question: when.$1, options: when.$2),
);

/// As `diversion` is asked: planted, with what, then which.
final _set = DetailSet(
  key: 'water',
  catalogKeys: const ['water_diversion'],
  questions: [
    _question('length', DetailKind.number),
    _question('planted', DetailKind.yesNo),
    _question(
      'cover',
      DetailKind.choices,
      options: ['native', 'crop'],
      when: ('planted', {'yes'}),
    ),
    _question('native', DetailKind.text, when: ('cover', {'native'})),
    _question('crop', DetailKind.text, when: ('cover', {'crop'})),
    _question('depth', null),
    _question('depth_note', DetailKind.text, when: ('depth', {'deep'})),
  ],
);

final _details = WorkDetails(
  format: 1,
  version: 1,
  updated: DateTime.utc(2026, 12, 22),
  form: 'pwd888',
  sets: [
    _set,
    DetailSet(
      key: 'snags',
      catalogKeys: const ['snags'],
      questions: [
        DetailQuestion(
          setKey: 'snags',
          key: 'species',
          kind: DetailKind.text,
          label: 'Tree species',
          ask: DetailAsk.first,
        ),
      ],
    ),
  ],
);

List<String> _shown(Map<String, String> answers) => [
  for (final question in shownQuestions(_set, answers)) question.key,
];

void main() {
  test('S10-2: a question shows with no condition, or when an option that '
      'reveals it is chosen; one of an unknown kind never does', () {
    expect(_shown({}), ['length', 'planted']);
    expect(_shown({'water.planted': 'no'}), ['length', 'planted']);
    expect(_shown({'water.planted': 'yes'}), ['length', 'planted', 'cover']);
    expect(
      _shown({
        'water.planted': 'yes',
        'water.cover': '["crop","native"]',
        'water.depth': 'deep',
      }),
      ['length', 'planted', 'cover', 'native', 'crop'],
    );
  });

  test('S10-2: a question revealed by one that is itself hidden stays '
      'hidden', () {
    expect(_shown({'water.planted': 'no', 'water.cover': '["native"]'}), [
      'length',
      'planted',
    ]);
  });

  test('S10-2: a save drops the answers to questions that no longer show, '
      'all the way down, and keeps the rest', () {
    const answers = {
      'water.length': '40',
      'water.planted': 'yes',
      'water.cover': '["native"]',
      'water.native': 'Switchgrass',
      'water.crop': 'Milo',
    };
    expect(answersToSave(_set, answers), {...answers}..remove('water.crop'));
    expect(answersToSave(_set, {...answers, 'water.planted': 'no'}), {
      'water.length': '40',
      'water.planted': 'no',
    });
  });

  test('S10-2 (D16): a save keeps answers it cannot judge: another set\'s, '
      'an unknown question\'s, an unknown kind\'s, and one a newer option '
      'may reveal', () {
    const answers = {
      'snags.species': 'Post oak',
      'water.color': 'blue',
      'water.depth': 'deep',
      'water.depth_note': 'Over the dam',
      'water.planted': 'yes',
      'water.cover': '["cane"]',
      'water.native': 'Switchgrass',
    };
    expect(answersToSave(_set, answers), answers);
  });

  test('S10-2: the answers that count are read by key, in the file\'s '
      'order, without hidden and unreadable ones', () {
    final read = readAnswers(_details, {
      'snags.species': 'Post oak',
      'water.cover': '["cane","native"]',
      'water.crop': 'Milo',
      'water.planted': 'yes',
      'water.length': 'long',
      'water.depth': 'deep',
      'water.color': 'blue',
    });
    expect(
      [for (final a in read) '${a.question.detailKey}: ${a.text}'],
      ['water.planted: Yes', 'water.cover: native', 'snags.species: Post oak'],
    );
    expect(read[1].options.single.key, 'native');
    expect(read[1].value, '["cane","native"]');
    expect(readAnswers(_details, {'water.length': '1250'}).single.number, 1250);
    expect(readAnswers(_details, {}), isEmpty);
  });

  test('S10-2: answers from a newer version are counted: an unknown '
      'question, kind, option or shape', () {
    expect(
      unreadableAnswerCount(_details, {
        'water.color': 'blue',
        'water.depth': 'deep',
        'water.cover': '["cane","native"]',
        'water.length': 'long',
        'water.planted': 'yes',
        'water.crop': 'Milo',
      }),
      4,
    );
    expect(unreadableAnswerCount(_details, {'water.planted': 'no'}), 0);
  });

  group('S11-3: what an entry\'s answers say', () {
    test('S11-3: each answer is its label and its words in the file\'s '
        'order, a hidden one left out; a label that asks takes no colon', () {
      final said = EntryAnswers.of(bundledWorkDetails, {
        'food_plot.crops': 'Milo, cowpeas',
        'brush.method': '["chemical","dozer"]',
        'brush.herbicide': 'Remedy',
        // Hidden: the pattern isn't strips.
        'brush.pattern': 'block',
        'brush.strip_width': '20 ft',
        'pond.cubic_yards': '1250.5',
      })!;
      expect(
        said.text,
        'How was the brush cleared? Dozer, Herbicide. Herbicide: Remedy. '
        'Pattern: Block. Soil moved, cubic yards: 1,250.5. '
        'What did you plant? Milo, cowpeas.',
      );
      expect(said.unreadLine, isNull);
      expect(
        [for (final a in said.read) a.question.detailKey],
        [
          'brush.method',
          'brush.herbicide',
          'brush.pattern',
          'pond.cubic_yards',
          'food_plot.crops',
        ],
      );
    });

    test('S11-3: answers this build can\'t read are one line, after those '
        'it can', () {
      EntryAnswers said(Map<String, String> answers) =>
          EntryAnswers.of(bundledWorkDetails, answers)!;
      final one = said({'laser.angle': '3'});
      expect(one.read, isEmpty);
      expect(one.unreadLine, '1 answer from a newer version of the app');
      expect(one.text, '1 answer from a newer version of the app.');
      expect(
        said({'laser.angle': '3', 'brush.method': '["dozer","laser"]'}).text,
        'How was the brush cleared? Dozer. '
        '2 answers from a newer version of the app.',
      );
    });

    test('S11-3: an answer that ends as a sentence gets no second period', () {
      for (final (typed, text) in [
        ('Milo.', 'What did you plant? Milo.'),
        ('Milo?', 'What did you plant? Milo?'),
        ('Milo!', 'What did you plant? Milo!'),
        ('Milo', 'What did you plant? Milo.'),
      ]) {
        expect(
          EntryAnswers.of(bundledWorkDetails, {'food_plot.crops': typed})!.text,
          text,
        );
      }
    });

    test('S12-2: a mark about the entry itself is not an answer, this '
        "build's or a newer one's", () {
      expect(
        EntryAnswers.of(bundledWorkDetails, {
          'entry.amount_from': 'places',
          'entry.from_a_newer_build': 'x',
        }),
        isNull,
      );
      final said = EntryAnswers.of(bundledWorkDetails, {
        'entry.amount_from': 'places',
        'food_plot.crops': 'Milo',
      })!;
      expect(said.unread, 0);
      expect(said.text, 'What did you plant? Milo.');
    });

    test('S11-3: nothing to show is null: no answers, only hidden ones, or '
        'no questions file', () {
      expect(EntryAnswers.of(bundledWorkDetails, const {}), isNull);
      expect(
        EntryAnswers.of(bundledWorkDetails, {'brush.strip_width': '20 ft'}),
        isNull,
      );
      expect(EntryAnswers.of(null, {'food_plot.crops': 'Milo'}), isNull);
    });
  });
}
