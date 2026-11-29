import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/text_input.dart';

void main() {
  test('S01-7 AC3: name must not be empty and at most 100 characters', () {
    expect(propertyNameError(''), 'Enter a name');
    expect(propertyNameError('   '), 'Enter a name');
    expect(propertyNameError('a' * 101), 'Use 100 characters or fewer');
    expect(propertyNameError('a' * 100), isNull);
    // Surrounding spaces don't count toward the limit.
    expect(propertyNameError('  ${'a' * 100}  '), isNull);
    expect(propertyNameError('Home Ranch'), isNull);
  });

  test('S01-7 AC3: acres must be greater than 0 with at most 2 decimals', () {
    for (final text in ['abc', '0', '-5']) {
      expect(acresError(text), 'Enter a number greater than 0', reason: text);
    }
    expect(acresError('12.345'), 'Use at most 2 decimal places');
    expect(acresError('1,250.5'), isNull);
    expect(acresError(''), isNull);
  });

  test('S01-7 AC3: wildlife acres cannot be more than total acres', () {
    expect(
      wildlifeAcresError(totalAcres: '800', wildlifeAcres: '900'),
      "Wildlife acres can't be more than total acres",
    );
    expect(wildlifeAcresError(totalAcres: '800', wildlifeAcres: '800'), isNull);
    expect(wildlifeAcresError(totalAcres: '', wildlifeAcres: '900'), isNull);
    expect(
      wildlifeAcresError(totalAcres: 'abc', wildlifeAcres: '900'),
      isNull,
      reason: 'total acres shows its own error',
    );
    expect(
      wildlifeAcresError(totalAcres: '800', wildlifeAcres: '-1'),
      'Enter a number greater than 0',
    );
  });

  test('S01-7 AC4: blank rows are dropped and values trimmed', () {
    expect(cleanEntries([' A-1 ', '', '   ', 'B-2']), ['A-1', 'B-2']);
    expect(cleanEntries(const []), isEmpty);
  });

  test('S01-7 AC6: the row subtitle shows county and total acres', () {
    expect(
      propertySubtitle(county: 'Llano County', totalAcres: 1250),
      'Llano County · 1,250 acres',
    );
    expect(
      propertySubtitle(county: 'Llano', totalAcres: 1250),
      'Llano County · 1,250 acres',
    );
    expect(propertySubtitle(county: 'Llano'), 'Llano County');
    expect(propertySubtitle(totalAcres: 12.75), '12.75 acres');
    expect(propertySubtitle(county: '  '), isNull);
    expect(propertySubtitle(), isNull);
  });

  test('countyLabel adds "County" only when it is missing', () {
    expect(countyLabel('Llano'), 'Llano County');
    expect(countyLabel('Llano County'), 'Llano County');
    expect(countyLabel('llano county'), 'llano county');
  });
}
