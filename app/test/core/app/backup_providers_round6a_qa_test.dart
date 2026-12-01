// QA, Sprint 3 round 6a: S03-26 AC5 and AC6, D03-52, through the app's own
// backupServiceProvider, whose openDatabase is openAppDatabase(path:)
// (drift_flutter's connection and AppDatabase's migration), with only
// path_provider's folders faked. The developer's service tests open the
// staged database on a plain NativeDatabase; this checks the open the app
// runs refuses a crafted backup, and upgrades an older one, in the staging
// folder before anything changes.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';

import '../../drift/app_database/generated/schema_v1.dart' as v1;
import '../data/backup_support.dart';
import '../data/data_test_helpers.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

File _backupOf(String path, List<int> database, {required int schema}) {
  final manifest = BackupManifest(
    createdAt: backupTime,
    schemaVersion: schema,
    files: [
      BackupFile(
        path: databaseEntryName,
        size: database.length,
        sha256: sha256.convert(database).toString(),
      ),
    ],
  ).encode();
  return writeZip(path, [
    ArchiveFile.string(manifestEntryName, manifest),
    ArchiveFile.bytes(databaseEntryName, database),
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null),
  );

  test(
    'QA S03-26 AC5 AC6 D03-52: through the app\'s providers (drift_flutter '
    'on the staged copy), a v1 backup whose upgrade fails, and a schema 2 '
    'backup with a trigger of its own, are refused as damaged with nothing '
    'on the phone changed; a good v1 backup is upgraded and restored',
    () async {
      final tmp = await Directory.systemTemp.createTemp('qa_s03_26_r6a_prov_');
      addTearDown(() => tmp.delete(recursive: true));
      final docs = Directory(p.join(tmp.path, 'app_flutter'))..createSync();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_pathProvider, (call) async {
            return switch (call.method) {
              'getApplicationDocumentsDirectory' => docs.path,
              'getTemporaryDirectory' => p.join(tmp.path, 'cache'),
              _ => null,
            };
          });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final db = container.read(databaseProvider);
      await TestData(db).property('Phone Ranch');
      final before = await rowsOf(db);

      // A v1 database with a property, and an entry, or an entry whose
      // property doesn't exist.
      Future<List<int>> v1Bytes(String name, {required bool broken}) async {
        const user = 'local:11111111-2222-4333-8444-555555555555';
        const t0 = '2025-03-14T10:30:15.123Z';
        final file = File(p.join(tmp.path, '$name.sqlite'));
        final old = v1.DatabaseAtV1(NativeDatabase(file));
        final property = newUuid();
        await old
            .into(old.properties)
            .insert(
              v1.PropertiesData(
                id: property,
                createdAt: t0,
                createdBy: user,
                updatedAt: t0,
                updatedBy: user,
                name: 'Old Ranch',
                county: 'llano',
                accountNumbers: '[]',
                owners: '[]',
              ),
            );
        await old
            .into(old.logEntries)
            .insert(
              v1.LogEntriesData(
                id: newUuid(),
                createdAt: t0,
                createdBy: user,
                updatedAt: t0,
                updatedBy: user,
                propertyId: broken ? newUuid() : property,
                activity: 'census',
                startDate: '2025-02-01',
                endDate: '2025-02-01',
                description: 'Count',
              ),
            );
        await old.close();
        return file.readAsBytesSync();
      }

      // A schema 2 database with a trigger of its own.
      final triggered = File(p.join(tmp.path, 'trigger.sqlite'));
      final source = AppDatabase(NativeDatabase(triggered));
      await TestData(source).property('Source Ranch');
      await source.customStatement(
        'CREATE TRIGGER qa_t AFTER UPDATE ON log_entries '
        'BEGIN DELETE FROM practice_completions; END',
      );
      await source.close();

      final service = container.read(backupServiceProvider);
      for (final (name, zip) in [
        (
          'v1 whose upgrade fails',
          _backupOf(
            p.join(tmp.path, 'broken.zip'),
            await v1Bytes('broken', broken: true),
            schema: 1,
          ),
        ),
        (
          'schema 2 with a trigger',
          _backupOf(
            p.join(tmp.path, 'trigger.zip'),
            triggered.readAsBytesSync(),
            schema: 2,
          ),
        ),
      ]) {
        await expectLater(
          service.prepareRestore(zip),
          throwsA(
            isA<BackupException>().having(
              (e) => e.problem,
              'problem',
              BackupProblem.damaged,
            ),
          ),
          reason: name,
        );
        expect(await rowsOf(container.read(databaseProvider)), before);
        expect(
          docs
              .listSync()
              .map((e) => p.basename(e.path))
              .where(
                (n) =>
                    n.startsWith(restoreStagingPrefix) ||
                    n == beforeRestoreName ||
                    n == restoreMarkerName,
              ),
          isEmpty,
          reason: name,
        );
      }

      await service.restore(
        await service.prepareRestore(
          _backupOf(
            p.join(tmp.path, 'good.zip'),
            await v1Bytes('good', broken: false),
            schema: 1,
          ),
        ),
      );
      final after = container.read(databaseProvider);
      expect((await rowsOf(after))['properties']!.single['name'], 'Old Ranch');
      expect(await after.storedSchemaVersion(), after.schemaVersion);
    },
  );
}
