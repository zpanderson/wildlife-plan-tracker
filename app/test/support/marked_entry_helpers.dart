// S13-1: an entry whose amount is its places, as Log work saves one: its
// links and the mark `entry.amount_from`.
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_marks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import 'test_app.dart';

Future<String> _user() async => 'local:test-user';

MapFeatureRepository featuresOf(TestApp app) =>
    MapFeatureRepository(app.db, clock: app.clock, currentUserId: _user);

/// [count] nest boxes on [propertyId]'s map; their ids.
Future<List<String>> addBoxes(TestApp app, String propertyId, int count) async {
  final features = featuresOf(app);
  return [
    for (var i = 1; i <= count; i++)
      (await features.add(
        propertyId,
        MapFeatureFields(
          type: MapFeatureType.nestBox,
          name: 'Box $i',
          geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98 - i / 1000))),
        ),
      )).id,
  ];
}

/// Makes [entry]'s amount that of [places], which it names from now on.
Future<void> markFromPlaces(
  TestApp app,
  LogEntry entry,
  Iterable<String> places,
) async {
  await EntryFeatureRepository(
    app.db,
    clock: app.clock,
    currentUserId: _user,
  ).setFeatures(entry.id, places);
  await EntryDetailRepository(
    app.db,
    clock: app.clock,
    currentUserId: _user,
  ).applyChanges(
    entry.id,
    const DetailChanges(
      now: {amountFromKey: amountFromPlaces},
      kinds: {amountFromKey: DetailKind.choice},
    ),
  );
}
