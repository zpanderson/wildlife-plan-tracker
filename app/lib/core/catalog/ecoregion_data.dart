import 'dart:convert';

import 'data_file_checks.dart';

// Pure Dart with only `dart:` and relative imports:
// `tool/ecoregions/build_ecoregions.dart` imports this file to validate the
// ecoregions.json it writes.

/// Where a name or range in the ecoregion file came from.
final class EcoregionSource {
  const EcoregionSource({
    required this.id,
    required this.name,
    required this.url,
    required this.retrievedOn,
  });

  final String id;
  final String name;

  /// An `https://` address.
  final String url;

  /// The date the source was read (date-only UTC).
  final DateTime retrievedOn;
}

/// The range in which appraisal districts in one of the Comptroller's
/// appraisal regions set their minimum acreage for wildlife valuation
/// (96-354, Exhibit 3; Q79, Q82).
final class MinimumAcresRange {
  const MinimumAcresRange({
    required this.region,
    required this.min,
    required this.max,
    required this.source,
    this.part,
  });

  /// The Comptroller's region name, e.g. "Edwards Plateau (Eastern)".
  final String region;

  /// Where the range applies, for an ecoregion the Comptroller splits in
  /// two: "in the eastern part", "on the upper coast". Null otherwise.
  final String? part;

  final double min;
  final double max;

  /// The id of the [EcoregionSource] the range comes from.
  final String source;

  @override
  bool operator ==(Object other) =>
      other is MinimumAcresRange &&
      other.region == region &&
      other.part == part &&
      other.min == min &&
      other.max == max &&
      other.source == source;

  @override
  int get hashCode => Object.hash(region, part, min, max, source);

  @override
  String toString() => 'MinimumAcresRange($region, $min–$max)';
}

/// One of TPWD's ecoregions (PLN-1, CAD-3).
final class Ecoregion {
  const Ecoregion({
    required this.key,
    required this.name,
    required this.source,
    required this.recheck,
    this.guidelinesUrl,
    this.minimumAcresRanges = const [],
  });

  /// A permanent id, e.g. "edwards_plateau" (Q79's table).
  final String key;

  /// The name as written in its source, shown to the user.
  final String name;

  /// The id of the [EcoregionSource] the name comes from.
  final String source;

  /// True while the name comes from a document other than TPWD's own list,
  /// to be checked against TPWD (Q84).
  final bool recheck;

  /// TPWD's planning guidelines for this ecoregion.
  final String? guidelinesUrl;

  /// One range, or two for an ecoregion the Comptroller splits; empty when
  /// no source gives one.
  final List<MinimumAcresRange> minimumAcresRanges;

  @override
  String toString() => 'Ecoregion($key)';
}

/// A county's ecoregions, when a file lists them (none does yet, Q81).
final class CountyEcoregions {
  const CountyEcoregions({required this.fips, required this.ecoregions});

  final String fips;

  /// Ecoregion keys, in file order.
  final List<String> ecoregions;
}

/// The bundled ecoregion data, loaded from `assets/catalog/ecoregions.json`.
final class EcoregionData {
  EcoregionData({
    this.format = supportedDataFormat,
    required this.version,
    required this.updated,
    required List<EcoregionSource> sources,
    required List<Ecoregion> ecoregions,
    List<CountyEcoregions> counties = const [],
  }) : sources = List.unmodifiable(sources),
       ecoregions = List.unmodifiable(ecoregions),
       counties = List.unmodifiable(counties),
       _sources = {for (final s in sources) s.id: s},
       _ecoregions = {for (final e in ecoregions) e.key: e},
       _counties = {for (final c in counties) c.fips: c};

  /// The file's format (D13): always [supportedDataFormat], since the
  /// parser refuses any other.
  final int format;

  /// The data's revision (D13), which only goes up.
  final int version;

  /// The date the file was built (date-only UTC).
  final DateTime updated;

  final List<EcoregionSource> sources;

  /// The ecoregions, in file order (sorted by name).
  final List<Ecoregion> ecoregions;

  /// Counties and their ecoregions; empty when the file has none.
  final List<CountyEcoregions> counties;

  final Map<String, EcoregionSource> _sources;
  final Map<String, Ecoregion> _ecoregions;
  final Map<String, CountyEcoregions> _counties;

  EcoregionSource? sourceById(String id) => _sources[id];

  Ecoregion? byKey(String key) => _ecoregions[key];

  /// The ecoregion whose name is [text], ignoring case and surrounding
  /// spaces, or null.
  Ecoregion? matchName(String text) {
    final wanted = text.trim().toLowerCase();
    for (final ecoregion in ecoregions) {
      if (ecoregion.name.toLowerCase() == wanted) return ecoregion;
    }
    return null;
  }

  /// The county's ecoregions, in the county's file order; [] for an unknown
  /// code or a file with no counties. Kept for when county suggestions are
  /// scheduled (Q81).
  List<Ecoregion> ecoregionsForCounty(String fips) => [
    for (final key in _counties[fips]?.ecoregions ?? const <String>[])
      _ecoregions[key]!,
  ];

  /// The ranges of the ecoregion [ecoregionKey], in file order; [] when it
  /// has none, and null for an unknown key.
  List<MinimumAcresRange>? minimumAcresRangesFor(String ecoregionKey) =>
      _ecoregions[ecoregionKey]?.minimumAcresRanges;

  /// The largest `max` of any range in the file, or null when there is no
  /// range. S02-8 compares wildlife acres with it when no ecoregion is chosen.
  double? get highestMinimumAcresMax {
    double? highest;
    for (final ecoregion in ecoregions) {
      for (final range in ecoregion.minimumAcresRanges) {
        if (highest == null || range.max > highest) highest = range.max;
      }
    }
    return highest;
  }
}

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
