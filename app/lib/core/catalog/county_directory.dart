import 'dart:convert';

import '../domain/month_day.dart';
import 'data_file_checks.dart';

// Pure Dart with only `dart:` and relative imports:
// `tool/counties/build_counties.dart` imports this file to validate the
// counties.json it writes.

/// A county's appraisal district, as the Texas Comptroller's directory gives
/// it (CAD-1). Only [name] is always known; a value the directory lacks is
/// null.
final class AppraisalDistrict {
  const AppraisalDistrict({
    required this.name,
    this.website,
    this.phone,
    this.address,
  });

  final String name;

  /// An `http://` or `https://` address.
  final String? website;

  /// "(ddd) ddd-dddd", optionally followed by " ext. " and 1 to 5 digits.
  final String? phone;

  /// The mailing address, where the annual report would be sent (Q22).
  final String? address;
}

/// One of Texas's 254 counties with its appraisal district.
final class County {
  const County({
    required this.fips,
    required this.name,
    required this.appraisalDistrict,
    this.sourceUrl,
    this.suggestedReportDue,
  });

  /// The 5-digit FIPS code ("48299"), used only as a stable id.
  final String fips;

  /// The county's name without "County", e.g. "Llano", "DeWitt".
  final String name;

  final AppraisalDistrict appraisalDistrict;

  /// The Comptroller's page for this county, when it has one.
  final String? sourceUrl;

  /// A suggested annual report due date; null for every county until Q21 is
  /// answered.
  final MonthDay? suggestedReportDue;

  /// The county as shown to the user: "Llano County".
  String get displayName => '$name County';

  @override
  String toString() => 'County($fips $name)';
}

/// Where the directory's data came from.
final class DirectorySource {
  const DirectorySource({
    required this.name,
    required this.url,
    required this.retrievedOn,
  });

  final String name;

  /// The directory page used, on `https://comptroller.texas.gov/`.
  final String url;

  /// The date the pages were downloaded (date-only UTC).
  final DateTime retrievedOn;
}

/// The bundled county directory, loaded from `assets/catalog/counties.json`.
final class CountyDirectory {
  CountyDirectory({
    this.format = supportedDataFormat,
    required this.version,
    required this.updated,
    required this.source,
    required List<County> counties,
  }) : counties = List.unmodifiable(counties),
       _byFips = {for (final county in counties) county.fips: county},
       _byName = {for (final county in counties) _nameKey(county.name): county},
       _sorted = _sortedByName(counties);

  /// The file's format (D13): always [supportedDataFormat], since the
  /// parser refuses any other.
  final int format;

  /// The directory's data revision (D13), which only goes up.
  final int version;

  /// The date the file was built (date-only UTC).
  final DateTime updated;

  final DirectorySource source;

  /// Every county, in file (FIPS) order.
  final List<County> counties;

  final Map<String, County> _byFips;
  final Map<String, County> _byName;
  final List<County> _sorted;

  /// The county with FIPS code [fips], or null.
  County? byFips(String fips) => _byFips[fips];

  /// The counties with a word in their name that starts with [text],
  /// ignoring case, surrounding spaces and a trailing " county", sorted by
  /// name case-insensitively. An empty [text] gives every county.
  List<County> search(String text) {
    final query = normalizeCountyText(text);
    if (query.isEmpty) return _sorted;
    return [
      for (final county in _sorted)
        if (_startsAWord(_nameKey(county.name), query)) county,
    ];
  }

  /// The county whose name is [text], ignoring case, surrounding spaces and
  /// a trailing " county" ("LLANO COUNTY " gives Llano), or null.
  County? matchCounty(String text) => _byName[normalizeCountyText(text)];
}

List<County> _sortedByName(List<County> counties) {
  final sorted = [...counties]
    ..sort((a, b) {
      final byName = _nameKey(a.name).compareTo(_nameKey(b.name));
      return byName != 0 ? byName : a.fips.compareTo(b.fips);
    });
  return List.unmodifiable(sorted);
}

/// [text] in lower case, trimmed, with runs of spaces collapsed and a
/// trailing " county" removed.
String normalizeCountyText(String text) {
  var normalized = _nameKey(text);
  const suffix = ' county';
  if (normalized.endsWith(suffix)) {
    normalized = normalized.substring(0, normalized.length - suffix.length);
  }
  return normalized.trimRight();
}

String _nameKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

bool _startsAWord(String name, String query) {
  for (var i = 0; i < name.length; i++) {
    if ((i == 0 || name[i - 1] == ' ') && name.startsWith(query, i)) {
      return true;
    }
  }
  return false;
}

/// The address every `source.url` and `sourceUrl` must start with.
const comptrollerOrigin = 'https://comptroller.texas.gov/';

final _fipsPattern = RegExp(r'^48\d{3}$');
final _phonePattern = RegExp(r'^\(\d{3}\) \d{3}-\d{4}( ext\. \d{1,5})?$');
final _websitePattern = RegExp(r'^https?://\S+$');

/// Parses the county directory file's JSON text.
///
/// Throws a [FormatException] when the file is malformed. Errors in a county
/// name its FIPS code, or its index when the code is missing.
CountyDirectory parseCountyDirectory(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('County directory is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('County directory must be a JSON object');
  }
  final format = checkDataFormat(decoded, 'counties.json');

  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const FormatException(
      'County directory "version" must be a positive integer',
    );
  }
  final updatedText = decoded['updated'];
  final updated = updatedText is String ? parseIsoDate(updatedText) : null;
  if (updated == null) {
    throw const FormatException(
      'County directory "updated" must be a real YYYY-MM-DD date',
    );
  }
  final source = _parseSource(decoded['source'], updated);

  final rawCounties = decoded['counties'];
  if (rawCounties is! List<Object?>) {
    throw const FormatException('County directory "counties" must be a list');
  }
  final seenFips = <String>{};
  final seenNames = <String>{};
  final counties = [
    for (var i = 0; i < rawCounties.length; i++)
      _parseCounty(rawCounties[i], i, seenFips, seenNames),
  ];
  return CountyDirectory(
    format: format,
    version: version,
    updated: updated,
    source: source,
    counties: counties,
  );
}

DirectorySource _parseSource(Object? raw, DateTime updated) {
  Never fail(String reason) =>
      throw FormatException('County directory "source": $reason');
  if (raw is! Map<String, Object?>) fail('must be an object');
  final name = raw['name'];
  if (name is! String || !isCleanText(name)) {
    fail('"name" must be a non-empty, trimmed string');
  }
  final url = raw['url'];
  if (url is! String || !_isComptrollerUrl(url)) {
    fail('"url" must be an address on $comptrollerOrigin');
  }
  final retrievedText = raw['retrievedOn'];
  final retrievedOn = retrievedText is String
      ? parseIsoDate(retrievedText)
      : null;
  if (retrievedOn == null) {
    fail('"retrievedOn" must be a real YYYY-MM-DD date');
  }
  if (retrievedOn.isAfter(updated)) {
    fail('"retrievedOn" must be no later than "updated"');
  }
  return DirectorySource(name: name, url: url, retrievedOn: retrievedOn);
}

bool _isComptrollerUrl(String url) =>
    url.startsWith(comptrollerOrigin) && !url.contains(RegExp(r'\s'));

County _parseCounty(
  Object? raw,
  int index,
  Set<String> seenFips,
  Set<String> seenNames,
) {
  if (raw is! Map<String, Object?>) {
    throw FormatException('County at index $index is not an object');
  }
  final fips = raw['fips'];
  if (fips is! String || fips.isEmpty) {
    throw FormatException('County at index $index has no "fips" string');
  }
  final where = 'County "$fips" (index $index)';
  Never fail(String field, String reason) =>
      throw FormatException('$where: invalid "$field": $reason');

  if (!_fipsPattern.hasMatch(fips)) {
    fail('fips', 'must be a Texas code, 48 and 3 digits');
  }
  final countyNumber = int.parse(fips.substring(2));
  if (countyNumber.isEven || countyNumber < 1 || countyNumber > 507) {
    fail('fips', 'must be an odd code from 48001 to 48507');
  }
  if (!seenFips.add(fips)) fail('fips', 'duplicate code');

  final name = raw['name'];
  if (name is! String || !isCleanText(name)) {
    fail('name', 'must be a non-empty string without extra spaces');
  }
  if (name.toLowerCase().endsWith(' county')) {
    fail('name', 'must not end with "County"');
  }
  if (!seenNames.add(_nameKey(name))) fail('name', 'duplicate name');

  final district = raw['appraisalDistrict'];
  if (district is! Map<String, Object?>) {
    fail('appraisalDistrict', 'must be an object');
  }
  final districtName = district['name'];
  if (districtName is! String ||
      !isCleanText(districtName) ||
      isPlaceholder(districtName)) {
    fail('appraisalDistrict.name', 'must be a non-empty, trimmed string');
  }
  final website = district['website'];
  if (website != null &&
      (website is! String ||
          !_websitePattern.hasMatch(website) ||
          (Uri.tryParse(website)?.host ?? '').isEmpty)) {
    fail(
      'appraisalDistrict.website',
      'must be null or an http:// or https:// address without spaces',
    );
  }
  final phone = district['phone'];
  if (phone != null && (phone is! String || !_phonePattern.hasMatch(phone))) {
    fail(
      'appraisalDistrict.phone',
      'must be null or "(ddd) ddd-dddd", optionally with " ext. <digits>"',
    );
  }
  final address = district['address'];
  if (address != null &&
      (address is! String || !isCleanText(address) || isPlaceholder(address))) {
    fail(
      'appraisalDistrict.address',
      'must be null or a non-empty, trimmed string',
    );
  }

  final sourceUrl = raw['sourceUrl'];
  if (sourceUrl != null &&
      (sourceUrl is! String || !_isComptrollerUrl(sourceUrl))) {
    fail('sourceUrl', 'must be null or an address on $comptrollerOrigin');
  }

  final due = raw['suggestedReportDue'];
  MonthDay? suggestedReportDue;
  if (due != null) {
    final month = due is Map<String, Object?> ? due['month'] : null;
    final day = due is Map<String, Object?> ? due['day'] : null;
    if (month is! int || day is! int || !MonthDay.isValid(month, day)) {
      fail(
        'suggestedReportDue',
        'must be null or {"month", "day"} naming a real day',
      );
    }
    suggestedReportDue = MonthDay(month, day);
  }

  return County(
    fips: fips,
    name: name,
    appraisalDistrict: AppraisalDistrict(
      name: districtName,
      website: website as String?,
      phone: phone as String?,
      address: address as String?,
    ),
    sourceUrl: sourceUrl as String?,
    suggestedReportDue: suggestedReportDue,
  );
}
