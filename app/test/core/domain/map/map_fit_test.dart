// S13-3 (B3; review item L4): fitting a map to a size in pure Dart, held to
// flutter_map's own fit, and the tiles and scale of a printed page.
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart' show EdgeInsets, Size;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_fit.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';

GeoBounds _bounds(double south, double west, double north, double east) =>
    GeoBounds.around([GeoPoint(south, west), GeoPoint(north, east)]);

/// Invented places of many shapes and sizes.
final _cases = {
  'wide': _bounds(30.00, -98.03, 30.01, -98.00),
  'tall': _bounds(30.00, -98.01, 30.06, -98.00),
  'a county across': _bounds(29.5, -99.0, 30.5, -98.0),
  'far north': _bounds(60.0, 10.0, 60.2, 10.3),
  'south of the equator': _bounds(-33.2, 150.0, -33.0, 150.1),
  'small, at the closest zoom': _bounds(30.0, -98.0, 30.0001, -97.9999),
};

void main() {
  group('S13-3: the fit', () {
    // The tolerance (L4): 1e-9 of a degree is a tenth of a millimeter, and
    // 1e-9 of a zoom level is far less than a point on a page.
    for (final MapEntry(key: name, value: bounds) in _cases.entries) {
      test("S13-3 (L4): $name: the same center and zoom as flutter_map's, "
          'within 1e-9 of a degree and of a level', () {
        for (final (width, height) in [(504.0, 300.0), (504.0, 470.0)]) {
          final fit = fitBounds(
            bounds,
            width: width,
            height: height,
            padding: 30,
            maxZoom: 18,
          );
          final theirs =
              CameraFit.bounds(
                bounds: LatLngBounds(
                  LatLng(bounds.southWest.latitude, bounds.southWest.longitude),
                  LatLng(bounds.northEast.latitude, bounds.northEast.longitude),
                ),
                padding: const EdgeInsets.all(30),
                maxZoom: 18,
              ).fit(
                MapCamera(
                  crs: const Epsg3857(),
                  center: const LatLng(0, 0),
                  zoom: 5,
                  rotation: 0,
                  nonRotatedSize: Size(width, height),
                ),
              );
          expect(fit.zoom, closeTo(theirs.zoom, 1e-9));
          final n = math.pi * (1 - 2 * fit.centerY);
          final latitude =
              math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
          expect(latitude, closeTo(theirs.center.latitude, 1e-9));
          expect(
            fit.centerX * 360 - 180,
            closeTo(theirs.center.longitude, 1e-9),
          );
        }
      });
    }

    test('S13-3: all of the bounds is inside the padding, centered, and '
        'touches it on one pair of sides', () {
      for (final name in ['wide', 'tall', 'a county across']) {
        final fit = fitBounds(
          _cases[name]!,
          width: 504,
          height: 400,
          padding: 30,
          maxZoom: 18,
        );
        final box = fit.boxOf(_cases[name]!);
        expect(box.left, greaterThanOrEqualTo(30 - 1e-6), reason: name);
        expect(box.top, greaterThanOrEqualTo(30 - 1e-6), reason: name);
        expect(box.left + box.right, closeTo(504, 1e-6), reason: name);
        expect(box.top + box.bottom, closeTo(400, 1e-6), reason: name);
        expect(math.min(box.left, box.top), closeTo(30, 1e-6), reason: name);
      }
    });

    test('S13-3: a lone point is in the middle at the closest zoom', () {
      final point = GeoPoint(30, -98);
      final fit = fitBounds(
        GeoBounds.around([point]),
        width: 504,
        height: 300,
        padding: 30,
        maxZoom: 18,
      );
      expect(fit.zoom, 18);
      final (x, y) = fit.project(point);
      expect(x, closeTo(252, 1e-6));
      expect(y, closeTo(150, 1e-6));
    });
  });

  group("S13-3: the page's tiles", () {
    int zoomOf(MapFit fit, {int max = 16, int min = 0}) =>
        pageTileZoom(fit, minZoom: min, maxNativeZoom: max, tileSize: 256);
    MapFit fitOf(GeoBounds bounds) =>
        fitBounds(bounds, width: 504, height: 400, padding: 30, maxZoom: 18);

    test('S13-3: the zoom whose tiles print nearest 150 dots an inch, '
        "between 105 and 213, within the layer's own zooms", () {
      for (final name in ['wide', 'tall', 'a county across', 'far north']) {
        final fit = fitOf(_cases[name]!);
        final zoom = zoomOf(fit, max: 22);
        final dpi = 256 * (1 << zoom) / fit.worldSize * 72;
        expect(dpi, inInclusiveRange(105, 213), reason: name);
      }
      expect(zoomOf(fitOf(_cases['small, at the closest zoom']!)), 16);
      expect(zoomOf(fitOf(_cases['a county across']!), min: 14), 14);
    });

    test('S13-3: the tiles cover the page with none to spare, each beside '
        'the next', () {
      final fit = fitOf(_cases['wide']!);
      const page = MapBox(0, 0, 504, 400);
      final tiles = tilesTouching(fit, page, zoomOf(fit));
      expect(tiles.toSet(), hasLength(tiles.length));
      final boxes = [for (final tile in tiles) tileBox(fit, tile)];
      var covered = 0.0;
      for (final box in boxes) {
        expect(box.overlap(page), greaterThan(0));
        covered += box.overlap(page);
      }
      expect(covered, closeTo(504 * 400, 1e-3));
      // The tile under a point is where the point is drawn.
      final point = GeoPoint(30.005, -98.012);
      final z = tiles.first.z;
      final under = tileBox(
        fit,
        TileId(
          z,
          mercatorX(point.longitude, z.toDouble()).floor(),
          mercatorY(point.latitude, z.toDouble()).floor(),
        ),
      );
      final (x, y) = fit.project(point);
      expect(x, inInclusiveRange(under.left, under.right));
      expect(y, inInclusiveRange(under.top, under.bottom));
    });

    test('S13-3: a page exactly one tile large takes that tile alone', () {
      const tile = TileId(16, 14930, 26900);
      const size = 1 / 65536;
      const fit = MapFit(
        centerX: (14930 + 0.5) * size,
        centerY: (26900 + 0.5) * size,
        zoom: 16,
        width: 256,
        height: 256,
      );
      expect(tilesTouching(fit, const MapBox(0, 0, 256, 256), 16), [tile]);
    });
  });

  group('S13-3: the scale bar', () {
    test('S13-3: the longest round distance that fits, as long on the page '
        'as the ground it names', () {
      final fit = fitBounds(
        _cases['wide']!,
        width: 504,
        height: 300,
        padding: 30,
        maxZoom: 18,
      );
      final bar = scaleBarFor(fit, 120);
      // Half a mile would be 124 points.
      expect(bar.label, '2,000 ft');
      expect(bar.length, lessThanOrEqualTo(120));
      // 2,000 ft measured on the ground, west to east at the center.
      final west = GeoPoint(30.005, -98.02);
      final east = GeoPoint(30.005, -98.01);
      final meters = lengthMeters(LineGeometry([west, east]));
      final points = fit.xOf(east.longitude) - fit.xOf(west.longitude);
      // The map is on a sphere and the length on the ellipsoid: within 0.5%.
      expect(
        points / meters * 2000 * 0.3048,
        closeTo(bar.length, bar.length * 0.005),
      );
    });

    test('S13-3: feet close up, miles for a large ranch', () {
      String labelOf(double zoom) => scaleBarFor(
        MapFit(
          centerX: 0.2,
          centerY: 0.41,
          zoom: zoom,
          width: 504,
          height: 400,
        ),
        120,
      ).label;
      expect(labelOf(18), '200 ft');
      expect(labelOf(15.5), '1,000 ft');
      expect(labelOf(14), '0.5 mile');
      expect(labelOf(13), '1 mile');
      expect(labelOf(10.5), '5 miles');
      // A map of the whole world still has one.
      expect(labelOf(0), '500 miles');
    });
  });
}
