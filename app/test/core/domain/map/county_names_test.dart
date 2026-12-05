// S04-45 AC4 to AC6: the counties' names rule (D33; overview design 10.7),
// pure, on the shipped file and on small made-up counties.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/county_names.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart'
    show MapPointSource;
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/map/reference_data.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart'
    show parseReferenceLines;

/// The shipped file's counties and maxZoom, read from disk.
final shipped = parseReferenceLines(
  File('assets/map/reference_lines.json').readAsStringSync(),
);

List<CountyName> names(
  double zoom, {
  double textScale = 1,
  List<WorldBox> markerBoxes = const [],
  List<ReferenceCounty>? counties,
}) => placeCountyNames(
  counties ?? shipped.counties,
  zoom: zoom,
  maxZoom: shipped.maxZoom,
  textScale: textScale,
  markerBoxes: markerBoxes,
);

/// Every half zoom level from 5 to the file's maxZoom.
final halfLevels = [for (var z = 5.0; z <= shipped.maxZoom; z += 0.5) z];

/// A county named [name] whose circle is [radiusDp] dp across at [zoom],
/// with its label point at [at].
ReferenceCounty county(
  String name, {
  required GeoPoint at,
  required double radiusDp,
  double zoom = 8,
  String fips = '48001',
}) => ReferenceCounty(
  fips: fips,
  name: name,
  labelPoint: at,
  labelRadiusM: radiusDp * metersPerDp(at.latitude, zoom),
);

/// Where [point] is at [zoom], in world dp.
({double x, double y}) world(GeoPoint point, double zoom) =>
    overviewWorldPosition(point, zoom);

/// The point [dx], [dy] dp from [point] at [zoom].
GeoPoint offsetBy(GeoPoint point, double dx, double dy, double zoom) {
  final w = world(point, zoom);
  return overviewWorldPoint(w.x + dx, w.y + dy, zoom);
}

/// The name's box center, relative to [point]'s world position, in dp.
({double dx, double dy}) shift(CountyName name, GeoPoint point, double zoom) {
  final w = world(point, zoom);
  return (
    dx: (name.box.left + name.box.right) / 2 - w.x,
    dy: (name.box.top + name.box.bottom) / 2 - w.y,
  );
}

/// The shipped file's counties by FIPS code.
final byFips = {for (final c in shipped.counties) c.fips: c};

/// [name]'s box is inside its county's circle at [zoom]: its farthest
/// corner from the label point is no farther than the radius in dp.
void expectInsideCircle(CountyName name, double zoom) {
  final c = byFips[name.fips]!;
  final w = world(c.labelPoint, zoom);
  final radius = c.labelRadiusM / metersPerDp(c.labelPoint.latitude, zoom);
  final x = math.max((name.box.left - w.x).abs(), (name.box.right - w.x).abs());
  final y = math.max((name.box.top - w.y).abs(), (name.box.bottom - w.y).abs());
  expect(
    math.sqrt(x * x + y * y),
    lessThanOrEqualTo(radius + 1e-9),
    reason: '$name at zoom $zoom',
  );
}

void expectNoOverlap(List<CountyName> placed, {String reason = ''}) {
  for (var i = 0; i < placed.length; i++) {
    for (var j = i + 1; j < placed.length; j++) {
      expect(
        placed[i].box.overlaps(placed[j].box),
        isFalse,
        reason: '$reason: ${placed[i]} and ${placed[j]}',
      );
    }
  }
}

void main() {
  final llanoPoint = GeoPoint(30.7, -98.7);

  group('S04-45 AC4: the names rule', () {
    test('S04-45 AC4: the constants are as designed: characters × 6.4 + 8 '
        'dp by 14 dp at 11 sp, steps of 12 dp', () {
      expect(countyNameCharacterWidth, 6.4);
      expect(countyNameWidthPadding, 8);
      expect(countyNameBoxHeight, 14);
      expect(countyNameFontSize, 11);
      expect(countyNameStep, 12);
      final box = countyNameBoxSize('Collingsworth', 1);
      expect(box.width, closeTo(13 * 6.4 + 8, 1e-9));
      expect(box.height, 14);
      final scaled = countyNameBoxSize('Collingsworth', 1.3);
      expect(scaled.width, closeTo((13 * 6.4 + 8) * 1.3, 1e-9));
      expect(scaled.height, closeTo(14 * 1.3, 1e-9));
      // User-perceived characters (none of the file's names has an accent,
      // but the rule counts characters, not code units).
      expect(countyNameBoxSize('Bexaré', 1).width, closeTo(6 * 6.4 + 8, 1e-9));
    });

    test('S04-45 AC4: past maxZoom it returns no name, at maxZoom it does', () {
      expect(names(10.5), isEmpty);
      expect(names(11), isEmpty);
      expect(names(shipped.maxZoom), isNotEmpty);
      // The rule reads maxZoom as given.
      expect(
        placeCountyNames(shipped.counties, zoom: 8, maxZoom: 7.5, textScale: 1),
        isEmpty,
      );
    });

    test('S04-45 AC4: a name is returned only when half its box\'s diagonal '
        'is no more than labelRadiusM in dp at the label\'s latitude and '
        'that zoom', () {
      // "Llano": 5 × 6.4 + 8 = 40 by 14 dp; half the diagonal is
      // √(20² + 7²) = 21.19 dp.
      final half = math.sqrt(20 * 20 + 7 * 7);
      for (final zoom in [6.0, 8.0, 10.0]) {
        List<CountyName> at(double radiusDp, {double textScale = 1}) =>
            placeCountyNames(
              [county('Llano', at: llanoPoint, radiusDp: radiusDp, zoom: zoom)],
              zoom: zoom,
              maxZoom: 10,
              textScale: textScale,
            );
        expect(at(half + 0.001), hasLength(1), reason: 'zoom $zoom');
        expect(at(half - 0.001), isEmpty, reason: 'zoom $zoom');
        // At 1.3 times, the box is 1.3 times larger.
        expect(at(half * 1.3 + 0.001, textScale: 1.3), hasLength(1));
        expect(at(half * 1.3 - 0.001, textScale: 1.3), isEmpty);
      }
      // The radius in dp is the meters over Web Mercator's meters in a dp
      // at the label's latitude: the same meters fit further north.
      final meters = (half + 0.5) * metersPerDp(30, 8);
      List<CountyName> atLatitude(double latitude) => placeCountyNames(
        [
          ReferenceCounty(
            fips: '48001',
            name: 'Llano',
            labelPoint: GeoPoint(latitude, -98.7),
            labelRadiusM: meters,
          ),
        ],
        zoom: 8,
        maxZoom: 10,
        textScale: 1,
      );
      expect(atLatitude(30), hasLength(1));
      expect(atLatitude(26), isEmpty);
      expect(atLatitude(36), hasLength(1));
      // Meters in a dp: the equator's 40,075 km over 256 × 2^zoom dp, times
      // the cosine of the latitude.
      expect(metersPerDp(0, 0), closeTo(156543.03, 0.01));
      expect(metersPerDp(60, 1), closeTo(156543.03 / 4, 0.01));
    });

    test('S04-45 AC4: with no markers, at text scale 1, zooms 6, 7, 8 and 10 '
        'give 1, 61, 238 and 254 names (as designed); each is centered on '
        'its label point', () {
      final counts = {
        for (final zoom in [6.0, 7.0, 8.0, 10.0]) zoom: names(zoom).length,
      };
      expect(counts, {6.0: 1, 7.0: 61, 8.0: 238, 10.0: 254});
      // The design's whole row (overview design 10.7).
      expect(
        [for (final z in halfLevels) names(z).length],
        [
          0, 0, 1, 4, 61, 171, 238, 246, 253, 254, 254, //
        ],
      );
      for (final name in names(8)) {
        expect(name.point, byFips[name.fips]!.labelPoint);
        expect(name.name, byFips[name.fips]!.name);
      }
    });

    test('S04-45 AC4: at text scales 1.3 and 2 it never gives more names '
        'than at 1, and gives fewer at zooms 7 and 8', () {
      for (final zoom in halfLevels) {
        final atOne = names(zoom).length;
        for (final scale in [1.3, 2.0]) {
          expect(
            names(zoom, textScale: scale).length,
            lessThanOrEqualTo(atOne),
            reason: 'zoom $zoom at $scale',
          );
        }
      }
      for (final zoom in [7.0, 8.0]) {
        final atOne = names(zoom).length;
        expect(names(zoom, textScale: 1.3).length, lessThan(atOne));
        expect(names(zoom, textScale: 2).length, lessThan(atOne));
      }
      // The design's rows at 1.3 and 2 times (overview design 10.7).
      expect(
        [for (final z in halfLevels) names(z, textScale: 1.3).length],
        [
          0, 0, 0, 2, 12, 89, 194, 240, 247, 253, 254, //
        ],
      );
      expect(
        [for (final z in halfLevels) names(z, textScale: 2).length],
        [
          0, 0, 0, 0, 1, 4, 61, 171, 238, 246, 253, //
        ],
      );
    });

    test('S04-45 AC4: names come in the file\'s order, and every returned '
        'box is inside its county\'s circle', () {
      final order = [for (final c in shipped.counties) c.fips];
      for (final zoom in halfLevels) {
        final placed = names(zoom);
        final fips = [for (final n in placed) n.fips];
        expect(fips, [
          for (final f in order)
            if (fips.contains(f)) f,
        ], reason: 'zoom $zoom');
        for (final name in placed) {
          expectInsideCircle(name, zoom);
        }
      }
    });
  });

  group('S04-45 AC5: no two names overlap', () {
    test('S04-45 AC5: in the shipped file, at every half zoom level from 5 '
        'to maxZoom and at text scales 1, 1.3 and 2, with no markers, no two '
        'returned names\' boxes overlap', () {
      var checked = 0;
      for (final zoom in halfLevels) {
        for (final scale in [1.0, 1.3, 2.0]) {
          final placed = names(zoom, textScale: scale);
          expectNoOverlap(placed, reason: 'zoom $zoom at $scale');
          checked += placed.length;
        }
      }
      expect(checked, greaterThan(2000));
    });
  });

  group('S04-45 AC6: names clear of the markers', () {
    const zoom = 8.0;
    // "Llano" at 1x: 40 by 14 dp.
    List<CountyName> llano(
      List<GeoPoint> markers, {
      double radiusDp = 200,
      double textScale = 1,
    }) => placeCountyNames(
      [county('Llano', at: llanoPoint, radiusDp: radiusDp)],
      zoom: zoom,
      maxZoom: 10,
      textScale: textScale,
      markerBoxes: [for (final m in markers) overviewMarkerDrawnBox(m, zoom)],
    );

    test('S04-45 AC6: a marker\'s box is 96 by 56 dp as drawn: centered on '
        'its point and moved down by overviewMarkerBoxOffset (12 dp)', () {
      final box = overviewMarkerDrawnBox(llanoPoint, zoom);
      final w = world(llanoPoint, zoom);
      expect(overviewMarkerBoxOffset, 12);
      expect(box.width, overviewMarkerWidth);
      expect(box.height, overviewMarkerHeight);
      expect(box.left, closeTo(w.x - 48, 1e-6));
      expect(box.top, closeTo(w.y - 16, 1e-6));
      expect(box.bottom, closeTo(w.y + 40, 1e-6));
      expect(
        overviewMarkerBoxes([
          OverviewMarker([
            PlacedProperty(
              id: 'a',
              name: 'A',
              point: llanoPoint,
              source: MapPointSource.placed,
            ),
          ]),
        ], zoom),
        [box],
      );
    });

    test('S04-45 AC6: with no marker over it, the name is on its label '
        'point', () {
      final placed = llano([offsetBy(llanoPoint, 300, 300, zoom)]);
      expect(placed.single.point, llanoPoint);
      expect(shift(placed.single, llanoPoint, zoom).dx, closeTo(0, 1e-6));
      expect(shift(placed.single, llanoPoint, zoom).dy, closeTo(0, 1e-6));
    });

    test('S04-45 AC6: a marker on the label point moves the name to the '
        'first clear place: up, two steps (24 dp), before down (48 dp) and '
        'left or right (72 dp)', () {
      // The drawn box runs from 16 dp above the point to 40 below: up, the
      // name's bottom (dy + 7) must be at most −16, so dy is −24.
      final placed = llano([llanoPoint]);
      final moved = shift(placed.single, llanoPoint, zoom);
      expect(moved.dx, closeTo(0, 1e-6));
      expect(moved.dy, closeTo(-24, 1e-6));
      expect(placed.single.point, offsetBy(llanoPoint, 0, -24, zoom));
      expect(
        placed.single.box.overlaps(overviewMarkerDrawnBox(llanoPoint, zoom)),
        isFalse,
      );
    });

    test('S04-45 AC6: the fixed order is up, down, left, right at each '
        'step', () {
      // A marker whose drawn box is centered on the label point (its point
      // 12 dp above): up and down both clear at 3 steps (36 dp), left and
      // right at 6 (72 dp).
      final centered = offsetBy(llanoPoint, 0, -12, zoom);
      expect(
        shift(llano([centered]).single, llanoPoint, zoom).dy,
        closeTo(-36, 1e-6),
      );

      // Another marker above it: down.
      final above = offsetBy(llanoPoint, 0, -68, zoom);
      var moved = shift(llano([centered, above]).single, llanoPoint, zoom);
      expect(moved.dx, closeTo(0, 1e-6));
      expect(moved.dy, closeTo(36, 1e-6));

      // Up and down blocked as far as the circle reaches (columns of
      // markers): left.
      final column = [
        for (var dy = -400.0; dy <= 400; dy += 56)
          offsetBy(llanoPoint, 0, dy - 12, zoom),
      ];
      moved = shift(llano(column).single, llanoPoint, zoom);
      expect(moved.dx, closeTo(-72, 1e-6));
      expect(moved.dy, closeTo(0, 1e-6));

      // Left blocked too: right.
      final leftColumn = [
        for (var dy = -400.0; dy <= 400; dy += 56)
          offsetBy(llanoPoint, -96, dy - 12, zoom),
      ];
      moved = shift(llano([...column, ...leftColumn]).single, llanoPoint, zoom);
      expect(moved.dx, closeTo(72, 1e-6));
      expect(moved.dy, closeTo(0, 1e-6));
    });

    test('S04-45 AC6: the name moves only as far as its box stays inside the '
        'circle; with no clear place it isn\'t returned', () {
      final centered = offsetBy(llanoPoint, 0, -12, zoom);
      // Up 36 dp needs √(20² + 43²) = 47.4 dp of radius.
      final reach = math.sqrt(20 * 20 + 43 * 43);
      expect(llano([centered], radiusDp: reach + 0.01), hasLength(1));
      expect(llano([centered], radiusDp: reach - 0.01), isEmpty);
      // The label point fits, but every place in the circle is under the
      // marker.
      expect(llano([centered], radiusDp: 30), isEmpty);
      expect(llano(const [], radiusDp: 30), hasLength(1));
    });

    test('S04-45 AC6: a seeded random set of markers across Texas, at '
        'several zooms and text sizes: no returned name\'s box overlaps a '
        'marker\'s box or another name, each is inside its circle, and the '
        'same input always gives the same output', () {
      for (final seed in [1, 2, 3, 45]) {
        final random = math.Random(seed);
        final placed = [
          for (var i = 0; i < 60; i++)
            PlacedProperty(
              id: 'p$i',
              name: 'P$i',
              point: GeoPoint(
                26 + random.nextDouble() * 10.4,
                -106.5 + random.nextDouble() * 12.8,
              ),
              source: MapPointSource.placed,
            ),
        ];
        for (final zoom in [6.0, 7.0, 7.5, 8.0, 9.0, 10.0]) {
          final markers = groupOverviewMarkers(placed, zoom);
          final boxes = overviewMarkerBoxes(markers, zoom);
          for (final scale in [1.0, 1.3, 2.0]) {
            final result = names(zoom, textScale: scale, markerBoxes: boxes);
            final again = names(zoom, textScale: scale, markerBoxes: boxes);
            expect(again, result, reason: 'seed $seed, zoom $zoom, $scale');
            expectNoOverlap(result, reason: 'seed $seed, zoom $zoom');
            for (final name in result) {
              expectInsideCircle(name, zoom);
              for (final box in boxes) {
                expect(
                  name.box.overlaps(box),
                  isFalse,
                  reason: 'seed $seed, zoom $zoom, $scale: $name and $box',
                );
              }
            }
            // The markers hide some names, never add one.
            expect(
              result.length,
              lessThanOrEqualTo(names(zoom, textScale: scale).length),
            );
          }
          if (zoom == 8 && seed == 1) {
            // Some names moved aside rather than hidden.
            final moved = names(zoom, markerBoxes: boxes).where(
              (n) =>
                  n.point !=
                  shipped.counties
                      .firstWhere((c) => c.fips == n.fips)
                      .labelPoint,
            );
            expect(moved, isNotEmpty);
          }
        }
      }
    });
  });

  group('S04-45 AC4: the rule is pure and reads plain values', () {
    test('S04-45 AC4: county_names.dart imports only dart:, its package\'s '
        'characters and core/domain/map/ (nothing from core/map/, no '
        'Flutter)', () {
      final source = File('lib/core/domain/map/county_names.dart')
          .readAsStringSync();
      final imports = RegExp(
        r"^import '([^']+)'",
        multiLine: true,
      ).allMatches(source).map((m) => m.group(1)!).toList();
      expect(imports, isNotEmpty);
      for (final uri in imports) {
        final allowed =
            uri.startsWith('dart:') ||
            uri == 'package:characters/characters.dart' ||
            !uri.contains(':') && !uri.contains('/');
        expect(allowed, isTrue, reason: uri);
        expect(uri, isNot(contains('core/map')));
        expect(uri, isNot(contains('flutter')));
      }
    });
  });
}
