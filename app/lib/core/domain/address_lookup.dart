/// The address lookup's rules (S04-1, O24, D23; map and address design
/// 4.1): when to ask, what to ask, and how what the phone's lookup returns
/// becomes suggestions. Pure Dart: the lookup itself is behind
/// `AddressLookup` in `core/platform/address_lookup.dart`, which holds no
/// rule.
library;

import 'map/geo_point.dart';
import 'map/geometry.dart' show GeoBounds;
import 'property_details_input.dart';
import 'text_input.dart';

/// How long typing must pause before a lookup is asked (design 4.1): never
/// per keystroke.
const lookupPause = Duration(seconds: 1);

/// How long one lookup may take before it counts as unavailable.
const lookupTimeout = Duration(seconds: 6);

/// The fewest user-perceived characters a street needs before it is looked
/// up, with at least two words.
const minLookupLength = 6;

/// The most suggestions shown.
const maxSuggestions = 3;

/// How many places one lookup asks the phone for.
const lookupResultsAsked = 5;

/// The Geocoder's search box for a property's physical address: about
/// 25.8 to 36.6 north and 106.7 to 93.5 west, around Texas. An owner's
/// mailing address gets none (an owner can live anywhere).
final texasLookupBounds = GeoBounds(
  southWest: GeoPoint(25.8, -106.7),
  northEast: GeoPoint(36.6, -93.5),
);

/// One place, as the phone's lookup gave it: each part as received (null
/// when the lookup had none), and its position when it had one.
final class LookupPlace {
  const LookupPlace({
    this.streetNumber,
    this.streetName,
    this.city,
    this.state,
    this.postalCode,
    this.countryCode,
    this.latitude,
    this.longitude,
    this.county,
    this.addressLine,
  });

  /// Android's `getSubThouroughfare`: "1234".
  final String? streetNumber;

  /// Android's `getThouroughfare`: "County Road 102".
  final String? streetName;

  /// Android's `getLocality`: "Llano".
  final String? city;

  /// Android's `getAdminArea`: "Texas" or "TX".
  final String? state;

  /// Android's `getPostalCode`: "78643".
  final String? postalCode;

  /// Android's `getCountryCode`: "US".
  final String? countryCode;

  final double? latitude;
  final double? longitude;

  /// Android's `getSubAdminArea`: "Llano County". No rule reads it: the
  /// county is never used as a city. It is kept for the developer's check
  /// on a phone (S04-1 AC9).
  final String? county;

  /// Android's `getAddressLine(0)`, the whole address as one line. No rule
  /// reads it; kept for the developer's check on a phone (S04-1 AC9).
  final String? addressLine;

  @override
  String toString() =>
      'LookupPlace($streetNumber, $streetName, $city, $state, $postalCode, '
      '$countryCode, $latitude, $longitude, $county, $addressLine)';
}

/// What a lookup offers: the whole address as it would be saved, and its
/// point when the place gave one that may place the property (design 4.2).
final class AddressSuggestion {
  const AddressSuggestion(this.address, {this.point});

  final Address address;
  final GeoPoint? point;

  @override
  bool operator ==(Object other) =>
      other is AddressSuggestion &&
      other.address == address &&
      other.point == point;

  @override
  int get hashCode => Object.hash(address, point);

  @override
  String toString() => 'AddressSuggestion($address, $point)';
}

/// The most user-perceived characters a State may have in a query: a
/// 2-letter code, as the form saves it (S04-27 AC3).
const maxLookupStateLength = 2;

/// The most user-perceived characters a ZIP may have in a query: ZIP+4
/// with its hyphen, "78643-1234" (S04-27 AC3).
const maxLookupZipLength = 10;

/// What to look up for an address as typed, or null when the street isn't
/// enough yet: fewer than [minLookupLength] user-perceived characters, or
/// fewer than two words, once trimmed with inner spaces collapsed. Also
/// null when a part is longer than the form can save, counted as the form
/// counts, trimmed: the street or the city over its limit ([streetError],
/// [cityError]: over 200 or 100 user-perceived characters, S04-3 AC1), a
/// State over [maxLookupStateLength] or a ZIP over [maxLookupZipLength]
/// (S04-27 AC3), so nothing is sent that the form can't save. Otherwise
/// the parts that aren't blank, cleaned ([cleanAddress]) and joined as
/// [Address.oneLine] joins them: "1234 County Road 102, Llano, TX 78643".
String? lookupQuery({
  required String street,
  String city = '',
  String state = '',
  String zip = '',
}) {
  if (streetError(street) != null || cityError(city) != null) return null;
  if (maxLengthError(state, maxLookupStateLength) != null ||
      maxLengthError(zip, maxLookupZipLength) != null) {
    return null;
  }
  final cleanStreet = collapseSpaces(street);
  if (characterCount(cleanStreet) < minLookupLength) return null;
  if (cleanStreet.split(' ').length < 2) return null;
  return cleanAddress(
    street: cleanStreet,
    city: city,
    state: state,
    zip: zip,
  ).oneLine;
}

/// The suggestions for [places], in the lookup's order, for the address as
/// [typed] (its fields as the user typed them). Design 4.1's "Reading the
/// results":
///
/// - only places in the US (country code `US`) are read;
/// - street: the place's number and street name; with a name and no number,
///   the number the user typed at the start of the street (its first word,
///   when that is digits with at most one letter after them, "1234" or
///   "1234B" but not "1st") and the name; with no name, the street as
///   typed;
/// - city: the place's locality, else as typed (never the county);
/// - state: the place's state as a code ([usStateCode]), else as typed;
/// - ZIP: the place's postal code when it passes [zipError], else as typed;
/// - point: only when [keepPoints] (the property's physical address, not an
///   owner's mailing address) and the place has a street name and a
///   latitude and longitude in range;
/// - dropped: a suggestion equal to the typed address (both cleaned,
///   ignoring case) that adds no point, a repeat of an earlier one
///   (ignoring case), and one that fails the form's own checks (a street
///   over 200 or a city over 100 characters, a State or ZIP the form
///   refuses);
/// - at most [maxSuggestions].
///
/// Each suggestion's address is [cleanAddress]'s output, so picking one can
/// never fail the form's checks.
List<AddressSuggestion> suggestionsFrom(
  List<LookupPlace> places, {
  required Address typed,
  required bool keepPoints,
}) {
  final typedClean = cleanAddress(
    street: typed.street,
    city: typed.city,
    state: typed.state,
    zip: typed.zip,
  );
  final typedNumber = _leadingNumber(typedClean.street);
  final typedKey = _caseless(typedClean);
  final seen = <String>{};
  final suggestions = <AddressSuggestion>[];
  for (final place in places) {
    if (suggestions.length >= maxSuggestions) break;
    if (_blankToNull(place.countryCode)?.toUpperCase() != 'US') continue;

    final number = _blankToNull(place.streetNumber);
    final name = _blankToNull(place.streetName);
    final String? street;
    if (name == null) {
      street = typedClean.street;
    } else if (number != null) {
      street = '$number $name';
    } else if (typedNumber != null) {
      street = '$typedNumber $name';
    } else {
      street = name;
    }
    final postalCode = _blankToNull(place.postalCode);
    final address = cleanAddress(
      street: street,
      city: _blankToNull(place.city) ?? typedClean.city,
      state: usStateCode(place.state ?? '') ?? typedClean.state,
      zip: postalCode != null && zipError(postalCode) == null
          ? postalCode
          : typedClean.zip,
    );
    if (!_passesChecks(address)) continue;

    final point = keepPoints && name != null
        ? _pointOf(place.latitude, place.longitude)
        : null;
    final key = _caseless(address);
    if (key == typedKey && point == null) continue;
    if (!seen.add(key)) continue;
    suggestions.add(AddressSuggestion(address, point: point));
  }
  return suggestions;
}

/// A house number: digits with at most one letter after them ("1234",
/// "1234B"), and not an ordinal such as "1st", "2nd" or "4th" (D04-1).
final _houseNumber = RegExp(r'^\d+[A-Za-z]?$');

/// The first word of [street] when it is a house number ([_houseNumber]),
/// else null.
String? _leadingNumber(String? street) {
  if (street == null) return null;
  final first = street.split(' ').first;
  return _houseNumber.hasMatch(first) ? first : null;
}

String? _blankToNull(String? text) {
  if (text == null) return null;
  final cleaned = collapseSpaces(text);
  return cleaned.isEmpty ? null : cleaned;
}

/// The address's parts in lower case, for comparing ignoring case.
String _caseless(Address address) => [
  address.street,
  address.city,
  address.state,
  address.zip,
].map((part) => part?.toLowerCase() ?? '').join('\u0000');

bool _passesChecks(Address address) =>
    streetError(address.street ?? '') == null &&
    cityError(address.city ?? '') == null &&
    stateError(address.state ?? '') == null &&
    zipError(address.zip ?? '') == null;

/// The point at [latitude], [longitude] when both are finite and in range,
/// else null.
GeoPoint? _pointOf(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) return null;
  if (!latitude.isFinite || !longitude.isFinite) return null;
  if (latitude.abs() > 90 || longitude.abs() > 180) return null;
  return GeoPoint(latitude, longitude);
}

/// The names of the 50 states, the District of Columbia and the five
/// territories, in lower case, with their codes.
const usStateNames = {
  'alabama': 'AL',
  'alaska': 'AK',
  'arizona': 'AZ',
  'arkansas': 'AR',
  'california': 'CA',
  'colorado': 'CO',
  'connecticut': 'CT',
  'delaware': 'DE',
  'florida': 'FL',
  'georgia': 'GA',
  'hawaii': 'HI',
  'idaho': 'ID',
  'illinois': 'IL',
  'indiana': 'IN',
  'iowa': 'IA',
  'kansas': 'KS',
  'kentucky': 'KY',
  'louisiana': 'LA',
  'maine': 'ME',
  'maryland': 'MD',
  'massachusetts': 'MA',
  'michigan': 'MI',
  'minnesota': 'MN',
  'mississippi': 'MS',
  'missouri': 'MO',
  'montana': 'MT',
  'nebraska': 'NE',
  'nevada': 'NV',
  'new hampshire': 'NH',
  'new jersey': 'NJ',
  'new mexico': 'NM',
  'new york': 'NY',
  'north carolina': 'NC',
  'north dakota': 'ND',
  'ohio': 'OH',
  'oklahoma': 'OK',
  'oregon': 'OR',
  'pennsylvania': 'PA',
  'rhode island': 'RI',
  'south carolina': 'SC',
  'south dakota': 'SD',
  'tennessee': 'TN',
  'texas': 'TX',
  'utah': 'UT',
  'vermont': 'VT',
  'virginia': 'VA',
  'washington': 'WA',
  'west virginia': 'WV',
  'wisconsin': 'WI',
  'wyoming': 'WY',
  'district of columbia': 'DC',
  'american samoa': 'AS',
  'guam': 'GU',
  'northern mariana islands': 'MP',
  'puerto rico': 'PR',
  'u.s. virgin islands': 'VI',
  'united states virgin islands': 'VI',
  'virgin islands': 'VI',
};

/// [text] as a State code: a code in [usStateCodes] in any case gives
/// itself in capitals ("tx" gives "TX"); a name in [usStateNames] in any
/// case, with spaces trimmed, gives its code ("new mexico" gives "NM");
/// anything else gives null.
String? usStateCode(String text) {
  final cleaned = collapseSpaces(text);
  if (cleaned.isEmpty) return null;
  final upper = cleaned.toUpperCase();
  if (usStateCodes.contains(upper)) return upper;
  return usStateNames[cleaned.toLowerCase()];
}
