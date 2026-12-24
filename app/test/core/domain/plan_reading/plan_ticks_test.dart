// S14-3: ticks, nothing said and number-only blanks
// (core/domain/plan_reading/plan_ticks.dart; D96).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_ticks.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

void main() {
  test('S14-3: a tick is an X, a check mark, Y or Yes, and nothing else', () {
    for (final text in ['X', 'x', ' X ', '✓', '✔', '√', 'Y', 'yes', 'Yes']) {
      expect(isTick(text), isTrue, reason: text);
    }
    for (final text in ['', 'N/A', 'No', 'n', 'XX', 'x?', '1', 'maybe']) {
      expect(isTick(text), isFalse, reason: text);
    }
  });

  test('S14-3: "N/A", "None", "0" and a dash say nothing', () {
    for (final text in ['N/A', 'n/a', 'NA', 'None.', '0', '-', '—', '___']) {
      expect(saysNothing(text), isTrue, reason: text);
    }
    for (final text in ['1', '10', 'Nona Ranch', 'Yes', 'about 200']) {
      expect(saysNothing(text), isFalse, reason: text);
    }
  });

  test('S14-3 D14-1: how words that may be no answer start, whole words '
      'only, whatever the case and punctuation', () {
    for (final text in [
      'None known', 'see above', 'See attached.', '(SEE ATTACHED MAP)', //
      'same as above', 'TBD', 'T.B.D', 'unknown', 'no phone', 'N/A, none',
      'N / A', 'none planned', 'Not yet', 'Don’t know', "I don't know", //
      'To be determined', 'Ditto', 'attached', '?', '??', '-', 'None',
    ]) {
      expect(mayNotAnswer(text), isTrue, reason: text);
    }
    for (final text in [
      'Noneman', 'Norris Ranch', 'Nathan Seeley', 'Unknowns Ranch', //
      'Seeley Creek', 'Notts Tract', 'Deer', 'R12345', '325-555-0100',
      'Ranch, see attached', 'X', '✓', 'Yes', '40',
    ]) {
      expect(mayNotAnswer(text), isFalse, reason: text);
    }
  });

  test('S14-8: "etc." alone and whom to ask may be no answer', () {
    for (final text in [
      'etc.',
      'etc',
      '(etc.)',
      'call Ann',
      'Ask Ann',
      'CALL',
    ]) {
      expect(mayNotAnswer(text), isTrue, reason: text);
    }
    for (final text in [
      'Quail, etc.', 'Callahan', 'Asker Ranch', 'Callahan Divide', //
    ]) {
      expect(mayNotAnswer(text), isFalse, reason: text);
    }
  });

  test('S14-3: a number is read only alone or with its own unit', () {
    String? acres(String text) => numberOnly(text, PracticeUnit.acres);
    expect(acres('200'), '200');
    expect(acres(' 1,250.5 '), '1250.5');
    expect(acres('1,250 acres'), '1250');
    expect(acres('40 Ac.'), '40');
    expect(acres('.5acre'), '.5');
    expect(numberOnly('2 miles', PracticeUnit.miles), '2');
    expect(numberOnly('2 mi', PracticeUnit.miles), '2');
    expect(numberOnly('12', PracticeUnit.each), '12');
    for (final text in [
      'about 200', '200 or so', '40-60', '12,13', '1,2500', '3 plots', //
      '40 miles', '40\n50', '-3', '+5', '200?', '~200', '1/2', '', 'N/A',
      '40 acres of oats', '1 250', '½',
    ]) {
      expect(acres(text), isNull, reason: text);
    }
    expect(numberOnly('12 boxes', PracticeUnit.each), isNull);
    expect(numberOnly('500 feet', PracticeUnit.miles), isNull);
  });
}
