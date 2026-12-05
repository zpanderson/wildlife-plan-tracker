// S04-45 AC2 [unit]: "County lines and names" is kept on this phone in
// local_settings under map.countyLines ("true" or "false"; no row is off),
// read again after a restart, in no synced table, and kept by a restore
// (D34).
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/map_layers_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';

import '../../support/test_app.dart' show FakeDeviceIdStore;
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late LocalSettingsRepository settings;
  late MapLayersStore store;

  setUp(() {
    data = TestData();
    settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
    store = MapLayersStore(settings);
  });
  tearDown(() => data.close());

  group('S04-45 AC2: the setting', () {
    test('S04-45 AC2: the key is map.countyLines; with no row the option is '
        'off', () async {
      expect(SettingKeys.mapCountyLines, 'map.countyLines');
      expect(await settings.getValue('map.countyLines'), isNull);
      expect(await store.countyLines(), isFalse);
    });

    test('S04-45 AC2: turning it on stores "true", off stores "false", and '
        'each reads back', () async {
      await store.setCountyLines(true);
      expect(await settings.getValue('map.countyLines'), 'true');
      expect(await store.countyLines(), isTrue);
      await store.setCountyLines(false);
      expect(await settings.getValue('map.countyLines'), 'false');
      expect(await store.countyLines(), isFalse);
    });

    test('S04-45 AC2: only "true" is on: anything else stored, or a removed '
        'row, reads as off', () async {
      expect(MapLayersStore.countyLinesFrom('true'), isTrue);
      for (final stored in [null, 'false', '', 'TRUE', '1', 'yes']) {
        expect(MapLayersStore.countyLinesFrom(stored), isFalse, reason: stored);
      }
      await settings.setValue('map.countyLines', 'true');
      await settings.remove('map.countyLines');
      expect(await store.countyLines(), isFalse);
    });

    test('S04-45 AC2: watching it emits the stored value and each change, '
        'once each', () async {
      final seen = <bool>[];
      final subscription = store.watchCountyLines().listen(seen.add);
      await pumpEventQueue();
      await store.setCountyLines(true);
      await pumpEventQueue();
      await store.setCountyLines(true);
      await pumpEventQueue();
      await store.setCountyLines(false);
      await pumpEventQueue();
      await subscription.cancel();
      expect(seen, [false, true, false]);
    });

    test('S04-45 AC2: it is read again after a restart (the database closed '
        'and opened again)', () async {
      // Another database beside the in-memory one, opened one at a time.
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false,
      );
      final dir = Directory.systemTemp.createTempSync('county_lines_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/app.sqlite');
      final first = AppDatabase(NativeDatabase(file));
      final before = MapLayersStore(
        LocalSettingsRepository(first, clock: data.stamps.clock),
      );
      expect(await before.countyLines(), isFalse);
      await before.setCountyLines(true);
      await first.close();

      final second = AppDatabase(NativeDatabase(file));
      addTearDown(second.close);
      final after = MapLayersStore(
        LocalSettingsRepository(second, clock: data.stamps.clock),
      );
      expect(await after.countyLines(), isTrue);
    });

    test('S04-45 AC2: it is in local_settings, a local table that is never '
        'synced, and in no other table', () {
      final table = tableRegistry['local_settings'];
      expect(table.scope, TableScope.local);
      expect(table.isShared, isFalse);
      expect(
        Directory('lib/core/data')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => f.readAsStringSync().contains("'map.countyLines'"))
            .map((f) => f.path.replaceAll(r'\', '/'))
            .toList(),
        ['lib/core/data/repositories/local_settings_repository.dart'],
      );
    });

    test('S04-45 AC2: it isn\'t in SettingKeys.clearedByRestore, so a '
        'restored backup keeps it (D34)', () async {
      expect(SettingKeys.clearedByRestore, isNot(contains('map.countyLines')));
      await store.setCountyLines(true);
      // What a restore (S03-26) and Android's backup (S04-21) run.
      await DeviceIdentity(
        store: FakeDeviceIdStore('0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d'),
        settings: settings,
      ).renew();
      expect(await store.countyLines(), isTrue);
      expect(await settings.getValue('map.countyLines'), 'true');
    });
  });
}
