// QA round 28 (v0.4.0), S04-45 AC4 to AC6: the counties' names rule
// (`core/domain/map/county_names.dart`; D33, overview design 10.7), probed
// beyond the developer's tests:
// - the step order is by rings: one 12 dp step each way (up, down, left,
//   right), then two steps, and so on, so a nearer place to the left or
//   right beats a farther one up;
// - random marker sets (spread across Texas, and stacked on the counties'
//   label points, where names have to move), at every half level from 5 to
//   maxZoom and at five text scales: no name over another or a marker,
//   each inside its circle, the same output twice, and the same output for
//   the markers in another order;
// - the design's promise that "the real zoom is never below the one the
//   rule used": with the camera up to just under half a level deeper than
//   the grouping zoom, the names drawn at fixed dp sizes still clear every
//   marker and each other, and stay inside their circles;
// - a smaller text size never gives fewer names.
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

final shipped = parseReferenceLines(
  File('assets/map/reference_lines.json').readAsStringSync(),
);

final byFips = {for (final c in shipped.counties) c.fips: c};

/// Every half zoom level from 5 to the file's maxZoom.
final halfLevels = [for (var z = 5.0; z <= shipped.maxZoom; z += 0.5) z];

/// Text scales: the developer's three, Android's smallest (0.85) and one
/// from Android 14's nonlinear curve for 11 sp at 200% (about 1.7).
const scales = [0.85, 1.0, 1.3, 1.7, 2.0];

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

/// A made-up county with a 200 dp circle at zoom 8 (room for any move).
final roomy = ReferenceCounty(
  fips: '48299',
  name: 'Llano',
  labelPoint: GeoPoint(30.7, -98.7),
  labelRadiusM: 200 * metersPerDp(30.7, 8),
);

/// The box of [width] by [height] whose top left is [dx], [dy] dp from
/// [county]'s label point at zoom 8, in world dp (no rounding through a
/// GeoPoint, so edges are exact).
WorldBox boxFrom(
  ReferenceCounty county,
  double dx,
  double dy, {
  double width = overviewMarkerWidth,
  double height = overviewMarkerHeight,
}) {
  final w = overviewWorldPosition(county.labelPoint, 8);
  return WorldBox(
    left: w.x + dx,
    top: w.y + dy,
    right: w.x + dx + width,
    bottom: w.y + dy + height,
  );
}

/// Where the name's center is, from the label point, in dp at zoom 8.
({double dx, double dy}) moveOf(CountyName name, ReferenceCounty county) {
  final w = overviewWorldPosition(county.labelPoint, 8);
  return (
    dx: (name.box.left + name.box.right) / 2 - w.x,
    dy: (name.box.top + name.box.bottom) / 2 - w.y,
  );
}

/// Properties at random points: [count] across Texas's box, or, with
/// [onLabels], each on a random county's label point (where its name has
/// to move or go).
List<PlacedProperty> randomPlaced(
  int seed,
  int count, {
  bool onLabels = false,
}) {
  final random = math.Random(seed);
  return [
    for (var i = 0; i < count; i++)
      PlacedProperty(
        id: 'p$i',
        name: 'P$i',
        point: onLabels
            ? shipped
                  .counties[random.nextInt(shipped.counties.length)]
                  .labelPoint
            : GeoPoint(
                25.9 + random.nextDouble() * 10.6,
                -106.6 + random.nextDouble() * 13.1,
              ),
        source: MapPointSource.placed,
      ),
  ];
}

/// The box of [width] by [height] dp centered on [point]'s world position
/// at [zoom], moved down by [offsetY].
WorldBox boxAt(
  GeoPoint point,
  double zoom,
  double width,
  double height, {
  double offsetY = 0,
}) {
  final w = overviewWorldPosition(point, zoom);
  return WorldBox.centered(
    x: w.x,
    y: w.y + offsetY,
    width: width,
    height: height,
  );
}

/// [a] and [b] share more than [slack] dp in both directions (a GeoPoint
/// rounds to a millionth of a degree, under 0.001 dp at these zooms).
bool overlapsBeyond(WorldBox a, WorldBox b, {double slack = 0.01}) =>
    a.left + slack < b.right &&
    b.left + slack < a.right &&
    a.top + slack < b.bottom &&
    b.top + slack < a.bottom;

void main() {
  group('QA S04-45 AC6: the step order is by rings', () {
    // "Llano" at 1x is 40 by 14 dp. A marker's box to the right of the
    // label point, from x = 9 to 105 and y = −16 to 40: it covers the
    // label point, one step up (y −19 to −5) and one step down (5 to 19),
    // but not one step left (x −32 to 8) nor two steps up (y −31 to −17).
    test('QA S04-45 AC6: with one step up and one down covered, one step '
        'left (12 dp) is taken before two steps up (24 dp)', () {
      final placed = placeCountyNames(
        [roomy],
        zoom: 8,
        maxZoom: 10,
        textScale: 1,
        markerBoxes: [boxFrom(roomy, 9, -16)],
      );
      final move = moveOf(placed.single, roomy);
      expect(move.dx, closeTo(-12, 1e-6));
      expect(move.dy, closeTo(0, 1e-6));
    });

    test('QA S04-45 AC6: mirrored, one step right is taken before two steps '
        'up, once one step left is covered too', () {
      final placed = placeCountyNames(
        [roomy],
        zoom: 8,
        maxZoom: 10,
        textScale: 1,
        markerBoxes: [boxFrom(roomy, -105, -16)],
      );
      final move = moveOf(placed.single, roomy);
      expect(move.dx, closeTo(12, 1e-6));
      expect(move.dy, closeTo(0, 1e-6));
    });

    test('QA S04-45 AC6: a box that only touches the name\'s place doesn\'t '
        'cover it (the strict overlap)', () {
      // Its left edge at x = 20, the name's right edge on the label point.
      final placed = placeCountyNames(
        [roomy],
        zoom: 8,
        maxZoom: 10,
        textScale: 1,
        markerBoxes: [boxFrom(roomy, 20, -30)],
      );
      expect(placed.single.point, roomy.labelPoint);
    });

    test('QA S04-45 AC6: every move is a whole number of 12 dp steps along '
        'one axis', () {
      for (final seed in [7, 8, 9]) {
        for (final zoom in [7.5, 8.0, 9.0, 10.0]) {
          final markers = groupOverviewMarkers(
            randomPlaced(seed, 120, onLabels: true),
            zoom,
          );
          final placed = names(
            zoom,
            markerBoxes: overviewMarkerBoxes(markers, zoom),
          );
          var moved = 0;
          for (final name in placed) {
            final c = byFips[name.fips]!;
            final w = overviewWorldPosition(c.labelPoint, zoom);
            final dx = (name.box.left + name.box.right) / 2 - w.x;
            final dy = (name.box.top + name.box.bottom) / 2 - w.y;
            if (dx.abs() < 1e-6 && dy.abs() < 1e-6) continue;
            moved++;
            expect(
              dx.abs() < 1e-6 || dy.abs() < 1e-6,
              isTrue,
              reason: '$name: ($dx, $dy)',
            );
            final along = dx.abs() + dy.abs();
            expect(
              (along / countyNameStep - (along / countyNameStep).round()).abs(),
              lessThan(1e-6),
              reason: '$name: $along dp',
            );
          }
          if (zoom >= 8) expect(moved, greaterThan(0), reason: 'seed $seed');
        }
      }
    });
  });

  group('QA S04-45 AC5, AC6: random markers at every half level', () {
    test('QA S04-45 AC6: 24 seeded sets (spread and on label points, 1 to '
        '200 properties), every half level from 5 to maxZoom, five text '
        'scales: no name over a marker or another name, each inside its '
        'circle, the same output twice and for the markers reversed, never '
        'more names than with no markers', () {
      final problems = <String>[];
      var checkedNames = 0;
      var movedNames = 0;
      for (var seed = 100; seed < 124; seed++) {
        final count = [1, 5, 20, 60, 120, 200][seed % 6];
        final placed = randomPlaced(seed, count, onLabels: seed.isEven);
        for (final zoom in halfLevels) {
          final markers = groupOverviewMarkers(placed, zoom);
          final boxes = overviewMarkerBoxes(markers, zoom);
          for (final scale in scales) {
            final result = names(zoom, textScale: scale, markerBoxes: boxes);
            final reason = 'seed $seed, $count, zoom $zoom, ${scale}x';
            expect(
              names(zoom, textScale: scale, markerBoxes: boxes),
              result,
              reason: reason,
            );
            expect(
              names(
                zoom,
                textScale: scale,
                markerBoxes: boxes.reversed.toList(),
              ),
              result,
              reason: '$reason, reversed',
            );
            expect(
              result.length,
              lessThanOrEqualTo(names(zoom, textScale: scale).length),
              reason: reason,
            );
            for (var i = 0; i < result.length; i++) {
              final name = result[i];
              final c = byFips[name.fips]!;
              final w = overviewWorldPosition(c.labelPoint, zoom);
              final radius =
                  c.labelRadiusM / metersPerDp(c.labelPoint.latitude, zoom);
              final x = math.max(
                (name.box.left - w.x).abs(),
                (name.box.right - w.x).abs(),
              );
              final y = math.max(
                (name.box.top - w.y).abs(),
                (name.box.bottom - w.y).abs(),
              );
              if (x * x + y * y > radius * radius + 1e-6) {
                problems.add('$reason: $name outside its circle');
              }
              for (final box in boxes) {
                if (name.box.overlaps(box)) {
                  problems.add('$reason: $name over marker $box');
                }
              }
              for (var j = i + 1; j < result.length; j++) {
                if (name.box.overlaps(result[j].box)) {
                  problems.add('$reason: $name over ${result[j]}');
                }
              }
              if (name.point != c.labelPoint) movedNames++;
            }
            checkedNames += result.length;
          }
        }
      }
      expect(problems, isEmpty);
      // The probe reached names and moved some of them.
      expect(checkedNames, greaterThan(50000));
      expect(movedNames, greaterThan(100));
    });
  });

  group('QA S04-45 AC4, AC6: the camera deeper than the grouping zoom', () {
    test('QA S04-45: with the camera 0.25 and 0.49 levels deeper than the '
        'grouping zoom (the most before a regroup), each name drawn at its '
        'point in a box of the same dp still clears every marker as drawn '
        'and every other name, and stays inside its circle', () {
      final problems = <String>[];
      var checked = 0;
      for (var seed = 200; seed < 212; seed++) {
        final placed = randomPlaced(seed, 120, onLabels: seed.isEven);
        for (final zoom in halfLevels) {
          final markers = groupOverviewMarkers(placed, zoom);
          final boxes = overviewMarkerBoxes(markers, zoom);
          for (final scale in [1.0, 2.0]) {
            final result = names(zoom, textScale: scale, markerBoxes: boxes);
            for (final deeper in [0.25, 0.49]) {
              final camera = zoom + deeper;
              final reason = 'seed $seed, zoom $zoom + $deeper, ${scale}x';
              final drawnMarkers = [
                for (final m in markers)
                  overviewMarkerDrawnBox(m.point, camera),
              ];
              final drawnNames = [
                for (final n in result)
                  boxAt(n.point, camera, n.box.width, n.box.height),
              ];
              for (var i = 0; i < result.length; i++) {
                final c = byFips[result[i].fips]!;
                final w = overviewWorldPosition(c.labelPoint, camera);
                final radius =
                    c.labelRadiusM / metersPerDp(c.labelPoint.latitude, camera);
                final box = drawnNames[i];
                final x = math.max(
                  (box.left - w.x).abs(),
                  (box.right - w.x).abs(),
                );
                final y = math.max(
                  (box.top - w.y).abs(),
                  (box.bottom - w.y).abs(),
                );
                if (math.sqrt(x * x + y * y) > radius + 0.01) {
                  problems.add('$reason: ${result[i]} outside its circle');
                }
                for (final marker in drawnMarkers) {
                  if (overlapsBeyond(box, marker)) {
                    problems.add('$reason: ${result[i]} over marker $marker');
                  }
                }
                for (var j = i + 1; j < result.length; j++) {
                  if (overlapsBeyond(box, drawnNames[j])) {
                    problems.add('$reason: ${result[i]} over ${result[j]}');
                  }
                }
                checked++;
              }
            }
          }
        }
      }
      expect(problems, isEmpty);
      expect(checked, greaterThan(10000));
    });
  });

  group('QA S04-45 AC4: the text scale', () {
    test('QA S04-45 AC4: Android\'s smallest text (0.85x) never gives fewer '
        'names than 1x, and 1.7x (Android 14\'s 200% for 11 sp) gives no '
        'more than 1.3x and no fewer than 2x', () {
      for (final zoom in halfLevels) {
        final at = {for (final s in scales) s: names(zoom, textScale: s)};
        expect(
          at[0.85]!.length,
          greaterThanOrEqualTo(at[1.0]!.length),
          reason: 'zoom $zoom',
        );
        expect(at[1.7]!.length, lessThanOrEqualTo(at[1.3]!.length));
        expect(at[1.7]!.length, greaterThanOrEqualTo(at[2.0]!.length));
        // A name that fits at a larger scale fits at a smaller one.
        for (final (larger, smaller) in [
          (1.0, 0.85),
          (1.3, 1.0),
          (1.7, 1.3),
          (2.0, 1.7),
        ]) {
          final small = {for (final n in at[smaller]!) n.fips};
          for (final n in at[larger]!) {
            expect(
              small,
              contains(n.fips),
              reason: '${n.name} at zoom $zoom: ${larger}x, not ${smaller}x',
            );
          }
        }
      }
    });
  });
}
