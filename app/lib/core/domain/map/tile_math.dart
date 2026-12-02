/// Web Mercator tile numbering, and the tiles a property's saved imagery
/// takes (S03-28 AC2; MAP-11, Q102). The report's map (RPT-6) uses the
/// same arithmetic (map design 3.6).
library;

import 'dart:math' as math;

import 'geometry.dart';

/// The shallowest zoom saved for use with no signal (Q102): about 39 km a
/// tile at 30°N, enough to find the property.
const savedImageryMinZoom = 10;

/// The most tiles one save plans (Q102). Deeper levels are dropped until
/// the plan fits.
const maxSavedTiles = 5000;

/// The most tile requests a save has open at once (Q102).
const maxConcurrentTileRequests = 2;

/// The northernmost and southernmost latitudes Web Mercator draws.
const _maxLatitude = 85.0511287798066;

/// One tile: zoom [z], column [x] (west to east) and row [y] (north to
/// south), as the store keys it whatever order the service's URL uses.
final class TileId {
  const TileId(this.z, this.x, this.y);

  final int z;
  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is TileId && other.z == z && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);

  @override
  String toString() => '$z/$x/$y';
}

/// The column of longitude [longitude] at zoom [z]:
/// ⌊(λ + 180) / 360 · 2^z⌋, within the zoom's columns.
int tileColumn(double longitude, int z) {
  final n = 1 << z;
  final x = ((longitude + 180) / 360 * n).floor();
  return x.clamp(0, n - 1);
}

/// The row of latitude [latitude] at zoom [z]:
/// ⌊(1 − ln(tan φ + sec φ) / π) / 2 · 2^z⌋, within the zoom's rows; a
/// latitude beyond Web Mercator's reach takes the edge row.
int tileRow(double latitude, int z) {
  final n = 1 << z;
  final phi = latitude.clamp(-_maxLatitude, _maxLatitude) * math.pi / 180;
  final y =
      ((1 - math.log(math.tan(phi) + 1 / math.cos(phi)) / math.pi) / 2 * n)
          .floor();
  return y.clamp(0, n - 1);
}

/// Each tile from [minZoom] to [maxZoom] that the bounds of any of
/// [area]'s parts touch, once each, shallowest zoom first, then by column
/// and row. Using each part's bounds, not its outline, keeps a margin of
/// imagery round the property and the rule simple.
List<TileId> imageryTiles(AreaGeometry area, int minZoom, int maxZoom) {
  final tiles = <TileId>{};
  for (var z = minZoom; z <= maxZoom; z++) {
    tiles.addAll(_tilesAt(area, z));
  }
  return tiles.toList()..sort(_byZoomColumnRow);
}

Set<TileId> _tilesAt(AreaGeometry area, int z) {
  final tiles = <TileId>{};
  for (final part in area.parts) {
    final bounds = GeoBounds.around(part.outer);
    final west = tileColumn(bounds.southWest.longitude, z);
    final east = tileColumn(bounds.northEast.longitude, z);
    final north = tileRow(bounds.northEast.latitude, z);
    final south = tileRow(bounds.southWest.latitude, z);
    for (var x = west; x <= east; x++) {
      for (var y = north; y <= south; y++) {
        tiles.add(TileId(z, x, y));
      }
    }
  }
  return tiles;
}

int _byZoomColumnRow(TileId a, TileId b) {
  if (a.z != b.z) return a.z.compareTo(b.z);
  if (a.x != b.x) return a.x.compareTo(b.x);
  return a.y.compareTo(b.y);
}

/// The tiles one save fetches (S03-28 AC2): from [minZoom] to
/// [deepestZoom], which is the layer's [maxNativeZoom] unless the plan
/// dropped deeper levels to stay within [maxSavedTiles].
final class TilePlan {
  TilePlan({
    required Iterable<TileId> tiles,
    required this.minZoom,
    required this.deepestZoom,
    required this.maxNativeZoom,
  }) : tiles = List.unmodifiable(tiles);

  /// Shallowest zoom first.
  final List<TileId> tiles;
  final int minZoom;

  /// The deepest zoom planned; below [minZoom] when even the shallowest
  /// level is over the limit, and then [tiles] is empty.
  final int deepestZoom;

  /// The layer's deepest zoom with real tiles.
  final int maxNativeZoom;

  /// Whether deeper levels were dropped to stay within the limit, so the
  /// most detailed imagery isn't saved.
  bool get droppedLevels => deepestZoom < maxNativeZoom;

  int get tileCount => tiles.length;
}

/// The tiles to save for [area] (S03-28 AC2, Q102): from [minZoom]
/// ([savedImageryMinZoom], or [maxNativeZoom] when that is shallower) to
/// [maxNativeZoom]; when that is more than [maxTiles], the deepest levels
/// are dropped until it fits. It never plans more than [maxTiles].
TilePlan planTiles(
  AreaGeometry area, {
  required int maxNativeZoom,
  int minZoom = savedImageryMinZoom,
  int maxTiles = maxSavedTiles,
}) {
  final from = math.min(minZoom, maxNativeZoom);
  final tiles = <TileId>[];
  var deepest = from - 1;
  for (var z = from; z <= maxNativeZoom; z++) {
    final level = _tilesAt(area, z).toList()..sort(_byZoomColumnRow);
    if (tiles.length + level.length > maxTiles) break;
    tiles.addAll(level);
    deepest = z;
  }
  return TilePlan(
    tiles: tiles,
    minZoom: from,
    deepestZoom: deepest,
    maxNativeZoom: maxNativeZoom,
  );
}
