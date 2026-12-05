// The outline of Texas and the county lines, from
// `assets/map/reference_lines.json` (S04-17; MAP-14, D13, D30, D32, D39;
// overview design 10.5 and 10.6). Pure Dart with only `dart:` and `core/`
// imports, like the other bundled data parsers, so a refreshed file
// (CAD-4) passes the same parser and `tool/generate_reference_lines.dart`
// can check what it writes. The provider that reads the asset is in
// `reference_lines_provider.dart`.
//
// The file is drawn and credited, and nothing measures on it or works out
// a county from it (D39).
import 'dart:convert';

import '../catalog/data_file_checks.dart';
import '../domain/map/geo_point.dart';
import '../domain/map/reference_data.dart';
import 'map_scene.dart';

export '../domain/map/reference_data.dart';

/// The most points the lines may have in all (overview design 10.5, 10.8):
/// what the map was sized for, with room for a later year's file.
const maxReferencePoints = 30000;

/// The most lines the file may have.
const maxReferenceLines = 2000;

/// The most counties the file may have.
const maxReferenceCounties = 1000;

/// The deepest `maxZoom` the file may give: the deepest zoom any map has.
const deepestReferenceZoom = 22.0;

const _file = 'reference_lines.json';

const _topKeys = {
  'format',
  'version',
  'source',
  'maxZoom',
  'counties',
  'lines',
};
const _sourceKeys = {'name', 'url', 'retrieved', 'license'};
const _countyKeys = {'fips', 'name', 'labelPoint', 'labelRadiusM'};
const _lineKeys = {'counties', 'points'};

final _fipsPattern = RegExp(r'^\d{5}$');

/// Parses `reference_lines.json` (S04-17 AC2; D13).
///
/// Throws a [FormatException] that names what is wrong for anything but a
/// format 1 file with every key and no other: a positive whole `version`;
/// a `source` with its `name`, `https` `url`, real `retrieved` date and
/// `license`; a `maxZoom` that is a multiple of 0.5 from 0 to 22; one to
/// [maxReferenceCounties] `counties`, each with a five-digit `fips` that
/// doesn't repeat, a `name`, a `labelPoint` and a `labelRadiusM` above 0;
/// and one to [maxReferenceLines] `lines`, each naming one or two
/// different counties of the file and with at least 2 points, and no more
/// than [maxReferencePoints] points in all. A point is `[longitude,
/// latitude]` in range. A closed line (its first point repeated as its
/// last) is valid.
ReferenceLinesData parseReferenceLines(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('$_file is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('$_file must be a JSON object');
  }
  final format = checkDataFormat(decoded, _file);
  _checkKeys(decoded, _topKeys, _file);

  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw FormatException(
      '$_file: "version" must be a positive whole number, not $version',
    );
  }
  final source = _parseSource(decoded['source']);
  final maxZoom = _parseMaxZoom(decoded['maxZoom']);

  final rawCounties = decoded['counties'];
  if (rawCounties is! List<Object?> || rawCounties.isEmpty) {
    throw const FormatException('$_file: "counties" must be a non-empty list');
  }
  if (rawCounties.length > maxReferenceCounties) {
    throw FormatException(
      '$_file: ${rawCounties.length} counties; at most '
      '$maxReferenceCounties are allowed',
    );
  }
  final counties = <ReferenceCounty>[];
  final fipsCodes = <String>{};
  for (var i = 0; i < rawCounties.length; i++) {
    final county = _parseCounty(rawCounties[i], i);
    if (!fipsCodes.add(county.fips)) {
      throw FormatException(
        '$_file: county ${county.fips} (index $i): the fips "${county.fips}" '
        'repeats',
      );
    }
    counties.add(county);
  }

  final rawLines = decoded['lines'];
  if (rawLines is! List<Object?> || rawLines.isEmpty) {
    throw const FormatException('$_file: "lines" must be a non-empty list');
  }
  if (rawLines.length > maxReferenceLines) {
    throw FormatException(
      '$_file: ${rawLines.length} lines; at most $maxReferenceLines are '
      'allowed',
    );
  }
  final lines = <ReferenceBorder>[];
  var points = 0;
  for (var i = 0; i < rawLines.length; i++) {
    final line = _parseLine(rawLines[i], i, fipsCodes);
    points += line.points.length;
    if (points > maxReferencePoints) {
      throw FormatException(
        '$_file: more than $maxReferencePoints points in all (line $i '
        'brings them to $points)',
      );
    }
    lines.add(line);
  }
  return ReferenceLinesData(
    format: format,
    version: version,
    source: source,
    maxZoom: maxZoom,
    counties: counties,
    lines: lines,
  );
}

/// Fails on an unknown key, then on a missing one, naming it.
void _checkKeys(Map<String, Object?> raw, Set<String> keys, String where) {
  for (final key in raw.keys) {
    if (!keys.contains(key)) {
      throw FormatException('$where: unknown key "$key"');
    }
  }
  for (final key in keys) {
    if (!raw.containsKey(key)) {
      throw FormatException('$where: "$key" is missing');
    }
  }
}

ReferenceSource _parseSource(Object? raw) {
  const where = '$_file "source"';
  if (raw is! Map<String, Object?>) {
    throw const FormatException('$where must be an object');
  }
  _checkKeys(raw, _sourceKeys, where);
  String text(String key) {
    final value = raw[key];
    if (value is! String || !isCleanText(value)) {
      throw FormatException(
        '$where: "$key" must be non-empty text with no surrounding or '
        'doubled spaces',
      );
    }
    return value;
  }

  final name = text('name');
  final url = text('url');
  final uri = Uri.tryParse(url);
  if (!url.startsWith('https://') || uri == null || uri.host.isEmpty) {
    throw FormatException('$where: "url" must be an https:// address');
  }
  final retrievedText = raw['retrieved'];
  final retrieved = retrievedText is String
      ? parseIsoDate(retrievedText)
      : null;
  if (retrieved == null) {
    throw FormatException(
      '$where: "retrieved" must be a real date (YYYY-MM-DD)',
    );
  }
  return ReferenceSource(
    name: name,
    url: url,
    retrieved: retrieved,
    license: text('license'),
  );
}

/// A half level from 0 to [deepestReferenceZoom] (overview design 10.6).
double _parseMaxZoom(Object? raw) {
  final value = raw is num ? raw.toDouble() : null;
  if (value == null ||
      !value.isFinite ||
      value < 0 ||
      value > deepestReferenceZoom ||
      (value * 2) != (value * 2).roundToDouble()) {
    throw FormatException(
      '$_file: "maxZoom" must be a multiple of 0.5 from 0 to '
      '${deepestReferenceZoom.toInt()}, not $raw',
    );
  }
  return value;
}

ReferenceCounty _parseCounty(Object? raw, int index) {
  if (raw is! Map<String, Object?>) {
    throw FormatException('$_file: county $index must be an object');
  }
  final fips = raw['fips'];
  final where = fips is String
      ? '$_file: county $fips (index $index)'
      : '$_file: county $index';
  _checkKeys(raw, _countyKeys, where);
  if (fips is! String || !_fipsPattern.hasMatch(fips)) {
    throw FormatException('$where: "fips" must be five digits, not $fips');
  }
  final name = raw['name'];
  if (name is! String || !isCleanText(name)) {
    throw FormatException(
      '$where: "name" must be non-empty text with no surrounding or '
      'doubled spaces',
    );
  }
  final labelPoint = _parsePoint(raw['labelPoint'], '$where "labelPoint"');
  final radius = raw['labelRadiusM'];
  if (radius is! num || !radius.isFinite || radius <= 0) {
    throw FormatException(
      '$where: "labelRadiusM" must be a number above 0, not $radius',
    );
  }
  return ReferenceCounty(
    fips: fips,
    name: name,
    labelPoint: labelPoint,
    labelRadiusM: radius.toDouble(),
  );
}

ReferenceBorder _parseLine(Object? raw, int index, Set<String> fipsCodes) {
  final where = '$_file: line $index';
  if (raw is! Map<String, Object?>) {
    throw FormatException('$where must be an object');
  }
  _checkKeys(raw, _lineKeys, where);
  final rawCounties = raw['counties'];
  if (rawCounties is! List<Object?> ||
      rawCounties.isEmpty ||
      rawCounties.length > 2) {
    throw FormatException(
      '$where: "counties" must name one or two counties, not $rawCounties',
    );
  }
  final counties = <String>[];
  for (final fips in rawCounties) {
    if (fips is! String || !fipsCodes.contains(fips)) {
      throw FormatException(
        '$where: "counties" names $fips, which isn\'t a county in the file',
      );
    }
    if (counties.contains(fips)) {
      throw FormatException('$where: "counties" names $fips twice');
    }
    counties.add(fips);
  }
  final rawPoints = raw['points'];
  if (rawPoints is! List<Object?> || rawPoints.length < 2) {
    throw FormatException('$where: "points" must be a list of 2 or more');
  }
  return ReferenceBorder(
    counties: counties,
    points: [
      for (var i = 0; i < rawPoints.length; i++)
        _parsePoint(rawPoints[i], '$where point $i'),
    ],
  );
}

/// `[longitude, latitude]`, each in range.
GeoPoint _parsePoint(Object? raw, String where) {
  if (raw is! List<Object?> ||
      raw.length != 2 ||
      raw[0] is! num ||
      raw[1] is! num) {
    throw FormatException('$where must be [longitude, latitude], not $raw');
  }
  final longitude = (raw[0]! as num).toDouble();
  final latitude = (raw[1]! as num).toDouble();
  if (!longitude.isFinite || longitude.abs() > 180) {
    throw FormatException(
      '$where: the longitude $longitude is out of range (-180 to 180)',
    );
  }
  if (!latitude.isFinite || latitude.abs() > 90) {
    throw FormatException(
      '$where: the latitude $latitude is out of range (-90 to 90)',
    );
  }
  return GeoPoint(latitude, longitude);
}

/// The reference line of the state's edge (S04-17 AC5).
const texasLineId = 'texas';

/// The state's edge (S04-17 AC5; findings C4 and C8): white, solid and
/// opaque, 1.5 dp. Named, for the phone check to tune.
const stateEdgeColor = 0xFFFFFFFF;
const stateEdgeWidth = 1.5;

/// The reference line of the county lines (S04-45 AC3): the lines with
/// two counties.
const countiesLineId = 'counties';

/// The county lines (S04-45 AC3; overview design 10.6): light gray, solid
/// and opaque, 1 dp, so the state's edge, wider and white, reads over
/// them. Named, for the phone check to tune.
const countyLineColor = 0xFFBDBDBD;
const countyLineWidth = 1.0;

/// The overview's reference lines, made once from the file, when it is
/// read (S04-17 AC7; finding C9): every scene gets these same objects, so
/// the surface keeps its line layer while they are the same and the map
/// package doesn't project and thin the lines again.
final class OverviewReferenceLines {
  OverviewReferenceLines(this.data)
    : texas = SceneReferenceLine(
        id: texasLineId,
        rings: [for (final line in data.stateEdge) line.points],
        color: stateEdgeColor,
        width: stateEdgeWidth,
      );

  /// The file's plain values: the county lines and the counties' names,
  /// label points and radii, which the names' rule reads (S04-45).
  final ReferenceLinesData data;

  /// The outline of Texas: the lines with one county, as one reference
  /// line (D32).
  final SceneReferenceLine texas;

  /// The county lines: the lines with two counties, as one reference line
  /// (S04-45 AC3), made once, when the option first shows them.
  late final SceneReferenceLine counties = SceneReferenceLine(
    id: countiesLineId,
    rings: [for (final line in data.countyLines) line.points],
    color: countyLineColor,
    width: countyLineWidth,
  );

  late final List<SceneReferenceLine> _outline = List.unmodifiable([texas]);

  /// The county lines first, so the state's edge is drawn over their ends
  /// (S04-45 AC3).
  late final List<SceneReferenceLine> _withCounties = List.unmodifiable([
    counties,
    texas,
  ]);

  /// The reference lines at the overview's grouping zoom [groupingZoom]
  /// (`overviewGroupingZoom`; S04-17 AC5, S04-45 AC3; overview design
  /// 10.6) while it is at most the file's `maxZoom` ([shownAt]): [texas],
  /// or with [countyLines] (the option is on) [counties] then [texas].
  /// None deeper or before the camera has a zoom. The same list for the
  /// same answer each time.
  List<SceneReferenceLine> at(
    double? groupingZoom, {
    bool countyLines = false,
  }) {
    if (!shownAt(groupingZoom)) return const [];
    return countyLines ? _withCounties : _outline;
  }

  /// Whether the lines, and the counties' names, show at [groupingZoom]:
  /// at most the file's `maxZoom`, and never before the camera has a zoom.
  bool shownAt(double? groupingZoom) =>
      groupingZoom != null && groupingZoom <= data.maxZoom;
}
