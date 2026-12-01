// QA, Sprint 3 round 4: S03-26 AC6 through the app's own wiring
// (`backupServiceProvider`, `databaseProvider` with drift_flutter, the
// device id file and `local_settings`), with only path_provider's folders
// faked. The developer's service tests use their own reopen and
// after-restore steps; this checks the ones the app runs.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';

import '../data/backup_support.dart';
import '../data/data_test_helpers.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

/// One phone: its app folder and cache folder, which path_provider gives.
class _Phone {
  _Phone(Directory tmp, String name)
    : docs = Directory(p.join(tmp.path, name, 'app_flutter'))
        ..createSync(recursive: true),
      cache = Directory(p.join(tmp.path, name, 'cache'))
        ..createSync(recursive: true);

  final Directory docs;
  final Directory cache;

  /// The app's providers, with path_provider pointing at this phone.
  ProviderContainer start() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (call) async {
          return switch (call.method) {
            'getApplicationDocumentsDirectory' => docs.path,
            'getTemporaryDirectory' => cache.path,
            _ => null,
          };
        });
    return ProviderContainer();
  }

  Map<String, List<int>> files() => {
    for (final folder in ['documents', 'photos'])
      if (Directory(p.join(docs.path, folder)).existsSync())
        for (final e in Directory(
          p.join(docs.path, folder),
        ).listSync(recursive: true))
          if (e is File)
            p.posix.joinAll(p.split(p.relative(e.path, from: docs.path))): e
                .readAsBytesSync(),
  };
}

Map<String, String> _settings(Map<String, List<Map<String, Object?>>> rows) => {
  for (final row in rows['local_settings']!)
    if (row['deleted_at'] == null)
      row['key']! as String: row['value']! as String,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null),
  );

  test('QA S03-26 AC6: through the app\'s providers, a restore reopens the '
      'database, every screen\'s providers read the backup\'s rows, the '
      'person is the backup\'s, the device id is new in the file and the '
      'database, and the reminders come along (Q97)', () async {
    final tmp = await Directory.systemTemp.createTemp('qa_s03_26_providers_');
    addTearDown(() => tmp.delete(recursive: true));

    // Phone A: data, a stored file, its person and its device id; export.
    final phoneA = _Phone(tmp, 'a');
    final a = phoneA.start();
    final dbA = a.read(databaseProvider);
    final data = TestData(dbA);
    final property = await data.property('Home Ranch');
    await data.entries.add(
      EntryFields(
        propertyId: property.id,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 3, 1),
        description: 'Spotlight count',
      ),
    );
    await ReminderRepository(
      dbA,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    ).add(
      ReminderFields(
        propertyId: property.id,
        ruleKind: ReminderRuleKind.weekly,
        timeOfDay: 7 * 60,
        weekdays: const [6],
        title: 'Fill the feeders',
      ),
    );
    final fileA = File(
      p.join(phoneA.docs.path, 'documents', property.id, '${newUuid()}.pdf'),
    )..createSync(recursive: true);
    fileA.writeAsStringSync('%PDF-1.4 plan');
    final userA = await a.read(currentUserIdProvider)();
    await a
        .read(localSettingsRepositoryProvider)
        .setValue(SettingKeys.lastPropertyId, property.id);
    final deviceA = await a.read(deviceIdProvider.future);
    final zip =
        (await a
                .read(backupServiceProvider)
                .export(localDate: DateTime(2026, 3, 14)))
            .copySync(p.join(tmp.path, 'backup.zip'));
    final rowsA = await rowsOf(dbA);
    final filesA = phoneA.files();
    a.dispose();

    // Phone B, used once: its own person, device id and a property.
    final phoneB = _Phone(tmp, 'b');
    final b = phoneB.start();
    final dbBefore = b.read(databaseProvider);
    final userB = await b.read(currentUserIdProvider)();
    final deviceB = await b.read(deviceIdProvider.future);
    await TestData(dbBefore).property('Phone Ranch');
    final rowsBefore = await rowsOf(dbBefore);
    expect(userB, isNot(userA));

    final service = b.read(backupServiceProvider);
    await service.restore(await service.prepareRestore(zip));

    final dbAfter = b.read(databaseProvider);
    expect(identical(dbAfter, dbBefore), isFalse);
    final rowsAfter = await rowsOf(dbAfter);
    expect(
      {...rowsAfter}..remove('local_settings'),
      {...rowsA}..remove('local_settings'),
    );
    expect(rowsAfter['reminders'], hasLength(1));
    // The repositories the screens use read the new database.
    expect(
      (await b.read(propertyRepositoryProvider).getAll()).map((x) => x.name),
      ['Home Ranch'],
    );
    // The person is the backup's; the device id is new, in both places.
    expect(await b.read(currentUserIdProvider)(), userA);
    final deviceAfter = await b.read(deviceIdProvider.future);
    expect(deviceAfter, isNot(deviceA));
    expect(deviceAfter, isNot(deviceB));
    expect(
      await FileDeviceIdStore(() async => phoneB.docs).read(),
      deviceAfter,
    );
    final settings = _settings(rowsAfter);
    expect(settings[SettingKeys.deviceId], deviceAfter);
    expect(settings[SettingKeys.lastPropertyId], property.id);
    expect(settings[SettingKeys.currentUserId], userA);
    // The files are A's, and B's old database is the before-restore copy.
    expect(phoneB.files(), filesA);
    final bak = File(p.join(phoneB.docs.path, beforeRestoreName));
    expect(bak.existsSync(), isTrue);
    expect(
      Directory(phoneB.docs.path)
          .listSync()
          .map((e) => p.basename(e.path))
          .where(
            (n) => n.startsWith(restoreStagingPrefix) || n.endsWith('.part'),
          ),
      isEmpty,
    );
    expect(rowsBefore['properties']!.single['name'], 'Phone Ranch');
    b.dispose();
  });
}
