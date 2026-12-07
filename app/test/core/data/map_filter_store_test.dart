// S03-7 AC7: MapFilterStore keeps the map's filters per property, on this
// phone. S05-3 AC2: "Only features with work logged" is saved with them.
//
// S05-25 AC1 (2026-12-06): `showFeature` went (no caller since S05-3, and
// it applied S04-38's rule), so its S04-31 AC4 group ("Show" saves the
// changed filters) moved to `show_hidden_feature_test.dart`, rewritten
// against `showHiddenFeature`, as did `map_filter_store_show_year_test.dart`
// (S04-38 AC3), which held only tests of it. S05-3 AC2's tests of the
// stored text stay here (S05-2 AC9's are in `map_filter_test.dart`).
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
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
