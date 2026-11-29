/// Rules for the property form (S01-7) and the wizard's property step
/// (S01-8).
library;

import 'formatting.dart';
import 'number_input.dart';

/// The longest property name allowed, in characters.
const maxPropertyNameLength = 100;

/// The error text for a property name, or null when it is valid.
String? propertyNameError(String text) {
  final name = text.trim();
  if (name.isEmpty) return 'Enter a name';
  if (name.length > maxPropertyNameLength) {
    return 'Use $maxPropertyNameLength characters or fewer';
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
