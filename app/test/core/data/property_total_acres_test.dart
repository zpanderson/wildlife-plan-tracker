// S03-12 AC4 and AC5: "Use" stores the boundary's acreage as total acres,
// through the property's write path and its rules (D5, D11, PLN-14).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  test('S03-12 AC5: setTotalAcres stores total acres rounded to one decimal '
      'place and stamps the property', () async {
    final property = await data.properties.create(
      const PropertyFields(name: 'Hilltop Ranch', totalAcres: 1250),
    );
    data.stamps.advance(const Duration(hours: 2));
    final updated = await data.properties.setTotalAcres(property.id, 1262.43);
    expect(updated.totalAcres, 1262.4);
    expect(updated.updatedAt, data.stamps.stamp.at);
    expect(updated.name, 'Hilltop Ranch');
    final stored = await data.properties.getById(property.id);
    expect(stored!.totalAcres, 1262.4);
  });

  test('S03-12 AC5: every other field is kept, the boundary and map point '
      'included (S03-29 AC18: the map point is never touched)', () async {
    final property = await data.properties.create(
      const PropertyFields(
        name: 'Hilltop Ranch',
        county: 'Llano',
        countyFips: '48299',
        wildlifeAcres: 200,
        totalAcres: 900,
        locationDescription: '5 miles north of Llano on RR 152',
      ),
    );
    final boundary = AreaGeometry.ring([
      GeoPoint(30.00, -98.00),
      GeoPoint(30.00, -97.99),
      GeoPoint(30.01, -97.99),
      GeoPoint(30.01, -98.00),
    ]);
    await data.properties.setBoundary(property.id, boundary);
    final point = toGeoJson(PointGeometry(GeoPoint(30.75, -98.68)));
    await data.db.customStatement(
      'UPDATE properties SET map_point = ? WHERE id = ?',
      [point, property.id],
    );
    final before = (await data.properties.getById(property.id))!;
    await data.properties.setTotalAcres(property.id, 264.284);
    final after = (await data.properties.getById(property.id))!;
    expect(after.totalAcres, 264.3);
    expect(after.wildlifeAcres, 200);
    expect(after.boundary, before.boundary);
    expect(after.mapPoint, point);
    expect(after.county, 'Llano');
    expect(after.countyFips, '48299');
    expect(after.locationDescription, before.locationDescription);
  });

  test('S03-12 AC4 (PLN-14, D11): a total below wildlife acres is refused '
      'below the screen too, and nothing is written', () async {
    final property = await data.properties.create(
      const PropertyFields(
        name: 'Hilltop Ranch',
        totalAcres: 1400,
        wildlifeAcres: 1300,
      ),
    );
    await expectLater(
      data.properties.setTotalAcres(property.id, 1262.4),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains("Wildlife acres can't be more than total acres"),
        ),
      ),
    );
    final stored = await data.properties.getById(property.id);
    expect(stored!.totalAcres, 1400);
    expect(stored.updatedAt, property.updatedAt);
  });

  test('S03-12 AC5: the same total again writes nothing', () async {
    final property = await data.properties.create(
      const PropertyFields(name: 'Hilltop Ranch', totalAcres: 264.3),
    );
    data.stamps.advance(const Duration(hours: 1));
    final updated = await data.properties.setTotalAcres(property.id, 264.28);
    expect(updated.updatedAt, property.updatedAt);
  });

  test('S03-12 AC5: a property that is not there throws a StateError', () {
    expect(
      data.properties.setTotalAcres('nope', 10),
      throwsA(isA<StateError>()),
    );
  });
}
