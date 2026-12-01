// D03-100 follow-up: `reminders.scheduledAt`, the instants ReminderSync
// scheduled on a phone, describes that phone, so a restore through the app's
// own wiring clears it rather than carrying the old phone's instants.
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
import 'package:wildlife_plan_tracker/core/data/reminder_sync.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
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

  test('D03-100 follow-up: a restore clears reminders.scheduledAt, the old '
      "phone's scheduled instants, and keeps the restored data", () async {
    expect(ReminderSync.scheduledAtKey, 'reminders.scheduledAt');
    expect(SettingKeys.clearedByRestore, contains(ReminderSync.scheduledAtKey));

    final tmp = await Directory.systemTemp.createTemp('d03_100_restore_');
    addTearDown(() => tmp.delete(recursive: true));

    // Phone A scheduled its reminders, then exports.
    final a = _phone(tmp, 'a', FakeNotificationScheduler());
    final settingsA = a.read(localSettingsRepositoryProvider);
    await TestData(a.read(databaseProvider)).property('Home Ranch');
    await settingsA.setValue(
      ReminderSync.scheduledAtKey,
      '{"479714355":"2026-12-01T14:00:00.000Z"}',
    );
    final zip =
        (await a
                .read(backupServiceProvider)
                .export(localDate: DateTime(2026, 3, 14)))
            .copySync(p.join(tmp.path, 'backup.zip'));
    a.dispose();

    // Phone B restores A's backup.
    final b = _phone(tmp, 'b', FakeNotificationScheduler());
    final service = b.read(backupServiceProvider);
    await service.restore(await service.prepareRestore(zip));

    final settingsB = b.read(localSettingsRepositoryProvider);
    expect(await settingsB.getValue(ReminderSync.scheduledAtKey), isNull);
    final properties = await b
        .read(databaseProvider)
        .select(b.read(databaseProvider).properties)
        .get();
    expect(properties.map((row) => row.name), ['Home Ranch']);
    b.dispose();
  });
}
