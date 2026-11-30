// QA tests for S02-7 AC1 and AC3: the table's sentence "Number fields accept
// digits, thousands commas and one decimal point; anything else gets the
// field's 'Enter …' message", for every number field's validator, and year
// text at the edges.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/text_input.dart';

final _fields = <(String, String? Function(String), String)>[
  ('Total or wildlife acres', acresError, 'Enter a number greater than 0'),
  ('Target amount', targetAmountError, 'Enter an amount greater than 0'),
  ('Amount', entryAmountError, 'Enter an amount greater than 0'),
  ('Hours worked', entryHoursError, 'Enter hours greater than 0'),
  ('Cost', entryCostError, 'Enter a cost of 0 or more'),
];

void main() {
  test('QA S02-7 AC1: anything but digits, commas and one decimal point gets each number field\'s "Enter …" message', () {
    for (final (name, check, message) in _fields) {
      for (final text in [
        'abc',
        '1e3',
        '1E3',
        'Infinity',
        'NaN',
        '0x10',
        '1.2.3',
        '1 000',
        '+5',
        '-5',
        '١٢', // Arabic-Indic digits
        '５', // a full-width 5
        '5%',
        r'$5',
        '5 acres',
        '1_000',
      ]) {
        expect(check(text), message, reason: '$name: "$text"');
      }
    }
  });

  test('QA S02-7 AC1: digits with a leading or trailing point, thousands commas and surrounding spaces are read', () {
    for (final (name, check, _) in _fields) {
      for (final text in ['.5', '5.', ' 12 ', '1,250.5', '10,000', '0.01']) {
        expect(check(text), isNull, reason: '$name: "$text"');
      }
      expect(check(''), isNull, reason: '$name: empty is optional');
      expect(check('   '), isNull, reason: '$name: spaces are empty');
    }
  });

  test('QA S02-7 AC1: a number too long to be finite gets the maximum message, not a crash (D01-3)', () {
    final huge = '9' * 400;
    expect(acresError(huge), 'Use 10,000,000 or less');
    expect(targetAmountError(huge), 'Use 10,000,000 or less');
    expect(entryAmountError(huge), 'Use 10,000,000 or less');
    expect(entryHoursError(huge), 'Use 10,000 or less');
    expect(entryCostError(huge), 'Use 10,000,000 or less');
    // Decimal places are counted without trailing zeros.
    expect(acresError('1.250000'), isNull);
    expect(acresError('1.2500001'), 'Use at most 2 decimal places');
  });

  test('QA S02-7 AC3: years: exactly four ASCII digits after trimming; the start year range moves with today', () {
    expect(planStartYearError('2026\n', today: DateTime(2026, 11, 29)), isNull);
    expect(planStartYearError('\t1990', today: DateTime(2026, 11, 29)), isNull);
    expect(
      planStartYearError('2027', today: DateTime(2026, 12, 31, 23, 59)),
      isNull,
    );
    expect(
      planStartYearError('2028', today: DateTime(2027, 1, 1)),
      isNull,
      reason: 'on Jan 1, 2027 the latest start year is 2028',
    );
    expect(
      planStartYearError('2029', today: DateTime(2027, 1, 1)),
      'Enter a year between 1990 and 2028',
    );
    for (final text in ['20 26', '2026a', '٢٠٢٦', '0', '-1990']) {
      expect(
        planStartYearError(text, today: DateTime(2026, 11, 29)),
        'Enter a year between 1990 and 2027',
        reason: text,
      );
    }
    // The end year isn't compared with an invalid start year.
    expect(planEndYearError('1995', startYear: null), isNull);
    expect(planEndYearError('2026', startYear: 2026), isNull);
  });

  test('QA S02-7 AC1 AC2: limits count characters after trimming, as the user sees them', () {
    const family = '\u{1F468}‍\u{1F469}‍\u{1F467}‍\u{1F466}';
    expect(characterCount(family), 1);
    expect(characterCount('\u{1F1FA}\u{1F1F8}\u{1F1E8}\u{1F1E6}'), 2);
    expect(characterCount('1️⃣'), 1); // keycap
    expect(propertyNameError('  ${'a' * 100}\t'), isNull);
    expect(ownerError(family * 100), isNull);
    expect(ownerError(family * 101), 'Use 100 characters or fewer');
    expect(practiceDescriptionError('é' * 200), isNull);
    expect(practiceDescriptionError('é' * 201), 'Use 200 characters or fewer');
    expect(notesError('\u{1F98C}' * 2000), isNull);
    expect(notesError('\u{1F98C}' * 2001), 'Use 2,000 characters or fewer');
    expect(whatWasDoneError(' ${'\u{1F98C}' * 200} '), isNull);
    expect(accountNumberError('A' * 30), isNull);
    expect(accountNumberError('  ${'A' * 30}  '), isNull);
    expect(timesAYearError(' 7 '), isNull);
  });
}
