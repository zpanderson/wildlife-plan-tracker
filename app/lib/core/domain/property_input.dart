/// Rules for the property form (S01-7) and the wizard's property step
/// (S01-8).
library;

import 'advice.dart';
import 'ecoregion.dart';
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

/// The property's counties, for its appraisal accounts (S03-29 AC23, O17):
/// the County's FIPS code when set ([countyFips]), then [additionalCounties]
/// in order, leaving out a repeat or one equal to the County's (read
/// tolerantly, D16).
List<String> accountCounties({
  required String? countyFips,
  required List<String> additionalCounties,
}) {
  final seen = <String>{};
  return [
    if (countyFips != null && seen.add(countyFips)) countyFips,
    for (final code in additionalCounties)
      if (seen.add(code)) code,
  ];
}

/// The county an account row shows and is saved in (section 1's account
/// rows): its own [rowCounty] when it has one; otherwise the County
/// ([countyFips]) when there is one (the preset), or the property's one
/// county when [counties] has exactly one; otherwise none. A row's own
/// county is never replaced.
String? accountRowCounty(
  String? rowCounty, {
  required String? countyFips,
  required List<String> counties,
}) =>
    rowCounty ?? countyFips ?? (counties.length == 1 ? counties.single : null);

/// Whether an account row in [county] shows its "County" dropdown: when the
/// property has two or more [counties], or the row's county isn't one of
/// them.
bool showsAccountCounty(String? county, {required List<String> counties}) =>
    counties.length >= 2 || (county != null && !counties.contains(county));

/// A county as named for an account: [countyName] ("Burnet County") when
/// the directory has it, else "County 48999".
String accountCountyName(String countyFips, String? countyName) =>
    countyName ?? 'County $countyFips';

/// An account with its county, as section 1 shows it: "R12345 · Llano
/// County", "R12345 · County 48999" for a code the directory doesn't have
/// ([countyName] null), or "R12345" with no county.
String accountLabel(String number, {String? countyFips, String? countyName}) =>
    countyFips == null
    ? number
    : '$number · ${accountCountyName(countyFips, countyName)}';

/// The first two sentences of the no-county advice (S03-29 AC23).
const _noCountyText =
    'This account has no county. Each account should name one of this '
    "property's counties, for its appraisal district's forms.";

/// The advice for an account whose county isn't one of the property's
/// [counties], or that has none while the property has some (S03-29 AC23,
/// O18, Q110): a caution Recommendation with no link, in the form's words
/// when [inForm], else Property details'. [countyName] names [countyFips]
/// ("Burnet County"); null for a code the directory doesn't have, which is
/// named "County 48999" and can't be added back. Null when [countyFips] is
/// one of [counties], or both are empty. Advice only: no save checks it
/// (NFR-15, D11).
Advice? accountCountyAdvice(
  String? countyFips, {
  required List<String> counties,
  String? countyName,
  required bool inForm,
}) {
  if (countyFips == null) {
    if (counties.isEmpty) return null;
    final last = inForm ? 'Choose one.' : 'Edit the property to choose one.';
    return Advice.recommendation('$_noCountyText $last');
  }
  if (counties.contains(countyFips)) return null;
  final name = accountCountyName(countyFips, countyName);
  final known = countyName != null;
  final String last;
  if (inForm) {
    last = known
        ? 'Choose another county, remove the account, or add $name back '
              'under Additional counties.'
        : 'Choose another county, or remove the account.';
  } else {
    last = known
        ? 'Edit the property to choose another county, remove the account, '
              'or add $name back.'
        : 'Edit the property to choose another county, or remove the '
              'account.';
  }
  return Advice.recommendation(
    "$name isn't one of this property's counties. Each account should name "
    "one of them, for its appraisal district's forms. $last",
  );
}

/// An account row: its number and its county's FIPS code, or null.
typedef AccountRow = ({String number, String? countyFips});

/// The error for an account row's number (S03-29 AC23): S02-7's
/// [accountNumberError], unchanged, given only the [earlier] rows in the
/// same county. Rows with no county count as one county of their own
/// (Q111).
String? accountRowError(
  String number, {
  String? countyFips,
  List<AccountRow> earlier = const [],
}) => accountNumberError(
  number,
  earlier: [
    for (final row in earlier)
      if (row.countyFips == countyFips) row.number,
  ],
);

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

/// "Enter the total acres": total acres are required with wildlife acres
/// (S02-8, PLN-14).
const totalAcresRequiredMessage = 'Enter the total acres';

/// The errors of Total acres and Wildlife acres, checked together (S02-8
/// AC1): each field's own number rules, total acres required whenever
/// wildlife acres has text, and wildlife acres not more than total acres.
({String? total, String? wildlife}) acreageErrors({
  required String totalAcres,
  required String wildlifeAcres,
}) {
  final totalEmpty = totalAcres.replaceAll(',', '').trim().isEmpty;
  final wildlifeEmpty = wildlifeAcres.replaceAll(',', '').trim().isEmpty;
  final total = totalEmpty
      ? (wildlifeEmpty ? null : totalAcresRequiredMessage)
      : acresError(totalAcres);
  return (
    total: total,
    wildlife: wildlifeAcresError(
      totalAcres: totalAcres,
      wildlifeAcres: wildlifeAcres,
    ),
  );
}

/// The advice on the wizard's Property step for a stored value, in a field
/// the step doesn't show, that breaks a blocking rule (S03-31 AC10, O18): a
/// caution Recommendation with no link: [label], a colon, [message] as a
/// sentence, then "This step keeps it as it is. Fix it in Edit property.",
/// e.g. "Name: Use 100 characters or fewer. This step keeps it as it is.
/// Fix it in Edit property." The step saves without it.
Advice storedValueAdvice(String label, String message) {
  final sentence = message.endsWith('.') ? message : '$message.';
  return Advice.recommendation(
    '$label: $sentence This step keeps it as it is. Fix it in Edit property.',
  );
}

/// The explanation in the minimum acreage note, always exactly this (shared
/// labels, Q37): when a minimum applies, from the Comptroller's 96-354.
const minimumAcreageExplanation =
    "Under the Texas Comptroller's guidelines (96-354), a minimum applies "
    'only to a tract that is smaller than it was on Jan 1 last year. Tracts in '
    'a wildlife management property association, or managed for an '
    'endangered or threatened species or species of concern, have a lower '
    'minimum that applies every year. Other tracts have no minimum acreage.';

/// The note's ending with no ecoregion chosen.
const setEcoregionEnding = 'Set the ecoregion to see its range.';

/// The note's ending for an ecoregion with no range.
const checkDistrictEnding =
    'Check with your appraisal district for its '
    'minimum.';

/// Whether the text under Wildlife acres is a plain helper or the note.
enum AcreageNoticeKind {
  /// The range alone, in the helper style.
  helper,

  /// `Icons.info_outline` and the text in the helper style: informs only.
  note,
}

/// The text under Wildlife acres about the minimum acreage (S02-8).
final class AcreageNotice {
  const AcreageNotice(this.kind, this.text);

  final AcreageNoticeKind kind;
  final String text;

  /// The note as sourced advice citing 96-354 (S02-19 AC8); null for the
  /// helper, which stays the field's plain helper text.
  Advice? get advice => kind == AcreageNoticeKind.note
      ? Advice.sourced(text, referenceId: ReferenceIds.comptroller96354)
      : null;

  @override
  bool operator ==(Object other) =>
      other is AcreageNotice && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);

  @override
  String toString() => 'AcreageNotice(${kind.name}, $text)';
}

/// "between 12.5 and 16.7 acres" (shared labels).
String _between(MinimumAcresRange range) =>
    'between ${formatNumber(range.min)} and ${formatNumber(range.max)} acres';

/// The range sentence for [name]'s [ranges], ending with [end]: "; check
/// yours." in the note, "." in the helper.
String _rangeSentence(String name, List<MinimumAcresRange> ranges, String end) {
  if (ranges.length == 1) {
    return 'Appraisal districts in the $name set a minimum '
        '${_between(ranges.single)}$end';
  }
  final [first, second] = ranges;
  return 'The Comptroller splits the $name in two: appraisal districts '
      '${first.part} set a minimum ${_between(first)}, and ${second.part} '
      '${_between(second)}$end';
}

/// The note or helper under Wildlife acres (S02-8 AC5, Q37, Q82), or null.
///
/// - With an ecoregion that has ranges: below the top of its range, the
///   note (the range sentence, then [minimumAcreageExplanation]); at or
///   above it, the helper (the range sentence alone).
/// - With no ecoregion (or a key [data] doesn't have), or one with no
///   range: below [EcoregionData.highestMinimumAcresMax], the note with no
///   number ([minimumAcreageExplanation], then [setEcoregionEnding] or
///   [checkDistrictEnding]); otherwise nothing.
/// - Empty or invalid wildlife acres: nothing.
///
/// It never returns a warning or an error, never names a county, and never
/// gives one number as the minimum.
AcreageNotice? minimumAcreageNotice({
  required String wildlifeAcres,
  required String? ecoregionKey,
  required EcoregionData data,
}) {
  final acres = readPositiveNumber(wildlifeAcres).value;
  if (acres == null) return null;
  final ecoregion = ecoregionKey == null ? null : data.byKey(ecoregionKey);
  final ranges = ecoregion?.minimumAcresRanges ?? const <MinimumAcresRange>[];
  if (ecoregion != null && ranges.isNotEmpty) {
    final top = ranges.map((r) => r.max).reduce((a, b) => a > b ? a : b);
    if (acres < top) {
      return AcreageNotice(
        AcreageNoticeKind.note,
        '${_rangeSentence(ecoregion.name, ranges, '; check yours.')} '
        '$minimumAcreageExplanation',
      );
    }
    return AcreageNotice(
      AcreageNoticeKind.helper,
      _rangeSentence(ecoregion.name, ranges, '.'),
    );
  }
  final top = data.highestMinimumAcresMax;
  if (top == null || acres >= top) return null;
  return AcreageNotice(
    AcreageNoticeKind.note,
    '$minimumAcreageExplanation '
    '${ecoregion == null ? setEcoregionEnding : checkDistrictEnding}',
  );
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
