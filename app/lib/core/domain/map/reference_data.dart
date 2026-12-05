/// The bundled reference lines' data (S04-17; MAP-14, D30, D32, D39;
/// overview design 10.5), as plain values: the state's edge and the county
/// lines, each border once, and each county's name, code, label point and
/// label radius. `core/map/reference_lines.dart` reads the asset into it;
/// the overview draws the lines, and the counties' names (S04-45) are
/// placed by a rule that reads only these values.
///
/// The publisher's terms (D39): these lines are drawn and credited, and
/// nothing measures on them or works out from them which county a place is
/// in.
library;

import 'geo_point.dart';

/// Where the file comes from (D39): About's "Data sources" row is built
/// from it (S04-17 AC9).
final class ReferenceSource {
  const ReferenceSource({
    required this.name,
    required this.url,
    required this.retrieved,
    required this.license,
  });

  /// About's row text, for example "State outline and county lines: U.S.
  /// Census Bureau, 2023 cartographic boundary files".
  final String name;

  /// Where the file was published (`https://`).
  final String url;

  /// When it was read (date-only UTC).
  final DateTime retrieved;

  /// The publisher's terms, as the file's metadata gives them.
  final String license;
}

/// A county: its FIPS code (`counties.json`'s, CAD-1), its name, and the
/// center and radius of the largest circle inside it on a Web Mercator
/// map, where its name can go (overview design 10.5, 10.7).
final class ReferenceCounty {
  const ReferenceCounty({
    required this.fips,
    required this.name,
    required this.labelPoint,
    required this.labelRadiusM,
  });

  final String fips;
  final String name;
  final GeoPoint labelPoint;

  /// The circle's radius in meters at [labelPoint]'s latitude; above 0.
  final double labelRadiusM;

  @override
  String toString() => 'ReferenceCounty($fips $name)';
}

/// One border, stored once: a line between two junctions with the FIPS
/// code of the county on each side, or one code for the state's edge (an
/// island is a closed line, its first point repeated as its last).
final class ReferenceBorder {
  ReferenceBorder({
    required List<String> counties,
    required List<GeoPoint> points,
  }) : counties = List.unmodifiable(counties),
       points = List.unmodifiable(points);

  /// One or two FIPS codes, each a county in the file.
  final List<String> counties;

  /// Two or more points, in order.
  final List<GeoPoint> points;

  /// Whether this is part of the state's edge: a line with one county.
  /// Together they are the outline of Texas (D32).
  bool get isStateEdge => counties.length == 1;

  @override
  String toString() =>
      'ReferenceBorder(${counties.join('/')}, ${points.length} points)';
}

/// The parsed reference lines file.
final class ReferenceLinesData {
  ReferenceLinesData({
    required this.format,
    required this.version,
    required this.source,
    required this.maxZoom,
    required List<ReferenceCounty> counties,
    required List<ReferenceBorder> lines,
  }) : counties = List.unmodifiable(counties),
       lines = List.unmodifiable(lines);

  /// The file's format (D13).
  final int format;

  /// The data's revision (D13), which only goes up.
  final int version;

  final ReferenceSource source;

  /// The deepest grouping zoom the lines are drawn at, a half level (D32,
  /// D39; overview design 10.6): the shallower of what the lines' measured
  /// accuracy supports and the publisher's largest display scale.
  final double maxZoom;

  /// In file order.
  final List<ReferenceCounty> counties;

  /// In file order.
  final List<ReferenceBorder> lines;

  /// The state's edge: the lines with one county, in file order.
  Iterable<ReferenceBorder> get stateEdge =>
      lines.where((line) => line.isStateEdge);

  /// The county lines: the lines with two counties, in file order.
  Iterable<ReferenceBorder> get countyLines =>
      lines.where((line) => !line.isStateEdge);
}
