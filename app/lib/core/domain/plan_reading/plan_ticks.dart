/// Reading what is typed in a plan form's box or blank (S14-3; plan-reading
/// design 6.4; D96): a tick, nothing said, or a number that is only a
/// number.
library;

import '../practice_unit.dart';

const _ticks = {'x', 'y', 'yes', '✓', '✔', '√', '☑', '☒'};

/// Whether [text], typed in a box, ticks it: an X, a check mark, Y or Yes.
/// Anything else, such as "N/A", is shown and ticks nothing.
bool isTick(String text) => _ticks.contains(text.trim().toLowerCase());

const _nothing = {'na', 'n', 'none', 'no', 'nil', 'notapplicable', '0', ''};

/// Whether [text] says there is nothing to say: "N/A", "None", "0" or a
/// dash.
bool saysNothing(String text) => _nothing.contains(
  text.toLowerCase().replaceAll(RegExp(r'[\s/.,\-–—_]'), ''),
);

/// How an answer starts that may be no answer: that there is none, that it
/// isn't known yet, or where else to look (D14-1). Whole words, lowercase,
/// without apostrophes. A real answer can start with one ("No. 12 Ranch
/// Road"); it then only starts unticked.
const _noAnswerStarts = [
  // There is none.
  'none', 'no', 'not', 'nothing', 'nil', 'na', 'n a', 'blank', //
  'left blank', 'intentionally blank', 'currently none',
  // It isn't known, or not yet.
  'unknown', 'currently unknown', 'unk', 'unsure', 'undecided', //
  'undetermined', 'dont know', 'do not know', 'i dont know', 'i do not know',
  'dk', 'idk', 'tbd', 't b d', 'tba', 'tbc', 'to be', 'to come', 'pending', //
  'will be', 'will provide', 'varies', 'various',
  // It is somewhere else.
  'see', 'please see', 'pls see', 'same', 'the same', 'ditto', 'refer', //
  'please refer', 'as above', 'as before', 'as attached', 'as shown',
  'above', 'below', 'attached', 'enclosed', 'per attached', //
  'per the attached', 'on file', 'call', 'ask',
];

final _noAnswers = [for (final start in _noAnswerStarts) start.split(' ')];

final _answerWord = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// Whether [text] may be no answer (D14-1): it [saysNothing], has no letter
/// or digit, or starts as one of the words above does, whatever the case
/// and the punctuation. "None known", "(see attached)" and "call Ann" are;
/// "Noneman" isn't. Nor is "etc." on its own, as a list can end.
bool mayNotAnswer(String text) {
  if (isTick(text)) return false;
  if (saysNothing(text)) return true;
  final words = [
    for (final word in _answerWord.allMatches(
      text.toLowerCase().replaceAll(RegExp("['’‘]"), ''),
    ))
      word[0]!,
  ];
  return words.isEmpty ||
      words.length == 1 && words.single == 'etc' ||
      _noAnswers.any(
        (start) =>
            start.length <= words.length &&
            start.indexed.every((at) => words[at.$1] == at.$2),
      );
}

/// Digits, with commas only between thousands: "12,13" is two numbers, and
/// "1,250.5" is one.
final _number = RegExp(
  r'^((?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)?|\.[0-9]+)\s*(.*)$',
);

const _unitWords = {
  PracticeUnit.acres: {'acre', 'acres', 'ac'},
  PracticeUnit.miles: {'mile', 'miles', 'mi'},
};

/// [text] as plain digits when it is one number, with at most its [unit]
/// after it: "1,250 acres" gives "1250". Null for "about 200", "40-60", "3
/// plots" or a number in another unit.
String? numberOnly(String text, PracticeUnit unit) {
  final match = _number.firstMatch(text.trim());
  if (match == null) return null;
  final after = match[2]!.toLowerCase();
  final word = after.endsWith('.')
      ? after.substring(0, after.length - 1)
      : after;
  if (after.isNotEmpty && !(_unitWords[unit] ?? const {}).contains(word)) {
    return null;
  }
  return match[1]!.replaceAll(',', '');
}
