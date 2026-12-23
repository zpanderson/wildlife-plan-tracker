/// Fitting a map's bounds to a size with no map package (S13-3; D46, review
/// item L4), and the imagery tiles that cover it. The report's map page is
/// placed with it; a unit test holds it to flutter_map's own fit.
library;

import 'dart:math' as math;

import '../formatting.dart' show formatNumber;
import 'geo_point.dart';
import 'geometry.dart';
import 'tile_math.dart';

/// A tile's side in the unit a fit's zoom counts in (dp on a screen, points
/// on a page): at zoom z the world is 256 · 2^z across, as the map's
/// surface has it.
const fitTileSize = 256.0;

/// The dots an inch the page's imagery aims for (map-work.md 4.6).
const pageImageryDpi = 150;

/// A box on a map: from its top left, x right and y down.
final class MapBox {
  const MapBox(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  /// The box both cover; its sides cross when they don't meet.
  MapBox intersect(MapBox other) => MapBox(
    math.max(left, other.left),
    math.max(top, other.top),
    math.min(right, other.right),
    math.min(bottom, other.bottom),
  );

  /// The area both cover, 0 when they don't meet.
  double overlap(MapBox other) {
    final both = intersect(other);
    return both.width <= 0 || both.height <= 0 ? 0 : both.width * both.height;
  }

  @override
  bool operator ==(Object other) =>
      other is MapBox &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'MapBox($left, $top, $right, $bottom)';
}

/// Where a map of [width] by [height] looks: its center, as Web Mercator
/// fractions of the world (0 to 1 from the west and north edges), and its
/// zoom, which may be fractional.
final class MapFit {
  const MapFit({
    required this.centerX,
    required this.centerY,
    required this.zoom,
    required this.width,
    required this.height,
  });

  final double centerX;
  final double centerY;
  final double zoom;
  final double width;
  final double height;

  /// The whole world's width at [zoom].
  double get worldSize => fitTileSize * math.pow(2, zoom);

  double xOf(double longitude) =>
      (mercatorX(longitude, 0) - centerX) * worldSize + width / 2;

  double yOf(double latitude) =>
      (mercatorY(latitude, 0) - centerY) * worldSize + height / 2;

  /// Where [point] is on the map, from its top left.
  (double, double) project(GeoPoint point) =>
      (xOf(point.longitude), yOf(point.latitude));

  /// [bounds] on the map.
  MapBox boxOf(GeoBounds bounds) => MapBox(
    xOf(bounds.southWest.longitude),
    yOf(bounds.northEast.latitude),
    xOf(bounds.northEast.longitude),
    yOf(bounds.southWest.latitude),
  );

  /// The ground's meters in one unit at the center.
  double get metersPerUnit {
    final n = math.pi * (1 - 2 * centerY);
    // cos φ of the center's latitude, from Mercator's y: 1 / cosh(n).
    final cosine = 2 / (math.exp(n) + math.exp(-n));
    return cosine * 2 * math.pi * wgs84SemiMajorAxis / worldSize;
  }

  @override
  String toString() => 'MapFit($centerX, $centerY, zoom $zoom, $width×$height)';
}

/// The deepest view of [bounds] that shows all of it in [width] by [height]
/// with [padding] clear on every side, no deeper than [maxZoom] (which a
/// single point gets), centered.
MapFit fitBounds(
  GeoBounds bounds, {
  required double width,
  required double height,
  double padding = 0,
  required double maxZoom,
}) {
  final west = mercatorX(bounds.southWest.longitude, 0);
  final east = mercatorX(bounds.northEast.longitude, 0);
  final north = mercatorY(bounds.northEast.latitude, 0);
  final south = mercatorY(bounds.southWest.latitude, 0);
  double zoomOf(double room, double span) =>
      span <= 0 ? maxZoom : math.log(room / (span * fitTileSize)) / math.ln2;
  return MapFit(
    centerX: (west + east) / 2,
    centerY: (north + south) / 2,
    zoom: [
      zoomOf(width - 2 * padding, east - west),
      zoomOf(height - 2 * padding, south - north),
      maxZoom,
    ].reduce(math.min),
    width: width,
    height: height,
  );
}

/// How tall for its width [bounds] is on a map.
double heightForWidth(GeoBounds bounds) {
  final across =
      mercatorX(bounds.northEast.longitude, 0) -
      mercatorX(bounds.southWest.longitude, 0);
  final down =
      mercatorY(bounds.southWest.latitude, 0) -
      mercatorY(bounds.northEast.latitude, 0);
  return across <= 0 ? 1 : down / across;
}

/// The tile zoom whose [tileSize]-pixel tiles print [fit] (in points)
/// nearest to [dpi] dots an inch, within the layer's [minZoom] and
/// [maxNativeZoom]. The nearest zoom is within about 105 to 210 dots.
int pageTileZoom(
  MapFit fit, {
  required int minZoom,
  required int maxNativeZoom,
  required int tileSize,
  int dpi = pageImageryDpi,
}) {
  final dots = fit.worldSize / 72 * dpi;
  final zoom = (math.log(dots / tileSize) / math.ln2).round();
  return zoom.clamp(minZoom, maxNativeZoom);
}

/// Where [tile] is on [fit]'s map.
MapBox tileBox(MapFit fit, TileId tile) {
  final size = fit.worldSize / (1 << tile.z);
  final left = tile.x * size - fit.centerX * fit.worldSize + fit.width / 2;
  final top = tile.y * size - fit.centerY * fit.worldSize + fit.height / 2;
  return MapBox(left, top, left + size, top + size);
}

/// The tiles at [zoom] that touch [box] of [fit]'s map, row by row.
List<TileId> tilesTouching(MapFit fit, MapBox box, int zoom) {
  final last = (1 << zoom) - 1;
  final size = fit.worldSize / (1 << zoom);
  final fromLeft = fit.centerX * fit.worldSize - fit.width / 2;
  final fromTop = fit.centerY * fit.worldSize - fit.height / 2;
  // A tile that only shares an edge isn't touched.
  int first(double at) => (at / size + 1e-9).floor().clamp(0, last);
  int end(double at) => ((at / size - 1e-9).ceil() - 1).clamp(0, last);
  final x0 = first(fromLeft + box.left);
  final y0 = first(fromTop + box.top);
  return [
    for (var y = y0; y <= math.max(y0, end(fromTop + box.bottom)); y++)
      for (var x = x0; x <= math.max(x0, end(fromLeft + box.right)); x++)
        TileId(zoom, x, y),
  ];
}

/// A scale bar: [length] units long, for the round distance [label] names.
typedef MapScaleBar = ({double length, String label});

/// The scale bar's distances in feet: round feet, then round miles.
const _scaleFeet = [
  ...[50, 100, 200, 500, 1000, 2000],
  ...[_mile ~/ 2, _mile, 2 * _mile, 5 * _mile, 10 * _mile, 20 * _mile],
  ...[50 * _mile, 100 * _mile, 200 * _mile, 500 * _mile],
];
const _mile = 5280;

/// "500 ft", "2,000 ft", "0.5 mile", "1 mile", "20 miles": a round length,
/// so with none of `lengthLabel`'s decimals.
String scaleBarLabel(int feet) => switch (feet) {
  < _mile ~/ 2 => '${formatNumber(feet)} ft',
  < _mile => '0.5 mile',
  _mile => '1 mile',
  _ => '${feet ~/ _mile} miles',
};

/// The longest round distance that fits [maxLength] units of [fit].
MapScaleBar scaleBarFor(MapFit fit, double maxLength) {
  double lengthOf(int feet) => feet / _mile * metersPerMile / fit.metersPerUnit;
  final feet = _scaleFeet.lastWhere(
    (feet) => lengthOf(feet) <= maxLength,
    orElse: () => _scaleFeet.first,
  );
  return (length: lengthOf(feet), label: scaleBarLabel(feet));
}
