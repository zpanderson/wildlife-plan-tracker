// S03-7 AC7: MapFilterStore keeps the map's filters per property, on this
// phone.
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

  test('S03-7 AC7: a missing or invalid value gives the default filter',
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
  });
}
