// S03-7 AC4 and AC17 (history on a feature's shape): MapFeatureRepository.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'data_test_helpers.dart';

final _point = PointGeometry(GeoPoint(30.751024, -98.675413));
final _line = LineGeometry([
  GeoPoint(30.75, -98.68),
  GeoPoint(30.76, -98.67),
  GeoPoint(30.77, -98.69),
]);
final _square = AreaGeometry([
  AreaPart([
    GeoPoint(30.00, -98.00),
    GeoPoint(30.00, -97.99),
    GeoPoint(30.01, -97.99),
    GeoPoint(30.01, -98.00),
  ]),
]);
final _bowTie = AreaGeometry([
  AreaPart([
    GeoPoint(30.00, -98.00),
    GeoPoint(30.01, -97.99),
    GeoPoint(30.01, -98.00),
    GeoPoint(30.00, -97.99),
  ]),
]);

Matcher _argumentError([String? message]) => throwsA(
  isA<ArgumentError>().having(
    (e) => '${e.message}',
    'message',
    message == null ? anything : contains(message),
  ),
);

void main() {
  late TestData data;
  late MapFeatureRepository features;
  late String propertyId;

  setUp(() async {
    data = TestData();
    features = MapFeatureRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    );
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  MapFeatureFields fields({
    MapFeatureType type = MapFeatureType.feeder,
    Geometry? shape,
    String? geometry,
    String name = 'Feeder 1',
    String? notes,
    Activity? activity = Activity.supplementalFood,
    String? practiceKey,
  }) => MapFeatureFields(
    type: type,
    geometry: geometry ?? toGeoJson(shape ?? _point),
    name: name,
    notes: notes,
    activity: activity,
    practiceKey: practiceKey,
  );

  Future<String> rawGeometry(String id) async => (await data.db
          .customSelect(
            'SELECT geometry FROM map_features WHERE id = ?',
            variables: [Variable<String>(id)],
          )
          .getSingle())
      .read<String>('geometry');

  Future<void> rawFeature(String id, String type, String geometry) =>
      data.db.customStatement(
        'INSERT INTO map_features (id, created_at, created_by, updated_at, '
        'updated_by, property_id, type, geometry, name) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          '2026-03-14T10:00:00.000Z',
          'other-user',
          '2026-03-14T10:00:00.000Z',
          'other-user',
          propertyId,
          type,
          geometry,
          'From elsewhere $id',
        ],
      );

  group('S03-7 AC4: add, update and softDelete stamp the common columns', () {
    test('S03-7 AC4: add stamps created_* and updated_* and stores the '
        'fields', () async {
      final added = await features.add(
        propertyId,
        fields(notes: 'By the gate', practiceKey: 'pk-1'),
      );
      expect(added.id, isUuidV4);
      expect(added.row.createdAt, data.stamps.stamp.at);
      expect(added.row.createdBy, 'user-1');
      expect(added.row.updatedAt, data.stamps.stamp.at);
      expect(added.row.updatedBy, 'user-1');
      expect(added.row.type, 'feeder');
      expect(added.info.type, MapFeatureType.feeder);
      expect(added.info.geometry, _point);
      expect(added.info.notes, 'By the gate');
      expect(added.info.activity, Activity.supplementalFood);
      expect(added.info.practiceKey, 'pk-1');
    });

    test('S03-7 AC4: update stamps updated_* only; softDelete sets '
        'deleted_at and stamps', () async {
      final added = await features.add(propertyId, fields());
      data.stamps
        ..advance(const Duration(hours: 1))
        ..user = 'user-2';
      final updated = await features.update(
        added.id,
        fields(name: 'Feeder 7', shape: null, geometry: null),
      );
      expect(updated.row.name, 'Feeder 7');
      expect(updated.row.createdAt, added.row.createdAt);
      expect(updated.row.createdBy, 'user-1');
      expect(updated.row.updatedAt, data.stamps.stamp.at);
      expect(updated.row.updatedBy, 'user-2');

      data.stamps.advance(const Duration(hours: 1));
      await features.softDelete(added.id);
      final deleted = (await features.getFeature(added.id))!;
      expect(deleted.deletedAt, data.stamps.stamp.at);
      expect(deleted.row.updatedAt, data.stamps.stamp.at);
    });

    test('S03-7 AC4: an update that changes nothing writes nothing', () async {
      final added = await features.add(propertyId, fields());
      data.stamps.advance(const Duration(hours: 1));
      final same = await features.update(added.id, fields());
      expect(same.row.updatedAt, added.row.updatedAt);
    });
  });

  group('S03-7 AC4: shapes are written in the canonical text and checked', () {
    test('S03-7 AC4: add and update write the canonical text, from '
        'non-canonical input', () async {
      const loose =
          '{ "coordinates": [ -98.6754131, 30.7510244, 300 ], '
          '"type": "Point", "bbox": [0, 0, 0, 0] }';
      final added = await features.add(propertyId, fields(geometry: loose));
      expect(
        await rawGeometry(added.id),
        '{"type":"Point","coordinates":[-98.675413,30.751024]}',
      );
      // Clockwise, 9 decimals, no closing position.
      const clockwise =
          '{"type":"Polygon","coordinates":[[[-98.000000001,30],'
          '[-98,30.01],[-97.99,30.01],[-97.99,30]]]}';
      final area = await features.add(
        propertyId,
        fields(
          type: MapFeatureType.foodPlot,
          geometry: clockwise,
          name: 'Plot 1',
        ),
      );
      expect(await rawGeometry(area.id), toGeoJson(_square));
      await features.update(
        area.id,
        fields(
          type: MapFeatureType.foodPlot,
          geometry: clockwise.replaceAll('30.01', '30.02'),
          name: 'Plot 1',
        ),
      );
      expect(
        await rawGeometry(area.id),
        toGeoJson(geometryFromGeoJson(clockwise.replaceAll('30.01', '30.02'))),
      );
    });

    test("S03-7 AC4: a shape that can't be read, a kind that doesn't match "
        'the type, or a line or area that fails S03-6 AC3 or AC4 throws an '
        'ArgumentError before writing', () async {
      for (final bad in [
        fields(geometry: 'not json'),
        fields(geometry: '{"type":"GeometryCollection","geometries":[]}'),
        fields(geometry: '[30.751024,-98.675413]'),
        // A feeder (point type) with an area.
        fields(shape: _square),
        // A line of one point once repeats are dropped.
        fields(
          type: MapFeatureType.fence,
          geometry:
              '{"type":"LineString","coordinates":[[-98,30],[-98,30]]}',
          activity: null,
        ),
        // An area whose edges cross.
        fields(type: MapFeatureType.foodPlot, shape: _bowTie),
      ]) {
        await expectLater(features.add(propertyId, bad), _argumentError());
      }
      expect(await data.rawCount('map_features'), 0);
    });

    test('S03-7 AC4: the field checks run below the form (D11)', () async {
      await expectLater(
        features.add(propertyId, fields(name: '  ')),
        _argumentError(enterNameMessage),
      );
      await expectLater(
        features.add(propertyId, fields(activity: null, practiceKey: 'pk-1')),
        _argumentError(practiceNeedsActivityMessage),
      );
      await expectLater(
        features.add(propertyId, fields(name: 'x' * 101)),
        _argumentError(),
      );
      expect(await data.rawCount('map_features'), 0);
      // No activity is valid (O10).
      await features.add(
        propertyId,
        fields(type: MapFeatureType.gate, activity: null, name: 'Gate 1'),
      );
    });

    test('S03-7 AC4: update throws when the kind would change, and when the '
        'new shape fails its rules', () async {
      final line = await features.add(
        propertyId,
        fields(
          type: MapFeatureType.fence,
          shape: _line,
          activity: null,
          name: 'Fence 1',
        ),
      );
      await expectLater(
        features.update(
          line.id,
          fields(
            type: MapFeatureType.fence,
            shape: _square,
            activity: null,
            name: 'Fence 1',
          ),
        ),
        _argumentError('kind never changes'),
      );
      await expectLater(
        features.update(
          line.id,
          fields(
            type: MapFeatureType.foodPlot,
            shape: _square,
            activity: null,
            name: 'Fence 1',
          ),
        ),
        _argumentError(),
      );
      // A type of another kind with the shape kept.
      await expectLater(
        features.update(
          line.id,
          const MapFeatureFields(type: MapFeatureType.feeder, name: 'Fence 1'),
        ),
        _argumentError(),
      );
      final area = await features.add(
        propertyId,
        fields(type: MapFeatureType.foodPlot, shape: _square, name: 'Plot'),
      );
      await expectLater(
        features.update(
          area.id,
          fields(type: MapFeatureType.foodPlot, shape: _bowTie, name: 'Plot'),
        ),
        _argumentError(areaEdgesCrossMessage),
      );
      expect(await rawGeometry(line.id), toGeoJson(_line));
      expect(await rawGeometry(area.id), toGeoJson(_square));
    });
  });

  group('S03-7 AC4: reading', () {
    test("S03-7 AC4: watchForProperty returns the property's live features, "
        'oldest created_at first', () async {
      final first = await features.add(propertyId, fields(name: 'A'));
      data.stamps.advance(const Duration(minutes: 1));
      final second = await features.add(propertyId, fields(name: 'B'));
      data.stamps.advance(const Duration(minutes: 1));
      final third = await features.add(propertyId, fields(name: 'C'));
      await features.softDelete(second.id);
      final other = await data.property('Other Ranch');
      await features.add(other.id, fields(name: 'Elsewhere'));

      final listed = await features.watchForProperty(propertyId).first;
      expect([for (final f in listed) f.id], [first.id, third.id]);
    });

    test('S03-7 AC4: getFeature also returns a deleted feature, with its '
        'deletedAt', () async {
      final added = await features.add(propertyId, fields());
      expect((await features.getFeature(added.id))!.deletedAt, isNull);
      await features.softDelete(added.id);
      final deleted = await features.getFeature(added.id);
      expect(deleted, isNotNull);
      expect(deleted!.deletedAt, data.stamps.stamp.at);
      expect(deleted.info.name, 'Feeder 1');
      expect(await features.getFeature('no-such-id'), isNull);
    });

    test('S03-7 AC4: rows written by SQL with an unknown type, a '
        "GeometryCollection, or text that isn't GeoJSON are all returned: the "
        "first as its kind's other type, the others with no shape and a "
        'reason (D16)', () async {
      await rawFeature(
        'f-pond',
        'pond',
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
            '[-97.99,30.01],[-98,30.01],[-98,30]]]}',
      );
      await rawFeature(
        'f-collection',
        'feeder',
        '{"type":"GeometryCollection","geometries":[]}',
      );
      await rawFeature('f-text', 'gate', '{"hello":"world"}');

      final listed = {
        for (final f in await features.watchForProperty(propertyId).first)
          f.id: f.info,
      };
      expect(listed.keys, {'f-pond', 'f-collection', 'f-text'});
      expect(listed['f-pond']!.type, MapFeatureType.otherArea);
      expect(listed['f-pond']!.geometry, isA<AreaGeometry>());
      expect(listed['f-pond']!.unreadableReason, isNull);
      for (final id in ['f-collection', 'f-text']) {
        expect(listed[id]!.geometry, isNull, reason: id);
        expect(listed[id]!.unreadableReason, isNotNull, reason: id);
      }
      expect(listed['f-collection']!.type, MapFeatureType.feeder);
      expect(listed['f-text']!.type, MapFeatureType.gate);
    });

    test('S03-7 AC4: updating another field of such a row leaves its geometry '
        'text, and an unknown type, as they were', () async {
      const collection = '{"type":"GeometryCollection","geometries":[]}';
      const pond =
          '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
          '[-97.99,30.01],[-98,30.01],[-98,30]],[[-97.996,30.004],'
          '[-97.996,30.006],[-97.994,30.006],[-97.994,30.004],'
          '[-97.996,30.004]]],"bbox":[1,2,3,4]}';
      await rawFeature('f-collection', 'feeder', collection);
      await rawFeature('f-pond', 'pond', pond);

      await features.update(
        'f-collection',
        const MapFeatureFields(type: MapFeatureType.feeder, name: 'Renamed'),
      );
      await features.update(
        'f-pond',
        const MapFeatureFields(
          type: MapFeatureType.otherArea,
          name: 'The pond',
          notes: 'Spring fed',
        ),
      );
      expect(await rawGeometry('f-collection'), collection);
      expect(await rawGeometry('f-pond'), pond);
      final pondRow = (await features.getFeature('f-pond'))!.row;
      expect(pondRow.type, 'pond');
      expect(pondRow.name, 'The pond');
      expect(pondRow.notes, 'Spring fed');
      expect(pondRow.updatedBy, 'user-1');
      expect(
        (await features.getFeature('f-collection'))!.row.name,
        'Renamed',
      );
    });
  });

  group('S03-7 AC17: history on a feature\'s shape only', () {
    test('S03-7 AC17: an update that changes the shape writes one changes '
        'row with the earlier text; one that changes only the name writes '
        'none', () async {
      final recorder = ChangeRecorder(data.db);
      final area = await features.add(
        propertyId,
        fields(type: MapFeatureType.foodPlot, shape: _square, name: 'Plot'),
      );
      expect(await recorder.changesFor('map_features', area.id), isEmpty);

      await features.update(
        area.id,
        fields(type: MapFeatureType.foodPlot, shape: _square, name: 'Plot 2'),
      );
      expect(await recorder.changesFor('map_features', area.id), isEmpty);

      final bigger = AreaGeometry([
        AreaPart([
          GeoPoint(30.00, -98.00),
          GeoPoint(30.00, -97.98),
          GeoPoint(30.02, -97.98),
          GeoPoint(30.02, -98.00),
        ]),
      ]);
      data.stamps.advance(const Duration(minutes: 5));
      // One save of a drawing (with a new name too) is one change.
      await features.update(
        area.id,
        fields(
          type: MapFeatureType.foodPlot,
          shape: bigger,
          name: 'Plot 3',
          notes: 'Redrawn',
        ),
      );
      final changes = await recorder.changesFor('map_features', area.id);
      expect(changes, hasLength(1));
      final change = changes.single;
      expect(change.field, 'geometry');
      expect(change.oldValue, changeValue(toGeoJson(_square)));
      expect(change.newValue, changeValue(toGeoJson(bigger)));
      expect(change.propertyId, propertyId);
      expect(change.createdAt, data.stamps.stamp.at);
    });
  });
}
