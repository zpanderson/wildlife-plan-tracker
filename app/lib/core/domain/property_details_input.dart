/// Rules for the property and owner details TPWD's forms ask for (S03-29,
/// O16): the physical and mailing addresses, Location, Legal description,
/// High fence and Additional counties; and the address's point (S04-2).
/// Pure Dart.
library;

import 'dart:convert';

import 'advice.dart';
import 'high_fence.dart';
import 'map/geo_point.dart';
import 'property_input.dart' show ownerError;
import 'text_input.dart';

/// The longest street address, or street or PO box, in characters.
const maxStreetLength = 200;

/// The longest city, in characters.
const maxCityLength = 100;

/// The longest phone, in characters. No format rule: extensions and
/// numbers outside the US are allowed.
const maxPhoneLength = 30;

/// The longest Location, in characters.
const maxLocationDescriptionLength = 500;

/// The longest Legal description, in characters.
const maxLegalDescriptionLength = 10000;

/// The longest High fence note, in characters.
const maxHighFenceNoteLength = 500;

/// The state a new address starts with (S03-29 AC2, AC8).
const defaultAddressState = 'TX';

/// "Use a 2-letter state code, such as TX".
const stateCodeMessage = 'Use a 2-letter state code, such as TX';

/// "Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234".
const zipCodeMessage = 'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234';

/// "Enter the owner's name".
const ownerNameRequiredMessage = "Enter the owner's name";

/// The US postal codes a State may hold: the 50 states, DC, the
/// territories (AS, GU, MP, PR, VI) and the military codes (AA, AE, AP).
const usStateCodes = {
  'AL', 'AK', 'AZ', 'AR', 'CA', 'CO', 'CT', 'DE', 'FL', 'GA', //
  'HI', 'ID', 'IL', 'IN', 'IA', 'KS', 'KY', 'LA', 'ME', 'MD', //
  'MA', 'MI', 'MN', 'MS', 'MO', 'MT', 'NE', 'NV', 'NH', 'NJ', //
  'NM', 'NY', 'NC', 'ND', 'OH', 'OK', 'OR', 'PA', 'RI', 'SC', //
  'SD', 'TN', 'TX', 'UT', 'VT', 'VA', 'WA', 'WV', 'WI', 'WY', //
  'DC', 'AS', 'GU', 'MP', 'PR', 'VI', 'AA', 'AE', 'AP',
};

/// The error for a street address (or street or PO box), or null.
String? streetError(String text) => maxLengthError(text, maxStreetLength);

/// The error for a city, or null.
String? cityError(String text) => maxLengthError(text, maxCityLength);

/// The error for a phone, or null.
String? phoneError(String text) => maxLengthError(text, maxPhoneLength);

/// The error for Location, or null.
String? locationDescriptionError(String text) =>
    maxLengthError(text, maxLocationDescriptionLength);

/// The error for Legal description, or null.
String? legalDescriptionError(String text) =>
    maxLengthError(text, maxLegalDescriptionLength);

/// The error for High fence note, or null.
String? highFenceNoteError(String text) =>
    maxLengthError(text, maxHighFenceNoteLength);

/// The error for a State: a 2-letter US postal code in any case
/// ([usStateCodes]), or null when it is valid or empty.
String? stateError(String text) {
  final code = text.trim();
  if (code.isEmpty) return null;
  return usStateCodes.contains(code.toUpperCase()) ? null : stateCodeMessage;
}

final _zipPattern = RegExp(r'^\d{5}(?:-?\d{4})?$');

/// The error for a ZIP: 5 digits, or 9 digits with or without the hyphen
/// after the fifth; null when it is valid or empty.
String? zipError(String text) {
  final zip = text.trim();
  if (zip.isEmpty) return null;
  return _zipPattern.hasMatch(zip) ? null : zipCodeMessage;
}

/// An address as saved (S03-29 AC2): each part trimmed with inner spaces
/// collapsed, blanks null, the state in capitals, a 9-digit ZIP with its
/// hyphen, and no state when the street, city and ZIP are all blank.
final class Address {
  const Address({this.street, this.city, this.state, this.zip});

  final String? street;
  final String? city;
  final String? state;
  final String? zip;

  /// Whether no part is set.
  bool get isEmpty =>
      street == null && city == null && state == null && zip == null;

  /// The address on one line, leaving out parts not set: "1234 County Road
  /// 102, Llano, TX 78643". Null when no part is set.
  String? get oneLine {
    final stateZip = [?state, ?zip].join(' ');
    final parts = [?street, ?city, if (stateZip.isNotEmpty) stateZip];
    return parts.isEmpty ? null : parts.join(', ');
  }

  @override
  bool operator ==(Object other) =>
      other is Address &&
      other.street == street &&
      other.city == city &&
      other.state == state &&
      other.zip == zip;

  @override
  int get hashCode => Object.hash(street, city, state, zip);

  @override
  String toString() => 'Address($street, $city, $state, $zip)';
}

/// [text] trimmed with inner spaces collapsed, or null when blank.
String? _singleLine(String? text) {
  if (text == null) return null;
  final cleaned = collapseSpaces(text);
  return cleaned.isEmpty ? null : cleaned;
}

/// The address as saved from what the user typed (S03-29 AC2). Used for
/// the property's physical address; an owner's mailing address goes
/// through [cleanOwnerAddress], which keeps a State typed on its own
/// (S04-40).
Address cleanAddress({
  String? street,
  String? city,
  String? state,
  String? zip,
}) {
  final cleanStreet = _singleLine(street);
  final cleanCity = _singleLine(city);
  var cleanZip = _singleLine(zip);
  if (cleanZip != null && RegExp(r'^\d{9}$').hasMatch(cleanZip)) {
    cleanZip = '${cleanZip.substring(0, 5)}-${cleanZip.substring(5)}';
  }
  final hasAddress =
      cleanStreet != null || cleanCity != null || cleanZip != null;
  return Address(
    street: cleanStreet,
    city: cleanCity,
    state: hasAddress ? _singleLine(state)?.toUpperCase() : null,
    zip: cleanZip,
  );
}

/// An owner's mailing address as saved from an owner card (S04-40, O39):
/// [cleanAddress]'s result, except that a State typed on its own is kept.
/// With street, city and ZIP blank and a State that is a value of its own
/// ([ownerStateIsValue]: not empty and not the prefilled "TX"), the address
/// is that State alone, trimmed and in capitals. The property's physical
/// address keeps [cleanAddress] (S03-29 AC2, unchanged for it).
Address cleanOwnerAddress({
  String? street,
  String? city,
  String? state,
  String? zip,
}) {
  final address = cleanAddress(
    street: street,
    city: city,
    state: state,
    zip: zip,
  );
  if (!address.isEmpty || state == null || !ownerStateIsValue(state)) {
    return address;
  }
  return Address(state: _singleLine(state)?.toUpperCase());
}

/// Whether addresses [a] and [b] are the same address (S04-44 AC4): each of
/// the four parts compared trimmed, with inner spaces collapsed and
/// ignoring case, as `suggestionsFrom` compares addresses; a part blank on
/// one side only differs. An address with every part blank is never the
/// same as another, so an owner card opens with "Mailing address is the
/// property's address" checked only over a physical address.
bool sameAddress(Address a, Address b) {
  List<String?> key(Address address) => [
    for (final part in [
      address.street,
      address.city,
      address.state,
      address.zip,
    ])
      _singleLine(part)?.toLowerCase(),
  ];
  final keyA = key(a);
  final keyB = key(b);
  if (keyA.every((part) => part == null)) return false;
  if (keyB.every((part) => part == null)) return false;
  for (var i = 0; i < keyA.length; i++) {
    if (keyA[i] != keyB[i]) return false;
  }
  return true;
}

/// A multi-line text as saved (Location, Legal description, High fence
/// note): trimmed only, and null when blank.
String? cleanMultiline(String? text) => text == null ? null : trimToNull(text);

/// A single-line text as saved (an owner's name or phone): trimmed with
/// inner spaces collapsed, and null when blank.
String? cleanSingleLine(String? text) => _singleLine(text);

/// Whether an owner card's State is a value of its own (S04-27 AC1):
/// trimmed, it is neither empty nor the prefilled [defaultAddressState] in
/// any case. So "CO" typed on a new card counts, and "TX" or " tx " doesn't.
bool ownerStateIsValue(String state) {
  final trimmed = state.trim();
  return trimmed.isNotEmpty &&
      trimmed.toUpperCase() != defaultAddressState.toUpperCase();
}

/// Whether an owner card has a value in a field other than Name (S03-29
/// AC1, S04-27 AC1): a street, city or ZIP once cleaned ([cleanAddress]),
/// a phone, or a State that is a value of its own ([ownerStateIsValue]).
/// A card with only the prefilled "TX", or an empty State, has none.
bool ownerCardHasValue({
  String street = '',
  String city = '',
  String state = '',
  String zip = '',
  String phone = '',
}) {
  final address = cleanAddress(
    street: street,
    city: city,
    state: state,
    zip: zip,
  );
  return !address.isEmpty ||
      _singleLine(phone) != null ||
      ownerStateIsValue(state);
}

/// The error for an owner card's Name (S03-29 AC1): "Enter the owner's
/// name" when it is blank while another field of the owner has a value
/// ([ownerCardHasValue]: the prefilled State alone doesn't count, another
/// State does, S04-27 AC1), else S02-7's [ownerError], unchanged (100
/// characters, and a repeat of an owner in [earlier]).
/// Null for a card with every field blank, which is dropped.
String? ownerNameError(
  String name, {
  String street = '',
  String city = '',
  String state = '',
  String zip = '',
  String phone = '',
  List<String> earlier = const [],
}) {
  if (name.trim().isEmpty) {
    final hasOther = ownerCardHasValue(
      street: street,
      city: city,
      state: state,
      zip: zip,
      phone: phone,
    );
    return hasOther ? ownerNameRequiredMessage : null;
  }
  return ownerError(name, earlier: earlier);
}

/// The advice under "High fence note" in the form and under "High fence"
/// on Property details (S03-29 AC7): "Partial" with a blank note gives an
/// info Recommendation with no link. Every other combination gives null.
/// It never blocks a save (NFR-15).
Advice? highFenceAdvice(HighFence? highFence, String? note) {
  if (highFence != HighFence.partial) return null;
  if (note != null && note.trim().isNotEmpty) return null;
  return const Advice.recommendation(
    highFencePartialAdviceText,
    level: AdviceLevel.info,
  );
}

/// AC7's text.
const highFencePartialAdviceText =
    "TPWD's wildlife management plan form asks you to describe a partial "
    'high fence.';

final _countyCodePattern = RegExp(r'^48\d{3}$');

/// Whether [code] is a Texas county FIPS code: `48` and 3 digits.
bool isTexasCountyCode(String code) => _countyCodePattern.hasMatch(code);

/// The additional counties as stored (`properties.additional_counties`),
/// read tolerantly (D16): a JSON list of strings gives that list, as it is;
/// anything else (null, not JSON, not a list, a list holding anything but
/// strings) gives none. Never throws.
List<String> readAdditionalCounties(String? text) {
  if (text == null) return const [];
  try {
    final decoded = jsonDecode(text);
    if (decoded is List && decoded.every((item) => item is String)) {
      return List.unmodifiable(decoded.cast<String>());
    }
  } on FormatException {
    // Not JSON: read as none.
  }
  return const [];
}

/// [counties] as stored in `properties.additional_counties`: a JSON list.
String writeAdditionalCounties(List<String> counties) => jsonEncode(counties);

/// [additionalCounties] without [countyFips] (S03-29 AC11, AC25): the one
/// rule for "the County leaves Additional counties". The order of the rest
/// is kept. With no [countyFips], the list as it is.
List<String> withoutCounty(
  List<String> additionalCounties,
  String? countyFips,
) => countyFips == null
    ? additionalCounties
    : [
        for (final code in additionalCounties)
          if (code != countyFips) code,
      ];

/// The additional counties as shown (D16): the order kept, leaving out a
/// repeat and one equal to [countyFips].
List<String> shownAdditionalCounties(
  List<String> additionalCounties,
  String? countyFips,
) {
  final seen = <String>{?countyFips};
  return [
    for (final code in additionalCounties)
      if (seen.add(code)) code,
  ];
}

/// Why [additionalCounties] can't be saved with County [countyFips]
/// (S03-29 AC3, D11), or null: a code that isn't `48` and 3 digits, a code
/// listed twice, or the County's own code. The form can't make any of these
/// (counties are picked from the list), so the text is for the
/// `ArgumentError` below the form.
String? additionalCountiesError(
  List<String> additionalCounties, {
  String? countyFips,
}) =>
    additionalCountiesOwnError(additionalCounties) ??
    additionalCountyIsCountyError(additionalCounties, countyFips: countyFips);

/// The part of [additionalCountiesError] that reads only the list: a code
/// that isn't `48` and 3 digits, or a repeat.
String? additionalCountiesOwnError(List<String> additionalCounties) {
  final seen = <String>{};
  for (final code in additionalCounties) {
    if (!isTexasCountyCode(code)) {
      return 'Not a Texas county code: "$code"';
    }
    if (!seen.add(code)) return 'County $code is listed twice';
  }
  return null;
}

/// The part of [additionalCountiesError] that reads the County too.
String? additionalCountyIsCountyError(
  List<String> additionalCounties, {
  String? countyFips,
}) => countyFips != null && additionalCounties.contains(countyFips)
    ? 'County $countyFips is the County, not an additional county'
    : null;

// The address's point (S04-2 AC5; O25, D22; map and address design 4.2).

final _zip5 = RegExp(r'^(\d{5})');

/// The first 5 digits of [zip], or null when it doesn't start with them.
String? _zipPrefix(String? zip) =>
    zip == null ? null : _zip5.firstMatch(zip.trim())?.group(1);

/// [a] and [b] the same ignoring case and the spaces round them; two
/// nulls are the same.
bool _sameText(String? a, String? b) =>
    a?.trim().toLowerCase() == b?.trim().toLowerCase();

/// Whether addresses [a] and [b] are in the same place (S04-2 AC5): the
/// same 5-digit ZIP when both have one (so ZIP+4 added to the same ZIP is
/// the same place, and another ZIP isn't); otherwise the same city,
/// ignoring case, and the same state, ignoring case; otherwise not. With
/// a city missing on either side and no ZIP on both, they aren't.
bool sameLocality(Address a, Address b) {
  final zipA = _zipPrefix(a.zip);
  final zipB = _zipPrefix(b.zip);
  if (zipA != null && zipB != null) return zipA == zipB;
  final cityA = a.city;
  final cityB = b.city;
  if (cityA == null || cityB == null) return false;
  return _sameText(cityA, cityB) && _sameText(a.state, b.state);
}

/// A suggestion picked in this edit (S04-3): its address and its point, if
/// it brought one.
typedef PickedAddress = ({Address address, GeoPoint? point});

/// The address's point to save with address [saved] (S04-2 AC5, design
/// 4.2's table), from the [stored] address and its [storedPoint] and the
/// suggestion [picked] in this edit, if any. The first that applies:
/// - [saved] is empty (the address is cleared): none;
/// - a pick with a point: the pick's point when [saved] is in the pick's
///   place ([sameLocality]), else none (a pick followed by a hand edit to
///   another town);
/// - no pick, or a pick with no point: [storedPoint], kept, when [saved]
///   is in the stored address's place;
/// - anything else: none.
///
/// So a typo fixed in the street keeps the point, and an address typed by
/// hand in another town drops it instead of leaving the property shown in
/// the wrong town. Pure: nothing extra is stored.
GeoPoint? addressPointOnSave({
  required Address stored,
  required GeoPoint? storedPoint,
  required Address saved,
  PickedAddress? picked,
}) {
  if (saved.isEmpty) return null;
  final pickedPoint = picked?.point;
  if (picked != null && pickedPoint != null) {
    return sameLocality(picked.address, saved) ? pickedPoint : null;
  }
  return sameLocality(stored, saved) ? storedPoint : null;
}
