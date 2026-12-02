// S03-29 AC18: the property's map point.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import 'data_test_helpers.dart';

final _area = AreaGeometry.ring([
  GeoPoint(30.00, -98.00),
  GeoPoint(30.00, -97.99),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98.00),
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
      (await data.properties.getById(propertyId))!.mapPoint;

  test("S03-29 AC18: setMapPoint writes a GeoJSON Point in S03-6 AC2's "
      'written form and stamps the property', () async {
    data.stamps.advance(const Duration(hours: 1));
    final property = await data.properties.setMapPoint(
      propertyId,
      GeoPoint(30.751024, -98.675413),
    );
    expect(property.updatedAt, data.stamps.stamp.at);
    expect(
      await stored(),
      '{"type":"Point","coordinates":[-98.675413,30.751024]}',
    );
    expect(
      await stored(),
      toGeoJson(PointGeometry(GeoPoint(30.751024, -98.675413))),
    );
  });

  test(
    'S03-29 AC18: a latitude outside -90 to 90 or a longitude outside '
    '-180 to 180 throws an ArgumentError before anything is written',
    () async {
      for (final (lat, lng) in [
        (90.5, -98.0),
        (-91.0, -98.0),
        (30.0, 181.0),
        (30.0, -180.5),
      ]) {
        await expectLater(
          () => data.properties.setMapPoint(propertyId, GeoPoint(lat, lng)),
          throwsArgumentError,
        );
      }
      expect(await stored(), isNull);
      // The ends are allowed.
      await data.properties.setMapPoint(propertyId, GeoPoint(-90, 180));
      expect(await stored(), '{"type":"Point","coordinates":[180,-90]}');
    },
  );

  test('S03-29 AC18: clearMapPoint sets it to null', () async {
    await data.properties.setMapPoint(propertyId, GeoPoint(30.5, -98.5));
    data.stamps.advance(const Duration(hours: 1));
    final property = await data.properties.clearMapPoint(propertyId);
    expect(property.mapPoint, isNull);
    expect(property.updatedAt, data.stamps.stamp.at);
  });

  test('S03-29 AC18: setBoundary and clearBoundary leave the map point as '
      'it is, and setMapPoint and clearMapPoint leave the boundary', () async {
    await data.properties.setMapPoint(propertyId, GeoPoint(30.5, -98.5));
    final point = await stored();
    await data.properties.setBoundary(propertyId, _area);
    expect(await stored(), point);
    await data.properties.clearBoundary(propertyId);
    expect(await stored(), point);

    await data.properties.setBoundary(propertyId, _area);
    await data.properties.setMapPoint(propertyId, GeoPoint(30.6, -98.6));
    await data.properties.clearMapPoint(propertyId);
    final property = (await data.properties.getById(propertyId))!;
    expect(property.boundary, toGeoJson(_area));
  });

  test('S03-29 AC18: the same point again changes nothing', () async {
    await data.properties.setMapPoint(propertyId, GeoPoint(30.5, -98.5));
    final before = (await data.properties.getById(propertyId))!;
    data.stamps.advance(const Duration(hours: 1));
    final after = await data.properties.setMapPoint(
      propertyId,
      GeoPoint(30.5, -98.5),
    );
    expect(after.updatedAt, before.updatedAt);
  });

  test('S03-29 AC18: an unknown property throws a StateError', () async {
    await expectLater(
      () => data.properties.setMapPoint('missing', GeoPoint(30, -98)),
      throwsStateError,
    );
    await expectLater(
      () => data.properties.clearMapPoint('missing'),
      throwsStateError,
    );
  });
}
