// QA round 13: S04-12 AC5 and AC6 probes. A selected single marker in the
// middle moves to the end and the rest keep their order; long names are
// the label as given; a group's anchor is its name and approximate;
// reference lines are copied, not shared with the caller's lists; a
// scene built from the placement end to end.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

final _austin = p(30.2672, -97.7431);
final _houston = p(29.7604, -95.3698);
final _elPaso = p(31.7619, -106.4850);
final _amarillo = p(35.2220, -101.8313);

PlacedProperty placed(
  String id,
  String name,
  GeoPoint point, {
  MapPointSource source = MapPointSource.placed,
}) => PlacedProperty(id: id, name: name, point: point, source: source);

void main() {
  group('QA S04-12 AC5: buildOverviewScene probes', () {
    test('QA S04-12 AC5: a selected single marker in the middle is drawn '
        'last and the others keep their order', () {
      final markers = groupOverviewMarkers([
        placed('a', 'A', _austin),
        placed('h', 'H', _houston),
        placed('e', 'E', _elPaso),
        placed('m', 'M', _amarillo),
      ], 7);
      expect(markers, hasLength(4));
      final scene = buildOverviewScene(markers, selection: 'h');
      expect(
        [for (final s in scene.properties) s.propertyId],
        ['a', 'e', 'm', 'h'],
      );
      expect(
        [for (final s in scene.properties) s.selected],
        [false, false, false, true],
      );
      expect(scene.properties.last.label, 'H');
    });

    test('QA S04-12 AC5: a very long name is the label as given (the '
        'renderer shortens it); two at one point say "2 properties"', () {
      final long = 'Rancho ${'Grande ' * 40}del Norte';
      final single = buildOverviewScene(
        groupOverviewMarkers([placed('a', long, _austin)], 10),
      );
      expect(single.properties.single.label, long);
      expect(single.properties.single.name, long);
      final pair = buildOverviewScene(
        groupOverviewMarkers([
          placed('a', long, _austin),
          placed('b', 'B', _austin),
        ], 18),
      );
      expect(pair.properties.single.label, '2 properties');
      expect(pair.properties.single.name, long);
      expect(pair.properties.single.memberIds, ['a', 'b']);
    });

    test("QA S04-12 AC5: a group's approximate and point are its anchor's, "
        'whatever the other members are', () {
      final scene = buildOverviewScene(
        groupOverviewMarkers([
          placed('a', 'A', _austin, source: MapPointSource.address),
          placed('b', 'B', _austin, source: MapPointSource.boundary),
        ], 5),
      );
      expect(scene.properties.single.approximate, isTrue);
      expect(scene.properties.single.point, _austin);
      final other = buildOverviewScene(
        groupOverviewMarkers([
          placed('b', 'B', _austin, source: MapPointSource.boundary),
          placed('a', 'A', _austin, source: MapPointSource.address),
        ], 5),
      );
      expect(other.properties.single.approximate, isFalse);
      expect(other.properties.single.propertyId, 'b');
    });

    test('QA S04-12 AC5: from stored texts to the scene, end to end: the '
        'not-placed property is in no marker', () {
      final placement = placeOverviewProperties([
        OverviewPropertyInput(
          id: 'a',
          name: 'Pecan Creek',
          mapPoint: toGeoJson(PointGeometry(_austin)),
        ),
        const OverviewPropertyInput(id: 'n', name: 'Nowhere'),
        OverviewPropertyInput(
          id: 'e',
          name: 'Mesa',
          addressPoint: toGeoJson(PointGeometry(_elPaso)),
        ),
      ]);
      final scene = buildOverviewScene(
        groupOverviewMarkers(placement.placed, 6),
        selection: 'n',
      );
      expect([for (final s in scene.properties) s.propertyId], ['a', 'e']);
      expect(
        [for (final s in scene.properties) s.label],
        ['Pecan Creek', 'Mesa'],
      );
      expect(scene.properties.where((s) => s.selected), isEmpty);
      expect(scene.properties.last.approximate, isTrue);
    });
  });

  group('QA S04-12 AC6: reference lines are copied', () {
    test("QA S04-12 AC6: changing the caller's lists afterwards changes "
        'neither the line nor the scene', () {
      final ring = [p(26, -106), p(36, -106), p(36, -94), p(26, -106)];
      final rings = [ring];
      final line = SceneReferenceLine(id: 'texas', rings: rings);
      final lines = [line];
      final scene = MapScene(reference: lines);
      ring.add(_austin);
      rings.add([_austin, _houston]);
      lines.add(SceneReferenceLine(id: 'other', rings: const []));
      expect(line.rings, hasLength(1));
      expect(line.rings.single, hasLength(4));
      expect(scene.reference, [line]);
      final overview = buildOverviewScene(const [], reference: lines);
      lines.clear();
      expect(overview.reference, hasLength(2));
    });

    test('QA S04-12 AC6: a SceneProperty built as v0.3.1 built it equals '
        'one given its own id as memberIds, both ways, with one hash', () {
      final plain = SceneProperty(
        propertyId: 'x',
        name: 'X',
        point: _austin,
        approximate: true,
      );
      final explicit = SceneProperty(
        propertyId: 'x',
        name: 'X',
        point: _austin,
        approximate: true,
        memberIds: const ['x'],
        label: null,
        selected: false,
      );
      expect(plain == explicit, isTrue);
      expect(explicit == plain, isTrue);
      expect(plain.hashCode, explicit.hashCode);
      expect(plain.toString(), 'SceneProperty(x, $_austin, approximate: true)');
    });
  });
}
