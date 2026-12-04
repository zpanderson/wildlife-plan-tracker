// S04-28 AC1: `areaProblem` no longer checks the point limit, but the
// repositories still refuse an area over it, as before: a feature's area
// and a property's boundary are written only from the drawing tools.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'data_test_helpers.dart';

/// A circle-like area of [count] distinct points, about 1 km across.
AreaGeometry circleArea(int count) => AreaGeometry.ring([
  for (var i = 0; i < count; i++)
    GeoPoint(
      30 + 0.005 * math.cos(2 * math.pi * i / count),
      -98 + 0.005 * math.sin(2 * math.pi * i / count),
    ),
]);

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

  MapFeatureFields plot(AreaGeometry area) => MapFeatureFields(
    type: MapFeatureType.foodPlot,
    geometry: toGeoJson(area),
    name: 'Plot 1',
  );

  test('S04-28 AC1: a feature area over the limit is still refused, and one '
      'at the limit is written', () async {
    final over = circleArea(maxShapePoints + 1);
    expect(areaProblem(over), isNull);
    await expectLater(
      features.add(propertyId, plot(over)),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          'A shape can have up to 2,000 points. This one has 2,001.',
        ),
      ),
    );
    expect(await data.db.select(data.db.mapFeatures).get(), isEmpty);
    final added = await features.add(
      propertyId,
      plot(circleArea(maxShapePoints)),
    );
    await expectLater(
      features.update(added.id, plot(over)),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('S04-28 AC1: a boundary over the limit is still refused', () async {
    await expectLater(
      data.properties.setBoundary(propertyId, circleArea(maxShapePoints + 1)),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          'A shape can have up to 2,000 points. This one has 2,001.',
        ),
      ),
    );
    expect((await data.properties.getById(propertyId))!.boundary, isNull);
    await data.properties.setBoundary(propertyId, circleArea(maxShapePoints));
    expect((await data.properties.getById(propertyId))!.boundary, isNotNull);
  });
}
