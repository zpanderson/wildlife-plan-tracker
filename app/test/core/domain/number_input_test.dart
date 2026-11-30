import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/number_input.dart';

void main() {
  test('S01-7 AC4: "1,250.5" reads as 1250.5 (commas are ignored)', () {
    final input = readPositiveNumber('1,250.5');
    expect(input.isValid, isTrue);
    expect(input.value, 1250.5);
    expect(readPositiveNumber(' 1,250 ').value, 1250);
    expect(readDecimal('12,345,678.9')!.value, 12345678.9);
  });

  test('S01-7 AC3: "abc", "0" and "-5" are not numbers greater than 0', () {
    for (final text in ['abc', '0', '-5', '0.00', '1.2.3', '--1', '1e3']) {
      final input = readPositiveNumber(text);
      expect(input.error, PositiveNumberError.notPositive, reason: text);
      expect(input.value, isNull, reason: text);
    }
  });

  test('S01-7 AC3: "12.345" has too many decimal places', () {
    expect(
      readPositiveNumber('12.345').error,
      PositiveNumberError.tooManyDecimals,
    );
    expect(readPositiveNumber('12.34').value, 12.34);
    // Trailing zeros are not counted.
    expect(readPositiveNumber('12.3400').value, 12.34);
    expect(readPositiveNumber('12.345', maxDecimalPlaces: 3).value, 12.345);
  });

  test('empty text is valid and has no value', () {
    for (final text in ['', '   ', ',']) {
      final input = readPositiveNumber(text);
      expect(input.isValid, isTrue, reason: text);
      expect(input.isEmpty, isTrue, reason: text);
      expect(input.value, isNull, reason: text);
    }
  });

  // S02-7: number fields accept only digits, commas and one decimal point,
  // so a sign is no longer read (Sprint 1 read "+5" as 5 and "-5" as -5).
  test('readDecimal accepts leading or trailing points but no sign', () {
    expect(readDecimal('.5')!.value, 0.5);
    expect(readDecimal('5.')!.value, 5);
    expect(readDecimal('+5'), isNull);
    expect(readDecimal('-5'), isNull);
    expect(readDecimal('0.70')!.decimalPlaces, 1);
    expect(readDecimal(''), isNull);
    expect(readDecimal('five'), isNull);
  });

  test('positiveNumberError uses the field wording', () {
    String? error(String text) =>
        positiveNumberError(text, notPositiveMessage: 'Enter hours above 0');
    expect(error('0'), 'Enter hours above 0');
    expect(error('1.234'), 'Use at most 2 decimal places');
    expect(error('1.23'), isNull);
    expect(error(''), isNull);
  });
}
