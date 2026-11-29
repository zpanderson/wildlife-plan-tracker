/// Rules for the property form (S01-7) and the wizard's property step
/// (S01-8).
library;

import 'formatting.dart';
import 'number_input.dart';
import 'text_input.dart';

/// The longest property name allowed, in characters.
const maxPropertyNameLength = 100;

/// The longest appraisal account number allowed, in characters (Q45).
const maxAccountNumberLength = 30;

/// The longest owner name allowed, in characters (Q45).
const maxOwnerLength = 100;

/// The error text for a property name, or null when it is valid.
String? propertyNameError(String text) {
  if (text.trim().isEmpty) return 'Enter a name';
  return maxLengthError(text, maxPropertyNameLength);
}

/// Letters, digits, spaces, hyphens, periods and slashes (Q44).
final _accountNumberPattern = RegExp(r'^[A-Za-z0-9 ./-]+$');

/// An account number as saved: trimmed, with inner spaces collapsed.
String cleanAccountNumber(String text) => collapseSpaces(text);

/// The key that makes two account numbers the same: no spaces, any case.
String _accountNumberKey(String text) =>
    text.replaceAll(RegExp(r'\s'), '').toLowerCase();

/// The error text for an account number row, or null when it is valid or
/// blank (blank rows are dropped). [earlier] are the rows above it.
String? accountNumberError(String text, {List<String> earlier = const []}) {
  if (text.trim().isEmpty) return null;
  final tooLong = maxLengthError(text, maxAccountNumberLength);
  if (tooLong != null) return tooLong;
  if (!_accountNumberPattern.hasMatch(text.trim())) {
    return 'Use only letters, numbers, spaces, hyphens, periods and slashes';
  }
  final key = _accountNumberKey(text);
  if (earlier.any((other) => _accountNumberKey(other) == key)) {
    return 'This account number is already listed';
  }
  return null;
}

/// The error text for an owner row, or null when it is valid or blank
/// (blank rows are dropped). [earlier] are the rows above it.
String? ownerError(String text, {List<String> earlier = const []}) {
  if (text.trim().isEmpty) return null;
  final tooLong = maxLengthError(text, maxOwnerLength);
  if (tooLong != null) return tooLong;
  final key = collapseSpaces(text).toLowerCase();
  if (earlier.any((other) => collapseSpaces(other).toLowerCase() == key)) {
    return 'This owner is already listed';
  }
  return null;
}

/// The error text for an acreage (optional, greater than 0, at most 2
/// decimal places), or null when it is valid or empty.
String? acresError(String text) => positiveNumberError(
  text,
  notPositiveMessage: 'Enter a number greater than 0',
);

/// The error text for wildlife acres given the total acres typed: its own
/// [acresError], or an error when both are valid and wildlife acres are more
/// than the total.
String? wildlifeAcresError({
  required String totalAcres,
  required String wildlifeAcres,
}) {
  final own = acresError(wildlifeAcres);
  if (own != null) return own;
  final total = readPositiveNumber(totalAcres).value;
  final wildlife = readPositiveNumber(wildlifeAcres).value;
  if (total != null && wildlife != null && wildlife > total) {
    return "Wildlife acres can't be more than total acres";
  }
  return null;
}

/// The warning under a target amount or entry amount in acres that is more
/// than the property's [totalAcres] (S02-7 AC9): "More than this property's
/// 1,250 total acres". Null when the amount isn't valid, isn't in acres, or
/// the property has no total. A warning never blocks saving.
String? acresOverTotalWarning(
  String amountText, {
  required bool inAcres,
  required double? totalAcres,
}) {
  final amount = readPositiveNumber(amountText).value;
  if (!inAcres || totalAcres == null || amount == null) return null;
  return amount > totalAcres
      ? "More than this property's ${formatNumber(totalAcres)} total acres"
      : null;
}

/// The county as shown in lists: "Llano" and "Llano County" both show as
/// "Llano County".
String countyLabel(String county) {
  final trimmed = county.trim();
  return trimmed.toLowerCase().endsWith('county') ? trimmed : '$trimmed County';
}

/// "1,250 acres".
String acresLabel(double acres) => '${formatNumber(acres)} acres';

/// The second line of a property row: "Llano County · 1,250 acres", leaving
/// out whichever is not set; null when neither is.
String? propertySubtitle({String? county, double? totalAcres}) {
  final parts = [
    if (county != null && county.trim().isNotEmpty) countyLabel(county),
    if (totalAcres != null) acresLabel(totalAcres),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
