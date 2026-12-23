// S14-6: a PDF's letters as lines of type
// (core/domain/plan_reading/page_lines.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/page_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/page_text.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';

/// [text] from [x] on [baseline] in 10 pt type, 6 to a letter: tails go 2
/// under the baseline, and signs stand over it.
List<PageLetter> _type(String text, double x, double baseline) => [
  for (final (i, letter) in text.split('').indexed)
    PageLetter(
      letter,
      letter == ' '
          ? FormRect(x + i * 6, baseline, x + i * 6, baseline)
          : FormRect(
              x + i * 6,
              baseline - ('gpy'.contains(letter) ? 5 : 7),
              x + i * 6 + 5,
              baseline +
                  ('gpy,('.contains(letter)
                      ? 2
                      : '’-'.contains(letter)
                      ? -3
                      : 0),
            ),
    ),
];

List<PageLine> _lines(List<PageLetter> letters) =>
    pageLines(PageText(width: 612, height: 792, letters: letters), 1);

String _text(PageLine line) =>
    line.letters.map((letter) => letter.written).join();

void main() {
  test('S14-6: letters are one line by their baseline, whatever order the '
      'file has them in', () {
    final lines = _lines([
      ..._type('second', 50, 112),
      ..._type('gyp', 200, 100),
      ..._type('first', 50, 100.8),
      ..._type('raised', 300, 96),
    ]);
    expect(lines.map(_text), ['raised', 'firstgyp', 'second']);
    expect(lines[1].baseline, closeTo(100.5, 0.6));
  });

  test('S14-6: a sign belongs to the line of the words beside it', () {
    final lines = _lines([
      ..._type('*', 40, 97),
      ..._type(' ', 48, 100),
      ..._type('Owner’s co-op', 60, 100),
      ..._type('under it', 60, 112),
    ]);
    expect(lines.map(_text), ['*Owner’sco-op', 'underit']);
  });

  test('S14-6: a word starts after white space, or where the file has '
      'something else between', () {
    final line = _lines([
      ..._type('at', 100, 100),
      ..._type(' ', 112, 100),
      ..._type('an', 118, 100),
      ..._type('X', 60, 100),
    ]).single;
    expect(_text(line), 'Xatan');
    expect(
      [
        for (final (i, letter) in line.letters.indexed)
          letter.startsWord(i == 0 ? null : line.letters[i - 1]),
      ],
      [true, true, false, true, false],
    );
  });

  test('S14-6: accents stay on their letter; ligatures and Word\'s check mark '
      'are letters, and a letter with no name is known as such', () {
    PageLetter at(String text, double x) =>
        PageLetter(text, FormRect(x, 93, x + 5, 100));
    final line = _lines([
      at('e', 50),
      at('\u0301', 50),
      at('\uFB01', 56),
      at('\uF0FC', 62),
      at('\uE001', 68),
    ]).single;
    expect(line.letters.map((letter) => letter.written), [
      'e\u0301',
      'fi',
      '\u2713',
      '\uE001',
    ]);
    expect(line.letters.map((letter) => letter.isUnclear), [
      false,
      false,
      false,
      true,
    ]);
    expect(line.wording, 'efi\u2713\uE001');
    expect(line.letterAt(2), 1);
  });

  test('S14-6: wordings are compared without white space, with one kind of '
      'quote and hyphen', () {
    expect(planWording('Owner’s\u2002 Name:'), "Owner'sName:");
    expect(planWording('co\u2010op \u2013 “A”'), 'co-op-"A"');
    expect(planWording('Deer'), isNot(planWording('deer')));
  });
}
