// Pure Dart with only `dart:` and relative imports, like the parser in
// `core/catalog/ecoregion_data.dart` that builds it: the build scripts
// under `tool/` import that parser.
import 'data_format.dart';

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
