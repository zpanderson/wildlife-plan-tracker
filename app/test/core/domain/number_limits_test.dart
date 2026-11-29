import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_input.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

/// A 400-digit number: `double.parse` reads it as Infinity.
final huge = '9' * 400;

void main() {
  test('D01-3: a 400-digit number is refused, not read as Infinity', () {
    final input = readPositiveNumber(huge);
    expect(input.isValid, isFalse);
    expect(input.value, isNull);
    expect(acresError(huge), 'Use 10,000,000 or less');
    expect(targetAmountError(huge), 'Use 10,000,000 or less');
    expect(entryAmountError(huge), 'Use 10,000,000 or less');
    expect(entryHoursError(huge), 'Use 10,000 or less');
    expect(entryCostError(huge), 'Use 10,000,000 or less');
    expect(readCostCents(huge), isNull);
  });

  test('D01-3: each field has a maximum, and the maximum itself is '
      'accepted', () {
    for (final error in [acresError, targetAmountError, entryAmountError]) {
      expect(error('10,000,000'), isNull);
      expect(error('10,000,000.01'), 'Use 10,000,000 or less');
      // Above about 9.2e18 digits were shown wrong; now refused.
      expect(error('9,300,000,000,000,000,000'), 'Use 10,000,000 or less');
    }
    expect(readPositiveNumber('10,000,000').value, 10000000);
    expect(readPositiveNumber('10,000,000.01').value, isNull);

    expect(entryHoursError('10,000'), isNull);
    expect(entryHoursError('10,000.5'), 'Use 10,000 or less');

    expect(entryCostError('10,000,000'), isNull);
    expect(readCostCents('10,000,000'), 1000000000);
    expect(entryCostError('10,000,000.01'), 'Use 10,000,000 or less');
    expect(readCostCents('10,000,000.01'), isNull);
  });

  test('D01-3: the messages for zero, negative, text and decimals are '
      'unchanged', () {
    expect(acresError('0'), 'Enter a number greater than 0');
    expect(acresError('-5'), 'Enter a number greater than 0');
    expect(acresError('abc'), 'Enter a number greater than 0');
    expect(acresError('12.345'), 'Use at most 2 decimal places');
    expect(targetAmountError('-3'), 'Enter an amount greater than 0');
    expect(entryAmountError('1.234'), 'Use at most 2 decimal places');
    expect(entryHoursError('0'), 'Enter hours greater than 0');
    expect(entryCostError('-5'), 'Enter a cost of 0 or more');
    expect(entryCostError('1.005'), 'Use at most 2 decimal places');
  });

  test('D01-3: wildlife acres over the maximum get the maximum message', () {
    expect(
      wildlifeAcresError(totalAcres: '800', wildlifeAcres: huge),
      'Use 10,000,000 or less',
    );
    expect(
      wildlifeAcresError(totalAcres: huge, wildlifeAcres: '900'),
      isNull,
      reason: 'the total shows its own error; the comparison needs both',
    );
  });

  test('D01-3: a log entry with a too-large amount, hours or cost is not '
      'saved', () {
    final today = DateTime.utc(2026, 3, 14);
    for (final input in [
      EntryInput(startDate: today, amount: huge),
      EntryInput(startDate: today, hours: huge),
      EntryInput(startDate: today, cost: huge),
    ]) {
      final result = validateEntry(input, today: today);
      expect(result.isValid, isFalse);
      expect(result.values, isNull);
    }
  });
}
