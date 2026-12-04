// QA round 2 for v0.4.0, S04-21: what a restored phone forgets. The
// renewal's order (clear, then the id in the setting, then in the file) is
// checked against a crash at each step, and against the reminders' first
// run at start, which reads and writes one of the cleared keys
// (`reminders.scheduledAt`) while `ensure` runs.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';

import '../../support/test_app.dart';
import 'data_test_helpers.dart';

/// The other phone's device id, in the database Android's backup brought.
const _otherPhone = '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d';

/// This phone's id, in its device id file.
const _thisPhone = '7d1e2f3a-4b5c-4d6e-8f70-8192a3b4c5d6';

const _records = {
  SettingKeys.remindersPermissionAsked: 'true',
  SettingKeys.locationAskedForEntries: 'true',
  SettingKeys.locationPermissionAsked: 'true',
  SettingKeys.remindersScheduledAt: '{"1":"2026-12-01T14:00:00.000Z"}',
};

/// Fails the [failAt]th removal (1-based) once, as a crash part way
/// through the clearing would leave it.
class _CrashingSettings extends LocalSettingsRepository {
  _CrashingSettings(super.db, {required super.clock});

  int? failAt;
  var _removals = 0;

  @override
  Future<void> remove(String key) async {
    _removals++;
    if (_removals == failAt) {
      failAt = null;
      throw StateError('crash');
    }
    await super.remove(key);
  }
}

/// Fails the first write of the file once.
class _CrashingStore extends FakeDeviceIdStore {
  _CrashingStore(super.id);

  var crashOnWrite = true;

  @override
  Future<void> write(String deviceId) async {
    if (crashOnWrite) {
      crashOnWrite = false;
      throw StateError('crash');
    }
    await super.write(deviceId);
  }
}

void main() {
  group('QA S04-21 AC3: a crash at each step of the renewal', () {
    late TestData data;
    late _CrashingSettings settings;

    setUp(() {
      data = TestData();
      settings = _CrashingSettings(data.db, clock: data.stamps.clock);
    });
    tearDown(() => data.close());

    Future<Map<String, String?>> records() async => {
      for (final key in SettingKeys.clearedByRestore)
        key: await settings.getValue(key),
    };

    test('QA S04-21 AC3: a crash part way through the clearing: the next '
        'start clears the rest and renews', () async {
      await settings.setValues({
        SettingKeys.deviceId: _otherPhone,
        ..._records,
      });
      final store = FakeDeviceIdStore(_thisPhone);
      settings.failAt = 3;
      await expectLater(
        DeviceIdentity(store: store, settings: settings).ensure(),
        throwsStateError,
      );
      // Two records went before the crash; the id is untouched.
      expect(await settings.getValue(SettingKeys.deviceId), _otherPhone);
      expect((await records()).values.whereType<String>(), hasLength(2));

      final id = await DeviceIdentity(
        store: store,
        settings: settings,
      ).ensure();
      expect(id, isNot(_otherPhone));
      expect(id, isNot(_thisPhone));
      expect(await records(), {
        for (final key in SettingKeys.clearedByRestore) key: null,
      });
      expect(await settings.getValue(SettingKeys.deviceId), id);
      expect(store.id, id);
    });

    test('QA S04-21 AC3: a crash after the setting holds the new id and '
        'before the file does: the next start renews again, and the '
        'records a first run wrote meanwhile go too', () async {
      await settings.setValues({
        SettingKeys.deviceId: _otherPhone,
        ..._records,
      });
      final store = _CrashingStore(_thisPhone);
      await expectLater(
        DeviceIdentity(store: store, settings: settings).ensure(),
        throwsStateError,
      );
      final halfway = await settings.getValue(SettingKeys.deviceId);
      expect(halfway, isNot(_otherPhone));
      expect(store.id, _thisPhone, reason: 'the file was never written');
      // Before the next start, Home asked on this phone.
      await settings.setValue(SettingKeys.remindersPermissionAsked, 'true');

      final id = await DeviceIdentity(
        store: store,
        settings: settings,
      ).ensure();
      expect(id, isNot(halfway));
      expect(store.id, id);
      expect(await settings.getValue(SettingKeys.deviceId), id);
      // Cleared again: harmless, Home asks once more (Android shows no
      // dialog for a permission already granted).
      expect(
        await settings.getValue(SettingKeys.remindersPermissionAsked),
        isNull,
      );
    });

    test('QA S04-21 AC3 (recorded): the app\'s own restore of a backup '
        'from this same phone, with its id unchanged, crashing before the '
        'new id is stored: the copies still match, so the next start keeps '
        'the id and records left uncleared', () async {
      await settings.setValues({SettingKeys.deviceId: _thisPhone, ..._records});
      final store = FakeDeviceIdStore(_thisPhone);
      settings.failAt = 2;
      await expectLater(
        DeviceIdentity(store: store, settings: settings).renew(),
        throwsStateError,
      );
      final id = await DeviceIdentity(
        store: store,
        settings: settings,
      ).ensure();
      expect(id, _thisPhone);
      // The first record went; the rest are this phone's own.
      expect((await records()).values.whereType<String>(), hasLength(3));
    });
  });

  group('QA S04-21: the first start\'s reminder run beside ensure', () {
    test('QA S04-21 AC2: the reminders run before ensure clears '
        'reminders.scheduledAt: the next start schedules each reminder '
        'once more and cancels nothing; then all is quiet', () async {
      final app = TestApp(now: DateTime.utc(2026, 11, 29, 16));
      addTearDown(app.db.close);
      final property = await app.addProperty('Hilltop Ranch');
      await app.addPlan(
        property.id,
        practices: [practiceFields('Water bars', Activity.erosionControl)],
      );
      // The other phone's id and records came with the database; this
      // phone has no device id file and holds no notifications.
      await app.settings.setValues({
        SettingKeys.deviceId: _otherPhone,
        ..._records,
      });
      ReminderSync newSync() => ReminderSync(
        scheduler: app.notifications,
        properties: app.properties,
        plans: app.plans,
        entries: app.entries,
        completions: app.completions,
        reminders: ReminderRepository(
          app.db,
          clock: app.clock,
          currentUserId: app.settings.currentUserId,
        ),
        settings: app.settings,
        currentUserId: app.settings.currentUserId,
        now: () => DateTime.utc(2026, 11, 29, 10),
      );

      // First start: the reminders' run, then ensure.
      final first = newSync();
      await first.run();
      final held = {...app.notifications.held};
      expect(held, contains(scheduleEndsId));
      expect(
        await app.settings.getValue(SettingKeys.remindersScheduledAt),
        isNotNull,
      );
      await DeviceIdentity(
        store: app.deviceIds,
        settings: app.settings,
      ).ensure();
      expect(
        await app.settings.getValue(SettingKeys.remindersScheduledAt),
        isNull,
      );
      // The same run again (a write after ensure): nothing to do.
      app.notifications.clearCalls();
      await first.run();
      expect(app.notifications.calls, isEmpty);

      // The next start: each reminder is scheduled once more under its
      // own id, nothing is canceled, and the phone holds the same.
      final second = newSync();
      app.notifications.clearCalls();
      await second.run();
      expect(app.notifications.canceled, isEmpty);
      expect(
        app.notifications.scheduled.map((r) => r.id).toSet(),
        held.keys.toSet(),
      );
      expect(app.notifications.held, held);
      app.notifications.clearCalls();
      await second.run();
      expect(app.notifications.calls, isEmpty);
    });
  });
}
