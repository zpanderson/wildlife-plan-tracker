// S10-2: reading, writing, checking and showing one stored answer
// (docs/design/log-details.md 6.1 and 6.10), and what the write path stores
// and compares (S10-1).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/details/detail_values.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';

DetailQuestion _question(DetailKind? kind) => DetailQuestion(
  setKey: 'set',
  key: 'question',
  kind: kind,
  label: 'Label',
  ask: DetailAsk.first,
  options: const [
    DetailOption(key: 'trapping', label: 'Trapping'),
    DetailOption(key: 'shooting', label: 'Shooting'),
    DetailOption(key: 'm44', label: 'M-44'),
  ],
);

void main() {
  final text = _question(DetailKind.text);
  final number = _question(DetailKind.number);
  final yesNo = _question(DetailKind.yesNo);
  final choice = _question(DetailKind.choice);
  final choices = _question(DetailKind.choices);
  final unknown = _question(null);

  group('S10-2: writing (6.1)', () {
    String? typed(DetailQuestion question, String value, {String? stored}) =>
        typedDetail(question, stored: stored, typed: value);

    test('S10-2: a text is stored trimmed, and an empty one as null', () {
      expect(typed(text, '  Milo, cowpeas '), 'Milo, cowpeas');
      expect(typed(text, '   '), isNull);
      expect(typed(text, '', stored: 'Milo'), isNull);
    });

    test('S10-2: a number is stored as a plain decimal in one form', () {
      expect(
        {
          for (final value in [
            '2.5',
            ' 1,250.50 ',
            '007',
            '.5',
            '3.',
            '0',
            '0.00',
            '1000000000',
            '0.12345',
          ])
            value: typed(number, value),
        },
        {
          '2.5': '2.5',
          ' 1,250.50 ': '1250.5',
          '007': '7',
          '.5': '0.5',
          '3.': '3',
          '0': '0',
          '0.00': '0',
          '1000000000': '1000000000',
          '0.12345': '0.12345',
        },
      );
      expect(typed(number, ' ', stored: '2'), isNull);
    });

    test('S10-2: choices are one sorted list, null when the last is taken '
        'out', () {
      String? pick(String? stored, String option, {bool chosen = true}) =>
          chosenDetail(choices, stored: stored, option: option, chosen: chosen);
      final one = pick(null, 'trapping');
      expect(one, '["trapping"]');
      final two = pick(one, 'shooting');
      expect(two, '["shooting","trapping"]');
      expect(pick(two, 'shooting'), two);
      expect(pick(two, 'trapping', chosen: false), '["shooting"]');
      expect(pick('["shooting"]', 'shooting', chosen: false), isNull);
    });

    test('S10-2 (D16): an option this build does not know stays through a '
        'change to another', () {
      const stored = '["drone","trapping"]';
      final more = chosenDetail(
        choices,
        stored: stored,
        option: 'shooting',
        chosen: true,
      );
      expect(more, '["drone","shooting","trapping"]');
      expect(
        chosenDetail(
          choices,
          stored: stored,
          option: 'trapping',
          chosen: false,
        ),
        '["drone"]',
      );
    });

    test('S10-2: a choice and a yes or no hold one key, and choosing it '
        'again clears it', () {
      for (final (question, a, b) in [
        (choice, 'trapping', 'shooting'),
        (yesNo, 'yes', 'no'),
      ]) {
        String? pick(String? stored, String option, bool chosen) =>
            chosenDetail(
              question,
              stored: stored,
              option: option,
              chosen: chosen,
            );
        expect(pick(null, a, true), a);
        expect(pick(a, b, true), b);
        expect(pick(b, b, false), isNull);
        expect(pick(b, a, false), b);
      }
    });

    test('S10-2 (D16): a field left as it opened gives back what was '
        'stored, even what it could not show', () {
      expect(detailFieldText(number, 'about 5'), '');
      expect(typed(number, '', stored: 'about 5'), 'about 5');
      expect(typed(number, '2.50', stored: '2.50'), '2.5');
      expect(typed(number, '2.5', stored: '2.50'), '2.50');
      expect(typed(text, 'Milo', stored: ' Milo '), ' Milo ');
      expect(typed(number, '6', stored: 'about 5'), '6');
    });

    test('S10-2: text a field refuses is kept as typed, so the form counts '
        'as changed, and is no stored value', () {
      expect(typed(number, '-3'), '-3');
      expect(isStoredDetailValue(DetailKind.number, '-3'), isFalse);
      final long = 'x' * 201;
      expect(typed(text, long), long);
      expect(isStoredDetailValue(DetailKind.text, long), isFalse);
    });
  });

  group('S10-2: checking (6.10)', () {
    test('S10-2: a text takes 200 characters as the person sees them', () {
      expect(detailInputError(text, ''), isNull);
      expect(detailInputError(text, ' ${'É' * 200} '), isNull);
      expect(detailInputError(text, 'x' * 201), 'Use 200 characters or fewer');
    });

    test('S10-2: a number is 0 to 1,000,000,000; an empty field is never '
        'wrong', () {
      for (final value in ['', ' ', '0', '2.5', '1,000,000,000']) {
        expect(detailInputError(number, value), isNull, reason: value);
      }
      for (final value in ['-1', 'two', '1e3', '2 acres', '1.2.3']) {
        expect(
          detailInputError(number, value),
          'Enter a number of 0 or more',
          reason: value,
        );
      }
      for (final value in ['1000000000.1', '9' * 400]) {
        expect(
          detailInputError(number, value),
          'Use 1,000,000,000 or less',
          reason: value,
        );
      }
    });

    test('S10-2: a stored value has its kind\'s one form; an option this '
        'build does not know passes', () {
      const good = {
        DetailKind.text: ['Milo', '5'],
        DetailKind.number: ['0', '2.5', '0.5', '1250', '1000000000'],
        DetailKind.yesNo: ['yes', 'no'],
        DetailKind.choice: ['trapping', 'drone'],
        DetailKind.choices: ['["trapping"]', '["drone","trapping"]'],
      };
      const bad = {
        DetailKind.text: ['', ' ', ' Milo', 'Milo '],
        DetailKind.number: [
          '',
          '-1',
          '1,250',
          '2.50',
          '02',
          '2.',
          '.5',
          '1e3',
          'NaN',
          '1000000001',
          '["2"]',
        ],
        DetailKind.yesNo: ['', 'Yes', 'true', 'maybe'],
        DetailKind.choice: ['', 'Trapping', '["trapping"]'],
        DetailKind.choices: [
          '',
          'trapping',
          '[]',
          '{}',
          '[1]',
          '["trapping","shooting"]',
          '["trapping","trapping"]',
          '["shooting", "trapping"]',
          '["Trapping"]',
        ],
      };
      for (final kind in DetailKind.values) {
        for (final value in good[kind]!) {
          expect(isStoredDetailValue(kind, value), isTrue, reason: value);
        }
        for (final value in bad[kind]!) {
          expect(
            isStoredDetailValue(kind, value),
            isFalse,
            reason: '${kind.name} $value',
          );
        }
      }
    });
  });

  group('S10-2: reading and showing', () {
    test('S10-2: an answer reads as words, its options in the file\'s '
        'order and its number with every digit', () {
      expect(detailAnswerText(text, ' Milo '), 'Milo');
      expect(detailAnswerText(number, '1250'), '1,250');
      expect(detailAnswerText(number, '1250.12345'), '1,250.12345');
      expect(detailAnswerText(number, '0'), '0');
      expect(detailAnswerText(yesNo, 'no'), 'No');
      expect(detailAnswerText(choice, 'm44'), 'M-44');
      expect(
        detailAnswerText(choices, '["m44","shooting","trapping"]'),
        'Trapping, Shooting, M-44',
      );
      expect(detailNumber(number, '2.5'), 2.5);
      expect(detailNumber(text, '2.5'), isNull);
      expect(chosenOptions(choices, '["m44"]').map((o) => o.key), ['m44']);
      expect(chosenOptions(yesNo, 'yes').single.label, 'Yes');
      expect(chosenOptions(text, 'yes'), isEmpty);
    });

    test('S10-2: null is no answer of any kind, and nothing unread', () {
      for (final question in [text, number, yesNo, choice, choices, unknown]) {
        expect(isDetailAnswered(question, null), isFalse);
        expect(detailAnswerText(question, null), isNull);
        expect(hasUnreadablePart(question, null), isFalse);
      }
    });

    test('S10-2 (D16): what this build cannot read is no answer and says '
        'so; a list with one known option reads as that one', () {
      for (final (question, value) in [
        (number, 'about 5'),
        (number, '-2'),
        (yesNo, 'maybe'),
        (choice, 'drone'),
        (choice, '["trapping"]'),
        (choices, 'trapping'),
        (choices, '["drone"]'),
        (choices, '["trapping",1]'),
        (choices, '{"trapping":true}'),
        (unknown, 'anything'),
      ]) {
        expect(isDetailAnswered(question, value), isFalse, reason: value);
        expect(hasUnreadablePart(question, value), isTrue, reason: value);
      }
      const partly = '["drone","trapping"]';
      expect(detailAnswerText(choices, partly), 'Trapping');
      expect(hasUnreadablePart(choices, partly), isTrue);
      expect(hasUnreadablePart(choices, '["trapping"]'), isFalse);
    });
  });

  group('S10-1: the write path (6.1, 6.10)', () {
    test('S10-1: each kind has one written form, and blank is not '
        'answered', () {
      for (final (kind, given, written) in [
        (DetailKind.text, '  Milo, cowpeas \n', 'Milo, cowpeas'),
        (DetailKind.number, ' 2.50 ', '2.5'),
        (DetailKind.number, '2.0', '2'),
        (DetailKind.number, '000', '0'),
        (DetailKind.number, '100', '100'),
        (DetailKind.number, '0.0000001', '0.0000001'),
        (DetailKind.number, '1,000', '1000'),
        (DetailKind.yesNo, 'yes', 'yes'),
        (DetailKind.choice, 'strips', 'strips'),
        (DetailKind.choices, '["b","a","b"]', '["a","b"]'),
        (DetailKind.choices, '[ "a" ]', '["a"]'),
      ]) {
        expect(storedDetailValue(kind, given), written, reason: given);
        expect(isStoredDetailValue(kind, written), isTrue, reason: given);
      }
      expect(storedDetailValue(DetailKind.choices, '[]'), isNull);
      for (final kind in DetailKind.values) {
        for (final blank in [null, '', '  ', '\n']) {
          expect(storedDetailValue(kind, blank), isNull);
        }
      }
    });

    test('S10-1: a value not of its kind\'s shape is refused, and the limits '
        'themselves are taken', () {
      bool taken(DetailKind kind, String value) =>
          isStoredDetailValue(kind, storedDetailValue(kind, value)!);
      // Characters as a person counts them: each of these is one.
      expect(taken(DetailKind.text, '👨‍👩‍👧' * 200), isTrue);
      expect(taken(DetailKind.number, '1000000000.00'), isTrue);
      for (final (kind, value) in [
        (DetailKind.text, 'x' * 201),
        for (final value in [
          '-1',
          '+1',
          '1e3',
          'two',
          '2 acres',
          'NaN',
          '1000000001',
          '9' * 400,
        ])
          (DetailKind.number, value),
        for (final value in ['Yes', 'true', '1', 'unknown'])
          (DetailKind.yesNo, value),
        for (final value in ['["strips"]', 'Strips', 'a b', 'a,b'])
          (DetailKind.choice, value),
        for (final value in [
          'strips',
          '{"a":1}',
          '[1]',
          '["a",null]',
          '["a b"]',
          '[""]',
          '["a"',
        ])
          (DetailKind.choices, value),
      ]) {
        expect(taken(kind, value), isFalse, reason: '${kind.name} $value');
      }
    });

    test('S10-1 (D16): a changed list is the stored one with the changed '
        'options added or removed', () {
      for (final (stored, opened, now, next) in [
        // Nothing stored yet.
        (null, null, '["b","a"]', '["a","b"]'),
        // Another phone added z, and this form added b and removed a.
        ('["a","z"]', '["a"]', '["b"]', '["b","z"]'),
        // An option this build doesn't know stays.
        ('["a","laser"]', '["a","laser"]', '["laser"]', '["laser"]'),
        // Cleared: everything the form opened with goes.
        ('["a","b"]', '["a","b"]', null, null),
        ('["a","z"]', '["a"]', null, '["z"]'),
        // Cleared meanwhile: only what the form added.
        (null, '["a"]', '["a","b"]', '["b"]'),
        // A value that can't be read as a list gives way to what was picked.
        ('{"a":1}', '{"a":1}', '["b"]', '["b"]'),
      ]) {
        expect(
          mergeDetailChoices(stored: stored, opened: opened, now: now),
          next,
          reason: '$stored, $opened -> $now',
        );
      }
    });
  });

  test('S10-2: a detail key is two lowercase words joined with a dot', () {
    for (final key in ['food_plot.crops', 'a.b2']) {
      expect(isWellFormedDetailKey(key), isTrue, reason: key);
    }
    for (final key in [
      '',
      'crops',
      'a.b.c',
      'A.b',
      'a.',
      '.b',
      '1a.b',
      'a b.c',
      'food_plot.crops\n',
    ]) {
      expect(isWellFormedDetailKey(key), isFalse, reason: key);
    }
  });
}
