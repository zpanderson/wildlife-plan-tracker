/// Reading what is typed in a plan form's box or blank (S14-3; plan-reading
/// design 6.4; D96): a tick, nothing said, or a number that is only a
/// number.
library;

import '../practice_unit.dart';

const _ticks = {'x', 'y', 'yes', '✓', '✔', '√', '☑', '☒'};

/// Whether [text], typed in a box, ticks it: an X, a check mark, Y or Yes.
/// Anything else, such as "N/A", is shown and ticks nothing.
bool isTick(String text) => _ticks.contains(text.trim().toLowerCase());

const _nothing = {'na', 'none', 'no', 'nil', 'notapplicable', '0', ''};

/// Whether [text] says there is nothing to say: "N/A", "None", "0" or a
/// dash.
bool saysNothing(String text) => _nothing.contains(
  text.toLowerCase().replaceAll(RegExp(r'[\s/.,\-–—_]'), ''),
);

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
