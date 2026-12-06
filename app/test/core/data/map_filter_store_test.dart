// S03-7 AC7: MapFilterStore keeps the map's filters per property, on this
// phone. S04-31 AC4: "Show" saves the property's changed filters.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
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

  final filter = MapFilter(
    hiddenActivities: [Activity.census],
    hideNoActivity: true,
    hiddenTypes: [MapFeatureType.gate],
    year: 2026,
  );

  test('S03-7 AC7: a filter saved for a property reads back for that '
      'property only', () async {
    await store.save('property-a', filter);
    expect(await store.load('property-a'), filter);
    expect(await store.load('property-b'), MapFilter.none());
    expect(await store.watch('property-a').first, filter);

    final other = MapFilter(year: 2025);
    await store.save('property-b', other);
    expect(await store.load('property-a'), filter);
    expect(await store.load('property-b'), other);
  });

  test('S03-7 AC7: it is kept in local_settings under '
      'map.filters.<propertyId>, a local table that never syncs', () async {
    await store.save('property-a', filter);
    expect(MapFilterStore.keyFor('property-a'), 'map.filters.property-a');
    expect(await settings.getValue('map.filters.property-a'), filter.toJson());
    expect(tableRegistry['local_settings'].isShared, isFalse);
  });

  test(
    'S03-7 AC7: a missing or invalid value gives the default filter',
    () async {
      expect(await store.load('property-a'), MapFilter.none());
      for (final bad in [
        'not json',
        '[1,2]',
        '{"hiddenActivities":"census","year":"2026"}',
        '',
      ]) {
        await settings.setValue(MapFilterStore.keyFor('property-a'), bad);
        expect(await store.load('property-a'), MapFilter.none(), reason: bad);
      }
      await settings.remove(MapFilterStore.keyFor('property-a'));
      expect(await store.load('property-a'), MapFilter.none());
    },
  );

  group('S04-31 AC4: "Show" saves the changed filters', () {
    final feeder = MapFeatureInfo(
      id: 'feeder-4',
      type: MapFeatureType.feeder,
      name: 'Feeder 4',
      activity: Activity.supplementalFood,
      geometry: PointGeometry(GeoPoint(30.75, -98.68)),
    );

    test("S04-31 AC4: with a year set, the property's saved filters are "
        'the changed ones: activity and type shown, any year, the rest '
        'kept; another property keeps its own', () async {
      final hiding = MapFilter(
        hiddenActivities: [Activity.supplementalFood, Activity.census],
        hiddenTypes: [MapFeatureType.feeder, MapFeatureType.gate],
        year: 2026,
      );
      await store.save('property-a', hiding);
      final other = MapFilter(
        hiddenActivities: [Activity.supplementalFood],
        year: 2025,
      );
      await store.save('property-b', other);

      final shown = await store.showFeature('property-a', feeder);
      final expected = MapFilter(
        hiddenActivities: [Activity.census],
        hiddenTypes: [MapFeatureType.gate],
      );
      expect(shown, expected);
      expect(await store.load('property-a'), expected);
      expect(await store.watch('property-a').first, expected);
      // Stored under the same key, in the same names (D6).
      // S05-2 AC9 (2026-12-05): the text gains `onlyWithWork` after the
      // four keys, which keep their names and values (D6).
      expect(
        await settings.getValue('map.filters.property-a'),
        '{"hiddenActivities":["census"],"hideNoActivity":false,'
        '"hiddenTypes":["gate"],"year":null,"onlyWithWork":true}',
      );
      expect(await store.load('property-b'), other);
    });

    test('S04-31 AC4: with no year set, the saved filters show the '
        'activity and type and keep the rest', () async {
      await store.save(
        'property-a',
        MapFilter(hiddenTypes: [MapFeatureType.feeder], hideNoActivity: true),
      );
      await store.showFeature('property-a', feeder);
      expect(await store.load('property-a'), MapFilter(hideNoActivity: true));
    });

    test('S04-31 AC4: it starts from the filters saved now, not an older '
        'copy', () async {
      await store.save('property-a', MapFilter(year: 2026));
      await store.save(
        'property-a',
        MapFilter(hiddenTypes: [MapFeatureType.gate], year: 2026),
      );
      await store.showFeature('property-a', feeder);
      expect(
        await store.load('property-a'),
        MapFilter(hiddenTypes: [MapFeatureType.gate]),
      );
    });
  });

  group('S05-3 AC2: "Only features with work logged" is saved with the '
      'filter', () {
    test('S05-3 AC2: the switch, on or off, with a year or "Any year", reads '
        'back as saved, and only for its property', () async {
      for (final saved in [
        MapFilter(year: 2023, onlyWithWork: false),
        MapFilter(year: 2023),
        MapFilter(onlyWithWork: false),
        MapFilter(),
      ]) {
        await store.save('property-a', saved);
        expect(await store.load('property-a'), saved, reason: '$saved');
        expect(await store.watch('property-a').first, saved);
        expect(await store.load('property-b'), MapFilter.none());
      }
    });

    test('S05-3 AC2: a filter saved before the switch (v0.4.0\'s text) reads '
        'as on, with its year', () async {
      await settings.setValue(
        MapFilterStore.keyFor('property-a'),
        '{"hiddenActivities":[],"hideNoActivity":false,"hiddenTypes":[],'
        '"year":2023}',
      );
      final read = await store.load('property-a');
      expect(read.onlyWithWork, isTrue);
      expect(read, MapFilter(year: 2023));
    });

    test('S05-3 AC2: "Any year" keeps the saved switch: a year chosen again '
        'finds it as it was', () async {
      final off = MapFilter(year: 2023, onlyWithWork: false);
      await store.save('property-a', off.withYear(null));
      final anyYear = await store.load('property-a');
      expect(anyYear.onlyWithWork, isFalse);
      expect(
        anyYear.withYear(2025),
        MapFilter(year: 2025, onlyWithWork: false),
      );
    });
  });
}
