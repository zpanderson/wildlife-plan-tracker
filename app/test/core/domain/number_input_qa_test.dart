// QA probes for the shared number parser (S01-7 AC3, AC4; reused by S01-8
// step 2 and the S01-9 editor) and the property name rule, at their limits.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

void main() {
  test(
    'QA S01-7 AC4: commas anywhere are ignored and surrounding spaces trimmed',
    () {
      expect(readPositiveNumber('1,250.5').value, 1250.5);
      expect(readPositiveNumber('  1,250.50  ').value, 1250.5);
      expect(readPositiveNumber('1,000,000').value, 1000000);
      // Commas are dropped wherever they are, as the AC says; "12,5" is not
      // read as a decimal comma.
      expect(readPositiveNumber('12,5').value, 125);
      expect(readPositiveNumber(',5').value, 5);
    },
  );

  test('QA S01-7 AC3: the smallest valid acreage is 0.01; 0.001, 0, -0 and 0.00 are refused', () {
    expect(acresError('0.01'), isNull);
    expect(readPositiveNumber('0.01').value, 0.01);
    expect(acresError('.01'), isNull);
    expect(acresError('0.001'), 'Use at most 2 decimal places');
    for (final text in ['0', '-0', '0.00', '-0.01', '- 5', '5 5', '1.2.3']) {
      expect(acresError(text), 'Enter a number greater than 0', reason: text);
    }
    expect(targetAmountError('0.001'), 'Use at most 2 decimal places');
    expect(targetAmountError('-0.01'), 'Enter an amount greater than 0');
  });

  test('QA S01-7 AC3: wildlife acres equal to the total, or with no total, are allowed', () {
    expect(wildlifeAcresError(totalAcres: '800', wildlifeAcres: '800'), isNull);
    expect(
      wildlifeAcresError(totalAcres: '800', wildlifeAcres: '800.01'),
      "Wildlife acres can't be more than total acres",
    );
    expect(wildlifeAcresError(totalAcres: '', wildlifeAcres: '900'), isNull);
    expect(
      wildlifeAcresError(totalAcres: '1,250', wildlifeAcres: '1,250'),
      isNull,
    );
    // An invalid total gets its own error; wildlife acres are not compared.
    expect(wildlifeAcresError(totalAcres: 'abc', wildlifeAcres: '900'), isNull);
  });

  test('QA S01-7 AC3: a name of exactly 100 characters is allowed; spaces around it do not count', () {
    expect(propertyNameError('a' * 100), isNull);
    expect(propertyNameError('  ${'a' * 100}  '), isNull);
    expect(propertyNameError('a' * 101), 'Use 100 characters or fewer');
    expect(propertyNameError('\t\n '), 'Enter a name');
  });

  test(
    'QA S01-7 D01-3: a number too large to be finite is refused as an acreage or target',
    () {
      // 400 digits overflow a double to Infinity, which is "greater than 0".
      final huge = '9' * 400;
      expect(readPositiveNumber(huge).value?.isFinite ?? true, isTrue);
      expect(acresError(huge), isNotNull);
      expect(targetAmountError(huge), isNotNull);
    },
    skip:
        'D01-3: readPositiveNumber accepts a number that overflows to '
        'Infinity',
  );
}
