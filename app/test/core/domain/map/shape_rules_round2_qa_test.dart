// QA round 2 for v0.4.0, S04-28: the point limit outside areaProblem
// (AC1), a part whose holes leave it no area (AC2), and the lobes that rank
// a crossed part (AC3), with the edge cases the criteria imply and the
// speed of the lobe split on a 2,000-point ring.
//
// Every coordinate here is a made-up spot in open country, not a real
// place.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A circle-like ring of [count] distinct points, about 1 km across.
List<GeoPoint> circle(int count, {double lat = 30, double lng = -98}) => [
  for (var i = 0; i < count; i++)
    p(
      lat + 0.005 * math.cos(2 * math.pi * i / count),
      lng + 0.005 * math.sin(2 * math.pi * i / count),
    ),
];

/// A box from [south] to [north] and [west] to [east], counter-clockwise.
List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// A star polygon {count/step} on a circle about 1 km across: every edge
/// is a chord, so with a step near half of [count] nearly every edge
/// crosses nearly every other one.
List<GeoPoint> starPolygon(int count, int step) => [
  for (var i = 0; i < count; i++)
    p(
      30 + 0.005 * math.cos(2 * math.pi * (i * step % count) / count),
      -98 + 0.005 * math.sin(2 * math.pi * (i * step % count) / count),
    ),
];

/// A symmetric bow-tie on a box 0.002° across.
List<GeoPoint> bowTie() => [
  p(30.000, -98.000),
  p(30.002, -97.998),
  p(30.002, -98.000),
  p(30.000, -97.998),
];

MapFeatureInfo areaFeature(AreaGeometry area) => MapFeatureInfo(
  id: 'f1',
  type: MapFeatureType.foodPlot,
  name: 'Plot 1',
  geometry: area,
);

/// The median of [runs] timings of [body], in microseconds.
int medianMicros(void Function() body, {int runs = 5}) {
  final times = <int>[];
  for (var i = 0; i < runs; i++) {
    final watch = Stopwatch()..start();
    body();
    times.add(watch.elapsedMicroseconds);
  }
  times.sort();
  return times[runs ~/ 2];
}

void main() {
  group('QA S04-28 AC1: the limit counts in the validators, not in '
      'areaProblem', () {
    test('QA S04-28 AC1: 2,001 points split between an outer ring and a '
        'hole: no shape problem, measured, refused by the count', () {
      // A hole a quarter the size, inside the outer ring.
      final inside = [
        for (final point in circle(501))
          p(30 + (point.latitude - 30) / 4, -98 + (point.longitude + 98) / 4),
      ];
      final good = AreaGeometry([
        AreaPart(circle(1500), holes: [inside]),
      ]);
      expect(areaProblem(good), isNull);
      expect(areaAcres(good), isNotNull);
      expect(
        areaPointCountProblem(good),
        'A shape can have up to 2,000 points. This one has 2,001.',
      );
      // A hole crossing its outer ring isn't a shape problem yet (it waits
      // for MAP-7), but the count still refuses the shape.
      final crossing = AreaGeometry([
        AreaPart(circle(1500), holes: [circle(501, lat: 30.004)]),
      ]);
      expect(areaProblem(crossing), isNull, reason: 'each ring is simple');
      expect(areaPointCountProblem(crossing), isNotNull);
    });

    test('QA S04-28 AC1: a closed ring (its first point repeated at the '
        'end) of 2,000 points plus the repeat is at the limit, not over', () {
      final ring = circle(2000);
      final closed = [...ring, ring.first];
      expect(areaPointCountProblem(AreaGeometry.ring(closed)), isNull);
      expect(validateArea(closed), isNull);
      expect(areaProblem(AreaGeometry.ring(closed)), isNull);
    });

    test('QA S04-28 AC1: "Edit shape" on a stored area over the limit '
        'keeps the message after a change that leaves it over', () {
      final edit = ShapeEdit.area(AreaGeometry.ring(circle(2050)));
      expect(
        edit.error,
        'A shape can have up to 2,000 points. This one has 2,050.',
      );
      expect(edit.save().geometry, isNull);
    });
  });

  group("QA S04-28 AC2: no area left is \"Can't be measured\"", () {
    final outer = box(30, 30.001, -98, -97.999);

    test('QA S04-28 AC2: two holes inside the part that overlap and '
        'together take more than it has: "Can\'t be measured", never '
        'negative', () {
      final area = AreaGeometry([
        AreaPart(
          outer,
          holes: [
            // Each 80% by 70% of the part: 56% of it, 112% together.
            box(30.0001, 30.0009, -97.9999, -97.9992),
            box(30.0001, 30.0009, -97.9998, -97.9991),
          ],
        ),
      ]);
      expect(areaProblem(area), isNull, reason: 'each ring is fine alone');
      expect(areaAcres(area), isNull);
      expect(acresLabel(areaAcres(area)), "Can't be measured");
      expect(featureMeasure(areaFeature(area)).text, "Can't be measured");
      expect(featureMeasure(areaFeature(area)).problem, isNull);
    });

    test('QA S04-28 AC2 (reading): a hole that leaves a sliver is measured '
        'and shows "<0.1 acres", not "Can\'t be measured"', () {
      final area = AreaGeometry([
        AreaPart(outer, holes: [box(30.00001, 30.001, -98, -97.999)]),
      ]);
      final acres = areaAcres(area);
      expect(acres, isNotNull);
      expect(acres, greaterThan(0));
      expect(acresLabel(acres), '<0.1 acres');
    });

    test('QA S04-28 AC2: the map point skips a part with no area left and '
        'uses the good part', () {
      final bad = AreaPart(outer, holes: [box(30.1, 30.11, -98, -97.99)]);
      final good = AreaPart(box(30.01, 30.02, -98, -97.99));
      final point = areaInnerPoint(AreaGeometry([bad, good]));
      expect(point, isNotNull);
      expect(containsPoint(AreaGeometry([good]), point!), isTrue);
      expect(areaInnerPoint(AreaGeometry([bad])), isNull);
    });

    test('QA S04-28 AC2: the label never shows a negative number for any '
        'value areaAcres gives', () {
      for (final hole in [
        box(30.1, 30.11, -98, -97.99),
        box(29.9, 30.1, -98.1, -97.9),
        outer,
        outer.reversed.toList(),
      ]) {
        final acres = areaAcres(
          AreaGeometry([
            AreaPart(outer, holes: [hole]),
          ]),
        );
        expect(acres, isNull, reason: '$hole');
      }
    });
  });

  group('QA S04-28 AC3: lobe edge cases', () {
    double size(List<GeoPoint> ring) => partSquareMeters(AreaPart(ring));

    test('QA S04-28 AC3: a ring stored closed (first point repeated) '
        'measures as the open ring, simple or crossed', () {
      for (final ring in [box(30, 30.01, -98, -97.99), circle(300), bowTie()]) {
        expect(
          size([...ring, ring.first]),
          closeTo(size(ring), 1e-6),
          reason: '$ring',
        );
      }
    });

    test('QA S04-28 AC3: repeated points in a row change nothing', () {
      final ring = bowTie();
      final doubled = [
        for (final point in ring) ...[point, point],
      ];
      expect(size(doubled), closeTo(size(ring), 1e-6));
    });

    test('QA S04-28 AC3: the start point and the direction of travel '
        'change nothing', () {
      final ring = bowTie();
      final expected = size(ring);
      expect(expected, greaterThan(0));
      for (var shift = 1; shift < ring.length; shift++) {
        final rotated = [...ring.skip(shift), ...ring.take(shift)];
        expect(size(rotated), closeTo(expected, 1e-6), reason: 'start $shift');
        expect(
          size(rotated.reversed.toList()),
          closeTo(expected, 1e-6),
          reason: 'reversed, start $shift',
        );
      }
    });

    test('QA S04-28 AC3: a vertex touching another edge (no crossing) is '
        'cut there, and the loops add up to the plain outline', () {
      // A square whose top edge is pinched down to touch the bottom edge
      // at its middle: two triangles meeting at one point on that edge.
      final pinched = [
        p(30.000, -98.000),
        p(30.000, -97.998),
        p(30.002, -97.998),
        p(30.000, -97.999),
        p(30.002, -98.000),
      ];
      final left = size([
        p(30.000, -98.000),
        p(30.000, -97.999),
        p(30.002, -98.000),
      ]);
      final right = size([
        p(30.000, -97.999),
        p(30.000, -97.998),
        p(30.002, -97.998),
      ]);
      expect(size(pinched), closeTo(left + right, (left + right) * 1e-6));
    });

    test('QA S04-28 AC3: three edges through one point, and an edge '
        'doubling back along another, never throw and stay finite', () {
      final shapes = [
        // A six-pointed "asterisk" path through its center three times.
        [
          p(30.000, -98.000),
          p(30.002, -97.998),
          p(30.002, -98.000),
          p(30.000, -97.998),
          p(30.001, -98.0005),
          p(30.001, -97.9975),
        ],
        // A spike: out along an edge and back.
        [
          p(30.000, -98.000),
          p(30.000, -97.998),
          p(30.000, -97.999),
          p(30.002, -97.999),
        ],
      ];
      for (final ring in shapes) {
        final value = size(ring);
        expect(value.isFinite, isTrue, reason: '$ring');
        expect(value, greaterThanOrEqualTo(0), reason: '$ring');
      }
    });

    test('QA S04-28 AC3: points all in a line measure 0, crossed or '
        'not', () {
      expect(size([p(30, -98), p(30.001, -98), p(30.002, -98)]), 0);
      expect(
        size([p(30, -98), p(30.002, -98), p(30.001, -98), p(30.003, -98)]),
        0,
      );
    });

    test('QA S04-28 AC3: a five-pointed star {5/2} measures its outline '
        'plus its center once more (recorded: ranking only)', () {
      const radius = 0.01;
      final star = [
        for (var i = 0; i < 5; i++)
          p(
            30 + radius * math.cos(math.pi / 2 + 4 * math.pi * i / 5),
            -98 + radius * math.sin(math.pi / 2 + 4 * math.pi * i / 5),
          ),
      ];
      // Its outline: the ten-sided star, outer points on the circle and
      // inner points at r = R·cos 72° / cos 36°.
      final inner = radius * math.cos(2 * math.pi / 5) / math.cos(math.pi / 5);
      final outline = [
        for (var i = 0; i < 10; i++)
          p(
            30 +
                (i.isEven ? radius : inner) *
                    math.cos(math.pi / 2 + math.pi * i / 5),
            -98 +
                (i.isEven ? radius : inner) *
                    math.sin(math.pi / 2 + math.pi * i / 5),
          ),
      ];
      final pentagon = [
        for (var i = 0; i < 5; i++)
          p(
            30 +
                inner *
                    math.cos(math.pi / 2 + math.pi / 5 + 2 * math.pi * i / 5),
            -98 +
                inner *
                    math.sin(math.pi / 2 + math.pi / 5 + 2 * math.pi * i / 5),
          ),
      ];
      final measured = size(star);
      final looks = size(outline);
      final center = size(pentagon);
      // ignore: avoid_print
      print(
        'QA S04-28: {5/2} star measures ${measured.round()} m²; outline '
        '${looks.round()} m², center pentagon ${center.round()} m²',
      );
      expect(measured, greaterThanOrEqualTo(looks * 0.999));
      expect(measured, lessThanOrEqualTo((looks + center) * 1.001));
    });
  });

  group('QA S04-28 AC3: speed of the lobe split on 2,000 points', () {
    test('QA S04-28 AC3 (speed): a simple 2,000-point ring, and a star '
        'with every edge crossing nearly every other', () {
      final simple = AreaPart(circle(2000));
      final simpleArea = AreaGeometry([simple]);
      // Warm up the JIT.
      partSquareMeters(simple);
      areaAcres(simpleArea);
      final lobesSimple = medianMicros(() => partSquareMeters(simple));
      final acresSimple = medianMicros(() => areaAcres(simpleArea));
      final problemSimple = medianMicros(() => areaProblem(simpleArea));

      // {600/299}: about 180,000 crossings, nearly every edge crossing
      // every other. Only an import or another version could bring such a
      // ring. The report records {2000/999} (about 2 million crossings),
      // measured once by hand, as it takes too long for every test run.
      final crossed = AreaPart(starPolygon(600, 299));
      final crossedArea = AreaGeometry([crossed]);
      final watch = Stopwatch()..start();
      final crossedSize = partSquareMeters(crossed);
      final lobesCrossed = watch.elapsedMicroseconds;
      final problemCrossed = medianMicros(
        () => areaProblem(crossedArea),
        runs: 3,
      );

      // A ring with a few hundred crossings, as a careless import might
      // have: a 2,000-point circle with its points out of order every 10.
      final shuffled = [...circle(2000)];
      for (var i = 0; i + 1 < shuffled.length; i += 10) {
        final t = shuffled[i];
        shuffled[i] = shuffled[i + 1];
        shuffled[i + 1] = t;
      }
      final lobesShuffled = medianMicros(
        () => partSquareMeters(AreaPart(shuffled)),
      );

      // ignore: avoid_print
      print(
        'QA S04-28 speed (µs, median): simple 2,000-point ring: '
        'partSquareMeters $lobesSimple, areaAcres $acresSimple, '
        'areaProblem $problemSimple; 200 near crossings: '
        'partSquareMeters $lobesShuffled; star {600/299}: '
        'partSquareMeters $lobesCrossed (once), areaProblem '
        '$problemCrossed',
      );
      expect(crossedSize.isFinite, isTrue);
      // Loose bounds, so a slow test machine doesn't fail them: the
      // simple and nearly simple rings well under a second.
      expect(lobesSimple, lessThan(1000000));
      expect(lobesShuffled, lessThan(1000000));
    });
  });
}
