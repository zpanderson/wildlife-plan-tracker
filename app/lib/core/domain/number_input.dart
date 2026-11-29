/// Reading numbers the user types: acres (S01-7), target amounts (S01-9),
/// amounts, hours and cost (S01-11).
///
/// Surrounding spaces are trimmed and commas are ignored, so "1,250.5" reads
/// as 1250.5.
library;

final _decimalPattern = RegExp(r'^[+-]?(\d+(\.\d*)?|\.\d+)$');

/// A number read from text, with the decimal places that were typed.
final class DecimalNumber {
  const DecimalNumber(this.value, this.decimalPlaces);

  final double value;

  /// Digits after the decimal point, ignoring trailing zeros: "12.50" has 1.
  final int decimalPlaces;

  @override
  String toString() => 'DecimalNumber($value, $decimalPlaces places)';
}

/// Reads [text] as a decimal number, or returns null when it is empty or not
/// a number. Commas and surrounding spaces are ignored.
DecimalNumber? readDecimal(String text) {
  final cleaned = text.replaceAll(',', '').trim();
  if (!_decimalPattern.hasMatch(cleaned)) return null;
  final point = cleaned.indexOf('.');
  var fraction = point < 0 ? '' : cleaned.substring(point + 1);
  while (fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  return DecimalNumber(double.parse(cleaned), fraction.length);
}

/// Why a typed positive number was rejected.
enum PositiveNumberError {
  /// Not a number, zero or negative.
  notPositive,

  /// More decimal places than allowed.
  tooManyDecimals,
}

/// The result of reading a positive number: a [value], nothing (an empty
/// field), or an [error].
final class PositiveNumberInput {
  const PositiveNumberInput._(this.value, this.error);

  /// The number, or null when the text is empty or invalid.
  final double? value;
  final PositiveNumberError? error;

  bool get isValid => error == null;

  /// True when nothing (or only spaces) was typed.
  bool get isEmpty => value == null && error == null;
}

/// Reads [text] as a number greater than 0 with at most [maxDecimalPlaces]
/// decimal places. Empty text is valid and has no value.
PositiveNumberInput readPositiveNumber(
  String text, {
  int maxDecimalPlaces = 2,
}) {
  if (text.replaceAll(',', '').trim().isEmpty) {
    return const PositiveNumberInput._(null, null);
  }
  final number = readDecimal(text);
  if (number == null || number.value <= 0) {
    return const PositiveNumberInput._(null, PositiveNumberError.notPositive);
  }
  if (number.decimalPlaces > maxDecimalPlaces) {
    return const PositiveNumberInput._(
      null,
      PositiveNumberError.tooManyDecimals,
    );
  }
  return PositiveNumberInput._(number.value, null);
}

/// "Use at most 2 decimal places".
const tooManyDecimalsMessage = 'Use at most 2 decimal places';

/// The error text for a positive number field, or null when [text] is valid
/// (or empty). [notPositiveMessage] is the field's own wording, e.g. "Enter
/// a number greater than 0".
String? positiveNumberError(
  String text, {
  required String notPositiveMessage,
}) => switch (readPositiveNumber(text).error) {
  null => null,
  PositiveNumberError.notPositive => notPositiveMessage,
  PositiveNumberError.tooManyDecimals => tooManyDecimalsMessage,
};
