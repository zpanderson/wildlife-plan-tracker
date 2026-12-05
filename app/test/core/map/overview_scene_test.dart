// S04-12 AC5 and AC6: the overview's scene (MAP-14, D29; overview design
// 4.2), and the scene's new fields leaving a property's own map as v0.3.1
// built it.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

final _austin = p(30.2672, -97.7431);
final _elPaso = p(31.7619, -106.4850);

PlacedProperty placed(
  String id,
  String name,
  GeoPoint point, {
  MapPointSource source = MapPointSource.placed,
}) => PlacedProperty(id: id, name: name, point: point, source: source);

/// Three properties at Austin, one at El Paso, as markers: [a, b, c], [d].
List<OverviewMarker> markers() => groupOverviewMarkers([
  placed('a', 'Pecan Creek', _austin),
  placed('b', 'Bar W', _austin),
  placed('c', 'Oak Hollow', _austin, source: MapPointSource.boundary),
  placed('d', 'Mesa Ranch', _elPaso, source: MapPointSource.address),
], 5);

final _outline = SceneReferenceLine(
  id: 'texas',
  rings: [
    [p(26, -106), p(36, -106), p(36, -94), p(26, -94), p(26, -106)],
  ],
);

final _rectangle = AreaGeometry.ring([
  p(30.00, -98.00),
  p(30.00, -97.99),
  p(30.01, -97.99),
  p(30.01, -98.00),
]);

final _feeder = MapFeatureInfo(
  id: 'feeder',
  type: MapFeatureType.feeder,
  name: 'Feeder',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(p(30.005, -97.995)),
);

final _marker = SceneProperty(
  propertyId: 'prop',
  name: 'Pecan Creek',
  point: p(30.75102, -98.67541),
  approximate: false,
);

/// A property's own map as v0.3.1 builds it, with a marker and a point.
MapScene propertyScene({List<SceneReferenceLine> reference = const []}) {
  final built = buildMapScene(
    [_feeder],
    _rectangle,
    MapFilter.none(),
    null,
    properties: [_marker],
    choices: SymbolChoices.none,
  );
  return reference.isEmpty
      ? built
      : MapScene(
          reference: reference,
          boundary: built.boundary,
          areas: built.areas,
          lines: built.lines,
          properties: built.properties,
          points: built.points,
        );
}

void main() {
  group('S04-12 AC5: buildOverviewScene', () {
    test('S04-12 AC5: one SceneProperty per marker, with the anchor\'s id, '
        "every member's id (the anchor first) and its label: the name for "
        'one, "3 properties" for several', () {
      final scene = buildOverviewScene(markers());
      expect(scene.properties, hasLength(2));
      final group = scene.properties[0];
      expect(group.propertyId, 'a');
      expect(group.memberIds, ['a', 'b', 'c']);
      expect(group.label, '3 properties');
      expect(group.point, _austin);
      expect(group.selected, isFalse);
      final single = scene.properties[1];
      expect(single.propertyId, 'd');
      expect(single.memberIds, ['d']);
      expect(single.label, 'Mesa Ranch');
      expect(single.name, 'Mesa Ranch');
      expect(single.point, _elPaso);
      // The address's point is approximate, as on a property's own map.
      expect(single.approximate, isTrue);
      expect(group.approximate, isFalse);
    });

    test('S04-12 AC5: a group of 2 and one of 50 say "2 properties" and '
        '"50 properties"', () {
      for (final count in [2, 50]) {
        final scene = buildOverviewScene(
          groupOverviewMarkers([
            for (var i = 0; i < count; i++) placed('p$i', 'P $i', _austin),
          ], 5),
        );
        expect(scene.properties.single.label, '$count properties');
        expect(scene.properties.single.memberIds, hasLength(count));
      }
      expect(propertyCountLabel(3), '3 properties');
    });

    test('S04-12 AC5: the marker whose members include the selected id is '
        'selected and drawn last', () {
      // "b" is a member of the first marker, not its anchor.
      final scene = buildOverviewScene(markers(), selection: 'b');
      expect([for (final s in scene.properties) s.propertyId], ['d', 'a']);
      expect(scene.properties.last.selected, isTrue);
      expect(scene.properties.last.memberIds, ['a', 'b', 'c']);
      expect(scene.properties.first.selected, isFalse);
      // The anchor's id selects it too, and the last marker stays last.
      final byAnchor = buildOverviewScene(markers(), selection: 'd');
      expect([for (final s in byAnchor.properties) s.propertyId], ['a', 'd']);
      expect([for (final s in byAnchor.properties) s.selected], [false, true]);
    });

    test('S04-12 AC5: with no selection, or an id in no marker, none is '
        'selected and the order is kept', () {
      for (final selection in [null, 'gone']) {
        final scene = buildOverviewScene(markers(), selection: selection);
        expect([for (final s in scene.properties) s.propertyId], ['a', 'd']);
        expect(
          scene.properties.where((s) => s.selected),
          isEmpty,
          reason: '$selection',
        );
      }
    });

    test('S04-12 AC5: the reference lines are in reference', () {
      final scene = buildOverviewScene(markers(), reference: [_outline]);
      expect(scene.reference, [_outline]);
      expect(scene.reference.single.id, 'texas');
      expect(scene.reference.single.rings.single, hasLength(5));
      expect(buildOverviewScene(markers()).reference, isEmpty);
    });

    test('S04-12 AC5: no boundary, feature, point, sketch or position', () {
      final scene = buildOverviewScene(
        markers(),
        selection: 'a',
        reference: [_outline],
      );
      expect(scene.boundary, isEmpty);
      expect(scene.areas, isEmpty);
      expect(scene.lines, isEmpty);
      expect(scene.points, isEmpty);
      expect(scene.handles, isEmpty);
      expect(scene.sketch, isNull);
      expect(scene.myLocation, isNull);
      expect(scene.featureIds, isEmpty);
    });

    test('S04-12 AC5: no markers give an empty scene but for the reference '
        'lines', () {
      final scene = buildOverviewScene(const [], reference: [_outline]);
      expect(scene.properties, isEmpty);
      expect(scene.reference, [_outline]);
    });

    test("S04-12 AC5: the scene's lists can't be changed", () {
      final scene = buildOverviewScene(markers(), reference: [_outline]);
      expect(() => scene.reference.add(_outline), throwsUnsupportedError);
      expect(
        () => scene.properties.first.memberIds.add('x'),
        throwsUnsupportedError,
      );
      expect(
        () => scene.reference.first.rings.first.add(_austin),
        throwsUnsupportedError,
      );
    });
  });

  group("S04-12 AC6: a property's own map is unchanged", () {
    test("S04-12 AC6: SceneProperty's new fields default to the one "
        'propertyId, no label and not selected', () {
      expect(_marker.memberIds, ['prop']);
      expect(_marker.label, isNull);
      expect(_marker.selected, isFalse);
      expect(
        _marker,
        SceneProperty(
          propertyId: 'prop',
          name: 'Pecan Creek',
          point: p(30.75102, -98.67541),
          approximate: false,
          memberIds: const ['prop'],
          selected: false,
        ),
      );
      expect(
        _marker.hashCode,
        SceneProperty(
          propertyId: 'prop',
          name: 'Pecan Creek',
          point: p(30.75102, -98.67541),
          approximate: false,
          memberIds: const ['prop'],
        ).hashCode,
      );
    });

    test('S04-12 AC6: the new fields count in equality', () {
      SceneProperty marker({
        List<String>? memberIds,
        String? label,
        bool selected = false,
      }) => SceneProperty(
        propertyId: 'prop',
        name: 'Pecan Creek',
        point: p(30.75102, -98.67541),
        approximate: false,
        memberIds: memberIds,
        label: label,
        selected: selected,
      );
      expect(marker(memberIds: ['prop', 'b']), isNot(_marker));
      expect(marker(label: 'Pecan Creek'), isNot(_marker));
      expect(marker(selected: true), isNot(_marker));
      expect(
        marker(memberIds: ['prop', 'b']),
        marker(memberIds: ['prop', 'b']),
      );
    });

    test("S04-12 AC6: MapScene.reference is empty by default, and a property's "
        'own map has none', () {
      expect(MapScene().reference, isEmpty);
      expect(MapScene.empty.reference, isEmpty);
      final scene = propertyScene();
      expect(scene.reference, isEmpty);
      expect(scene.boundary, hasLength(1));
      expect(scene.points.single.featureId, 'feeder');
      expect(scene.properties, [_marker]);
    });

    test('S04-12 AC6: every method that copies a scene keeps reference', () {
      final scene = propertyScene(reference: [_outline]);
      expect(scene.reference, [_outline]);
      final moving = scene.points.single;
      final copies = {
        'withMyLocation': scene.withMyLocation(_austin),
        'withMyLocation(null)': scene.withMyLocation(null),
        'hiding(featureId)': scene.hiding(featureId: 'feeder'),
        'hiding(withoutBoundary)': scene.hiding(withoutBoundary: true),
        'hiding()': scene.hiding(),
        'withSketch': scene.withSketch(
          SceneSketch(
            points: [_austin, _elPaso],
            closed: false,
            strokeColor: sketchStrokeColor,
            strokeWidth: 3,
          ),
          [SceneHandle(featureId: sketchId, index: 0, point: _austin)],
        ),
        'withSketch(null)': scene.withSketch(null, const []),
        'withMovingPoint': scene.withMovingPoint(moving),
      };
      for (final MapEntry(key: name, value: copy) in copies.entries) {
        expect(copy.reference, [_outline], reason: name);
      }
      // The copies that share lists share this one too.
      for (final name in [
        'withMyLocation',
        'hiding(featureId)',
        'hiding(withoutBoundary)',
        'withSketch',
      ]) {
        expect(
          identical(copies[name]!.reference, scene.reference),
          isTrue,
          reason: name,
        );
      }
      // A copy of an overview scene keeps it as well.
      final overview = buildOverviewScene(markers(), reference: [_outline]);
      expect(overview.withMyLocation(_austin).reference, [_outline]);
      expect(overview.withMyLocation(_austin).properties, overview.properties);
    });
  });
}
