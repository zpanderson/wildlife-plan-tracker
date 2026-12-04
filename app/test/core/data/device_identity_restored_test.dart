// S04-21: a database that arrives from another phone, by the app's own
// restore or by Android's backup, forgets that phone's "already asked"
// records when the device id is renewed.
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';

import '../../support/test_app.dart' show FakeDeviceIdStore;
import 'data_test_helpers.dart';

/// The other phone's device id, in the database Android's backup brought.
const _otherPhone = '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d';

/// Another id, in a device id file that doesn't match the database.
const _staleFile = '7d1e2f3a-4b5c-4d6e-8f70-8192a3b4c5d6';

/// The new id a renewal makes in these tests.
const _newId = '3c9a8b7d-6e5f-4a3b-9c2d-1e0f9a8b7c6d';

/// The "already asked" records and the reminders' instants the other phone
/// left in the database.
const _otherPhonesRecords = {
  SettingKeys.remindersPermissionAsked: 'true',
  SettingKeys.locationAskedForEntries: 'true',
  SettingKeys.locationPermissionAsked: 'true',
  SettingKeys.remindersScheduledAt: '{"479714355":"2026-12-01T14:00:00.000Z"}',
};

/// Settings outside [SettingKeys.clearedByRestore], which a renewal keeps.
const _otherSettings = {
  SettingKeys.lastPropertyId: 'P1',
  '${SettingKeys.mapFiltersPrefix}P1': '{"year":2026}',
  ReminderSettingKeys.time: '07:30',
  ReminderSettingKeys.monthly: 'false',
  SettingKeys.changesSeq: '42',
};

/// Records each removal and write, in order; with [crashOnDeviceId], the
/// first write of the device id setting fails, as a crash after the
/// records are cleared and before the id is stored would leave it.
class _Recording extends LocalSettingsRepository {
  _Recording(super.db, {required super.clock});

  final log = <String>[];
  var crashOnDeviceId = false;

  @override
  Future<void> remove(String key) async {
    log.add('remove $key');
    await super.remove(key);
  }

  @override
  Future<void> setValues(Map<String, String> values) async {
    if (crashOnDeviceId && values.containsKey(SettingKeys.deviceId)) {
      crashOnDeviceId = false;
      throw StateError('crash');
    }
    for (final key in values.keys) {
      log.add('set $key');
    }
    await super.setValues(values);
  }
}

void main() {
  late TestData data;
  late _Recording settings;

  setUp(() {
    data = TestData();
    settings = _Recording(data.db, clock: data.stamps.clock);
  });
  tearDown(() => data.close());

  /// The database as Android's backup restores it: the other phone's id
  /// and records, and [_otherSettings].
  Future<void> restoredByAndroid() async {
    await settings.setValues({
      SettingKeys.deviceId: _otherPhone,
      ..._otherPhonesRecords,
      ..._otherSettings,
    });
    settings.log.clear();
  }

  Future<Map<String, String?>> values(Iterable<String> keys) async => {
    for (final key in keys) key: await settings.getValue(key),
  };

  final cleared = {for (final key in SettingKeys.clearedByRestore) key: null};

  /// Every `local_settings` row with a key in [SettingKeys.clearedByRestore],
  /// removed ones included.
  Future<int> clearedRows() async =>
      (await data.db
              .customSelect(
                'SELECT key FROM local_settings WHERE key IN '
                '(${[for (final _ in SettingKeys.clearedByRestore) '?'].join(', ')})',
                variables: [
                  for (final key in SettingKeys.clearedByRestore) Variable(key),
                ],
              )
              .get())
          .length;

  DeviceIdentity identity(FakeDeviceIdStore store) => DeviceIdentity(
    store: store,
    settings: settings,
    newDeviceId: () => _newId,
  );

  group('S04-21 AC1: DeviceIdentity.renew clears the phone\'s records', () {
    test('S04-21 AC1: clearedByRestore holds the three "already asked" '
        'records, and the reminders\' instants', () {
      expect(
        SettingKeys.clearedByRestore,
        containsAll([
          'reminders.permissionAsked',
          'location.askedForEntries',
          'location.permissionAsked',
        ]),
      );
      expect(
        SettingKeys.clearedByRestore,
        contains(ReminderSync.scheduledAtKey),
      );
    });

    test('S04-21 AC1: renew removes every key in clearedByRestore before it '
        'stores the new id, in the setting and then the file', () async {
      await restoredByAndroid();
      final store = FakeDeviceIdStore(_otherPhone);
      expect(await identity(store).renew(), _newId);

      expect(await values(SettingKeys.clearedByRestore), cleared);
      expect(await settings.getValue(SettingKeys.deviceId), _newId);
      expect(store.id, _newId);
      expect(settings.log, [
        for (final key in SettingKeys.clearedByRestore) 'remove $key',
        'set ${SettingKeys.deviceId}',
      ]);
    });
  });

  test('S04-21 AC1: core/app/backup.dart no longer loops over the keys; '
      'its restore clears them through DeviceIdentity.renew', () {
    final source = File('lib/core/app/backup.dart').readAsStringSync();
    expect(source, isNot(contains('in SettingKeys.clearedByRestore')));
    expect(source, isNot(contains('.remove(')));
    expect(source, contains(').renew();'));
  });

  group('S04-21 AC2: a database Android\'s backup brought', () {
    test('S04-21 AC2: with the device id file missing, ensure renews the id '
        'and the records are gone', () async {
      await restoredByAndroid();
      final store = FakeDeviceIdStore();
      expect(await identity(store).ensure(), _newId);
      expect(await values(SettingKeys.clearedByRestore), cleared);
      expect(store.id, _newId);
    });

    test('S04-21 AC2: with the file holding another id, ensure renews the id '
        'and the records are gone', () async {
      await restoredByAndroid();
      final store = FakeDeviceIdStore(_staleFile);
      expect(await identity(store).ensure(), _newId);
      expect(await values(SettingKeys.clearedByRestore), cleared);
      expect(store.id, _newId);
    });

    test('S04-21 AC2: on the same phone (the file and the setting match), '
        'ensure keeps the id and the records', () async {
      await restoredByAndroid();
      final store = FakeDeviceIdStore(_otherPhone);
      expect(await identity(store).ensure(), _otherPhone);
      expect(await values(_otherPhonesRecords.keys), _otherPhonesRecords);
      expect(settings.log, isEmpty);
    });
  });

  group('S04-21 AC3: a crash, clearing twice, and a first start', () {
    test('S04-21 AC3: a crash between clearing the records and storing the '
        'id: the next start clears them and renews again', () async {
      await restoredByAndroid();
      final store = FakeDeviceIdStore();
      settings.crashOnDeviceId = true;
      await expectLater(identity(store).ensure(), throwsStateError);
      expect(await values(SettingKeys.clearedByRestore), cleared);
      expect(await settings.getValue(SettingKeys.deviceId), _otherPhone);
      expect(store.id, isNull);

      // This start's form asked again before the next start.
      await settings.setValue(SettingKeys.locationAskedForEntries, 'true');
      settings.log.clear();

      // The next start: the id's two copies still differ.
      expect(await identity(store).ensure(), _newId);
      expect(settings.log, [
        for (final key in SettingKeys.clearedByRestore) 'remove $key',
        'set ${SettingKeys.deviceId}',
      ]);
      expect(await values(SettingKeys.clearedByRestore), cleared);
      expect(await settings.getValue(SettingKeys.deviceId), _newId);
      expect(store.id, _newId);
    });

    test('S04-21 AC3: clearing twice is harmless', () async {
      await restoredByAndroid();
      final store = FakeDeviceIdStore();
      await identity(store).renew();
      final rows = await clearedRows();
      await identity(store).renew();
      expect(await values(SettingKeys.clearedByRestore), cleared);
      expect(await clearedRows(), rows, reason: 'no new rows');
      expect(await values(_otherSettings.keys), _otherSettings);
      expect(await settings.getValue(SettingKeys.deviceId), _newId);
    });

    test(
      'S04-21 AC3: a first start on a fresh install clears nothing',
      () async {
        final store = FakeDeviceIdStore();
        expect(await identity(store).ensure(), _newId);
        expect(await clearedRows(), 0, reason: 'no row written or removed');
        expect(await settings.getValue(SettingKeys.deviceId), _newId);
        expect(store.id, _newId);
        // The next start keeps the id and touches nothing.
        settings.log.clear();
        expect(await identity(store).ensure(), _newId);
        expect(settings.log, isEmpty);
      },
    );
  });

  group('S04-21 AC4: a renewal keeps the other settings', () {
    test('S04-21 AC4: lastPropertyId, the map filters, the reminder settings '
        'and changes.seq are kept', () async {
      await restoredByAndroid();
      final actor = await settings.currentUserId();
      await identity(FakeDeviceIdStore()).ensure();
      expect(await values(_otherSettings.keys), _otherSettings);
      expect(await settings.currentUserId(), actor);
      expect(
        await values(SettingKeys.clearedByRestore),
        cleared,
        reason: 'only these go',
      );
    });
  });
}
