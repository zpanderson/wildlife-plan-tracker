/// Where the overview draws the counties' names (S04-45 AC4 to AC6; MAP-14,
/// D33; overview design 10.7): one pure rule of the zoom the markers were
/// grouped at, the text scale and the boxes the markers take, reading each
/// county's label point and clear radius from the bundled file's plain
/// values. A name shows only where its box fits inside its county's circle,
/// moved within it to clear a marker, or not at all; so no name overlaps
/// another, and none overlaps a marker. Renderers draw what it returns and
/// never place, move or drop a name (D29, D33).
///
/// The publisher's terms (D39): the rule reads the file's label points and
/// radii to place names, and works out nothing about which county a place
/// is in.
library;

import 'dart:math' as math;

import 'package:characters/characters.dart';

import 'geo_point.dart';
import 'overview.dart';
import 'reference_data.dart';

/// A name's estimated width for each character, in dp at
/// [countyNameFontSize] and a text scale of 1 (overview design 10.7, step
/// 2). The rule can't measure text, so it estimates; a widget test holds
/// the estimate against Flutter's own measure for every name (S04-45 AC7).
const countyNameCharacterWidth = 6.4;

/// What a name's estimated width adds to its characters, in dp at a text
/// scale of 1: room for the outline and a little space either side.
const countyNameWidthPadding = 8.0;

/// A name's box height, in dp at a text scale of 1: one line.
const countyNameBoxHeight = 14.0;

/// A county name's text size, in sp (S04-45 AC8).
const countyNameFontSize = 11.0;

/// How far a name moves at a time to clear a marker, in dp (S04-45 AC6).
const countyNameStep = 12.0;

/// Web Mercator's meters across one dp at the equator and zoom 0, with
/// [overviewTileSize] dp tiles: the equator's length, 2π × 6,378,137 m,
/// over 256 dp.
const _equatorMetersPerDp = 2 * math.pi * 6378137 / overviewTileSize;

/// A box in world dp at one zoom (`overviewWorldPosition`): x from the west
/// edge and y from the north edge.
final class WorldBox {
  const WorldBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  /// The box of [width] by [height] centered on ([x], [y]).
  WorldBox.centered({
    required double x,
    required double y,
    required double width,
    required double height,
  }) : left = x - width / 2,
       top = y - height / 2,
       right = x + width / 2,
       bottom = y + height / 2;

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  /// Whether this box and [other] share any area. Boxes that only touch
  /// don't overlap.
  bool overlaps(WorldBox other) =>
      left < other.right &&
      other.left < right &&
      top < other.bottom &&
      other.top < bottom;

  @override
  bool operator ==(Object other) =>
      other is WorldBox &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() =>
      'WorldBox(${left.toStringAsFixed(1)}, ${top.toStringAsFixed(1)}, '
      '${right.toStringAsFixed(1)}, ${bottom.toStringAsFixed(1)})';
}

/// The box a marker at [point] takes as drawn at [zoom], in world dp
/// (S04-13 AC8): [overviewMarkerWidth] by [overviewMarkerHeight], centered
/// on the point and moved down by [overviewMarkerBoxOffset], since the
/// disc's center is on the point and the label hangs below it.
WorldBox overviewMarkerDrawnBox(GeoPoint point, double zoom) {
  final position = overviewWorldPosition(point, zoom);
  return WorldBox.centered(
    x: position.x,
    y: position.y + overviewMarkerBoxOffset,
    width: overviewMarkerWidth,
    height: overviewMarkerHeight,
  );
}

/// The boxes [markers] take as drawn at [zoom] ([overviewMarkerDrawnBox]),
/// in their order.
List<WorldBox> overviewMarkerBoxes(List<OverviewMarker> markers, double zoom) =>
    [for (final marker in markers) overviewMarkerDrawnBox(marker.point, zoom)];

/// A name's estimated box size in dp at [textScale] (S04-45 AC4): its
/// user-perceived characters × [countyNameCharacterWidth] +
/// [countyNameWidthPadding] by [countyNameBoxHeight], all times
/// [textScale].
({double width, double height}) countyNameBoxSize(
  String name,
  double textScale,
) => (
  width:
      (name.characters.length * countyNameCharacterWidth +
          countyNameWidthPadding) *
      textScale,
  height: countyNameBoxHeight * textScale,
);

/// How many meters one dp spans at [latitude] and [zoom] on a Web Mercator
/// map of [overviewTileSize] dp tiles: how the file's label radii were
/// measured (overview design 10.5).
double metersPerDp(double latitude, double zoom) =>
    _equatorMetersPerDp *
    math.cos(latitude * math.pi / 180) /
    math.pow(2, zoom);

/// A county's name as the overview draws it: centered on [point], which is
/// its label point or a step away from it, in [box] at the rule's zoom.
final class CountyName {
  const CountyName({
    required this.fips,
    required this.name,
    required this.point,
    required this.box,
  });

  final String fips;
  final String name;

  /// Where the name's center is drawn.
  final GeoPoint point;

  /// The name's box in world dp at the zoom the rule was given.
  final WorldBox box;

  @override
  bool operator ==(Object other) =>
      other is CountyName &&
      other.fips == fips &&
      other.name == name &&
      other.point == point &&
      other.box == box;

  @override
  int get hashCode => Object.hash(fips, name, point, box);

  @override
  String toString() => 'CountyName($fips $name, $point)';
}

/// The names' rule as a value, so a screen can be given another one (a
/// test counts the calls, S04-45 AC9).
typedef CountyNamesRule = List<CountyName> Function(
  List<ReferenceCounty> counties, {
  required double zoom,
  required double maxZoom,
  required double textScale,
  List<WorldBox> markerBoxes,
});

/// The counties' names to draw at the grouping [zoom] (S04-45 AC4 to AC6;
/// D33; overview design 10.7), in [counties]' order:
///
/// 1. none when [zoom] is past [maxZoom];
/// 2. a name's box is [countyNameBoxSize] at [textScale];
/// 3. it fits when the box fits in its county's circle: the circle's
///    radius in dp is `labelRadiusM` over [metersPerDp] at the label
///    point's latitude and [zoom], and a box offset from the label point by
///    (dx, dy) fits when its farthest corner, (|dx| + w/2, |dy| + h/2), is
///    no farther than the radius;
/// 4. it is centered on the label point unless that box overlaps one of
///    [markerBoxes] (world dp at [zoom]); then it tries steps of
///    [countyNameStep] dp up, down, left and right of the label point, in
///    that order, one step away, then two, and so on, skipping a place
///    whose box isn't inside the circle and stopping once none of the four
///    is. It takes the first place clear of every marker; with none, the
///    county has no name.
///
/// The same input always gives the same output. Called only when the
/// markers regroup, the markers change, or the option changes; never per
/// frame.
List<CountyName> placeCountyNames(
  List<ReferenceCounty> counties, {
  required double zoom,
  required double maxZoom,
  required double textScale,
  List<WorldBox> markerBoxes = const [],
}) {
  if (zoom > maxZoom) return const [];
  final names = <CountyName>[];
  for (final county in counties) {
    final size = countyNameBoxSize(county.name, textScale);
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    final radius =
        county.labelRadiusM / metersPerDp(county.labelPoint.latitude, zoom);
    final radiusSquared = radius * radius;
    bool fits(double dx, double dy) {
      final x = dx.abs() + halfWidth;
      final y = dy.abs() + halfHeight;
      return x * x + y * y <= radiusSquared;
    }

    if (!fits(0, 0)) continue;
    final center = overviewWorldPosition(county.labelPoint, zoom);
    WorldBox boxAt(double dx, double dy) => WorldBox.centered(
      x: center.x + dx,
      y: center.y + dy,
      width: size.width,
      height: size.height,
    );
    bool clear(WorldBox box) => !markerBoxes.any(box.overlaps);

    var box = boxAt(0, 0);
    var dx = 0.0;
    var dy = 0.0;
    var found = clear(box);
    for (var step = 1; !found; step++) {
      final distance = step * countyNameStep;
      var anyFits = false;
      for (final (sx, sy) in _directions) {
        final x = sx * distance;
        final y = sy * distance;
        if (!fits(x, y)) continue;
        anyFits = true;
        final candidate = boxAt(x, y);
        if (clear(candidate)) {
          box = candidate;
          dx = x;
          dy = y;
          found = true;
          break;
        }
      }
      if (!anyFits) break;
    }
    if (!found) continue;
    names.add(
      CountyName(
        fips: county.fips,
        name: county.name,
        point: dx == 0 && dy == 0
            ? county.labelPoint
            : overviewWorldPoint(center.x + dx, center.y + dy, zoom),
        box: box,
      ),
    );
  }
  return names;
}

/// Up, down, left and right, in world dp (y grows southward).
const _directions = [(0.0, -1.0), (0.0, 1.0), (-1.0, 0.0), (1.0, 0.0)];

/// The point at world position ([x], [y]) in dp at [zoom]: the inverse of
/// `overviewWorldPosition`, rounded as every [GeoPoint] is.
GeoPoint overviewWorldPoint(double x, double y, double zoom) {
  final size = overviewTileSize * math.pow(2, zoom);
  final longitude = x / size * 360 - 180;
  final n = math.pi * (1 - 2 * y / size);
  final latitude = math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
  return GeoPoint(latitude.clamp(-90.0, 90.0), longitude.clamp(-180.0, 180.0));
}
