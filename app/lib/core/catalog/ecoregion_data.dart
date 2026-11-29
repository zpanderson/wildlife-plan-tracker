import 'dart:convert';

import 'data_file_checks.dart';

// Pure Dart with only `dart:` and relative imports:
// `tool/ecoregions/build_ecoregions.dart` imports this file to validate the
// ecoregions.json it writes.

/// Where a value in the ecoregion file came from.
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

/// The range the rules allow for an ecoregion's minimum acreage.
final class AcreageRange {
  const AcreageRange(this.min, this.max);

  final double min;
  final double max;

  bool contains(double acres) => acres >= min && acres <= max;

  @override
  bool operator ==(Object other) =>
      other is AcreageRange && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);
}

/// One of TPWD's ecoregions (PLN-1, CAD-3).
final class Ecoregion {
  const Ecoregion({
    required this.key,
    required this.name,
    required this.source,
    this.guidelinesUrl,
    this.minimumAcresRange,
  });

  /// A stable id, e.g. "edwards_plateau".
  final String key;

  /// TPWD's name as written in the file, shown to the user.
  final String name;

  /// The id of the [EcoregionSource] the name comes from.
  final String source;

  /// TPWD's planning guidelines for this ecoregion.
  final String? guidelinesUrl;

  final AcreageRange? minimumAcresRange;

  @override
  String toString() => 'Ecoregion($key)';
}

/// A minimum acreage for wildlife valuation, for a whole county or for the
/// part of it in one ecoregion.
final class MinimumAcres {
  const MinimumAcres({
    required this.ecoregion,
    required this.acres,
    required this.source,
    required this.verified,
    this.note,
  });

  /// The ecoregion key this value is for, or null for the whole county.
  final String? ecoregion;

  final double acres;

  /// The id of the [EcoregionSource] the value comes from.
  final String source;

  /// True only when the value was read in the cited source itself and no
  /// other source consulted disagrees.
  final bool verified;

  /// Why the value isn't verified; may also be set on verified values.
  final String? note;
}

/// A county's ecoregions and minimum acreage.
final class CountyEcoregions {
  const CountyEcoregions({
    required this.fips,
    required this.ecoregions,
    required this.ecoregionSource,
    required this.minimumAcres,
  });

  final String fips;

  /// Ecoregion keys, in file order; empty when TPWD's source lists none.
  final List<String> ecoregions;

  /// The id of the source the ecoregions come from.
  final String ecoregionSource;

  /// Null when no source gives a minimum.
  final List<MinimumAcres>? minimumAcres;
}

/// What [EcoregionData.minimumAcresFor] found.
final class MinimumAcresResult {
  const MinimumAcresResult(this.value, {this.needsEcoregion = false});

  static const none = MinimumAcresResult(null);

  /// The minimum that applies, or null.
  final MinimumAcres? value;

  /// True when the county's minimum differs by ecoregion and none was
  /// chosen.
  final bool needsEcoregion;

  double? get acres => value?.acres;
}

/// The bundled ecoregion data, loaded from `assets/catalog/ecoregions.json`.
final class EcoregionData {
  EcoregionData({
    required this.version,
    required this.updated,
    required List<EcoregionSource> sources,
    required List<Ecoregion> ecoregions,
    required List<CountyEcoregions> counties,
  }) : sources = List.unmodifiable(sources),
       ecoregions = List.unmodifiable(ecoregions),
       counties = List.unmodifiable(counties),
       _sources = {for (final s in sources) s.id: s},
       _ecoregions = {for (final e in ecoregions) e.key: e},
       _counties = {for (final c in counties) c.fips: c};

  final int version;

  /// The date the file was built (date-only UTC).
  final DateTime updated;

  final List<EcoregionSource> sources;

  /// TPWD's ecoregions, in TPWD's order.
  final List<Ecoregion> ecoregions;

  /// One entry per county, in FIPS order.
  final List<CountyEcoregions> counties;

  final Map<String, EcoregionSource> _sources;
  final Map<String, Ecoregion> _ecoregions;
  final Map<String, CountyEcoregions> _counties;

  EcoregionSource? sourceById(String id) => _sources[id];

  Ecoregion? byKey(String key) => _ecoregions[key];

  CountyEcoregions? county(String fips) => _counties[fips];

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
  /// code.
  List<Ecoregion> ecoregionsForCounty(String fips) => [
    for (final key in _counties[fips]?.ecoregions ?? const <String>[])
      _ecoregions[key]!,
  ];

  /// The minimum acreage for the county [fips]:
  ///
  /// - with [ecoregionKey], the value for that ecoregion, else the
  ///   whole-county value, else none;
  /// - with no ecoregion, the whole-county value, or the per-ecoregion value
  ///   when every one of the county's ecoregions has one and they are all
  ///   equal; otherwise none, with `needsEcoregion` true. (An ecoregion with
  ///   no value has an unknown minimum, so equal values for the others don't
  ///   decide it.)
  MinimumAcresResult minimumAcresFor(String fips, [String? ecoregionKey]) {
    final county = _counties[fips];
    final values = county?.minimumAcres;
    if (county == null || values == null || values.isEmpty) {
      return MinimumAcresResult.none;
    }
    final wholeCounty = values.where((v) => v.ecoregion == null).firstOrNull;
    if (ecoregionKey != null) {
      final forEcoregion = values
          .where((v) => v.ecoregion == ecoregionKey)
          .firstOrNull;
      return MinimumAcresResult(forEcoregion ?? wholeCounty);
    }
    if (wholeCounty != null) return MinimumAcresResult(wholeCounty);
    final first = values.first;
    final covered = {for (final v in values) v.ecoregion};
    if (county.ecoregions.every(covered.contains) &&
        values.every((v) => v.acres == first.acres)) {
      return MinimumAcresResult(first);
    }
    return const MinimumAcresResult(null, needsEcoregion: true);
  }
}

final _keyPattern = RegExp(r'^[a-z][a-z0-9_]*$');
final _fipsPattern = RegExp(r'^48\d{3}$');
final _whitespace = RegExp(r'\s');

/// The address every ecoregion's source must start with.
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

/// Parses the ecoregion file's JSON text. [knownFips] are S02-1's county
/// codes.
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
  if (rawCounties is! List<Object?>) {
    throw const FormatException('Ecoregion data "counties" must be a list');
  }
  final known = knownFips.toSet();
  final seen = <String>{};
  final counties = [
    for (var i = 0; i < rawCounties.length; i++)
      _parseCounty(rawCounties[i], i, known, seen, sources, ecoregions),
  ];

  return EcoregionData(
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
      'Ecoregion data source at index $index is not an '
      'object',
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
  if (!source.url.startsWith(tpwdSiteOrigin)) {
    fail('source', 'must be a $tpwdSiteOrigin page');
  }
  final guidelinesUrl = raw['guidelinesUrl'];
  if (guidelinesUrl != null &&
      (guidelinesUrl is! String || !_isHttpsUrl(guidelinesUrl))) {
    fail('guidelinesUrl', 'must be null or an https:// address');
  }
  final range = raw['minimumAcresRange'];
  AcreageRange? minimumAcresRange;
  if (range != null) {
    final min = range is Map<String, Object?> ? range['min'] : null;
    final max = range is Map<String, Object?> ? range['max'] : null;
    if (min is! num ||
        max is! num ||
        !_isValidAcres(min.toDouble()) ||
        !_isValidAcres(max.toDouble()) ||
        min > max) {
      fail(
        'minimumAcresRange',
        'must be null or {"min", "max"} with 0 < min <= max <= '
            '$maxMinimumAcres',
      );
    }
    minimumAcresRange = AcreageRange(min.toDouble(), max.toDouble());
  }
  return Ecoregion(
    key: key,
    name: name,
    source: sourceId as String,
    guidelinesUrl: guidelinesUrl as String?,
    minimumAcresRange: minimumAcresRange,
  );
}

bool _isValidAcres(double acres) =>
    acres > 0 && acres <= maxMinimumAcres && _hasAtMostTwoDecimals(acres);

CountyEcoregions _parseCounty(
  Object? raw,
  int index,
  Set<String> knownFips,
  Set<String> seen,
  Map<String, EcoregionSource> sources,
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
  final ecoregionSource = raw['ecoregionSource'];
  if (ecoregionSource is! String || !sources.containsKey(ecoregionSource)) {
    fail('ecoregionSource', 'unknown source id "$ecoregionSource"');
  }

  final rawMinimums = raw['minimumAcres'];
  List<MinimumAcres>? minimums;
  if (rawMinimums != null) {
    if (rawMinimums is! List<Object?> || rawMinimums.isEmpty) {
      fail('minimumAcres', 'must be null or a non-empty list');
    }
    minimums = [];
    for (var i = 0; i < rawMinimums.length; i++) {
      Never failValue(String reason) =>
          fail('minimumAcres', 'value ${i + 1}: $reason');
      final value = rawMinimums[i];
      if (value is! Map<String, Object?>) failValue('must be an object');
      final ecoregion = value['ecoregion'];
      if (ecoregion != null &&
          (ecoregion is! String || !keys.contains(ecoregion))) {
        failValue('ecoregion "$ecoregion" is not one of the county\'s');
      }
      final acres = value['acres'];
      if (acres is! num || !_isValidAcres(acres.toDouble())) {
        failValue(
          'acres must be greater than 0 and at most $maxMinimumAcres, '
          'with at most 2 decimal places',
        );
      }
      final sourceId = value['source'];
      if (sourceId is! String || !sources.containsKey(sourceId)) {
        failValue('unknown source id "$sourceId"');
      }
      final verified = value['verified'];
      if (verified is! bool) failValue('"verified" must be true or false');
      final note = value['note'];
      if (note != null && (note is! String || !isCleanText(note))) {
        failValue('"note" must be null or a non-empty, trimmed string');
      }
      if (!verified && note == null) {
        failValue('an unverified value needs a "note" saying why');
      }
      // A verified value must fit the range of its ecoregion, or for a
      // whole-county value, of every one of the county's ecoregions.
      if (verified) {
        for (final key in ecoregion is String ? [ecoregion] : keys) {
          final range = ecoregions[key]!.minimumAcresRange;
          if (range != null && !range.contains(acres.toDouble())) {
            failValue('is outside the range of $key, so it must be unverified');
          }
        }
      }
      minimums.add(
        MinimumAcres(
          ecoregion: ecoregion as String?,
          acres: acres.toDouble(),
          source: sourceId,
          verified: verified,
          note: note as String?,
        ),
      );
    }
    final whole = minimums.where((m) => m.ecoregion == null).length;
    final perEcoregion = minimums.length - whole;
    if (whole > 1) fail('minimumAcres', 'more than one whole-county value');
    if (whole == 1 && perEcoregion > 0) {
      fail('minimumAcres', 'both a whole-county and a per-ecoregion value');
    }
    final perKeys = {for (final m in minimums) ?m.ecoregion};
    if (perKeys.length != perEcoregion) {
      fail('minimumAcres', 'more than one value for an ecoregion');
    }
  }

  return CountyEcoregions(
    fips: fips,
    ecoregions: List.unmodifiable(keys),
    ecoregionSource: ecoregionSource,
    minimumAcres: minimums == null ? null : List.unmodifiable(minimums),
  );
}
