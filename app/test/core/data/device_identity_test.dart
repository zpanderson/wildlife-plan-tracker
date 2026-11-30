// S03-22 AC1 and AC2: the device id, kept apart from the actor id.
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';

import '../../support/test_app.dart' show FakeDeviceIdStore;
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late LocalSettingsRepository settings;
  late FakeDeviceIdStore store;
  late DeviceIdentity identity;

  setUp(() {
    data = TestData();
    settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
    store = FakeDeviceIdStore();
    identity = DeviceIdentity(store: store, settings: settings);
  });
  tearDown(() => data.close());

  Future<String?> stored() => settings.getValue(SettingKeys.deviceId);

  group('S03-22 AC1', () {
    test('S03-22 AC1: a first start creates a UUID v4 device id, in the file and in local_settings as deviceId', () async {
      final id = await identity.ensure();

      expect(id, isUuidV4);
      expect(store.id, id);
      expect(await stored(), id);
      final rows = await data.db
          .customSelect(
            'SELECT value FROM local_settings WHERE key = ?',
            variables: [const Variable('deviceId')],
          )
          .get();
      expect([for (final r in rows) r.read<String>('value')], [id]);
    });

    test('S03-22 AC1: the device id is not the actor id', () async {
      final actor = await settings.currentUserId();
      final id = await identity.ensure();
      expect(id, isNot(actor));
      expect(actor, startsWith('local:'));
      expect(id, isNot(startsWith('local:')));
    });

    test('S03-22 AC1: two installs get different device ids', () async {
      final other = TestData();
      addTearDown(other.close);
      final otherId = await DeviceIdentity(
        store: FakeDeviceIdStore(),
        settings: LocalSettingsRepository(other.db, clock: other.stamps.clock),
      ).ensure();
      expect(await identity.ensure(), isNot(otherId));
    });
  });

  group('S03-22 AC2', () {
    test('S03-22 AC2: when the file and local_settings match, the id is kept and nothing is written', () async {
      final first = await identity.ensure();
      final writes = store.writes;
      final updatedAt = await _updatedAt(data);
      data.stamps.advance(const Duration(minutes: 5));

      expect(await identity.ensure(), first);
      expect(
        await DeviceIdentity(store: store, settings: settings).ensure(),
        first,
      );
      expect(store.writes, writes);
      expect(await _updatedAt(data), updatedAt);
    });

    test('S03-22 AC2: a missing file (a database restored onto a new phone) gives a new id in both, and currentUserId is unchanged', () async {
      final actor = await settings.currentUserId();
      final first = await identity.ensure();
      store.id = null;

      final renewed = await identity.ensure();

      expect(renewed, isUuidV4);
      expect(renewed, isNot(first));
      expect(store.id, renewed);
      expect(await stored(), renewed);
      expect(await settings.currentUserId(), actor);
      expect(
        await LocalSettingsRepository(
          data.db,
          clock: data.stamps.clock,
        ).currentUserId(),
        actor,
      );
    });

    test('S03-22 AC2: a file that differs from local_settings (another phone\'s database) gives a new id in both', () async {
      final actor = await settings.currentUserId();
      await identity.ensure();
      // The database now holds another phone's id.
      await settings.setValue(
        SettingKeys.deviceId,
        '11111111-2222-4333-8444-555555555555',
      );
      final mine = store.id;

      final renewed = await identity.ensure();

      expect(renewed, isNot(mine));
      expect(renewed, isNot('11111111-2222-4333-8444-555555555555'));
      expect(store.id, renewed);
      expect(await stored(), renewed);
      expect(await settings.currentUserId(), actor);
    });

    test('S03-22 AC2: a database from before this story (no deviceId) with the file present gives a new id', () async {
      store.id = '11111111-2222-4333-8444-555555555555';
      final renewed = await identity.ensure();
      expect(renewed, isNot('11111111-2222-4333-8444-555555555555'));
      expect(store.id, renewed);
      expect(await stored(), renewed);
    });

    test('S03-22 AC2: a removed deviceId setting, or a file that holds no UUID, gives a new id', () async {
      final first = await identity.ensure();
      await settings.remove(SettingKeys.deviceId);
      final second = await identity.ensure();
      expect(second, isNot(first));
      expect(await stored(), second);

      store.id = 'not-a-uuid';
      await settings.setValue(SettingKeys.deviceId, 'not-a-uuid');
      final third = await identity.ensure();
      expect(third, isUuidV4);
      expect(await stored(), third);
    });

    test('S03-22 AC2: renew makes a new id and stores it in both (S03-26 calls it after a restore)', () async {
      final first = await identity.ensure();
      final renewed = await identity.renew();
      expect(renewed, isNot(first));
      expect(store.id, renewed);
      expect(await stored(), renewed);
      expect(await identity.ensure(), renewed);
    });
  });

  group('S03-22 AC1: deviceIdProvider', () {
    test('S03-22 AC1: the provider works the id out once and gives the same id to every reader', () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(data.db),
          clockProvider.overrideWithValue(data.stamps.clock),
          deviceIdStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(container.dispose);

      final id = await container.read(deviceIdProvider.future);
      expect(await container.read(deviceIdProvider.future), id);
      expect(store.writes, 1);
      expect(store.id, id);
      expect(await stored(), id);
    });
  });

  group('S03-22 AC1: FileDeviceIdStore', () {
    late Directory root;
    late FileDeviceIdStore files;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('device_id_store');
      files = FileDeviceIdStore(() async => root);
    });
    tearDown(() => root.delete(recursive: true));

    test('S03-22 AC1: the id is kept in device_id in the app\'s folder, beside the database', () async {
      expect(await files.read(), isNull);
      await files.write('0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d');
      expect(
        File(p.join(root.path, 'device_id')).readAsStringSync(),
        '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d',
      );
      expect(await files.read(), '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d');
      await files.write('9a8b7c6d-5e4f-4a3b-9c2d-1e0f9a8b7c6d');
      expect(await files.read(), '9a8b7c6d-5e4f-4a3b-9c2d-1e0f9a8b7c6d');
    });

    test(
      'S03-22 AC1: an empty or padded file reads as missing or trimmed',
      () async {
        final file = File(p.join(root.path, 'device_id'));
        file.writeAsStringSync('  \n');
        expect(await files.read(), isNull);
        file.writeAsStringSync(' 0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d\n');
        expect(await files.read(), '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d');
      },
    );

    test('S03-22 AC1: on real files, a first start and a restored database work end to end', () async {
      final identity = DeviceIdentity(store: files, settings: settings);
      final first = await identity.ensure();
      expect(await identity.ensure(), first);
      File(p.join(root.path, 'device_id')).deleteSync();
      final renewed = await identity.ensure();
      expect(renewed, isNot(first));
      expect(await files.read(), renewed);
    });
  });
}

Future<String> _updatedAt(TestData data) async =>
    (await data.db
            .customSelect(
              "SELECT updated_at FROM local_settings WHERE key = 'deviceId'",
            )
            .getSingle())
        .read<String>('updated_at');
