import 'dart:convert';

import '../domain/ecoregion.dart';
import 'data_file_checks.dart';

// The model (EcoregionData and its parts) is in the domain, which the
// minimum acreage note reads (S03-24 AC3); this file parses the JSON.
export '../domain/ecoregion.dart';

// Pure Dart with only `dart:` and relative imports:
// `tool/ecoregions/build_ecoregions.dart` imports this file to validate the
// ecoregions.json it writes.

final _keyPattern = RegExp(r'^[a-z][a-z0-9_]*$');
final _fipsPattern = RegExp(r'^48\d{3}$');
final _whitespace = RegExp(r'\s');

/// The address a name with `recheck` false must come from.
const tpwdSiteOrigin = 'https://tpwd.texas.gov/';

/// The largest minimum acreage the file may hold.
const maxMinimumAcres = 1000;

bool _isHttpsUrl(String url) =>
    url.startsWith('https://') &&
    url.length > 'https://'.length &&
    !url.contains(_whitespace);

/// Whether [value] has at most 2 decimal places.
bool _hasAtMostTwoDecimals(double value) =>
    ((value * 100) - (value * 100).roundToDouble()).abs() < 1e-6;

bool _isValidAcres(double acres) =>
    acres > 0 && acres <= maxMinimumAcres && _hasAtMostTwoDecimals(acres);

/// Parses the ecoregion file's JSON text. [knownFips] are S02-1's county
/// codes, for the optional `counties`.
///
/// Throws a [FormatException] when the file is malformed. Errors name the
/// county's FIPS code, the ecoregion's key or the source's id, or the index
/// when it is missing.
EcoregionData parseEcoregionData(
  String json, {
  required Iterable<String> knownFips,
}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('Ecoregion data is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Ecoregion data must be a JSON object');
  }
  final format = checkDataFormat(decoded, 'ecoregions.json');
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const FormatException(
      'Ecoregion data "version" must be a positive integer',
    );
  }
  final updatedText = decoded['updated'];
  final updated = updatedText is String ? parseIsoDate(updatedText) : null;
  if (updated == null) {
    throw const FormatException(
      'Ecoregion data "updated" must be a real YYYY-MM-DD date',
    );
  }

  final rawSources = decoded['sources'];
  if (rawSources is! List<Object?> || rawSources.isEmpty) {
    throw const FormatException(
      'Ecoregion data "sources" must be a non-empty list',
    );
  }
  final sources = <String, EcoregionSource>{};
  for (var i = 0; i < rawSources.length; i++) {
    final source = _parseSource(rawSources[i], i, updated);
    if (sources.containsKey(source.id)) {
      throw FormatException(
        'Ecoregion data source "${source.id}" (index $i): duplicate id',
      );
    }
    sources[source.id] = source;
  }

  final rawEcoregions = decoded['ecoregions'];
  if (rawEcoregions is! List<Object?> || rawEcoregions.isEmpty) {
    throw const FormatException(
      'Ecoregion data "ecoregions" must be a non-empty list',
    );
  }
  final ecoregions = <String, Ecoregion>{};
  final names = <String>{};
  for (var i = 0; i < rawEcoregions.length; i++) {
    final ecoregion = _parseEcoregion(rawEcoregions[i], i, sources);
    final where = 'Ecoregion "${ecoregion.key}" (index $i)';
    if (ecoregions.containsKey(ecoregion.key)) {
      throw FormatException('$where: duplicate key');
    }
    if (!names.add(ecoregion.name.toLowerCase())) {
      throw FormatException('$where: duplicate name "${ecoregion.name}"');
    }
    ecoregions[ecoregion.key] = ecoregion;
  }

  final rawCounties = decoded['counties'];
  final counties = <CountyEcoregions>[];
  if (rawCounties != null) {
    if (rawCounties is! List<Object?>) {
      throw const FormatException(
        'Ecoregion data "counties" must be a list when present',
      );
    }
    final known = knownFips.toSet();
    final seen = <String>{};
    for (var i = 0; i < rawCounties.length; i++) {
      counties.add(_parseCounty(rawCounties[i], i, known, seen, ecoregions));
    }
  }

  return EcoregionData(
    format: format,
    version: version,
    updated: updated,
    sources: sources.values.toList(),
    ecoregions: ecoregions.values.toList(),
    counties: counties,
  );
}

EcoregionSource _parseSource(Object? raw, int index, DateTime updated) {
  if (raw is! Map<String, Object?>) {
    throw FormatException(
      'Ecoregion data source at index $index is not an object',
    );
  }
  final id = raw['id'];
  if (id is! String || id.isEmpty) {
    throw FormatException(
      'Ecoregion data source at index $index has no "id" string',
    );
  }
  final where = 'Ecoregion data source "$id" (index $index)';
  Never fail(String field, String reason) =>
      throw FormatException('$where: invalid "$field": $reason');
  if (!_keyPattern.hasMatch(id)) {
    fail('id', 'must be lowercase letters, digits and underscores');
  }
  final name = raw['name'];
  if (name is! String || !isCleanText(name)) {
    fail('name', 'must be a non-empty, trimmed string');
  }
  final url = raw['url'];
  if (url is! String || !_isHttpsUrl(url)) {
    fail('url', 'must be an https:// address without spaces');
  }
  final retrievedText = raw['retrievedOn'];
  final retrievedOn = retrievedText is String
      ? parseIsoDate(retrievedText)
      : null;
  if (retrievedOn == null) {
    fail('retrievedOn', 'must be a real YYYY-MM-DD date');
  }
  if (retrievedOn.isAfter(updated)) {
    fail('retrievedOn', 'must be no later than "updated"');
  }
  return EcoregionSource(
    id: id,
    name: name,
    url: url,
    retrievedOn: retrievedOn,
  );
}

Ecoregion _parseEcoregion(
  Object? raw,
  int index,
  Map<String, EcoregionSource> sources,
) {
  if (raw is! Map<String, Object?>) {
    throw FormatException('Ecoregion at index $index is not an object');
  }
  final key = raw['key'];
  if (key is! String || key.isEmpty) {
    throw FormatException('Ecoregion at index $index has no "key" string');
  }
  final where = 'Ecoregion "$key" (index $index)';
  Never fail(String field, String reason) =>
      throw FormatException('$where: invalid "$field": $reason');
  if (!_keyPattern.hasMatch(key)) {
    fail('key', 'must be lowercase letters, digits and underscores');
  }
  final name = raw['name'];
  if (name is! String || !isCleanText(name)) {
    fail('name', 'must be a non-empty, trimmed string');
  }
  final sourceId = raw['source'];
  final source = sourceId is String ? sources[sourceId] : null;
  if (source == null) fail('source', 'unknown source id "$sourceId"');
  final recheck = raw['recheck'];
  if (recheck is! bool) fail('recheck', 'must be true or false');
  if (!recheck && !source.url.startsWith(tpwdSiteOrigin)) {
    fail(
      'recheck',
      'must be true for a name that doesn\'t come from $tpwdSiteOrigin',
    );
  }
  final guidelinesUrl = raw['guidelinesUrl'];
  if (guidelinesUrl != null &&
      (guidelinesUrl is! String || !_isHttpsUrl(guidelinesUrl))) {
    fail('guidelinesUrl', 'must be null or an https:// address');
  }

  final rawRanges = raw['minimumAcresRanges'];
  if (rawRanges is! List<Object?>) {
    fail('minimumAcresRanges', 'must be a list (empty for none)');
  }
  if (rawRanges.length > 2) {
    fail('minimumAcresRanges', 'has more than two ranges');
  }
  final ranges = <MinimumAcresRange>[];
  for (var i = 0; i < rawRanges.length; i++) {
    Never failRange(String reason) =>
        fail('minimumAcresRanges', 'range ${i + 1}: $reason');
    final range = rawRanges[i];
    if (range is! Map<String, Object?>) failRange('must be an object');
    final region = range['region'];
    if (region is! String || !isCleanText(region)) {
      failRange('"region" must be a non-empty, trimmed string');
    }
    final min = range['min'];
    final max = range['max'];
    if (min is! num || !_isValidAcres(min.toDouble())) {
      failRange(
        '"min" must be greater than 0 and at most $maxMinimumAcres, with at '
        'most 2 decimal places',
      );
    }
    if (max is! num || !_isValidAcres(max.toDouble())) {
      failRange(
        '"max" must be greater than 0 and at most $maxMinimumAcres, with at '
        'most 2 decimal places',
      );
    }
    if (min >= max) failRange('"min" must be below "max"');
    final part = range['part'];
    if (part != null && (part is! String || !isCleanText(part))) {
      failRange('"part" must be null or a non-empty, trimmed string');
    }
    final rangeSource = range['source'];
    if (rangeSource is! String || !sources.containsKey(rangeSource)) {
      failRange('unknown source id "$rangeSource"');
    }
    ranges.add(
      MinimumAcresRange(
        region: region,
        part: part as String?,
        min: min.toDouble(),
        max: max.toDouble(),
        source: rangeSource,
      ),
    );
  }
  if (ranges.length == 2 && ranges.any((r) => r.part == null)) {
    fail('minimumAcresRanges', 'two ranges must each say where with "part"');
  }
  if (ranges.length == 1 && ranges.single.part != null) {
    fail('minimumAcresRanges', 'a single range has no "part"');
  }

  return Ecoregion(
    key: key,
    name: name,
    source: sourceId as String,
    recheck: recheck,
    guidelinesUrl: guidelinesUrl as String?,
    minimumAcresRanges: List.unmodifiable(ranges),
  );
}

CountyEcoregions _parseCounty(
  Object? raw,
  int index,
  Set<String> knownFips,
  Set<String> seen,
  Map<String, Ecoregion> ecoregions,
) {
  if (raw is! Map<String, Object?>) {
    throw FormatException(
      'Ecoregion data county at index $index is not an object',
    );
  }
  final fips = raw['fips'];
  if (fips is! String || fips.isEmpty) {
    throw FormatException(
      'Ecoregion data county at index $index has no "fips" string',
    );
  }
  final where = 'Ecoregion data county "$fips" (index $index)';
  Never fail(String field, String reason) =>
      throw FormatException('$where: invalid "$field": $reason');
  if (!_fipsPattern.hasMatch(fips) || !knownFips.contains(fips)) {
    fail('fips', 'not in the county directory');
  }
  if (!seen.add(fips)) fail('fips', 'duplicate code');
  if (raw.containsKey('minimumAcres')) {
    fail(
      'minimumAcres',
      'counties have no minimum; the ecoregion\'s ranges replace it (Q82)',
    );
  }
  final rawKeys = raw['ecoregions'];
  if (rawKeys is! List<Object?>) fail('ecoregions', 'must be a list');
  final keys = <String>[];
  for (final key in rawKeys) {
    if (key is! String || !ecoregions.containsKey(key)) {
      fail('ecoregions', 'unknown ecoregion key "$key"');
    }
    if (keys.contains(key)) fail('ecoregions', 'duplicate key "$key"');
    keys.add(key);
  }
  return CountyEcoregions(fips: fips, ecoregions: List.unmodifiable(keys));
}
