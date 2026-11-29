import 'county_directory.dart';
import 'ecoregion_data.dart';

/// A property's county, appraisal district and ecoregion as the property
/// form and the wizard's property step edit them (S02-6). Pure Dart.
///
/// The district changes only by picking a county (Q38). Sprint 1's free text
/// is kept until a county or ecoregion is picked (Q48).
final class PropertyLocation {
  const PropertyLocation({
    this.county,
    this.countyFips,
    this.district,
    this.districtWebsite,
    this.districtPhone,
    this.districtAddress,
    this.ecoregion,
    this.ecoregionKey,
  });

  /// "Llano County", or Sprint 1's free text.
  final String? county;

  /// Set when the county was picked from the directory.
  final String? countyFips;
  final String? district;
  final String? districtWebsite;
  final String? districtPhone;
  final String? districtAddress;

  /// The ecoregion's name, or Sprint 1's free text.
  final String? ecoregion;

  /// Set when the ecoregion was chosen from the list.
  final String? ecoregionKey;

  /// Whether the county came from the directory.
  bool get hasPickedCounty => countyFips != null;

  /// Sprint 1 county text that wasn't picked from the list.
  bool get hasUnpickedCounty => county != null && countyFips == null;

  /// Sprint 1 ecoregion text that matches no ecoregion in the list.
  bool get hasUnmatchedEcoregion => ecoregion != null && ecoregionKey == null;

  /// Ecoregion text with no key, or with a key [data] doesn't have, e.g.
  /// after a later data file renamed or dropped it (D02-5).
  bool isUnmatchedIn(EcoregionData data) {
    final key = ecoregionKey;
    return ecoregion != null && (key == null || data.byKey(key) == null);
  }

  /// [county] picked from the directory: its name and district replace the
  /// old values, and the ecoregion follows the county's [countyEcoregions]
  /// (S02-6 AC7): set when there is one, kept when it is one of several and
  /// otherwise cleared, and kept when there are none. Picking the same
  /// county again changes nothing.
  PropertyLocation pickCounty(
    County county, {
    List<Ecoregion> countyEcoregions = const [],
  }) {
    if (county.fips == countyFips) return this;
    var ecoregion = this.ecoregion;
    var ecoregionKey = this.ecoregionKey;
    if (countyEcoregions.length == 1) {
      ecoregion = countyEcoregions.single.name;
      ecoregionKey = countyEcoregions.single.key;
    } else if (countyEcoregions.length > 1 &&
        !countyEcoregions.any((e) => e.key == ecoregionKey)) {
      ecoregion = null;
      ecoregionKey = null;
    }
    final district = county.appraisalDistrict;
    return PropertyLocation(
      county: county.displayName,
      countyFips: county.fips,
      district: district.name,
      districtWebsite: district.website,
      districtPhone: district.phone,
      districtAddress: district.address,
      ecoregion: ecoregion,
      ecoregionKey: ecoregionKey,
    );
  }

  /// No county and no district; the ecoregion is kept (S02-6 AC3).
  PropertyLocation clearCounty() =>
      PropertyLocation(ecoregion: ecoregion, ecoregionKey: ecoregionKey);

  /// [ecoregion] chosen from the list, or "Not set" for null.
  PropertyLocation chooseEcoregion(Ecoregion? ecoregion) => PropertyLocation(
    county: county,
    countyFips: countyFips,
    district: district,
    districtWebsite: districtWebsite,
    districtPhone: districtPhone,
    districtAddress: districtAddress,
    ecoregion: ecoregion?.name,
    ecoregionKey: ecoregion?.key,
  );

  /// Sprint 1 ecoregion text that matches an ecoregion's name, ignoring case
  /// and surrounding spaces, becomes that ecoregion (S02-6 AC9). So does
  /// text whose key [data] doesn't have (D02-5). Anything else is
  /// unchanged.
  PropertyLocation matchEcoregionText(EcoregionData data) {
    final text = ecoregion;
    final key = ecoregionKey;
    if (text == null || (key != null && data.byKey(key) != null)) return this;
    final match = data.matchName(text);
    return match == null ? this : chooseEcoregion(match);
  }

  @override
  bool operator ==(Object other) =>
      other is PropertyLocation &&
      other.county == county &&
      other.countyFips == countyFips &&
      other.district == district &&
      other.districtWebsite == districtWebsite &&
      other.districtPhone == districtPhone &&
      other.districtAddress == districtAddress &&
      other.ecoregion == ecoregion &&
      other.ecoregionKey == ecoregionKey;

  @override
  int get hashCode => Object.hash(
    county,
    countyFips,
    district,
    districtWebsite,
    districtPhone,
    districtAddress,
    ecoregion,
    ecoregionKey,
  );
}

/// Helper under "County" and "Appraisal district" for Sprint 1 text.
const unpickedCountyHelper =
    'Choose your county from the list to fill in the appraisal district.';

/// Shown for a district value the directory doesn't have.
const notInDirectory =
    'Not in the directory. Check with your appraisal '
    'district.';

/// The line under the district's details (S02-6 AC2, Q80), e.g. "From the
/// Texas Comptroller's directory, retrieved Nov 30, 2026. …".
String districtSourceLine(String retrievedOn) =>
    "From the Texas Comptroller's directory, retrieved $retrievedOn. The "
    "directory doesn't list the district's own name, so it is named after "
    'the county.';

/// The helper under "Ecoregion" (S02-6 AC7–AC9), or null.
///
/// [county] is the picked county's display name and [countyEcoregions] its
/// ecoregions in the data.
/// With [data], a key the data doesn't have counts as unmatched (D02-5).
String? ecoregionHelper(
  PropertyLocation location, {
  String? county,
  List<Ecoregion> countyEcoregions = const [],
  EcoregionData? data,
}) {
  final key = location.ecoregionKey;
  final unmatched = data == null
      ? location.hasUnmatchedEcoregion
      : location.isUnmatchedIn(data);
  if (unmatched) {
    return 'Saved as "${location.ecoregion}". Choose an ecoregion from the '
        'list.';
  }
  if (county == null || key == null || countyEcoregions.isEmpty) return null;
  if (!countyEcoregions.any((e) => e.key == key)) {
    return "Not one of $county's ecoregions in TPWD's list.";
  }
  if (countyEcoregions.length == 1) return 'Suggested for $county';
  return null;
}

/// The note under "Ecoregion" for a county in several ecoregions, with
/// one chip per suggestion (S02-6 AC7).
String severalEcoregionsNote(String county) =>
    '$county spans more than one ecoregion. Choose the one your plan '
    'follows.';
