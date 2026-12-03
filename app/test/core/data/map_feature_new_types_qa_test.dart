// QA for S04-8 AC1 and AC2 at the repository: "trap" and
// "erosionStructure" are stored as those words (D6), and the D16 rule keeps
// a stored name the row reads as something else while the user keeps that
// type, now through `typeNameToStore`.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'data_test_helpers.dart';

const _pointJson = '{"type":"Point","coordinates":[-98.68,30.75]}';
const _squareJson =
    '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
    '[-97.99,30.01],[-98,30.01],[-98,30]]]}';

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

  Future<String> storedType(String id) async =>
      (await data.db
              .customSelect(
                'SELECT type FROM map_features WHERE id = ?',
                variables: [Variable<String>(id)],
              )
              .getSingle())
          .read<String>('type');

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

  test('QA S04-8 AC1: a Trap and an Erosion structure are stored as "trap" '
      'and "erosionStructure", and read back as themselves', () async {
    for (final (type, activity) in [
      (MapFeatureType.trap, Activity.predatorControl),
      (MapFeatureType.erosionStructure, Activity.erosionControl),
    ]) {
      final added = await features.add(
        propertyId,
        MapFeatureFields(
          type: type,
          name: '${type.defaultName} 1',
          activity: activity,
          geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.68))),
        ),
      );
      expect(await storedType(added.id), type.name);
      final read = await features.getFeature(added.id);
      expect(read!.info.type, type);
      expect(read.info.activity, activity);
    }
  });

  test('QA S04-8 AC2: renaming a "trap" kept as Trap stores "trap"; choosing '
      '"Other point" stores "otherPoint"', () async {
    await rawFeature('f-trap', 'trap', _pointJson);
    await features.update(
      'f-trap',
      const MapFeatureFields(type: MapFeatureType.trap, name: 'Hog trap'),
    );
    expect(await storedType('f-trap'), 'trap');
    await features.update(
      'f-trap',
      const MapFeatureFields(type: MapFeatureType.otherPoint, name: 'Pen'),
    );
    expect(await storedType('f-trap'), 'otherPoint');
  });

  test(
    'QA S04-8 AC2: a "trap" or "erosionStructure" row this build reads as '
    'something else (on a polygon, "Other area") keeps its stored name when '
    'another field is saved, as an older build keeps it on a point',
    () async {
      await rawFeature('f-a', 'trap', _squareJson);
      await rawFeature('f-b', 'erosionStructure', _squareJson);
      for (final id in ['f-a', 'f-b']) {
        final read = await features.getFeature(id);
        expect(read!.info.type, MapFeatureType.otherArea, reason: id);
        await features.update(
          id,
          const MapFeatureFields(
            type: MapFeatureType.otherArea,
            name: 'Renamed',
            notes: 'Kept the name',
          ),
        );
        expect(await storedType(id), isNot('otherArea'), reason: id);
        expect(
          (await features.getFeature(id))!.info.name,
          'Renamed',
          reason: id,
        );
      }
      expect(await storedType('f-a'), 'trap');
      expect(await storedType('f-b'), 'erosionStructure');
    },
  );
}
