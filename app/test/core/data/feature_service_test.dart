// S05-1 AC6 (D3): FeatureService.softDelete takes a feature's placements
// with it, with the feature's own `deleted_at`, as its photos.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import 'photo_test_helpers.dart';

void main() {
  late PhotoData data;
  late FeatureService service;

  setUp(() {
    data = PhotoData();
    service = FeatureService(
      db: data.db,
      features: data.features,
      photos: data.photos,
    );
  });
  tearDown(() => data.close());

  Future<List<MapFeaturePlacement>> placements(String featureId) =>
      (data.db.select(
        data.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(featureId))).get();

  test('S05-1 AC6: deleting a feature with several placements gives each '
      'live placement, and each photo, the feature\'s deleted_at; another '
      'feature\'s placements are untouched', () async {
    final propertyId = await data.property();
    final feature = await data.feature(propertyId);
    final other = await data.feature(propertyId, 'Feeder 5');
    final stamp = data.data.stamps.stamp;
    for (final (from, shape) in [
      ('2024-01-01', '{"type":"Point","coordinates":[-98.6,30.7]}'),
      ('2025-06-01', null),
    ]) {
      await data.data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          propertyId: Value(propertyId),
          mapFeatureId: Value(feature),
          effectiveFrom: Value(from),
          geometry: Value(shape),
        ),
        stamp,
      );
    }
    await data.photos.addAll([prepared(propertyId)], featureId: feature);
    expect(await placements(feature), hasLength(3));

    data.data.stamps.advance(const Duration(minutes: 3));
    final deletedAt = await service.softDelete(feature);
    expect(deletedAt, data.data.stamps.stamp.at);
    final rows = await placements(feature);
    expect(rows, hasLength(3));
    expect(rows.map((r) => r.deletedAt).toSet(), {deletedAt});
    expect(rows.map((r) => r.updatedAt).toSet(), {deletedAt});
    expect(rows.map((r) => r.id), contains(firstPlacementId(feature)));
    expect(
      (await data.allOn(featureId: feature)).map((p) => p.deletedAt).toSet(),
      {deletedAt},
    );
    expect(
      (await placements(other)).single.deletedAt,
      isNull,
      reason: 'another feature',
    );
    expect((await data.features.getFeature(feature))!.placements, isEmpty);
  });

  test('S05-1 AC6: deleting the feature again changes none of its '
      'placements and returns null', () async {
    final propertyId = await data.property();
    final feature = await data.feature(propertyId);
    final first = await service.softDelete(feature);
    final before = await placements(feature);
    data.data.stamps.advance(const Duration(minutes: 3));
    expect(await service.softDelete(feature), isNull);
    expect(await placements(feature), before);
    expect(before.single.deletedAt, first);
  });
}
