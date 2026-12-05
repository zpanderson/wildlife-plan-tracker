// QA round 13: S04-12 probes. The tile math gives what v0.3.1's did; one
// declaration of propertyZoom; placement walks its input once and keeps
// every name; the exact edges of "nearer"; the grouping compares with the
// anchor only; no overlap at the half levels the screen groups at, for
// clustered sets and for the drawn (offset) boxes; overviewStart's rows
// with points outside Texas and at one microdegree; texasBounds holding
// the outline data the design ships.
import 'dart:convert';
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

PlacedProperty placed(String id, GeoPoint point) => PlacedProperty(
  id: id,
  name: 'Name $id',
  point: point,
  source: MapPointSource.placed,
);

/// v0.3.1's tileColumn, copied from `tile_math.dart` before S04-12.
int oldTileColumn(double longitude, int z) {
  final n = 1 << z;
  final x = ((longitude + 180) / 360 * n).floor();
  return x.clamp(0, n - 1);
}

const _oldMaxLatitude = 85.0511287798066;

/// v0.3.1's tileRow, copied from `tile_math.dart` before S04-12.
int oldTileRow(double latitude, int z) {
  final n = 1 << z;
  final phi = latitude.clamp(-_oldMaxLatitude, _oldMaxLatitude) * math.pi / 180;
  final y =
      ((1 - math.log(math.tan(phi) + 1 / math.cos(phi)) / math.pi) / 2 * n)
          .floor();
  return y.clamp(0, n - 1);
}

/// The point whose world position at [zoom] is ([x], [y]) dp.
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

/// Whether two boxes of 96 by 56 dp overlap (touching edges don't), each
/// with its top left at the anchor's world position plus ([left], [top]).
/// Centered boxes are (−48, −28); the drawn marker, disc center on the
/// point and label below (overview design 4.2), is (−48, −16).
bool boxesOverlap(
  GeoPoint a,
  GeoPoint b,
  double zoom, {
  double left = -overviewMarkerWidth / 2,
  double top = -overviewMarkerHeight / 2,
}) {
  final pa = overviewWorldPosition(a, zoom);
  final pb = overviewWorldPosition(b, zoom);
  final ax = pa.x + left, ay = pa.y + top;
  final bx = pb.x + left, by = pb.y + top;
  final xOverlap =
      ax < bx + overviewMarkerWidth && bx < ax + overviewMarkerWidth;
  final yOverlap =
      ay < by + overviewMarkerHeight && by < ay + overviewMarkerHeight;
  return xOverlap && yOverlap;
}

/// Checks AC3's two properties for [list] at [zoom]: no two markers' boxes
/// overlap (centered and as drawn), and each property is in one marker.
void expectSound(List<PlacedProperty> list, double zoom, String why) {
  final markers = groupOverviewMarkers(list, zoom);
  for (var i = 0; i < markers.length; i++) {
    for (var j = i + 1; j < markers.length; j++) {
      final a = markers[i].point, b = markers[j].point;
      expect(boxesOverlap(a, b, zoom), isFalse, reason: '$why centered');
      expect(boxesOverlap(a, b, zoom, top: -16), isFalse, reason: '$why drawn');
    }
  }
  final members = [for (final m in markers) ...m.memberIds];
  expect(members, hasLength(list.length), reason: why);
  expect(members.toSet(), {for (final e in list) e.id}, reason: why);
}

void main() {
  group('QA S04-12: tile math and propertyZoom unchanged for callers', () {
    test('QA S04-12: tileColumn and tileRow give the same results as '
        "v0.3.1's formulas, at zooms 0 to 22, at random points and at the "
        'edges', () {
      final random = math.Random(13);
      final latitudes = <double>[
        -90,
        -_oldMaxLatitude,
        -85.06,
        -45,
        0,
        25.8,
        25.8371,
        30.2672,
        36.5007,
        36.6,
        85.05,
        _oldMaxLatitude,
        85.06,
        90,
        for (var i = 0; i < 400; i++) random.nextDouble() * 180 - 90,
      ];
      final longitudes = <double>[
        -180,
        -106.7,
        -106.6456,
        -97.7431,
        -93.508,
        -93.5,
        0,
        179.999999,
        180,
        for (var i = 0; i < 400; i++) random.nextDouble() * 360 - 180,
      ];
      var checked = 0;
      for (var z = 0; z <= 22; z++) {
        // Each column's west edge, where a floor is most fragile.
        final edges = [
          for (var k = 0; k < 64; k++) -180 + k * 360 / (1 << z) % 360,
        ];
        for (final longitude in [...longitudes, ...edges]) {
          if (longitude < -180 || longitude > 180) continue;
          final now = tileColumn(longitude, z);
          final before = oldTileColumn(longitude, z);
          if (now != before) fail('column z$z $longitude: $now != $before');
          checked++;
        }
        for (final latitude in latitudes) {
          final now = tileRow(latitude, z);
          final before = oldTileRow(latitude, z);
          if (now != before) fail('row z$z $latitude: $now != $before');
          checked++;
        }
      }
      expect(checked, greaterThan(20000));
    });

    test('QA S04-12: at a whole zoom, mercatorX and mercatorY are the old '
        'unfloored values exactly', () {
      final random = math.Random(1313);
      for (var z = 0; z <= 22; z++) {
        final n = 1 << z;
        for (var i = 0; i < 200; i++) {
          final longitude = random.nextDouble() * 360 - 180;
          final latitude = random.nextDouble() * 170 - 85;
          expect(
            mercatorX(longitude, z.toDouble()),
            (longitude + 180) / 360 * n,
          );
          final phi = latitude * math.pi / 180;
          expect(
            mercatorY(latitude, z.toDouble()),
            (1 - math.log(math.tan(phi) + 1 / math.cos(phi)) / math.pi) / 2 * n,
          );
        }
      }
    });

    test('QA S04-12: propertyZoom is declared once in lib/, in '
        "overview.dart, and map_surface.dart's is the same constant", () {
      final declaration = RegExp(r'\bpropertyZoom\s*=');
      final found = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final source = withoutComments(entity.readAsStringSync());
        for (final _ in declaration.allMatches(source)) {
          found.add(entity.path.replaceAll(r'\', '/'));
        }
      }
      expect(found, ['lib/core/domain/map/overview.dart']);
      expect(identical(surface.propertyZoom, propertyZoom), isTrue);
      expect(surface.propertyZoom, 15.0);
    });
  });

  group('QA S04-12 AC1: placement probes', () {
    test('QA S04-12 AC1: the input is walked once, lazily given', () {
      var walked = 0;
      Iterable<OverviewPropertyInput> inputs() sync* {
        for (var i = 0; i < 3; i++) {
          walked++;
          yield OverviewPropertyInput(
            id: 'p$i',
            name: 'P $i',
            mapPoint: toGeoJson(PointGeometry(p(30 + i / 10, -98))),
          );
        }
      }

      final placement = placeOverviewProperties(inputs());
      expect(walked, 3);
      expect([for (final e in placement.placed) e.id], ['p0', 'p1', 'p2']);
    });

    test('QA S04-12 AC1: very long, empty and repeated names are kept as '
        'given, each property apart, in order', () {
      final long = 'Rancho ${'Grande ' * 60}del Norte';
      final point = toGeoJson(PointGeometry(p(30.5, -98.5)));
      final placement = placeOverviewProperties([
        OverviewPropertyInput(id: 'a', name: long, mapPoint: point),
        OverviewPropertyInput(id: 'b', name: '', mapPoint: point),
        OverviewPropertyInput(id: 'c', name: 'Twin', mapPoint: point),
        const OverviewPropertyInput(id: 'd', name: 'Twin'),
        OverviewPropertyInput(id: 'e', name: long),
      ]);
      expect(
        [for (final e in placement.placed) (e.id, e.name)],
        [('a', long), ('b', ''), ('c', 'Twin')],
      );
      expect(
        [for (final e in placement.notOnMap) (e.id, e.name, e.reason)],
        [
          ('d', 'Twin', NotOnMapReason.noPoint),
          ('e', long, NotOnMapReason.noPoint),
        ],
      );
    });

    test('QA S04-12 AC1: no properties give empty lists that can\'t be '
        'changed', () {
      final placement = placeOverviewProperties(const []);
      expect(placement.placed, isEmpty);
      expect(placement.notOnMap, isEmpty);
      expect(
        () => placement.placed.add(placed('x', p(30, -98))),
        throwsUnsupportedError,
      );
    });

    test('QA S04-12 AC1: an unreadable boundary with an unreadable placed '
        'point is "unreadable", with the point\'s reason; a boundary with '
        'no inner point falls through to the placed point', () {
      const badPoint = '{"type":"Point","coordinates":[-98.5]}';
      // Three points on one line: a ring with no area, so no inner point.
      const flat =
          '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
          '[-97.98,30],[-98,30]]]}';
      final good = toGeoJson(PointGeometry(p(30.5, -98.5)));
      final placement = placeOverviewProperties([
        const OverviewPropertyInput(
          id: 'u',
          name: 'U',
          boundary: '{"type":"Polygon","coordinates":"newer"}',
          mapPoint: badPoint,
        ),
        OverviewPropertyInput(
          id: 'f',
          name: 'F',
          boundary: flat,
          mapPoint: good,
        ),
      ]);
      final reading = propertyMapPoint(
        boundary: '{"type":"Polygon","coordinates":"newer"}',
        mapPoint: badPoint,
        addressPoint: null,
      );
      expect(placement.notOnMap.single.reason, NotOnMapReason.unreadable);
      expect(placement.notOnMap.single.detail, reading.reason);
      expect(placement.notOnMap.single.detail, isNotEmpty);
      expect(placement.placed.single.id, 'f');
      expect(placement.placed.single.source, MapPointSource.placed);
      expect(placement.placed.single.point, p(30.5, -98.5));
    });
  });

  group('QA S04-12 AC2: grouping probes', () {
    test('QA S04-12 AC2: exactly 96 dp apart in x does not join; just under '
        'does', () {
      // At zoom 1 the world is 512 dp: 67.5° of longitude is exactly 96 dp,
      // and the equator's y is exact.
      final a = p(0, 0);
      final b = p(0, 67.5);
      final pa = overviewWorldPosition(a, 1);
      final pb = overviewWorldPosition(b, 1);
      expect(pb.x - pa.x, 96.0);
      expect(pb.y - pa.y, 0.0);
      expect(
        groupOverviewMarkers([placed('a', a), placed('b', b)], 1),
        hasLength(2),
      );
      expect(
        groupOverviewMarkers([placed('a', a), placed('b', p(0, 67.49))], 1),
        hasLength(1),
      );
    });

    test('QA S04-12 AC2: just under 56 dp apart in y joins; just over does '
        'not', () {
      const z = 9.0;
      final a = p(30.2672, -97.7431);
      for (final (dy, count) in [
        (55.9, 1),
        (-55.9, 1),
        (56.1, 2),
        (-56.1, 2),
      ]) {
        final b = offset(a, 0, dy, z);
        expect(
          groupOverviewMarkers([placed('a', a), placed('b', b)], z),
          hasLength(count),
          reason: '$dy',
        );
      }
    });

    test("QA S04-12 AC2: nearness is to a marker's anchor, not to its other "
        'members; the members are the anchor and then list order', () {
      const z = 8.0;
      final a = p(30.2672, -97.7431);
      final b = offset(a, 0, 40, z); // joins A
      final c = offset(a, 0, 80, z); // 40 dp from B, 80 from A
      final d = offset(a, -30, 10, z); // joins A
      final markers = groupOverviewMarkers([
        placed('A', a),
        placed('B', b),
        placed('C', c),
        placed('D', d),
      ], z);
      expect(
        [for (final m in markers) m.memberIds],
        [
          ['A', 'B', 'D'],
          ['C'],
        ],
      );
      expect(markers[1].anchor.id, 'C');
      expect(markers[1].point, c);
    });

    test('QA S04-12 AC2: at zoom 0 all of Texas is one marker, and the '
        'same list reversed gives other markers that still hold AC3', () {
      final random = math.Random(5);
      final list = [
        for (var i = 0; i < 80; i++)
          placed(
            'p$i',
            p(26 + random.nextDouble() * 10, -106 + random.nextDouble() * 12),
          ),
      ];
      expect(groupOverviewMarkers(list, 0), hasLength(1));
      final reversed = list.reversed.toList();
      for (final z in [5.0, 6.5, 8.0]) {
        expectSound(reversed, z, 'reversed at $z');
        expect(
          groupOverviewMarkers(reversed, z).first.anchor.id,
          reversed.first.id,
        );
      }
    });
  });

  group('QA S04-12 AC3: no overlap, more sets and zooms', () {
    test('QA S04-12 AC3: other seeds, clustered sets and every half level '
        'from 4.5 to 12: no two boxes overlap, centered or as drawn (disc '
        'on the point, label below), and each property is in one marker', () {
      final cities = [
        p(30.2672, -97.7431),
        p(29.4241, -98.4936),
        p(32.7767, -96.7970),
        p(35.2220, -101.8313),
        p(31.7619, -106.4850),
      ];
      for (final seed in [1, 2, 3]) {
        final random = math.Random(seed);
        final spread = [
          for (var i = 0; i < 200; i++)
            placed(
              's$i',
              p(
                texasBounds.southWest.latitude + random.nextDouble() * 10.8,
                texasBounds.southWest.longitude + random.nextDouble() * 13.2,
              ),
            ),
        ];
        // Clusters: within about 20 km of a city, some at one point.
        final clustered = [
          for (var i = 0; i < 200; i++)
            placed(
              'c$i',
              i % 10 == 0
                  ? cities[i % cities.length]
                  : p(
                      cities[i % cities.length].latitude +
                          (random.nextDouble() - 0.5) * 0.4,
                      cities[i % cities.length].longitude +
                          (random.nextDouble() - 0.5) * 0.4,
                    ),
            ),
        ];
        for (var z = 4.5; z <= 12; z += 0.5) {
          expectSound(spread, z, 'seed $seed spread z$z');
          expectSound(clustered, z, 'seed $seed clustered z$z');
        }
      }
    });
  });

  group('QA S04-12 AC4: overviewStart probes', () {
    test('QA S04-12 AC4: one point on texasBounds\' corner, or in the box '
        'but outside Texas, is the fit of texasBounds', () {
      expect(overviewStart([texasBounds.northEast]), OverviewFit(texasBounds));
      // Santa Fe, New Mexico, is inside the box.
      expect(overviewStart([p(35.6870, -105.9378)]), OverviewFit(texasBounds));
    });

    test('QA S04-12 AC4: one point south of Texas (Monterrey) stretches '
        'the box south only', () {
      final monterrey = p(25.6866, -100.3161);
      final start = overviewStart([monterrey]) as OverviewFit;
      expect(
        start.bounds,
        GeoBounds(
          southWest: p(25.6866, texasBounds.southWest.longitude),
          northEast: texasBounds.northEast,
        ),
      );
      expect(start.padding, overviewFitPadding);
      expect(start.maxZoom, propertyZoom);
    });

    test('QA S04-12 AC4: two or more points outside Texas fit their own '
        'bounds, not Texas', () {
      final ponca = p(36.7065, -97.0856);
      final lafayette = p(30.2241, -92.0198);
      expect(
        overviewStart([ponca, lafayette]),
        OverviewFit(GeoBounds.around([ponca, lafayette])),
      );
    });

    test('QA S04-12 AC4: points one microdegree apart are a capped fit; '
        'points that round to one microdegree are one point', () {
      final a = p(30.267200, -97.743100);
      final b = p(30.267201, -97.743100);
      final start = overviewStart([a, b]);
      expect(start, OverviewFit(GeoBounds.around([a, b])));
      expect((start as OverviewFit).maxZoom, 15);
      final c = p(30.2672000004, -97.7431);
      expect(overviewStart([a, c]), OverviewCenter(a, propertyZoom));
    });

    test('QA S04-12 AC4: the points are read once, lazily given', () {
      var walked = 0;
      Iterable<GeoPoint> points() sync* {
        for (final point in [p(30, -98), p(31, -99)]) {
          walked++;
          yield point;
        }
      }

      expect(overviewStart(points()), isA<OverviewFit>());
      expect(walked, 2);
    });

    // Changed on 2026-12-05 (S04-17 AC8, O45, D32): the outline and the
    // county lines now come from the Census Bureau's cut-out, and the two
    // Natural Earth files it replaced are gone from docs/design/data/. The
    // test reads the Census file, which must be there: no skip.
    test('QA S04-12 AC4 (reading 4): texasBounds holds every point of the '
        'outline data in docs/design/data/: the Census Bureau cut-out\'s '
        'lines and label points', () {
      final file = File('../docs/design/data/texas-counties-census-500k.json');
      expect(file.existsSync(), isTrue, reason: file.path);
      var points = 0;
      void walk(Object? node) {
        if (node is List && node.length == 2 && node.every((v) => v is num)) {
          final point = p(
            (node[1] as num).toDouble(),
            (node[0] as num).toDouble(),
          );
          expect(texasBounds.contains(point), isTrue, reason: '$point');
          points++;
        } else if (node is List) {
          node.forEach(walk);
        } else if (node is Map) {
          // Every [longitude, latitude] pair: the lines' points and the
          // counties' label points.
          node.values.forEach(walk);
        }
      }

      walk(jsonDecode(file.readAsStringSync()));
      // 19,231 points on the lines and 254 label points.
      expect(points, 19231 + 254);
    });
  });
}
