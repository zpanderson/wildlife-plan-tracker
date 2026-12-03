/// Reading numbers the user types: acres (S01-7), target amounts (S01-9),
/// amounts, hours and cost (S01-11).
///
/// Surrounding spaces are trimmed and commas are ignored, so "1,250.5" reads
/// as 1250.5. Each field has a maximum ([maxQuantity], [maxHours],
/// [maxCostDollars]), which also keeps values finite (D01-3).
library;

import 'formatting.dart';

/// The largest acreage, target amount or logged amount accepted (D01-3).
/// It keeps every value finite and shown with its exact digits.
const maxQuantity = 10000000.0;

/// The largest "Hours worked" accepted on one entry (D01-3).
const maxHours = 10000.0;

/// The largest cost accepted on one entry, in dollars (D01-3).
const maxCostDollars = 10000000.0;

/// Digits with at most one decimal point (commas are removed first). Signs,
/// exponents, hex and non-ASCII digits don't match (S02-7).
final _decimalPattern = RegExp(r'^([0-9]+(\.[0-9]*)?|\.[0-9]+)$');

/// A number read from text, with the decimal places that were typed.
final class DecimalNumber {
  const DecimalNumber(this.value, this.decimalPlaces);

  /// The number. It is infinite when the text has too many digits for a
  /// double (about 309 or more); callers check it against a maximum.
  final double value;

  /// Digits after the decimal point, ignoring trailing zeros: "12.50" has 1.
  final int decimalPlaces;

  @override
  String toString() => 'DecimalNumber($value, $decimalPlaces places)';
}

/// Reads [text] as a decimal number, or returns null when it is empty or not
/// a number. Commas and surrounding spaces are ignored; only digits and one
/// decimal point are accepted, so "-3" and "+5" are not numbers.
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

  /// Above the field's maximum, or too long to read as a finite number
  /// (D01-3).
  tooLarge,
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

/// Reads [text] as a number greater than 0 and at most [max], with at most
/// [maxDecimalPlaces] decimal places. Empty text is valid and has no value.
/// A number too long to be finite is [PositiveNumberError.tooLarge].
PositiveNumberInput readPositiveNumber(
  String text, {
  int maxDecimalPlaces = 2,
  double max = maxQuantity,
}) {
  if (text.replaceAll(',', '').trim().isEmpty) {
    return const PositiveNumberInput._(null, null);
  }
  final number = readDecimal(text);
  if (number == null || number.value <= 0) {
    return const PositiveNumberInput._(null, PositiveNumberError.notPositive);
  }
  if (!isWithinMax(number.value, max)) {
    return const PositiveNumberInput._(null, PositiveNumberError.tooLarge);
  }
  if (number.decimalPlaces > maxDecimalPlaces) {
    return const PositiveNumberInput._(
      null,
      PositiveNumberError.tooManyDecimals,
    );
  }
  return PositiveNumberInput._(number.value, null);
}

/// [value] as the text a number field would hold, so a stored or passed
/// number is checked by the same rules as typed text (D11): "12.5" for
/// 12.5, "" for null. A value that can't be typed (negative, not finite, or
/// in exponent form) gives text the field's rules refuse.
String numberText(num? value) => value == null ? '' : value.toString();

/// Whether [value] is finite and at most [max].
bool isWithinMax(double value, double max) => value.isFinite && value <= max;

/// "Use at most 2 decimal places".
const tooManyDecimalsMessage = 'Use at most 2 decimal places';

/// The message for a number over [max]: "Use 10,000,000 or less" (D01-3).
String tooLargeMessage(double max) => 'Use ${formatNumber(max)} or less';

/// The error text for a positive number field, or null when [text] is valid
/// (or empty). [notPositiveMessage] is the field's own wording, e.g. "Enter
/// a number greater than 0"; numbers over [max] get [tooLargeMessage].
String? positiveNumberError(
  String text, {
  required String notPositiveMessage,
  double max = maxQuantity,
}) => switch (readPositiveNumber(text, max: max).error) {
  null => null,
  PositiveNumberError.notPositive => notPositiveMessage,
  PositiveNumberError.tooManyDecimals => tooManyDecimalsMessage,
  PositiveNumberError.tooLarge => tooLargeMessage(max),
};
