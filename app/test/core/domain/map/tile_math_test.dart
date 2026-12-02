// S03-28 AC2: the tiles over a property, and the plan of a save.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

AreaPart box(double south, double north, double west, double east) =>
    AreaPart([p(south, west), p(south, east), p(north, east), p(north, west)]);

/// S03-6 AC5's rectangle: 30.00 to 30.01, −98.00 to −97.99.
final rectangle = AreaGeometry([box(30.00, 30.01, -98.00, -97.99)]);

void main() {
  group('S03-28 AC2: imageryTiles', () {
    test('S03-28 AC2: the AC5 rectangle at zoom 16 is columns 14927 to '
        '14929 and rows 27036 to 27038: 9 tiles', () {
      expect(tileColumn(-98.00, 16), 14927);
      expect(tileColumn(-97.99, 16), 14929);
      expect(tileRow(30.01, 16), 27036);
      expect(tileRow(30.00, 16), 27038);
      final tiles = imageryTiles(rectangle, 16, 16);
      expect(tiles, [
        for (var x = 14927; x <= 14929; x++)
          for (var y = 27036; y <= 27038; y++) TileId(16, x, y),
      ]);
      expect(tiles, hasLength(9));
    });

    test('S03-28 AC2: from minZoom to maxZoom, shallowest first', () {
      final tiles = imageryTiles(rectangle, 10, 16);
      expect(tiles.first.z, 10);
      expect(tiles.last.z, 16);
      final perZoom = <int, int>{};
      for (final tile in tiles) {
        perZoom[tile.z] = (perZoom[tile.z] ?? 0) + 1;
      }
      expect(perZoom, {10: 1, 11: 1, 12: 2, 13: 2, 14: 2, 15: 4, 16: 9});
      expect(tiles, hasLength(21));
      for (var i = 1; i < tiles.length; i++) {
        expect(tiles[i - 1].z, lessThanOrEqualTo(tiles[i].z));
      }
    });

    test("S03-28 AC2: each part's bounds count, and a tile two parts touch "
        'comes once', () {
      // Two parts side by side in the same zoom-16 tiles, and one far away.
      final twoParts = AreaGeometry([
        box(30.000, 30.001, -98.000, -97.999),
        box(30.000, 30.001, -97.9985, -97.998),
        box(26.30, 26.301, -98.16, -98.159),
      ]);
      final tiles = imageryTiles(twoParts, 16, 16);
      expect(tiles.toSet(), hasLength(tiles.length));
      // The far part's own tile is there; the gap between the far parts
      // isn't filled in (bounds per part, not over all of them).
      expect(
        tiles.contains(TileId(16, tileColumn(-98.16, 16), tileRow(26.30, 16))),
        isTrue,
      );
      expect(tiles.length, lessThan(10));
    });

    test('S03-28 AC2: the bounds are used, not the outline: a thin '
        'diagonal triangle takes the whole box of tiles', () {
      final triangle = AreaGeometry([
        AreaPart([p(30.00, -98.00), p(30.01, -97.99), p(30.0001, -97.99)]),
      ]);
      expect(imageryTiles(triangle, 16, 16), hasLength(9));
    });

    test('S03-28 AC2: Web Mercator stops near 85°: rows stay in range', () {
      expect(tileRow(89.9, 10), 0);
      expect(tileRow(-89.9, 10), 1023);
      expect(tileColumn(180, 10), 1023);
      expect(tileColumn(-180, 10), 0);
    });
  });

  group('S03-28 AC2: the plan', () {
    test('S03-28 AC2: the limits are named constants (Q102)', () {
      expect(savedImageryMinZoom, 10);
      expect(maxSavedTiles, 5000);
      expect(maxConcurrentTileRequests, 2);
    });

    test('S03-28 AC2: a small property runs from zoom 10 to maxNativeZoom, '
        'dropping nothing', () {
      final plan = planTiles(rectangle, maxNativeZoom: 16);
      expect(plan.minZoom, 10);
      expect(plan.deepestZoom, 16);
      expect(plan.droppedLevels, isFalse);
      expect(plan.tiles, imageryTiles(rectangle, 10, 16));
      expect(plan.tileCount, 21);
    });

    test('S03-28 AC2: over maxSavedTiles, the deepest levels are dropped '
        'until it fits, and the plan says so', () {
      // About 0.5° square: zoom 16 alone is thousands of tiles.
      final large = AreaGeometry([box(30.0, 30.5, -98.5, -98.0)]);
      final full = imageryTiles(large, 10, 16);
      expect(full.length, greaterThan(maxSavedTiles));
      final plan = planTiles(large, maxNativeZoom: 16);
      expect(plan.tileCount, lessThanOrEqualTo(maxSavedTiles));
      expect(plan.deepestZoom, lessThan(16));
      expect(plan.droppedLevels, isTrue);
      expect(plan.tiles, imageryTiles(large, 10, plan.deepestZoom));
      // One more level would go over.
      expect(
        imageryTiles(large, 10, plan.deepestZoom + 1).length,
        greaterThan(maxSavedTiles),
      );
    });

    test('S03-28 AC2: it never plans more than the limit, even when no '
        'level fits', () {
      final plan = planTiles(rectangle, maxNativeZoom: 16, maxTiles: 0);
      expect(plan.tiles, isEmpty);
      expect(plan.deepestZoom, lessThan(plan.minZoom));
      for (final limit in [1, 2, 5, 20, 21, 100]) {
        final limited = planTiles(
          rectangle,
          maxNativeZoom: 16,
          maxTiles: limit,
        );
        expect(limited.tileCount, lessThanOrEqualTo(limit), reason: '$limit');
      }
      expect(
        planTiles(rectangle, maxNativeZoom: 16, maxTiles: 20).deepestZoom,
        15,
      );
    });

    test("S03-28 AC2: imageryPlan(area, layer) uses the layer's "
        "maxNativeZoom (S03-8 AC7): the bundled USGS layer's 16", () {
      final layer = parseBaseLayers(
        File('assets/map/base_layer.json').readAsStringSync(),
      ).defaultLayer;
      expect(layer.maxNativeZoom, 16);
      final plan = imageryPlan(rectangle, layer);
      expect(plan.layer, same(layer));
      expect(plan.tiles.minZoom, savedImageryMinZoom);
      expect(plan.deepestZoom, 16);
      expect(plan.tileCount, 21);
      expect(plan.droppedLevels, isFalse);
    });

    test('S03-28 AC2: a layer whose deepest real zoom is shallower than '
        '10 plans just that level', () {
      final plan = planTiles(rectangle, maxNativeZoom: 8);
      expect(plan.minZoom, 8);
      expect(plan.deepestZoom, 8);
      expect(plan.tiles.map((t) => t.z).toSet(), {8});
    });
  });
}
