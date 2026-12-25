// S02-7 AC1–AC4: every rule in the story's table, at its boundaries. The
// table is embedded below as (field, input, expected message or null).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/coverage.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_input.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/text_input.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

final today = DateTime(2026, 11, 29);

String chars(int n) => 'a' * n;

/// 'abc, abd, …': [n] distinct species names.
String species(int n) => [for (var i = 0; i < n; i++) 'Species $i'].join(', ');

/// The practice editor's "Plan years" check with "Every plan year" off, for
/// the chosen years in [text] (comma-separated).
String? planYearsOff(String text) => practiceYearsError(
  everyYear: false,
  selected: [
    for (final year in text.split(','))
      if (year.trim().isNotEmpty) int.parse(year),
  ],
);

typedef Rule = (
  String field,
  String? Function(String) check,
  String input,
  String? expected,
);

final table = <Rule>[
  // Property form
  ('Name', propertyNameError, '', 'Enter a name'),
  ('Name', propertyNameError, '   ', 'Enter a name'),
  ('Name', propertyNameError, chars(100), null),
  ('Name', propertyNameError, chars(101), 'Use 100 characters or fewer'),
  // Total and wildlife acres
  ('Total acres', acresError, 'abc', 'Enter a number greater than 0'),
  ('Total acres', acresError, '0', 'Enter a number greater than 0'),
  ('Total acres', acresError, '-3', 'Enter a number greater than 0'),
  ('Total acres', acresError, '+3', 'Enter a number greater than 0'),
  ('Total acres', acresError, '1.005', 'Use at most 2 decimal places'),
  ('Total acres', acresError, '10,000,000', null),
  ('Total acres', acresError, '10,000,000.01', 'Use 10,000,000 or less'),
  ('Total acres', acresError, '1,250.5', null),
  ('Total acres', acresError, '', null),
  (
    'Wildlife acres',
    (t) => wildlifeAcresError(totalAcres: '800', wildlifeAcres: t),
    '900',
    "Wildlife acres can't be more than total acres",
  ),
  (
    'Wildlife acres',
    (t) => wildlifeAcresError(totalAcres: '800', wildlifeAcres: t),
    '800',
    null,
  ),
  // Account numbers
  ('Account number', accountNumberError, chars(30), null),
  (
    'Account number',
    accountNumberError,
    chars(31),
    'Use 30 characters or fewer',
  ),
  ('Account number', accountNumberError, '', null),
  (
    'Account number',
    accountNumberError,
    'R12345#',
    'Use only letters, numbers, spaces, hyphens, periods and slashes',
  ),
  // Owners
  ('Owner', ownerError, chars(100), null),
  ('Owner', ownerError, chars(101), 'Use 100 characters or fewer'),
  // Property step
  (
    'Plan start year',
    (t) => planStartYearError(t, today: today),
    '',
    "Enter the plan's start year",
  ),
  (
    'Plan start year',
    (t) => planStartYearError(t, today: today),
    '1989',
    'Enter a year between 1990 and 2027',
  ),
  ('Plan start year', (t) => planStartYearError(t, today: today), '1990', null),
  ('Plan start year', (t) => planStartYearError(t, today: today), '2027', null),
  (
    'Plan start year',
    (t) => planStartYearError(t, today: today),
    '2028',
    'Enter a year between 1990 and 2027',
  ),
  (
    'Plan end year',
    (t) => planEndYearError(t, startYear: 2026),
    '',
    "Enter the plan's end year",
  ),
  ('Plan end year', (t) => planEndYearError(t, startYear: 2026), '2100', null),
  (
    'Plan end year',
    (t) => planEndYearError(t, startYear: 2026),
    '2101',
    'Enter a year between 1990 and 2100',
  ),
  (
    'Plan end year',
    (t) => planEndYearError(t, startYear: 2026),
    '1989',
    'Enter a year between 1990 and 2100',
  ),
  (
    'Plan end year',
    (t) => planEndYearError(t, startYear: 2026),
    '2025',
    "End year can't be before the start year",
  ),
  ('Target species', targetSpeciesError, species(20), null),
  (
    'Target species',
    targetSpeciesError,
    species(21),
    'List 20 species or fewer',
  ),
  ('Target species', targetSpeciesError, chars(100), null),
  (
    'Target species',
    targetSpeciesError,
    chars(101),
    'Keep each species name to 100 characters or fewer',
  ),
  ('Prepared by', preparerError, chars(100), null),
  ('Prepared by', preparerError, chars(101), 'Use 100 characters or fewer'),
  // Practice editor
  ('Description', practiceDescriptionError, '', 'Enter a description'),
  ('Description', practiceDescriptionError, chars(200), null),
  (
    'Description',
    practiceDescriptionError,
    chars(201),
    'Use 200 characters or fewer',
  ),
  ('Target amount', targetAmountError, '', null),
  ('Target amount', targetAmountError, '0', 'Enter an amount greater than 0'),
  ('Target amount', targetAmountError, '1.005', 'Use at most 2 decimal places'),
  ('Target amount', targetAmountError, '10,000,000', null),
  (
    'Target amount',
    targetAmountError,
    '10,000,000.01',
    'Use 10,000,000 or less',
  ),
  ("In the plan's words", locationError, chars(200), null),
  (
    "In the plan's words",
    locationError,
    chars(201),
    'Use 200 characters or fewer',
  ),
  ('Times a year', timesAYearError, '2', null),
  ('Times a year', timesAYearError, '99', null),
  ('Times a year', timesAYearError, '1', 'Enter a number from 2 to 99'),
  ('Times a year', timesAYearError, '100', 'Enter a number from 2 to 99'),
  ('Times a year', timesAYearError, '+5', 'Enter a number from 2 to 99'),
  ('Times a year', timesAYearError, '', 'Enter a number from 2 to 99'),
  // Plan years (S02-15 AC3), "Every plan year" off: the input is the chosen
  // years, comma-separated.
  ('Plan years', planYearsOff, '', 'Choose at least one year'),
  ('Plan years', planYearsOff, '2027', null),
  ('Plan years', planYearsOff, '2025,2027', null),
  // Entry form
  ('Amount', entryAmountError, 'abc', 'Enter an amount greater than 0'),
  ('Amount', entryAmountError, '10,000,000', null),
  ('Amount', entryAmountError, '10,000,000.01', 'Use 10,000,000 or less'),
  ('Amount', entryAmountError, '1.005', 'Use at most 2 decimal places'),
  ('Hours worked', entryHoursError, '0', 'Enter hours greater than 0'),
  ('Hours worked', entryHoursError, '10,000', null),
  ('Hours worked', entryHoursError, '10,000.01', 'Use 10,000 or less'),
  ('Cost', entryCostError, '0', null),
  ('Cost', entryCostError, '-0.01', 'Enter a cost of 0 or more'),
  ('Cost', entryCostError, '10,000,000', null),
  ('Cost', entryCostError, '10,000,000.01', 'Use 10,000,000 or less'),
  ('Cost', entryCostError, '1.005', 'Use at most 2 decimal places'),
  ('Performed by', performedByError, chars(100), null),
  ('Performed by', performedByError, chars(101), 'Use 100 characters or fewer'),
  ('What was done', whatWasDoneError, '', 'Describe the work'),
  ('What was done', whatWasDoneError, chars(200), null),
  (
    'What was done',
    whatWasDoneError,
    chars(201),
    'Use 200 characters or fewer',
  ),
  ('Notes', notesError, chars(2000), null),
  ('Notes', notesError, chars(2001), 'Use 2,000 characters or fewer'),
];

/// S02-7's table, "Blocks / Advises" column (S02-19 AC19): every rule in
/// [table] blocks. These are the rows marked "Advises" that exist so far,
/// each as (screen, field, the advice the app shows, the error, which must
/// be null). S02-15's plan-years row came with S02-15.
final advises = <(String, String, Object? Function(), String? Function())>[
  (
    'Form and property step',
    'Wildlife acres below the top of the ecoregion\'s range',
    () => const AcreageNotice(AcreageNoticeKind.note, 'note').advice,
    () => wildlifeAcresError(totalAcres: '800', wildlifeAcres: '10'),
  ),
  (
    'Activities step',
    'None ticked',
    () => coverageWarning(const {})!.advice,
    () => null,
  ),
  (
    'Practices step',
    'A ticked activity with no practice',
    () => missingPracticesAdvice([Activity.census]),
    () => null,
  ),
  (
    'Practice editor',
    'Target amount over the property\'s total acres',
    () => acresOverTotalWarning('2,000', inAcres: true, totalAcres: 1250),
    () => targetAmountError('2,000'),
  ),
  (
    'Practice editor',
    'Still the catalog\'s default window',
    () => catalogWindowAdvice(
      defaultWindow: TimingWindow(12, 3),
      window: TimingWindow(12, 3),
    ),
    () => null,
  ),
  (
    'Practice editor, Review',
    'A practice limited only to years outside the plan years (S02-15 AC7)',
    () => practiceYearsAdvice(
      PlannedPracticeInfo(
        practiceKey: 'k1',
        activity: Activity.habitatControl,
        description: 'Brush management',
        unit: PracticeUnit.acres,
        years: const [2030],
      ),
      const PlanVersionInfo(
        id: 'v1',
        versionNumber: 1,
        status: PlanVersionStatus.draft,
        startYear: 2024,
        endYear: 2028,
      ),
    ),
    () => planYearsOff('2030'),
  ),
  (
    'Entry form',
    'A planned practice that isn\'t in the plan for that year',
    () => entryPlanYearAdvice(
      description: 'Brush management',
      year: 2029,
      practiceAppliesInYear: false,
    ),
    () => validateEntry(
      EntryInput(startDate: DateTime.utc(2025, 6, 1)),
      today: today,
    )[EntryField.startDate],
  ),
];

void main() {
  test('S02-19 AC19: every row marked "Advises" gives advice and no error', () {
    for (final (screen, field, advice, error) in advises) {
      expect(advice(), isNotNull, reason: '$screen: $field');
      expect(error(), isNull, reason: '$screen: $field');
    }
  });

  test('S02-19 AC19: every row of the rules table blocks: each gives its message as an error', () {
    final blocking = [for (final (_, _, _, expected) in table) ?expected];
    expect(blocking, isNotEmpty);
    expect(blocking.every((message) => message.isNotEmpty), isTrue);
  });

  test('S02-7 AC1: every validator gives the table\'s message at its boundaries, and null when valid', () {
    for (final (field, check, input, expected) in table) {
      final shown = input.length > 24
          ? '${input.substring(0, 24)}… (${input.length})'
          : input;
      expect(check(input), expected, reason: '$field: "$shown"');
    }
  });

  test('S02-7 AC1: entry form checks — dates, the date range and the unit', () {
    expect(
      entryDateError(DateTime(2026, 11, 30), today),
      "Date can't be in the future",
    );
    expect(entryDateError(today, today), isNull);
    expect(
      entryRangeError(DateTime(2026, 3, 2), DateTime(2026, 3, 1)),
      "End date can't be before the start date",
    );
    expect(
      entryRangeError(DateTime(2025, 12, 30), DateTime(2026, 1, 2)),
      "A date range must stay within one year. Log each year's part separately.",
    );
    expect(entryUnitError('5', null), 'Choose a unit');
    expect(entryUnitError('', null), isNull);
  });

  test('S02-7 AC1: Notes over 2,000 characters fail the whole entry', () {
    final result = validateEntry(
      EntryInput(startDate: today, notes: chars(2001)),
      today: today,
    );
    expect(result[EntryField.notes], 'Use 2,000 characters or fewer');
    expect(result.values, isNull);
  });

  test('S02-7 AC2: characters are counted as the user sees them', () {
    final emoji = '🦌' * 100;
    expect(characterCount(emoji), 100);
    expect(propertyNameError(emoji), isNull);
    expect(propertyNameError('🦌' * 101), 'Use 100 characters or fewer');
    // A family emoji is several code points but one character.
    expect(characterCount('👨‍👩‍👧'), 1);
    expect(characterCount('Élan Ranch'), 10);
    expect(characterCount('Élan Ranch'), 10);
    expect(ownerError('🦌' * 100), isNull);
  });

  test('S02-7 AC3: years must be exactly 4 digits; " 2026 " reads as 2026', () {
    for (final text in [
      '+2026',
      '02026',
      '0x7EA',
      '2026.0',
      '２０２６',
      '-2026',
      '2 026',
    ]) {
      expect(
        planStartYearError(text, today: today),
        'Enter a year between 1990 and 2027',
        reason: text,
      );
      expect(
        planEndYearError(text, startYear: null),
        'Enter a year between 1990 and 2100',
        reason: text,
      );
    }
    expect(planStartYearError(' 2026 ', today: today), isNull);
    expect(readYear(' 2026 '), 2026);
    expect(readYear('２０２６'), isNull);
  });

  test('S02-7 AC4: account numbers', () {
    for (final ok in ['R12345', '0012-0004-0010-00', '12.345/A']) {
      expect(accountNumberError(ok), isNull, reason: ok);
    }
    for (final bad in ['R12345#', 'R-12_3']) {
      expect(
        accountNumberError(bad),
        'Use only letters, numbers, spaces, hyphens, periods and slashes',
        reason: bad,
      );
    }
    expect(
      accountNumberError('r 12345', earlier: ['R12345']),
      'This account number is already listed',
    );
    expect(accountNumberError('R12346', earlier: ['R12345']), isNull);
    expect(cleanAccountNumber('  R  123   45 '), 'R 123 45');
  });

  test(
    'S02-7 AC4: target species drop repeats ignoring case, keeping the first',
    () {
      expect(cleanSpecies('Deer, deer, Quail'), ['Deer', 'Quail']);
      expect(cleanSpecies(' White-tailed deer, ,Bobwhite quail '), [
        'White-tailed deer',
        'Bobwhite quail',
      ]);
      // Repeats don't count toward the 20.
      expect(
        targetSpeciesError('${species(20)}, Species 0, species 1'),
        isNull,
      );
    },
  );

  test('S02-7: owner repeats ignore case and extra spaces', () {
    expect(
      ownerError('jane doe', earlier: ['Jane Doe']),
      'This owner is already listed',
    );
    expect(
      ownerError(' Jane  Doe ', earlier: ['Jane Doe']),
      'This owner is already listed',
    );
    expect(ownerError('John Doe', earlier: ['Jane Doe']), isNull);
  });

  test('S02-7 AC9: the "more than total acres" warning', () {
    expect(
      acresOverTotalWarning('2,000', inAcres: true, totalAcres: 1250),
      "More than this property's 1,250 total acres",
    );
    expect(
      acresOverTotalWarning('1,250', inAcres: true, totalAcres: 1250),
      isNull,
    );
    expect(
      acresOverTotalWarning('2000', inAcres: false, totalAcres: 1250),
      isNull,
    );
    expect(
      acresOverTotalWarning('2000', inAcres: true, totalAcres: null),
      isNull,
    );
    expect(
      acresOverTotalWarning('abc', inAcres: true, totalAcres: 1250),
      isNull,
    );
  });

  test('S02-7 Q45: every limit is a named constant', () {
    expect(maxPropertyNameLength, 100);
    expect(maxOwnerLength, 100);
    expect(maxAccountNumberLength, 30);
    expect(maxSpeciesNameLength, 100);
    expect(maxSpeciesCount, 20);
    expect(maxPreparerLength, 100);
    expect(maxPracticeDescriptionLength, 200);
    expect(maxLocationLength, 200);
    expect(maxPerformedByLength, 100);
    expect(maxWhatWasDoneLength, 200);
    expect(maxNotesLength, 2000);
  });
}
