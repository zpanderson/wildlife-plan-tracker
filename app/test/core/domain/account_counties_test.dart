// S03-29 AC23 (O17, O18, Q110, Q111): each appraisal account number names
// its county; a mismatch with the property's counties is advice only.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

const _burnetForm =
    "Burnet County isn't one of this property's counties. Each account should "
    "name one of them, for its appraisal district's forms. Choose another "
    'county, remove the account, or add Burnet County back under Additional '
    'counties.';
const _burnetDetails =
    "Burnet County isn't one of this property's counties. Each account should "
    "name one of them, for its appraisal district's forms. Edit the property "
    'to choose another county, remove the account, or add Burnet County back.';
const _noCountyForm =
    'This account has no county. Each account should name one of this '
    "property's counties, for its appraisal district's forms. Choose one.";
const _noCountyDetails =
    'This account has no county. Each account should name one of this '
    "property's counties, for its appraisal district's forms. Edit the "
    'property to choose one.';

void main() {
  test('S03-29 AC23: accountCounties gives the County, then the additional '
      'counties, leaving out a repeat or the County\'s own code', () {
    expect(
      accountCounties(
        countyFips: '48299',
        additionalCounties: ['48053', '48411'],
      ),
      ['48299', '48053', '48411'],
    );
    expect(accountCounties(countyFips: null, additionalCounties: ['48053']), [
      '48053',
    ]);
    expect(accountCounties(countyFips: null, additionalCounties: []), isEmpty);
    expect(
      accountCounties(
        countyFips: '48299',
        additionalCounties: ['48053', '48299', '48053'],
      ),
      ['48299', '48053'],
    );
  });

  group('S03-29 AC23: accountCountyAdvice', () {
    test('S03-29 AC23: null when the county is one of the property\'s, or '
        'when there is no county and no counties', () {
      for (final inForm in [true, false]) {
        expect(
          accountCountyAdvice(
            '48053',
            counties: ['48299', '48053'],
            countyName: 'Burnet County',
            inForm: inForm,
          ),
          isNull,
        );
        expect(
          accountCountyAdvice(null, counties: const [], inForm: inForm),
          isNull,
        );
      }
    });

    test('S03-29 AC23: a county not in the property\'s counties gives a '
        'caution Recommendation with no link, in the form\'s or Property '
        'details\' words', () {
      final form = accountCountyAdvice(
        '48053',
        counties: ['48299'],
        countyName: 'Burnet County',
        inForm: true,
      );
      expect(form, const Advice.recommendation(_burnetForm));
      expect(form!.level, AdviceLevel.caution);
      expect(form.referenceId, isNull);
      expect(form.link, isNull);
      expect(
        accountCountyAdvice(
          '48053',
          counties: ['48299'],
          countyName: 'Burnet County',
          inForm: false,
        ),
        const Advice.recommendation(_burnetDetails),
      );
      // With no counties at all (the County was cleared), still advice.
      expect(
        accountCountyAdvice(
          '48053',
          counties: const [],
          countyName: 'Burnet County',
          inForm: true,
        )!.text,
        _burnetForm,
      );
    });

    test('S03-29 AC23: a code the directory doesn\'t have is named "County '
        '48999", without the last choice', () {
      expect(
        accountCountyAdvice('48999', counties: ['48299'], inForm: true)!.text,
        "County 48999 isn't one of this property's counties. Each account "
        "should name one of them, for its appraisal district's forms. Choose "
        'another county, or remove the account.',
      );
      expect(
        accountCountyAdvice('48999', counties: ['48299'], inForm: false)!.text,
        "County 48999 isn't one of this property's counties. Each account "
        "should name one of them, for its appraisal district's forms. Edit the "
        'property to choose another county, or remove the account.',
      );
    });

    test('S03-29 AC23 (Q110): no county while the property has counties, '
        'new or stored, gives the no-county advice', () {
      final form = accountCountyAdvice(
        null,
        counties: ['48053', '48411'],
        inForm: true,
      );
      expect(form, const Advice.recommendation(_noCountyForm));
      expect(form!.level, AdviceLevel.caution);
      expect(
        accountCountyAdvice(null, counties: ['48299'], inForm: false),
        const Advice.recommendation(_noCountyDetails),
      );
    });
  });

  group('S03-29 AC23: the repeat rule within a county', () {
    test('S03-29 AC23: "R12345" in 48299 and "r 12345" in 48053 are both '
        'valid; a second "r 12345" in 48299 is a repeat', () {
      const first = (number: 'R12345', countyFips: '48299');
      expect(accountRowError('R12345', countyFips: '48299'), isNull);
      expect(
        accountRowError('r 12345', countyFips: '48053', earlier: [first]),
        isNull,
      );
      expect(
        accountRowError(
          'r 12345',
          countyFips: '48299',
          earlier: [first, (number: 'r 12345', countyFips: '48053')],
        ),
        'This account number is already listed',
      );
    });

    test('S03-29 AC23 (Q111): rows with no county are one county of their '
        'own', () {
      expect(
        accountRowError('R1', earlier: [(number: 'R1', countyFips: null)]),
        'This account number is already listed',
      );
      expect(
        accountRowError('R1', earlier: [(number: 'R1', countyFips: '48299')]),
        isNull,
      );
      expect(
        accountRowError(
          'R1',
          countyFips: '48299',
          earlier: [(number: 'R1', countyFips: null)],
        ),
        isNull,
      );
    });

    test('S03-29 AC23: the number rules are S02-7\'s accountNumberError, '
        'unchanged', () {
      for (final number in ['', 'A' * 30, 'A' * 31, 'R12345#', '12.345/A']) {
        expect(
          accountRowError(number, countyFips: '48299'),
          accountNumberError(number),
          reason: number,
        );
      }
    });
  });

  test('section 1: an account with its county', () {
    expect(
      accountLabel('R12345', countyFips: '48299', countyName: 'Llano County'),
      'R12345 · Llano County',
    );
    expect(
      accountLabel('R12345', countyFips: '48999'),
      'R12345 · County 48999',
    );
    expect(accountLabel('R12345'), 'R12345');
  });

  test('section 1: a row with no county is preset to the County, or takes '
      'the property\'s one county; a row\'s own county is kept', () {
    expect(
      accountRowCounty(null, countyFips: '48299', counties: ['48299', '48053']),
      '48299',
    );
    expect(
      accountRowCounty(null, countyFips: null, counties: ['48053']),
      '48053',
    );
    expect(
      accountRowCounty(null, countyFips: null, counties: ['48053', '48411']),
      isNull,
    );
    expect(
      accountRowCounty(null, countyFips: null, counties: const []),
      isNull,
    );
    expect(
      accountRowCounty('48053', countyFips: '48299', counties: ['48299']),
      '48053',
    );
  });

  test('section 1: the County dropdown shows with two or more counties, or '
      'for a row whose county isn\'t one of them', () {
    expect(showsAccountCounty('48299', counties: ['48299']), isFalse);
    expect(showsAccountCounty(null, counties: const []), isFalse);
    expect(showsAccountCounty('48299', counties: ['48299', '48053']), isTrue);
    expect(showsAccountCounty(null, counties: ['48053', '48411']), isTrue);
    expect(showsAccountCounty('48053', counties: ['48299']), isTrue);
    expect(showsAccountCounty('48053', counties: const []), isTrue);
  });
}
