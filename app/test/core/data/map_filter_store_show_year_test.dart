// S04-38 AC3: "Show" uses the years of work given at the tap with the
// filter saved at the tap, and saves the changed filter under the same key
// and JSON names (D6).
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';

void main() {
  late AppDatabase db;
  late LocalSettingsRepository settings;
  late MapFilterStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = LocalSettingsRepository(
      db,
      clock: () => DateTime.utc(2026, 3, 14, 10),
    );
    store = MapFilterStore(settings);
  });
  tearDown(() => db.close());

  final feeder = MapFeatureInfo(
    id: 'feeder-1',
    type: MapFeatureType.feeder,
    name: 'Feeder 1',
    activity: Activity.supplementalFood,
    geometry: PointGeometry(GeoPoint(30.75, -98.68)),
  );

  group('S04-38 AC3: "Show" saves the changed filter', () {
    test('S04-38 AC3: with 2026 work given, the saved filter keeps 2026, '
        'under map.filters.<propertyId> with the same JSON names; another '
        'property keeps its own', () async {
      await store.save(
        'property-a',
        MapFilter(
          hiddenActivities: [Activity.supplementalFood, Activity.census],
          hiddenTypes: [MapFeatureType.gate],
          year: 2026,
        ),
      );
      final other = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2026,
      );
      await store.save('property-b', other);

      final shown = await store.showFeature(
        'property-a',
        feeder,
        entryYearsByFeature: const {
          'feeder-1': {2026},
        },
      );
      final expected = MapFilter(
        hiddenActivities: [Activity.census],
        hiddenTypes: [MapFeatureType.gate],
        year: 2026,
      );
      expect(shown, expected);
      expect(await store.load('property-a'), expected);
      expect(await store.watch('property-a').first, expected);
      expect(MapFilterStore.keyFor('property-a'), 'map.filters.property-a');
      // S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the
      // four keys, which keep their names and values (D6).
      expect(
        await settings.getValue('map.filters.property-a'),
        '{"hiddenActivities":["census"],"hideNoActivity":false,'
        '"hiddenTypes":["gate"],"year":2026,"onlyWithWork":true}',
      );
      expect(await store.load('property-b'), other);
    });

    test('S04-38 AC3: with no work that year given, the saved filter is '
        'any year', () async {
      await store.save(
        'property-a',
        MapFilter(hiddenActivities: [Activity.supplementalFood], year: 2026),
      );
      await store.showFeature(
        'property-a',
        feeder,
        entryYearsByFeature: const {
          'feeder-1': {2025},
        },
      );
      // S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the
      // four keys, which keep their names and values (D6).
      expect(
        await settings.getValue('map.filters.property-a'),
        '{"hiddenActivities":[],"hideNoActivity":false,'
        '"hiddenTypes":[],"year":null,"onlyWithWork":true}',
      );
    });

    test('S04-38 AC3: the year is the one saved at the tap, checked against '
        'the years given at the tap', () async {
      const years = {
        'feeder-1': {2025},
      };
      // The map's older copy had 2026; the filter saved now has 2025, which
      // the feeder has work in, so it is kept.
      await store.save(
        'property-a',
        MapFilter(hiddenTypes: [MapFeatureType.feeder], year: 2026),
      );
      await store.save(
        'property-a',
        MapFilter(hiddenTypes: [MapFeatureType.feeder], year: 2025),
      );
      expect(
        await store.showFeature(
          'property-a',
          feeder,
          entryYearsByFeature: years,
        ),
        MapFilter(year: 2025),
      );
      expect(await store.load('property-a'), MapFilter(year: 2025));
    });
  });
}
