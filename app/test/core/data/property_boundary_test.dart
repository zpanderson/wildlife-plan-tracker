// S03-7 AC6 and AC17 (history on the boundary): the property boundary.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import 'data_test_helpers.dart';

final _part1 = AreaPart([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.00, -97.99),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
]);
final _part2 = AreaPart([
  GeoPoint(30.00, -97.98),
  GeoPoint(30.00, -97.97),
  GeoPoint(30.01, -97.97),
  GeoPoint(30.01, -97.98),
]);
final _bowTie = AreaPart([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
  GeoPoint(30.00, -97.99),
]);

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<String?> stored() async =>
      (await data.properties.getById(propertyId))!.boundary;

  test('S03-7 AC6: one part is stored as a canonical Polygon and reads back '
      'as the same area; updatedAt is stamped', () async {
    final area = AreaGeometry([_part1]);
    data.stamps.advance(const Duration(hours: 1));
    final property = await data.properties.setBoundary(propertyId, area);
    expect(property.updatedAt, data.stamps.stamp.at);
    expect(await stored(), toGeoJson(area));
    expect(await stored(), startsWith('{"type":"Polygon","coordinates":'));
    final reading = await data.properties.getBoundary(propertyId);
    expect(reading.area, area);
    expect(reading.reason, isNull);
  });

  test('S03-7 AC6: several parts are stored as a canonical MultiPolygon and '
      'read back as the same area', () async {
    final area = AreaGeometry([_part1, _part2]);
    await data.properties.setBoundary(propertyId, area);
    expect(await stored(), toGeoJson(area));
    expect(await stored(), startsWith('{"type":"MultiPolygon","coordinates":'));
    expect((await data.properties.getBoundary(propertyId)).area, area);
  });

  test('S03-7 AC6: an area with a part that fails S03-6 AC4 throws an '
      'ArgumentError and writes nothing', () async {
    await expectLater(
      data.properties.setBoundary(propertyId, AreaGeometry([_part1, _bowTie])),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          areaEdgesCrossMessage,
        ),
      ),
    );
    expect(await stored(), isNull);
  });

  test(
    'S03-7 AC6: clearBoundary sets it to null and leaves the map point',
    () async {
      const point = '{"type":"Point","coordinates":[-97.995,30.005]}';
      await data.db.customStatement(
        'UPDATE properties SET map_point = ? WHERE id = ?',
        [point, propertyId],
      );
      await data.properties.setBoundary(propertyId, AreaGeometry([_part1]));
      await data.properties.clearBoundary(propertyId);
      final property = (await data.properties.getById(propertyId))!;
      expect(property.boundary, isNull);
      expect(property.mapPoint, point);
      final reading = await data.properties.getBoundary(propertyId);
      expect(reading.area, isNull);
      expect(reading.isUnreadable, isFalse);
    },
  );

  test("S03-7 AC6: a stored boundary that can't be read gives no boundary "
      'and a reason, without throwing (D16)', () async {
    for (final text in [
      '{"type":"GeometryCollection","geometries":[]}',
      '{"type":"Point","coordinates":[-98,30]}',
      '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30]]]}',
      '{"anything":"else"}',
    ]) {
      // As another writer would store it, telling drift's streams.
      await data.db.customUpdate(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        variables: [Variable<String>(text), Variable<String>(propertyId)],
        updates: {data.db.properties},
      );
      final reading = await data.properties.getBoundary(propertyId);
      expect(reading.area, isNull, reason: text);
      expect(reading.reason, isNotNull, reason: text);
      expect(
        (await data.properties.watchBoundary(propertyId).first).reason,
        reading.reason,
      );
    }
  });

  test('S03-7 AC6: setBoundary on a property that is not there throws a '
      'StateError', () async {
    await expectLater(
      data.properties.setBoundary('no-such', AreaGeometry([_part1])),
      throwsStateError,
    );
  });

  test(
    'S03-7 AC6: saving the property form leaves the boundary as it is',
    () async {
      await data.properties.setBoundary(propertyId, AreaGeometry([_part1]));
      final property = (await data.properties.getById(propertyId))!;
      await data.properties.update(
        propertyId,
        PropertyFields.of(property).copyWith(name: 'Renamed Ranch'),
      );
      expect(await stored(), toGeoJson(AreaGeometry([_part1])));
    },
  );

  test('S03-7 AC17: a boundary change writes one changes row with the '
      'earlier text; a change to the property name writes none', () async {
    final recorder = ChangeRecorder(data.db);
    final first = AreaGeometry([_part1]);
    final second = AreaGeometry([_part1, _part2]);
    await data.properties.setBoundary(propertyId, first);
    data.stamps.advance(const Duration(minutes: 1));
    await data.properties.setBoundary(propertyId, second);
    // The same boundary again changes nothing.
    await data.properties.setBoundary(propertyId, second);
    final property = (await data.properties.getById(propertyId))!;
    await data.properties.update(
      propertyId,
      PropertyFields.of(property).copyWith(name: 'Renamed Ranch'),
    );
    await data.properties.clearBoundary(propertyId);

    final changes = await recorder.changesFor('properties', propertyId);
    expect(
      [for (final c in changes) c.field],
      ['boundary', 'boundary', 'boundary'],
    );
    expect(changes[0].oldValue, isNull);
    expect(changes[0].newValue, changeValue(toGeoJson(first)));
    expect(changes[1].oldValue, changeValue(toGeoJson(first)));
    expect(changes[1].newValue, changeValue(toGeoJson(second)));
    expect(changes[2].oldValue, changeValue(toGeoJson(second)));
    expect(changes[2].newValue, isNull);
    for (final c in changes) {
      expect(c.propertyId, propertyId);
    }
  });
}
