// QA round 8, S03-5 AC9 with S03-26 (Q97), through the app's own wiring:
// a restore clears `reminders.permissionAsked`, keeps the backup's reminder
// settings, and gives the new database a new ReminderSync and trigger.
// Only path_provider's folders and the phone's notifications are faked.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';

import 'package:wildlife_plan_tracker/core/platform/notification_scheduler.dart';

import '../../support/notification_fakes.dart';
import '../data/data_test_helpers.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

ProviderContainer _phone(Directory tmp, String name, NotificationScheduler s) {
  final docs = Directory(p.join(tmp.path, name, 'app_flutter'))
    ..createSync(recursive: true);
  final cache = Directory(p.join(tmp.path, name, 'cache'))
    ..createSync(recursive: true);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_pathProvider, (call) async {
        return switch (call.method) {
          'getApplicationDocumentsDirectory' => docs.path,
          'getTemporaryDirectory' => cache.path,
          _ => null,
        };
      });
  return ProviderContainer(
    overrides: [notificationSchedulerProvider.overrideWithValue(s)],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null),
  );

  test('QA S03-5 AC9 (Q97): a restore clears reminders.permissionAsked, '
      'keeps the backup\'s reminder settings, and the new database gets a new '
      'ReminderSync and trigger', () async {
    final tmp = await Directory.systemTemp.createTemp('qa_s03_5_restore_');
    addTearDown(() => tmp.delete(recursive: true));

    // Phone A asked once and set its reminders; it exports.
    final a = _phone(tmp, 'a', FakeNotificationScheduler());
    final settingsA = a.read(localSettingsRepositoryProvider);
    await TestData(a.read(databaseProvider)).property('Home Ranch');
    await settingsA.setValue(SettingKeys.remindersPermissionAsked, 'true');
    await ReminderSettings(time: 6 * 60 + 45, chores: false).save(settingsA);
    final zip =
        (await a
                .read(backupServiceProvider)
                .export(localDate: DateTime(2026, 3, 14)))
            .copySync(p.join(tmp.path, 'backup.zip'));
    a.dispose();

    // Phone B has asked too; it restores A's backup.
    final b = _phone(tmp, 'b', FakeNotificationScheduler());
    await b
        .read(localSettingsRepositoryProvider)
        .setValue(SettingKeys.remindersPermissionAsked, 'true');
    final syncBefore = b.read(reminderSyncProvider);
    final triggers = <ReminderSyncTrigger>[];
    final listener = b.listen<ReminderSyncTrigger>(
      reminderSyncTriggerProvider,
      (_, trigger) => triggers.add(trigger),
      fireImmediately: true,
    );
    final service = b.read(backupServiceProvider);
    await service.restore(await service.prepareRestore(zip));

    final settingsB = b.read(localSettingsRepositoryProvider);
    expect(
      await settingsB.getValue(SettingKeys.remindersPermissionAsked),
      isNull,
    );
    final restored = await ReminderSettings.load(settingsB);
    expect(restored.time, 6 * 60 + 45);
    expect(restored.chores, isFalse);
    expect(identical(b.read(reminderSyncProvider), syncBefore), isFalse);
    // AppStartUp's listener hears the new database's trigger.
    b.read(reminderSyncTriggerProvider);
    expect(triggers.length, greaterThanOrEqualTo(2));
    expect(identical(triggers.last, triggers.first), isFalse);
    listener.close();
    b.dispose();
  });
}
