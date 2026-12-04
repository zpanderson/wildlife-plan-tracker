// S04-12: the overview's rules (MAP-14, D29; overview design 4.2, 4.4 and
// 4.5): placed and not placed, markers that would overlap become one, and
// where the camera starts.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart' as surface;

import '../../../support/import_rules.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

final _rectangle = [
  p(30.00, -98.00),
  p(30.00, -97.99),
  p(30.01, -97.99),
  p(30.01, -98.00),
];

final _boundary = toGeoJson(AreaGeometry.ring(_rectangle));
final _placed = toGeoJson(PointGeometry(p(30.75102, -98.67541)));
final _address = toGeoJson(PointGeometry(p(30.7509, -98.6754)));
const _unreadablePoint = '{"type":"Curve","coordinates":[]}';
const _unreadableBoundary = 'not json';

PlacedProperty placed(String id, GeoPoint point) => PlacedProperty(
  id: id,
  name: 'Name $id',
  point: point,
  source: MapPointSource.placed,
);

/// The point whose world position at [zoom] is ([x], [y]) dp: Web
/// Mercator's inverse, for laying out cases in dp.
GeoPoint atWorld(double x, double y, double zoom) {
  final size = overviewTileSize * math.pow(2, zoom);
  final longitude = x / size * 360 - 180;
  final n = math.pi * (1 - 2 * y / size);
  final latitude = math.atan((math.exp(n) - math.exp(-n)) / 2) * 180 / math.pi;
  return GeoPoint(latitude, longitude);
}

/// A point [dx], [dy] dp from [origin] at [zoom].
GeoPoint offset(GeoPoint origin, double dx, double dy, double zoom) {
  final o = overviewWorldPosition(origin, zoom);
  return atWorld(o.x + dx, o.y + dy, zoom);
}

/// Whether two boxes of [overviewMarkerWidth] by [overviewMarkerHeight]
/// dp, centered on [a] and [b] at [zoom], overlap (touching edges don't).
bool boxesOverlap(GeoPoint a, GeoPoint b, double zoom) {
  final pa = overviewWorldPosition(a, zoom);
  final pb = overviewWorldPosition(b, zoom);
  const halfW = overviewMarkerWidth / 2;
  const halfH = overviewMarkerHeight / 2;
  final xOverlap = pa.x - halfW < pb.x + halfW && pb.x - halfW < pa.x + halfW;
  final yOverlap = pa.y - halfH < pb.y + halfH && pb.y - halfH < pa.y + halfH;
  return xOverlap && yOverlap;
}

List<List<String>> ids(List<OverviewMarker> markers) => [
  for (final m in markers) m.memberIds,
];

/// Austin, inside Texas.
final _austin = p(30.2672, -97.7431);

void main() {
  group("S04-12 AC1: the overview's placement", () {
    test('S04-12 AC1: a point from any source is placed at it: the '
        "boundary's inner point, a placed point, the address's point", () {
      final placement = placeOverviewProperties([
        OverviewPropertyInput(id: 'b', name: 'Bar', boundary: _boundary),
        OverviewPropertyInput(id: 'p', name: 'Pecan', mapPoint: _placed),
        OverviewPropertyInput(id: 'a', name: 'Oak', addressPoint: _address),
      ]);
      expect(placement.placed, [
        PlacedProperty(
          id: 'b',
          name: 'Bar',
          point: areaInnerPoint(AreaGeometry.ring(_rectangle))!,
          source: MapPointSource.boundary,
        ),
        PlacedProperty(
          id: 'p',
          name: 'Pecan',
          point: p(30.75102, -98.67541),
          source: MapPointSource.placed,
        ),
        PlacedProperty(
          id: 'a',
          name: 'Oak',
          point: p(30.7509, -98.6754),
          source: MapPointSource.address,
        ),
      ]);
      expect(placement.notOnMap, isEmpty);
    });

    test("S04-12 AC1: a property with a boundary is placed at the boundary's "
        'inner point whatever points are stored', () {
      final placement = placeOverviewProperties([
        OverviewPropertyInput(
          id: 'b',
          name: 'Bar',
          boundary: _boundary,
          mapPoint: _placed,
          addressPoint: _address,
        ),
      ]);
      expect(placement.placed.single.point, p(30.005, -97.995));
      expect(placement.placed.single.source, MapPointSource.boundary);
    });

    test('S04-12 AC1: with no point, the property is not on the map, '
        '"no point"', () {
      final placement = placeOverviewProperties([
        const OverviewPropertyInput(id: 'n', name: 'None'),
      ]);
      expect(placement.placed, isEmpty);
      expect(placement.notOnMap, [
        const NotOnMapProperty(
          id: 'n',
          name: 'None',
          reason: NotOnMapReason.noPoint,
        ),
      ]);
    });

    test("S04-12 AC1: a stored point this version can't read is not on the "
        'map, "unreadable", with why; an unreadable placed point never '
        "falls through to the address's point", () {
      final placement = placeOverviewProperties([
        const OverviewPropertyInput(
          id: 'u',
          name: 'Unread',
          mapPoint: _unreadablePoint,
        ),
        OverviewPropertyInput(
          id: 'v',
          name: 'Unread placed',
          mapPoint: _unreadablePoint,
          addressPoint: _address,
        ),
        const OverviewPropertyInput(
          id: 'w',
          name: 'Unread address',
          addressPoint: 'not json',
        ),
      ]);
      expect(placement.placed, isEmpty);
      expect(
        [for (final n in placement.notOnMap) (n.id, n.reason)],
        [
          ('u', NotOnMapReason.unreadable),
          ('v', NotOnMapReason.unreadable),
          ('w', NotOnMapReason.unreadable),
        ],
      );
      for (final n in placement.notOnMap) {
        expect(n.detail, isNotEmpty, reason: n.id);
      }
    });

    test("S04-12 AC1: a boundary this version can't read falls through as "
        '`propertyMapPoint` says: to a stored point, or to "no point"', () {
      final placement = placeOverviewProperties([
        const OverviewPropertyInput(
          id: 'x',
          name: 'Bad shape',
          boundary: _unreadableBoundary,
        ),
        OverviewPropertyInput(
          id: 'y',
          name: 'Bad shape, placed',
          boundary: _unreadableBoundary,
          mapPoint: _placed,
        ),
      ]);
      expect(placement.notOnMap.single.id, 'x');
      expect(placement.notOnMap.single.reason, NotOnMapReason.noPoint);
      expect(placement.placed.single.id, 'y');
      expect(placement.placed.single.source, MapPointSource.placed);
    });

    test('S04-12 AC1: each property is read as `propertyMapPoint` reads it, '
        'for every mix of stored texts, and the order is kept', () {
      const boundaries = [null, _unreadableBoundary];
      final points = [null, _placed, _address, _unreadablePoint, ''];
      final inputs = <OverviewPropertyInput>[];
      var i = 0;
      for (final boundary in [...boundaries, _boundary]) {
        for (final mapPoint in points) {
          for (final addressPoint in points) {
            inputs.add(
              OverviewPropertyInput(
                id: 'id${i.toString().padLeft(3, '0')}',
                name: 'Property $i',
                boundary: boundary,
                mapPoint: mapPoint,
                addressPoint: addressPoint,
              ),
            );
            i++;
          }
        }
      }
      // Not in id order, so the test sees the order kept, not sorted.
      final shuffled = inputs.toList()..shuffle(math.Random(12));
      final placement = placeOverviewProperties(shuffled);
      final placedIds = <String>[];
      final notOnMapIds = <String>[];
      for (final input in shuffled) {
        final reading = propertyMapPoint(
          boundary: input.boundary,
          mapPoint: input.mapPoint,
          addressPoint: input.addressPoint,
        );
        if (reading.point != null) {
          placedIds.add(input.id);
          final result = placement.placed.firstWhere((e) => e.id == input.id);
          expect(result.point, reading.point, reason: input.id);
          expect(result.source, reading.source, reason: input.id);
          expect(result.name, input.name);
        } else {
          notOnMapIds.add(input.id);
          final result = placement.notOnMap.firstWhere((e) => e.id == input.id);
          expect(
            result.reason,
            reading.reason == null
                ? NotOnMapReason.noPoint
                : NotOnMapReason.unreadable,
            reason: input.id,
          );
          expect(result.detail, reading.reason, reason: input.id);
        }
      }
      expect([for (final e in placement.placed) e.id], placedIds);
      expect([for (final e in placement.notOnMap) e.id], notOnMapIds);
      expect(placedIds.length + notOnMapIds.length, inputs.length);
      expect(placedIds, isNotEmpty);
      expect(notOnMapIds, isNotEmpty);
    });

    test('S04-12 AC1: the source reads the columns only through '
        '`propertyMapPoint`', () {
      final source = withoutComments(
        File('lib/core/domain/map/overview.dart').readAsStringSync(),
      );
      expect('propertyMapPoint('.allMatches(source), hasLength(1));
      for (final call in [
        'readBoundary(',
        'readPointText(',
        'readGeometry(',
        'areaInnerPoint(',
      ]) {
        expect(source, isNot(contains(call)), reason: call);
      }
    });
  });

  group('S04-12 AC2: groupOverviewMarkers', () {
    test('S04-12 AC2: positions are Web Mercator world coordinates in dp, '
        "256 dp tiles, tile_math's formulas without the floor", () {
      for (final z in [5, 7, 9, 11, 15]) {
        for (final point in [_austin, p(25.9, -97.4), p(36.5, -106.6)]) {
          final world = overviewWorldPosition(point, z.toDouble());
          expect((world.x / 256).floor(), tileColumn(point.longitude, z));
          expect((world.y / 256).floor(), tileRow(point.latitude, z));
        }
      }
      // The world's middle, and a half level.
      final middle = overviewWorldPosition(p(0, 0), 5);
      expect(middle.x, 128 * 32);
      expect(middle.y, closeTo(128 * 32, 1e-9));
      final half = overviewWorldPosition(_austin, 5.5);
      final whole = overviewWorldPosition(_austin, 5);
      expect(half.x, closeTo(whole.x * math.sqrt2, 1e-6));
      expect(half.y, closeTo(whole.y * math.sqrt2, 1e-6));
    });

    test('S04-12 AC2: the box is 96 by 56 dp', () {
      expect(overviewMarkerWidth, 96);
      expect(overviewMarkerHeight, 56);
    });

    test('S04-12 AC2: two properties at one point give one marker of 2', () {
      final markers = groupOverviewMarkers([
        placed('a', _austin),
        placed('b', _austin),
      ], 10);
      expect(ids(markers), [
        ['a', 'b'],
      ]);
      expect(markers.single.anchor.id, 'a');
      expect(markers.single.point, _austin);
    });

    test('S04-12 AC2: two far apart give two markers', () {
      final markers = groupOverviewMarkers([
        placed('a', _austin),
        placed('b', p(31.7619, -106.4850)), // El Paso
      ], 5);
      expect(ids(markers), [
        ['a'],
        ['b'],
      ]);
    });

    test('S04-12 AC2: nearer than 96 dp in x and 56 dp in y joins; 96 or '
        'more in x, or 56 or more in y, does not', () {
      const z = 9.0;
      for (final (dx, dy, joins) in [
        (90.0, 0.0, true),
        (-90.0, 50.0, true),
        (0.0, -50.0, true),
        (90.0, 50.0, true),
        (100.0, 0.0, false),
        (-100.0, 0.0, false),
        (0.0, 60.0, false),
        (0.0, -60.0, false),
        (90.0, 60.0, false),
        (100.0, 10.0, false),
      ]) {
        final markers = groupOverviewMarkers([
          placed('a', _austin),
          placed('b', offset(_austin, dx, dy, z)),
        ], z);
        expect(markers, hasLength(joins ? 1 : 2), reason: '($dx, $dy)');
      }
    });

    test('S04-12 AC2: a chain A, B, C, B near A and C near B but not A: A '
        "and B share a marker, C has its own, and the two markers' boxes "
        "don't overlap", () {
      const z = 8.0;
      final a = _austin;
      final b = offset(a, 60, 20, z);
      final c = offset(a, 120, 30, z);
      // B is near both; C is near B but not near A.
      expect(boxesOverlap(a, b, z), isTrue);
      expect(boxesOverlap(b, c, z), isTrue);
      expect(boxesOverlap(a, c, z), isFalse);
      final markers = groupOverviewMarkers([
        placed('A', a),
        placed('B', b),
        placed('C', c),
      ], z);
      expect(ids(markers), [
        ['A', 'B'],
        ['C'],
      ]);
      expect(boxesOverlap(markers[0].point, markers[1].point, z), isFalse);
    });

    test('S04-12 AC2: a property joins the first marker it is near, in list '
        'order, not the nearest', () {
      const z = 8.0;
      final a = _austin;
      final b = offset(a, 100, 0, z);
      final c = offset(a, 70, 0, z); // 70 dp from A, 30 dp from B.
      final markers = groupOverviewMarkers([
        placed('A', a),
        placed('B', b),
        placed('C', c),
      ], z);
      expect(ids(markers), [
        ['A', 'C'],
        ['B'],
      ]);
    });

    test('S04-12 AC2: the same list in the same order gives the same '
        'markers', () {
      final random = math.Random(7);
      final list = [
        for (var i = 0; i < 60; i++)
          placed(
            'p$i',
            p(29 + random.nextDouble() * 3, -100 + random.nextDouble() * 4),
          ),
      ];
      for (final z in [5.0, 6.5, 8.0, 10.0]) {
        final first = groupOverviewMarkers(list, z);
        final second = groupOverviewMarkers(List.of(list), z);
        expect(ids(second), ids(first), reason: '$z');
        expect(
          [for (final m in second) m.point],
          [for (final m in first) m.point],
        );
      }
    });

    test('S04-12 AC2: a deeper zoom splits a group', () {
      // 40 dp apart at zoom 8 is 160 dp apart at zoom 10.
      final a = _austin;
      final b = offset(a, 40, 0, 8);
      final list = [placed('a', a), placed('b', b)];
      expect(ids(groupOverviewMarkers(list, 8)), [
        ['a', 'b'],
      ]);
      expect(ids(groupOverviewMarkers(list, 10)), [
        ['a'],
        ['b'],
      ]);
    });

    test('S04-12 AC2: 50 properties in one county at zoom 5 give one marker '
        'of 50', () {
      // Travis County's box: about 30.02 to 30.63°N, 98.17 to 97.37°W.
      final random = math.Random(50);
      final list = [
        for (var i = 0; i < 50; i++)
          placed(
            'p$i',
            p(
              30.02 + random.nextDouble() * 0.61,
              -98.17 + random.nextDouble() * 0.80,
            ),
          ),
      ];
      final markers = groupOverviewMarkers(list, 5);
      expect(markers, hasLength(1));
      expect(markers.single.memberIds, [for (final e in list) e.id]);
      expect(markers.single.anchor.id, 'p0');
    });

    test('S04-12 AC2: no properties give no markers', () {
      expect(groupOverviewMarkers(const [], 5), isEmpty);
    });
  });

  group('S04-12 AC3: no two markers overlap', () {
    test('S04-12 AC3: 200 seeded random points across Texas, at zooms 5, 7, '
        "9 and 11: no two markers' boxes overlap, and every property is in "
        'exactly one marker', () {
      final random = math.Random(20261204);
      final south = texasBounds.southWest.latitude;
      final north = texasBounds.northEast.latitude;
      final west = texasBounds.southWest.longitude;
      final east = texasBounds.northEast.longitude;
      final list = [
        for (var i = 0; i < 200; i++)
          placed(
            'p$i',
            p(
              south + random.nextDouble() * (north - south),
              west + random.nextDouble() * (east - west),
            ),
          ),
      ];
      final counts = <double, int>{};
      for (final z in [5.0, 7.0, 9.0, 11.0]) {
        final markers = groupOverviewMarkers(list, z);
        counts[z] = markers.length;
        for (var i = 0; i < markers.length; i++) {
          for (var j = i + 1; j < markers.length; j++) {
            expect(
              boxesOverlap(markers[i].point, markers[j].point, z),
              isFalse,
              reason: 'zoom $z: ${markers[i]} and ${markers[j]}',
            );
          }
        }
        final members = [for (final m in markers) ...m.memberIds];
        expect(members, hasLength(list.length), reason: 'zoom $z');
        expect(members.toSet(), {for (final e in list) e.id});
        // Each marker is drawn at its first member's point.
        for (final m in markers) {
          expect(m.point, m.members.first.point);
        }
      }
      // The cases are real: groups at the state view, and more markers as
      // the zoom deepens.
      expect(counts[5], lessThan(50));
      expect(counts[5]!, lessThan(counts[7]!));
      expect(counts[7]!, lessThan(counts[9]!));
      expect(counts[9]!, lessThanOrEqualTo(counts[11]!));
    });
  });

  group('S04-12 AC4: overviewStart', () {
    test('S04-12 AC4: the fit padding is 72 dp and the deepest zoom is '
        "propertyZoom, 15, the property map's", () {
      expect(overviewFitPadding, 72);
      expect(propertyZoom, 15);
      expect(surface.propertyZoom, propertyZoom);
    });

    test('S04-12 AC4: with no point, a fit of texasBounds', () {
      expect(overviewStart(const []), OverviewFit(texasBounds));
      final start = overviewStart(const []) as OverviewFit;
      expect(start.padding, overviewFitPadding);
      expect(start.maxZoom, propertyZoom);
    });

    test('S04-12 AC4: with one point in Texas, the fit of texasBounds', () {
      expect(overviewStart([_austin]), OverviewFit(texasBounds));
    });

    test('S04-12 AC4: with one point outside Texas (Ponca City, Oklahoma), '
        'texasBounds stretched to hold it', () {
      final ponca = p(36.7065, -97.0856);
      expect(texasBounds.contains(ponca), isFalse);
      final start = overviewStart([ponca]) as OverviewFit;
      expect(start.bounds.contains(ponca), isTrue);
      expect(start.bounds.contains(texasBounds.southWest), isTrue);
      expect(start.bounds.contains(texasBounds.northEast), isTrue);
      expect(
        start.bounds,
        GeoBounds(
          southWest: texasBounds.southWest,
          northEast: p(36.7065, texasBounds.northEast.longitude),
        ),
      );
      expect(start.padding, overviewFitPadding);
      // And to the east, Lafayette, Louisiana.
      final lafayette = p(30.2241, -92.0198);
      final east = overviewStart([lafayette]) as OverviewFit;
      expect(east.bounds.contains(lafayette), isTrue);
      expect(east.bounds.northEast.longitude, -92.0198);
    });

    test('S04-12 AC4: with two or more points, a fit of their bounds with '
        '72 dp, no deeper than propertyZoom', () {
      final elPaso = p(31.7619, -106.4850);
      final houston = p(29.7604, -95.3698);
      expect(
        overviewStart([_austin, elPaso, houston]),
        OverviewFit(GeoBounds.around([_austin, elPaso, houston])),
      );
      // Two adjoining tracts: still capped at propertyZoom.
      final tract = p(30.2680, -97.7431);
      final start = overviewStart([_austin, tract]) as OverviewFit;
      expect(start.bounds, GeoBounds.around([_austin, tract]));
      expect(start.padding, 72);
      expect(start.maxZoom, 15);
    });

    test('S04-12 AC4: with two or more all at one point, centered on it at '
        'propertyZoom', () {
      expect(overviewStart([_austin, _austin]), OverviewCenter(_austin, 15));
      expect(
        overviewStart([_austin, _austin, _austin]),
        OverviewCenter(_austin, propertyZoom),
      );
      // Two at one point and one elsewhere is a fit.
      final houston = p(29.7604, -95.3698);
      expect(overviewStart([_austin, _austin, houston]), isA<OverviewFit>());
    });

    test('S04-12 AC4: texasBounds holds Texas, rounded outward from about '
        '25.84 to 36.50°N and 106.65 to 93.51°W', () {
      final sw = texasBounds.southWest;
      final ne = texasBounds.northEast;
      expect(sw.latitude, lessThanOrEqualTo(25.83));
      expect(ne.latitude, greaterThanOrEqualTo(36.51));
      expect(sw.longitude, lessThanOrEqualTo(-106.65));
      expect(ne.longitude, greaterThanOrEqualTo(-93.508));
      // Texas's extremes: Brownsville's tip, the Panhandle's northern line
      // at 36°30', the Rio Grande near El Paso and the Sabine.
      for (final point in [
        p(25.8371, -97.4189),
        p(36.5007, -100.0),
        p(31.8, -106.6456),
        p(30.0, -93.5080),
      ]) {
        expect(texasBounds.contains(point), isTrue, reason: '$point');
      }
      // Rounded, not padded far: within a fifth of a degree.
      expect(sw.latitude, greaterThan(25.6));
      expect(ne.latitude, lessThan(36.8));
      expect(sw.longitude, greaterThan(-106.9));
      expect(ne.longitude, lessThan(-93.3));
    });
  });

  group('S04-12 AC7: core/domain stays pure', () {
    test('S04-12 AC7: overview.dart is in core/domain/map and breaks none of '
        "the domain's rules", () {
      final sources = libSources('core/domain/map');
      final overview = sources['core/domain/map/overview.dart'];
      expect(overview, isNotNull);
      expect(
        domainViolations('core/domain/map/overview.dart', overview!),
        isEmpty,
      );
    });

    test('S04-12 AC7: texasBounds and the marker and fit constants live in '
        'core/domain/map/', () {
      final overview = File('lib/core/domain/map/overview.dart')
          .readAsStringSync();
      for (final name in [
        'final texasBounds',
        'const overviewMarkerWidth',
        'const overviewMarkerHeight',
        'const overviewFitPadding',
        'const propertyZoom',
      ]) {
        expect(overview, contains(name), reason: name);
      }
      // Declared once: the map seam re-exports propertyZoom, not a copy.
      final mapSurface = File('lib/core/map/map_surface.dart')
          .readAsStringSync();
      expect(mapSurface, isNot(contains('const propertyZoom')));
    });
  });
}
