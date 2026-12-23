// S03-7 AC4 and AC17 (history on a feature's shape): MapFeatureRepository.
// S05-1 AC4, AC6, AC8, AC9: its placements (D35, D36). S05-9: addPlaced's
// date refusals (S05-9's writes are in place_writes_test.dart).
// QA S05-1 (round 3): the derive and read order, reading 4, a failed delete.
// QA S05-2 (round 4): the pure reader's today is the derived shape.
import 'dart:math';

import 'package:drift/drift.dart' show OrderingTerm, Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/test_dates.dart';
import '../../support/write_refusal_matchers.dart';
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

  Future<String> rawGeometry(String id) async =>
      (await data.db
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
          geometry: '{"type":"LineString","coordinates":[[-98,30],[-98,30]]}',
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
      expect((await features.getFeature('f-collection'))!.row.name, 'Renamed');
    });
  });

  test('S13-2 (D16): a point of a type only a newer version knows, as v0.8.2 '
      'finds "batHouse", is on the map as "Other point" under its own name; '
      'renamed, it keeps its type, so the newer version still knows it; given '
      'another type, it has that one', () async {
    await rawFeature('f-new', 'windmill', toGeoJson(_point));
    final read = (await features.watchForProperty(propertyId).first).single;
    expect(read.info.type, MapFeatureType.otherPoint);
    expect(read.info.geometry, _point);
    expect(read.info.name, read.row.name);

    Future<String> savedAs(MapFeatureType type) async => (await features.update(
      'f-new',
      MapFeatureFields(type: type, name: 'By the creek'),
    )).row.type;
    expect(await savedAs(MapFeatureType.otherPoint), 'windmill');
    expect(await savedAs(MapFeatureType.batHouse), 'batHouse');
    expect(
      (await features.getFeature('f-new'))!.info.type,
      MapFeatureType.batHouse,
    );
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
      // S05-1 AC9 (2026-12-05): from schema 5 the shape's history is kept
      // on the feature's placement (M10); map_features.geometry is derived
      // (D36) and keeps none.
      expect(await recorder.changesFor('map_features', area.id), isEmpty);
      final changes = await recorder.changesFor(
        'map_feature_placements',
        firstPlacementId(area.id),
      );
      expect(changes, hasLength(1));
      final change = changes.single;
      expect(change.field, 'geometry');
      expect(change.oldValue, changeValue(toGeoJson(_square)));
      expect(change.newValue, changeValue(toGeoJson(bigger)));
      expect(change.propertyId, propertyId);
      expect(change.createdAt, data.stamps.stamp.at);
    });
  });

  group('S05-1: placements', () {
    final east = PointGeometry(GeoPoint(30.76, -98.66));
    final north = PointGeometry(GeoPoint(30.80, -98.67));

    /// Feature [featureId]'s placement rows, deleted ones included, as
    /// stored, by date ("from the beginning" first), created_at, id.
    Future<List<MapFeaturePlacement>> rows(String featureId) =>
        (data.db.select(data.db.mapFeaturePlacements)
              ..where((p) => p.mapFeatureId.equals(featureId))
              ..orderBy([
                (p) => OrderingTerm.asc(p.effectiveFrom),
                (p) => OrderingTerm.asc(p.createdAt),
                (p) => OrderingTerm.asc(p.id),
              ]))
            .get();

    /// A placement of [featureId] written through the write path (D5), as
    /// S05-9's writes will, and the derived column worked out again.
    Future<MapFeaturePlacement> place(
      String featureId, {
      String? from,
      Geometry? shape,
      String? text,
    }) async {
      final row = await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          propertyId: Value(propertyId),
          mapFeatureId: Value(featureId),
          effectiveFrom: Value(from),
          geometry: Value(text ?? (shape == null ? null : toGeoJson(shape))),
        ),
        data.stamps.stamp,
      );
      await features.deriveGeometry(featureId);
      return row;
    }

    group('S05-1 AC4: adding a feature', () {
      test(
        'S05-1 AC4: add writes the feature and its first placement, '
        'whose id is the UUID v5 of map_feature_placements and the feature '
        'id, from the beginning, with the shape; geometry is that shape',
        () async {
          final added = await features.add(propertyId, fields());
          final stored = await rows(added.id);
          expect(stored, hasLength(1));
          final first = stored.single;
          expect(first.id, firstPlacementId(added.id));
          expect(first.id, derivedId(['map_feature_placements', added.id]));
          expect(first.propertyId, propertyId);
          expect(first.effectiveFrom, isNull);
          expect(first.geometry, toGeoJson(_point));
          expect(first.createdAt, data.stamps.stamp.at);
          expect(first.createdBy, 'user-1');
          expect(first.deletedAt, isNull);
          expect(await rawGeometry(added.id), toGeoJson(_point));
          expect(added.placements.single.id, first.id);
          expect(added.placements.single.geometry, _point);
        },
      );

      test('S05-1 AC4: addPlaced with a first date and a "not there" date '
          'writes both in the same add: the first placement (derived id) '
          'from the first date, and a "not there" row (UUID v4) from the '
          'second; geometry keeps the last shape', () async {
        data.stamps.now = DateTime.utc(2026, 6, 1, 15);
        final added = await features.addPlaced(
          propertyId,
          fields(),
          since: DateTime.utc(2023, 1, 1),
          takenDown: DateTime.utc(2024, 6, 2),
        );
        final stored = await rows(added.id);
        expect(stored, hasLength(2));
        expect(stored[0].id, firstPlacementId(added.id));
        expect(stored[0].effectiveFrom, '2023-01-01');
        expect(stored[0].geometry, toGeoJson(_point));
        expect(stored[1].id, isUuidV4);
        expect(stored[1].effectiveFrom, '2024-06-02');
        expect(stored[1].geometry, isNull);
        expect(stored[1].propertyId, propertyId);
        expect(await rawGeometry(added.id), toGeoJson(_point));
        expect(added.placements.map((p) => p.id), [stored[0].id, stored[1].id]);
        expect(added.placements.last.isNotThere, isTrue);
        expect(added.placements.first.effectiveFrom, DateTime.utc(2023));
      });

      test('S05-1 AC4: the feature and its placements are one transaction: '
          'when the placement\'s write fails, no feature is stored', () async {
        final failing = MapFeatureRepository(
          data.db,
          clock: data.stamps.clock,
          currentUserId: data.stamps.currentUserId,
          changeSink: _FailOn('map_feature_placements'),
        );
        await expectLater(
          failing.add(propertyId, fields()),
          throwsA(isA<StateError>()),
        );
        expect(await data.db.select(data.db.mapFeatures).get(), isEmpty);
        expect(
          await data.db.select(data.db.mapFeaturePlacements).get(),
          isEmpty,
        );
      });

      // Changed on 2026-12-06 by S05-9 (D45, S05-21): the refusals are a
      // WriteRefused with the reason invalid, by S05-13's validations,
      // where S05-1's placeholder checks threw an ArgumentError. A year
      // before 0, which reached the CHECK as a SqliteException (QA round 3,
      // observation 18), is one of them.
      // Changed on 2026-12-07 by S05-28 AC2 (QA observation 41): "a date
      // after today" is the day after the clock's local date, as the app
      // reads today (D2), where it was Jun 2, 2026, which is today east of
      // UTC+9. The clock and the assertions are as they were.
      test('S05-1 AC4, S05-9 AC4: a date after today, a date with a time of '
          'day, a year before 0, or a "not there" date that isn\'t after the '
          'first refuses the add as invalid and writes nothing', () async {
        data.stamps.now = DateTime.utc(2026, 6, 1, 15);
        final tomorrow = localDateAfter(data.stamps.now, 1);
        for (final (since, takenDown) in [
          (tomorrow, null),
          (null, tomorrow),
          (DateTime.utc(2024, 1, 1, 12), null),
          (DateTime.utc(2024, 6, 1), DateTime.utc(2024, 6, 1)),
          (DateTime.utc(2024, 6, 1), DateTime.utc(2024, 5, 31)),
          (DateTime.utc(-1, 6, 1), null),
          (null, DateTime.utc(-1, 6, 1)),
          (DateTime.utc(10000), null),
        ]) {
          await expectLater(
            features.addPlaced(
              propertyId,
              fields(),
              since: since,
              takenDown: takenDown,
            ),
            throwsRefused(WriteRefusalReason.invalid),
            reason: '$since $takenDown',
          );
        }
        expect(await data.db.select(data.db.mapFeatures).get(), isEmpty);
        expect(
          await data.db.select(data.db.mapFeaturePlacements).get(),
          isEmpty,
        );
      });

      test('S05-9 AC4 (QA round 3, observation 18): a date is read by its '
          'own fields (D2): a local DateTime for today is today, not the '
          'future, in a time zone behind UTC as in UTC; year 0 is a date '
          'the stored pattern holds', () async {
        // 9 am in US Central time, 3 pm UTC: Jun 1 in both. CI runs this
        // file with TZ=America/Chicago too (S05-22), where the local
        // midnight below is 6 am UTC, after the UTC day began.
        data.stamps.now = DateTime.utc(2026, 6, 1, 15);
        final added = await features.addPlaced(
          propertyId,
          fields(),
          since: DateTime(2026, 6, 1),
        );
        expect(added.placements.single.effectiveFrom, DateTime.utc(2026, 6, 1));
        final down = await features.addPlaced(
          propertyId,
          fields(name: 'Feeder 2'),
          since: DateTime(2026, 5, 31),
          takenDown: DateTime(2026, 6, 1),
        );
        expect(down.placements.last.effectiveFrom, DateTime.utc(2026, 6, 1));
        final early = await features.addPlaced(
          propertyId,
          fields(name: 'Feeder 3'),
          since: DateTime.utc(0, 1, 1),
        );
        expect(early.placements.single.effectiveFrom, DateTime.utc(0));
      });
    });

    group('S05-1 AC4: map_features.geometry is the latest placement with a '
        'shape', () {
      test('S05-1 AC4: after each write to a placement, geometry is the '
          'shape of the latest live placement that has one: a later move '
          'counts, an earlier place added afterward doesn\'t, a "not there" '
          'row keeps the last shape, a deleted row is ignored', () async {
        final added = await features.add(propertyId, fields());
        final moved = await place(added.id, from: '2025-06-01', shape: east);
        expect(await rawGeometry(added.id), toGeoJson(east));

        await place(added.id, from: '2024-01-01', shape: north);
        expect(await rawGeometry(added.id), toGeoJson(east), reason: 'earlier');

        final gone = await place(added.id, from: '2026-01-10');
        expect(await rawGeometry(added.id), toGeoJson(east), reason: 'gone');

        await data.writer.softDelete(
          data.db.mapFeaturePlacements,
          moved.id,
          data.stamps.stamp,
        );
        await features.deriveGeometry(added.id);
        expect(await rawGeometry(added.id), toGeoJson(north));

        await data.writer.softDelete(
          data.db.mapFeaturePlacements,
          gone.id,
          data.stamps.stamp,
        );
        await features.deriveGeometry(added.id);
        expect(await rawGeometry(added.id), toGeoJson(north));
      });

      test('S05-1 AC4: two placements with one date: the one made later '
          'counts', () async {
        final added = await features.add(propertyId, fields());
        await place(added.id, from: '2025-06-01', shape: east);
        data.stamps.advance(const Duration(minutes: 1));
        await place(added.id, from: '2025-06-01', shape: north);
        expect(await rawGeometry(added.id), toGeoJson(north));
      });

      test('S05-1 AC4 (D7): the derived column is written through setDerived: '
          'the feature isn\'t stamped and no change is recorded for it; '
          'running it again changes nothing', () async {
        final recorder = ChangeRecorder(data.db);
        final added = await features.add(propertyId, fields());
        data.stamps.advance(const Duration(hours: 1));
        await place(added.id, from: '2025-06-01', shape: east);
        final row = (await features.getFeature(added.id))!.row;
        expect(row.geometry, toGeoJson(east));
        expect(row.updatedAt, added.row.updatedAt);
        expect(row.updatedBy, added.row.updatedBy);
        expect(await recorder.changesFor('map_features', added.id), isEmpty);
        await features.deriveGeometry(added.id);
        expect((await features.getFeature(added.id))!.row, row);
      });

      test('S05-1 AC4: with no live placement with a shape, geometry keeps '
          'the last shape it had (it is NOT NULL)', () async {
        final added = await features.add(propertyId, fields());
        await data.writer.softDelete(
          data.db.mapFeaturePlacements,
          firstPlacementId(added.id),
          data.stamps.stamp,
        );
        await features.deriveGeometry(added.id);
        expect(await rawGeometry(added.id), toGeoJson(_point));
      });

      test(
        'S05-1 AC4 (D16): a placement whose shape this version can\'t '
        'read is copied as stored, and the feature lists it undrawn',
        () async {
          const odd = '{"type":"Hexagon","coordinates":[1,2,3]}';
          final added = await features.add(propertyId, fields());
          await place(added.id, from: '2025-06-01', text: odd);
          expect(await rawGeometry(added.id), odd);
          final read = (await features.getFeature(added.id))!;
          expect(read.info.geometry, isNull);
          expect(read.info.unreadableReason, isNotNull);
          expect(read.placements.last.shapeText, odd);
        },
      );
    });

    group('S05-1 AC6: a deleted feature takes its placements with it', () {
      test('S05-1 AC6: softDelete gives each live placement the feature\'s '
          'deleted_at; one deleted before keeps its own', () async {
        data.stamps.now = DateTime.utc(2026, 6, 1, 15);
        final added = await features.addPlaced(
          propertyId,
          fields(),
          since: DateTime.utc(2023, 1, 1),
        );
        await place(added.id, from: '2024-03-01', shape: east);
        final removed = await place(added.id, from: '2025-03-01', shape: north);
        await data.writer.softDelete(
          data.db.mapFeaturePlacements,
          removed.id,
          data.stamps.stamp,
        );
        final removedAt = data.stamps.stamp.at;
        data.stamps.advance(const Duration(hours: 2));
        await features.softDelete(added.id);
        final feature = (await features.getFeature(added.id))!;
        expect(feature.deletedAt, data.stamps.stamp.at);
        final stored = await rows(added.id);
        expect(stored, hasLength(3));
        expect(
          {for (final row in stored) row.id: row.deletedAt},
          {
            firstPlacementId(added.id): feature.deletedAt,
            stored[1].id: feature.deletedAt,
            removed.id: removedAt,
          },
        );
        expect(feature.placements, isEmpty);
      });

      test('S05-1 AC6: deleting a deleted feature again changes none of its '
          'placements', () async {
        final added = await features.add(propertyId, fields());
        await features.softDelete(added.id);
        final before = await rows(added.id);
        data.stamps.advance(const Duration(hours: 1));
        await features.softDelete(added.id);
        expect(await rows(added.id), before);
      });
    });

    group('S05-1 AC8: reading never throws on a row', () {
      Future<void> rawPlacement(
        String id,
        String featureId, {
        String? from,
        String? shape,
        String createdAt = '2026-03-14T11:00:00.000Z',
        String? deletedAt,
      }) => data.db.customStatement(
        'INSERT INTO map_feature_placements (id, created_at, created_by, '
        'updated_at, updated_by, deleted_at, property_id, map_feature_id, '
        'effective_from, geometry) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          createdAt,
          'other-user',
          createdAt,
          'other-user',
          deletedAt,
          propertyId,
          featureId,
          from,
          shape,
        ],
      );

      test('S05-1 AC8: each feature comes with its live placements in date '
          'order; a deleted one is left out, an empty one ignored, an '
          'unreadable shape handed out as stored and a date that isn\'t a '
          'date kept as text; nothing throws', () async {
        const odd = '{"type":"Hexagon","coordinates":[1,2,3]}';
        final added = await features.add(propertyId, fields());
        await rawPlacement('p-odd', added.id, from: '2025-02-30', shape: odd);
        await rawPlacement('p-later', added.id, from: '2025-06-01');
        await rawPlacement('p-empty', added.id);
        await rawPlacement(
          'p-deleted',
          added.id,
          from: '2024-01-01',
          shape: toGeoJson(east),
          deletedAt: '2026-03-14T12:00:00.000Z',
        );
        for (final read in [
          (await features.getFeature(added.id))!,
          (await features.watchFeature(added.id).first)!,
          (await features.watchForProperty(propertyId).first).single,
          (await features
                  .watchForProperty(propertyId, includeDeleted: true)
                  .first)
              .single,
        ]) {
          final places = read.placements;
          expect(places.map((p) => p.id), [
            firstPlacementId(added.id),
            'p-odd',
            'p-later',
          ]);
          expect(places[1].shapeText, odd);
          expect(places[1].geometry, isNull);
          expect(places[1].unreadableReason, isNotNull);
          expect(places[1].effectiveFrom, isNull);
          expect(places[1].unreadableDate, '2025-02-30');
          expect(places[2].isNotThere, isTrue);
          expect(places[2].effectiveFrom, DateTime.utc(2025, 6));
          expect(read.info.placements, places);
        }
      });

      test('S05-1 AC8 (D16): an unreadable placement is never rewritten: '
          'not by deriving, nor by a change of name', () async {
        const odd = '{"type":"Hexagon","coordinates":[1,2,3]}';
        final added = await features.add(propertyId, fields());
        await rawPlacement('p-odd', added.id, from: '2025-01-01', shape: odd);
        await rawPlacement(
          'p-old',
          added.id,
          from: '2024-01-01',
          shape: toGeoJson(east),
        );
        await features.deriveGeometry(added.id);
        await features.update(
          added.id,
          const MapFeatureFields(
            type: MapFeatureType.feeder,
            name: 'Renamed',
            activity: Activity.supplementalFood,
          ),
        );
        expect((await features.getFeature(added.id))!.row.name, 'Renamed');
        final stored = {for (final r in await rows(added.id)) r.id: r};
        expect(stored['p-odd']!.geometry, odd);
        expect(stored['p-odd']!.updatedAt, DateTime.utc(2026, 3, 14, 11));
        expect(await rawGeometry(added.id), odd);
      });

      test('S05-1 AC8: a feature with no placements (written before them) '
          'is listed with none', () async {
        await rawFeature('f-raw', 'feeder', toGeoJson(_point));
        final read = (await features.getFeature('f-raw'))!;
        expect(read.placements, isEmpty);
        expect(read.info.geometry, _point);
      });

      test('S05-1 AC8: watchForProperty and watchFeature emit again when a '
          'placement changes', () async {
        final added = await features.add(propertyId, fields());
        final list = <int>[];
        final one = <int>[];
        final a = features
            .watchForProperty(propertyId)
            .listen((f) => list.add(f.single.placements.length));
        final b = features
            .watchFeature(added.id)
            .listen((f) => one.add(f!.placements.length));
        await pumpEventQueue();
        await place(added.id, from: '2025-06-01');
        await pumpEventQueue();
        await a.cancel();
        await b.cancel();
        expect(list.first, 1);
        expect(list.last, 2);
        expect(one.first, 1);
        expect(one.last, 2);
      });
    });

    group('S05-1 AC9: setGeometry and update move the latest placement with '
        'a shape', () {
      test('S05-1 AC9: setGeometry changes the shape of the latest '
          'placement with a shape, not an earlier one nor a later "not '
          'there" row, and geometry follows', () async {
        final added = await features.add(propertyId, fields());
        final later = await place(added.id, from: '2025-06-01', shape: east);
        final gone = await place(added.id, from: '2026-01-10');
        data.stamps.advance(const Duration(minutes: 5));
        final moved = await features.setGeometry(added.id, toGeoJson(north));
        final stored = {for (final r in await rows(added.id)) r.id: r};
        expect(stored[firstPlacementId(added.id)]!.geometry, toGeoJson(_point));
        expect(stored[later.id]!.geometry, toGeoJson(north));
        expect(stored[later.id]!.updatedAt, data.stamps.stamp.at);
        expect(stored[gone.id]!.geometry, isNull);
        expect(moved.row.geometry, toGeoJson(north));
        expect(moved.info.geometry, north);
        expect(stored, hasLength(3), reason: 'no new row');
      });

      test('S05-1 AC9: an update with the same shape and a new name writes '
          'no placement', () async {
        final added = await features.add(propertyId, fields());
        final before = await rows(added.id);
        data.stamps.advance(const Duration(minutes: 5));
        await features.update(added.id, fields(name: 'Feeder 9'));
        expect(await rows(added.id), before);
      });

      test('S05-1 AC9: a feature written before its placements gets its '
          'first placement on a move, holding the earlier shape first, so '
          'the change keeps it', () async {
        final recorder = ChangeRecorder(data.db);
        await rawFeature('f-raw', 'feeder', toGeoJson(_point));
        await features.setGeometry('f-raw', toGeoJson(east));
        final stored = await rows('f-raw');
        expect(stored.single.id, firstPlacementId('f-raw'));
        expect(stored.single.geometry, toGeoJson(east));
        expect(stored.single.effectiveFrom, isNull);
        final changes = await recorder.changesFor(
          'map_feature_placements',
          firstPlacementId('f-raw'),
        );
        expect(changes.single.oldValue, changeValue(toGeoJson(_point)));
        expect(await rawGeometry('f-raw'), toGeoJson(east));
      });

      test('S05-1 AC9: a move with every placement deleted restores the '
          'first one with the new shape and writes no second row', () async {
        final added = await features.add(propertyId, fields());
        await data.writer.softDelete(
          data.db.mapFeaturePlacements,
          firstPlacementId(added.id),
          data.stamps.stamp,
        );
        await features.setGeometry(added.id, toGeoJson(east));
        final stored = await rows(added.id);
        expect(stored.single.id, firstPlacementId(added.id));
        expect(stored.single.deletedAt, isNull);
        expect(stored.single.geometry, toGeoJson(east));
        expect(await rawGeometry(added.id), toGeoJson(east));
      });

      test('S05-1 AC9: a deleted feature still can\'t be moved', () async {
        final added = await features.add(propertyId, fields());
        await features.softDelete(added.id);
        await expectLater(
          features.setGeometry(added.id, toGeoJson(east)),
          throwsStateError,
        );
        expect(await rawGeometry(added.id), toGeoJson(_point));
      });
    });
  });

  group('QA S05-1 (round 3): placements', () {
    final east = PointGeometry(GeoPoint(30.76, -98.66));
    final north = PointGeometry(GeoPoint(30.80, -98.67));

    Future<void> rawPlacement(
      String id,
      String featureId, {
      String? from,
      String? shape,
      String createdAt = '2026-03-14T11:00:00.000Z',
    }) => data.db.customStatement(
      'INSERT INTO map_feature_placements (id, created_at, created_by, '
      'updated_at, updated_by, deleted_at, property_id, map_feature_id, '
      'effective_from, geometry) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
      [
        id,
        createdAt,
        'other-user',
        createdAt,
        'other-user',
        propertyId,
        featureId,
        from,
        shape,
      ],
    );

    Future<List<MapFeaturePlacement>> rows(String featureId) => (data.db.select(
      data.db.mapFeaturePlacements,
    )..where((p) => p.mapFeatureId.equals(featureId))).get();

    test('QA S05-1 AC4 and AC8: the derive order and the read order are '
        'one: "from the beginning" first even when made later, then the '
        'date, then created_at, then id; the last placement handed out with '
        'a shape is the stored geometry', () async {
      final added = await features.add(propertyId, fields());
      // Same date and created_at: the higher id counts.
      await rawPlacement(
        'pl-b',
        added.id,
        from: '2025-01-01',
        shape: toGeoJson(north),
      );
      await rawPlacement(
        'pl-a',
        added.id,
        from: '2025-01-01',
        shape: toGeoJson(east),
      );
      // No date, made last: still first.
      await rawPlacement(
        'pl-late-undated',
        added.id,
        shape: toGeoJson(_line),
        createdAt: '2027-01-01T00:00:00.000Z',
      );
      // Same date as pl-a and pl-b, made earlier: before both.
      await rawPlacement(
        'pl-z-early',
        added.id,
        from: '2025-01-01',
        shape: toGeoJson(_point),
        createdAt: '2026-03-14T10:59:59.999Z',
      );
      await features.deriveGeometry(added.id);
      expect(await rawGeometry(added.id), toGeoJson(north));
      final read = (await features.getFeature(added.id))!;
      expect(read.placements.map((p) => p.id), [
        firstPlacementId(added.id),
        'pl-late-undated',
        'pl-z-early',
        'pl-a',
        'pl-b',
      ]);
      expect(
        read.placements.lastWhere((p) => p.hasShape).shapeText,
        read.row.geometry,
      );
      for (final listed in [
        (await features.watchForProperty(propertyId).first).single,
        (await features.watchFeature(added.id).first)!,
      ]) {
        expect(listed.placements, read.placements);
      }
    });

    test('QA S05-1 AC8: features come out in their own order (created_at, '
        'id), each with only its own placements, whatever the placements\' '
        'dates', () async {
      final first = await features.add(propertyId, fields(name: 'Feeder A'));
      data.stamps.advance(const Duration(minutes: 1));
      final second = await features.add(propertyId, fields(name: 'Feeder B'));
      await rawPlacement(
        'pl-second-early',
        second.id,
        from: '1999-01-01',
        shape: toGeoJson(east),
      );
      await rawPlacement('pl-first-late', first.id, from: '2026-01-01');
      final listed = await features.watchForProperty(propertyId).first;
      expect(listed.map((f) => f.id), [first.id, second.id]);
      expect(listed[0].placements.map((p) => p.id), [
        firstPlacementId(first.id),
        'pl-first-late',
      ]);
      expect(listed[1].placements.map((p) => p.id), [
        firstPlacementId(second.id),
        'pl-second-early',
      ]);
    });

    test('QA S05-1 AC8 (reading 4, observation 16): a live feature whose '
        'only placement was removed is handed out with no placements, not '
        'the default one, and its info still holds the last shape', () async {
      final added = await features.add(propertyId, fields());
      await data.writer.softDelete(
        data.db.mapFeaturePlacements,
        firstPlacementId(added.id),
        data.stamps.stamp,
      );
      await features.deriveGeometry(added.id);
      final read = (await features.getFeature(added.id))!;
      expect(read.deletedAt, isNull);
      expect(read.placements, isEmpty);
      expect(read.info.placements, isEmpty);
      expect(read.info.geometry, _point);
      // Built without placements, the info has the default one.
      expect(
        read.row.toInfo().placements.single.id,
        firstPlacementId(added.id),
      );
    });

    test('QA S05-1 AC9: a move on a feature whose only live placement says '
        'nothing (no date, no shape) writes the shape to its first '
        'placement and makes no other row', () async {
      await rawFeature('f-raw', 'feeder', toGeoJson(_point));
      await rawPlacement(firstPlacementId('f-raw'), 'f-raw');
      expect((await features.getFeature('f-raw'))!.placements, isEmpty);
      await features.setGeometry('f-raw', toGeoJson(east));
      final stored = await rows('f-raw');
      expect(stored.single.id, firstPlacementId('f-raw'));
      expect(stored.single.geometry, toGeoJson(east));
      expect(await rawGeometry('f-raw'), toGeoJson(east));
      expect(
        (await features.getFeature('f-raw'))!.placements.single.geometry,
        east,
      );
    });

    test(
      'QA S05-1 AC6: the delete is one transaction: when a placement\'s '
      'delete fails, the feature stays live and so do its placements',
      () async {
        final added = await features.add(propertyId, fields());
        final failing = MapFeatureRepository(
          data.db,
          clock: data.stamps.clock,
          currentUserId: data.stamps.currentUserId,
          changeSink: _FailOn('map_feature_placements'),
        );
        await expectLater(failing.softDelete(added.id), throwsStateError);
        expect((await features.getFeature(added.id))!.deletedAt, isNull);
        expect((await rows(added.id)).single.deletedAt, isNull);
      },
    );

    test('QA S05-1 AC4: addPlaced with a "not there" date and no first date '
        'writes the first placement from the beginning and the "not there" '
        'row; with today as the date it is allowed', () async {
      data.stamps.now = DateTime.utc(2026, 6, 1, 15);
      final added = await features.addPlaced(
        propertyId,
        fields(),
        takenDown: DateTime.utc(2026, 6, 1),
      );
      expect(added.placements.map((p) => p.isFromTheBeginning), [true, false]);
      expect(added.placements.last.effectiveFrom, DateTime.utc(2026, 6, 1));
      expect(added.placements.last.isNotThere, isTrue);
      expect(added.row.geometry, toGeoJson(_point));
    });
  });

  group('QA S05-2 (round 4): the pure reader and the derived shape', () {
    const dates = [
      null,
      '2023-12-31',
      '2024-01-01',
      '2024-02-29',
      '2024-02-30',
      '2025-13-01',
      '2026-00-10',
      '2026-02-28',
      '2026-02-30',
      '2026-03-01',
      '9999-99-99',
    ];
    const created = [
      '2026-03-14T11:00:00.000Z',
      '2026-03-14T11:00:00.001Z',
      '2026-03-15T09:30:00.000Z',
    ];
    final shapes = [
      for (var i = 0; i < 8; i++)
        PointGeometry(GeoPoint(30.70 + i / 100, -98.60)),
    ];

    Future<void> rawPlacement(
      String id,
      String featureId, {
      String? from,
      String? shape,
      required String createdAt,
    }) => data.db.customStatement(
      'INSERT INTO map_feature_placements (id, created_at, created_by, '
      'updated_at, updated_by, deleted_at, property_id, map_feature_id, '
      'effective_from, geometry) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
      [
        id,
        createdAt,
        'other-user',
        createdAt,
        'other-user',
        propertyId,
        featureId,
        from,
        shape,
      ],
    );

    test('QA S05-2 AC1, AC3: over 60 seeded features with rows written as '
        'stored (dates that aren\'t real dates, 9999-99-99, ties on the date '
        'and on created_at, "not there" rows), the repository\'s order is '
        'comparePlacements\' order, and today\'s place is the row '
        'map_features.geometry is derived from', () async {
      final random = Random(4);
      var notOnToday = 0;
      var odd = 0;
      for (var n = 0; n < 60; n++) {
        final added = await features.add(propertyId, fields());
        final count = 1 + random.nextInt(6);
        for (var i = 0; i < count; i++) {
          final from = dates[random.nextInt(dates.length)];
          final notThere = from != null && random.nextInt(4) == 0;
          if (from != null && readWorkDate(from) == null) odd++;
          await rawPlacement(
            // Two-letter ids, so the id decides some ties, upper case
            // included (SQLite's BINARY and Dart's order agree on ASCII).
            '${['A', 'a', 'B', 'b'][random.nextInt(4)]}'
            '${random.nextInt(10)}-$n-$i',
            added.id,
            from: from,
            shape: notThere
                ? null
                : toGeoJson(shapes[random.nextInt(shapes.length)]),
            createdAt: created[random.nextInt(created.length)],
          );
        }
        await features.deriveGeometry(added.id);
        final stored = (await features.getFeature(added.id))!;
        final placements = stored.placements;
        expect(
          [
            for (final p in [...placements]..sort(comparePlacements)) p.id,
          ],
          [for (final p in placements) p.id],
          reason: '$placements',
        );
        final h = PlaceHistory(
          placements,
          whenEmpty: stored.row.toInfo().placements.single,
        );
        final today = h.today;
        final geometry = await rawGeometry(added.id);
        if (today != null) {
          expect(today.placement.shapeText, geometry, reason: '$h');
        } else {
          notOnToday++;
          // "Not there" today: the derived copy is where it last stood.
          expect(
            [
              for (final p in placements)
                if (p.hasShape) p,
            ].last.shapeText,
            geometry,
          );
        }
      }
      expect(notOnToday, greaterThan(3));
      expect(odd, greaterThan(20));
    });

    test('QA S05-2 AC1: the dates the CHECK lets in are the '
        'only odd dates the reader meets: text that isn\'t a date\'s shape '
        'is refused when written', () async {
      final added = await features.add(propertyId, fields());
      for (final text in ['not a date', '', '2026-2-3', '２０２６-０１-０１']) {
        await expectLater(
          rawPlacement(
            'bad',
            added.id,
            from: text,
            shape: toGeoJson(_point),
            createdAt: created.first,
          ),
          throwsA(anything),
          reason: text,
        );
      }
      await rawPlacement(
        'odd',
        added.id,
        from: '9999-99-99',
        shape: toGeoJson(_line),
        createdAt: created.first,
      );
      expect(
        (await features.getFeature(added.id))!.placements.last.unreadableDate,
        '9999-99-99',
      );
    });

    test('QA S05-2 AC1 (as built, observation 25): a feature taken down on '
        'a date another row with a shape also has: today\'s map has none, '
        'and the derived copy keeps the replaced row\'s shape, while the '
        'last place that counts holds the first shape', () async {
      final added = await features.add(propertyId, fields());
      await rawPlacement(
        'moved',
        added.id,
        from: '2025-01-01',
        shape: toGeoJson(shapes[1]),
        createdAt: created[0],
      );
      await rawPlacement(
        'down',
        added.id,
        from: '2025-01-01',
        createdAt: created[1],
      );
      await features.deriveGeometry(added.id);
      final h = PlaceHistory((await features.getFeature(added.id))!.placements);
      expect(h.today, isNull);
      expect([for (final r in h.replaced) r.id], ['moved']);
      final lastWithShape = h.places.lastWhere((p) => !p.isNotThere);
      expect(lastWithShape.id, firstPlacementId(added.id));
      expect(lastWithShape.placement.shapeText, toGeoJson(_point));
      expect(await rawGeometry(added.id), toGeoJson(shapes[1]));
    });

    test('QA S05-2 AC1 (as built, observation 26): rows the app never '
        'writes can order differently in SQL and in Dart: a created_at '
        'stored without milliseconds, and ids beyond ASCII; then today\'s '
        'place and the derived shape differ', () async {
      final added = await features.add(propertyId, fields());
      // SQL compares the stored text: "…00.500Z" sorts before "…00Z", so
      // "x1" counts there; read as times, "x1" (11:00:00.000) is earlier,
      // so "x2" counts in Dart.
      await rawPlacement(
        'x1',
        added.id,
        from: '2025-06-01',
        shape: toGeoJson(shapes[1]),
        createdAt: '2026-03-14T11:00:00Z',
      );
      await rawPlacement(
        'x2',
        added.id,
        from: '2025-06-01',
        shape: toGeoJson(shapes[2]),
        createdAt: '2026-03-14T11:00:00.500Z',
      );
      await features.deriveGeometry(added.id);
      var h = PlaceHistory((await features.getFeature(added.id))!.placements);
      expect(h.today!.id, 'x2');
      expect(await rawGeometry(added.id), toGeoJson(shapes[1]));

      // SQLite's BINARY order is UTF-8's; Dart's is UTF-16's: U+FF5E
      // sorts before U+1F600 in SQL and after it in Dart.
      final other = await features.add(propertyId, fields());
      await rawPlacement(
        '\u{FF5E}',
        other.id,
        from: '2025-01-01',
        shape: toGeoJson(shapes[3]),
        createdAt: created.first,
      );
      await rawPlacement(
        '\u{1F600}',
        other.id,
        from: '2025-01-01',
        shape: toGeoJson(shapes[4]),
        createdAt: created.first,
      );
      await features.deriveGeometry(other.id);
      h = PlaceHistory((await features.getFeature(other.id))!.placements);
      expect(h.today!.id, '\u{FF5E}');
      expect(await rawGeometry(other.id), toGeoJson(shapes[4]));
    });

    test('QA S05-2 AC1 (observation 30): a deleted feature named by an entry '
        'comes with no placement; read with its default it was there on '
        'every date, and read with none it never was', () async {
      final added = await features.add(propertyId, fields());
      await features.softDelete(added.id);
      final stored = (await features.getFeature(added.id))!;
      expect(stored.deletedAt, isNotNull);
      expect(stored.placements, isEmpty);
      final fallback = Placement(
        id: firstPlacementId(added.id),
        geometry: stored.row.toInfo().geometry,
      );
      final withDefault = PlaceHistory(stored.placements, whenEmpty: fallback);
      expect(withDefault.onDate(DateTime.utc(2021, 3, 3))!.shape, _point);
      expect(
        PlaceHistory(stored.placements).onDate(DateTime.utc(2021)),
        isNull,
      );
    });
  });
}

/// A change sink that throws when a row of [table] changes.
class _FailOn implements ChangeSink {
  _FailOn(this.table);

  final String table;

  @override
  Future<void> rowChanged(RowChange change) async {
    if (change.table.name == table) throw StateError('No writing $table');
  }
}
