// QA, Sprint 3 round 4: S03-26 AC4, AC6 and AC7, and the store lock.
// - A restore stopped inside each step of the swap (the process frozen
//   there, as a kill leaves it), and the next start.
// - The round trip with this phone's real identity: rows, files and
//   SHA-256s, a new device id, the person kept, per-phone settings (Q97).
// - An older (schema v1) backup, and a backup whose database the app can't
//   open (D03-52; skipped with the ID until the fix, it runs now).
// - The start-up sweep, the start's clean-up and an export racing a
//   restore.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/backup_service.dart'
    show PreparedRestore;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';

import '../../drift/app_database/generated/schema_v1.dart' as v1;
import 'backup_support.dart';
import 'data_test_helpers.dart';

Matcher _refused(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

String _sha(List<int> bytes) => sha256.convert(bytes).toString();

/// The manifest of [zip].
Map<String, Object?> _manifestOf(File zip) => jsonDecode(
  utf8.decode(zipEntries(zip).firstWhere((e) => e.$1 == manifestEntryName).$2),
) as Map<String, Object?>;

/// A backup zip at [path] holding [files] and a manifest for them.
File _backupOf(
  String path,
  List<(String, List<int>)> files, {
  required int schemaVersion,
}) {
  final manifest = BackupManifest(
    createdAt: backupTime,
    schemaVersion: schemaVersion,
    files: [
      for (final (name, bytes) in files)
        BackupFile(path: name, size: bytes.length, sha256: _sha(bytes)),
    ],
  ).encode();
  return writeZip(path, [
    ArchiveFile.string(manifestEntryName, manifest),
    for (final (name, bytes) in files) ArchiveFile.bytes(name, bytes),
  ]);
}

/// Rows of every table but `local_settings`, which a restore's new device
/// id changes.
Map<String, List<Map<String, Object?>>> _shared(
  Map<String, List<Map<String, Object?>>> rows,
) => {...rows}..remove('local_settings');

/// `local_settings` as key → value, live rows only.
Map<String, String> _settings(Map<String, List<Map<String, Object?>>> rows) => {
  for (final row in rows['local_settings']!)
    if (row['deleted_at'] == null)
      row['key']! as String: row['value']! as String,
};

DeviceIdentity _identity(BackupApp app) => DeviceIdentity(
  store: FileDeviceIdStore(() async => app.root),
  settings: LocalSettingsRepository(app.db, clock: () => backupTime),
);

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late File backup;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s03_26_restore_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    final settings = LocalSettingsRepository(
      source.db,
      clock: () => backupTime,
    );
    await settings.currentUserId();
    await settings.setValue(
      SettingKeys.lastPropertyId,
      (await source.rows())['properties']!.single['id']! as String,
    );
    await _identity(source).ensure();
    backup = await source.service().export(localDate: DateTime(2026, 3, 14));
    // Kept outside the cache, which the next export empties.
    backup = backup.copySync(p.join(tmp.path, 'backup.zip'));
  });

  tearDown(() async {
    await source.close();
    await tmp.delete(recursive: true);
  });

  /// A phone that has been used: its own property, files, person and device
  /// id.
  Future<BackupApp> usedPhone(String name) async {
    final app = BackupApp(Directory(p.join(tmp.path, name)));
    await app.seed(name: 'Phone Ranch');
    await LocalSettingsRepository(
      app.db,
      clock: () => backupTime,
    ).currentUserId();
    await _identity(app).ensure();
    return app;
  }

  Future<Map<String, List<Map<String, Object?>>>> rowsAt(String path) async {
    final db = AppDatabase(NativeDatabase(File(path)));
    try {
      return await rowsOf(db);
    } finally {
      await db.close();
    }
  }

  group('QA S03-26 AC7: a restore stopped inside each step', () {
    // S06-1 (2026-12-08): 10 steps, with the reports folder's move in.
    test('QA S03-26 AC7: frozen before each of the 10 steps (as a kill leaves '
        'it), before-restore.bak holds the old data; the next start finds '
        'the old data (before the marker) or the restored data, complete, '
        'with no staging folder', () async {
      final restoredRows = await source.rows();
      final restoredFiles = source.files();
      final steps = <String>[];
      for (var stop = 0; ; stop++) {
        final app = await usedPhone('stop$stop');
        final oldRows = await app.rows();
        final oldFiles = app.files();
        final oldId = await FileDeviceIdStore(() async => app.root).read();
        var calls = 0;
        final frozen = Completer<String>();
        final service = app.service(
          beforeSwapStep: (step) {
            if (calls++ == stop) {
              frozen.complete(step);
              return Completer<void>().future; // never comes back
            }
            return Future.value();
          },
          afterRestore: () async => _identity(app).renew(),
        );
        final prepared = await service.prepareRestore(backup);
        final step = await Future.any<String?>([
          frozen.future,
          service.restore(prepared).then((_) => null),
        ]);
        final reason = 'frozen at $step';
        final bak = p.join(app.root.path, beforeRestoreName);

        if (step != null) {
          // At the kill: the old database is already copied.
          expect(await rowsAt(bak), oldRows, reason: reason);
          expect(
            File(p.join(app.root.path, restoreMarkerName)).existsSync(),
            step != 'write marker',
            reason: reason,
          );
          if (step == 'move aside photos') {
            // Inside the swap: documents/ is the backup's, photos/ still
            // the phone's. Only the next start may open the app here.
            final files = app.files();
            for (final path in files.keys) {
              expect(
                files[path],
                path.startsWith('documents/')
                    ? restoredFiles[path]
                    : oldFiles[path],
                reason: '$reason: $path',
              );
            }
          }
          // The next start: main() finishes, then the database opens and
          // the start's clean-up runs.
          await finishPendingRestore(() async => app.root);
          final next = BackupApp(app.dir);
          await next.service().cleanUp();
          if (step == 'write marker') {
            expect(await next.rows(), oldRows, reason: reason);
            expect(next.files(), oldFiles, reason: reason);
            expect(
              await FileDeviceIdStore(() async => next.root).read(),
              oldId,
              reason: reason,
            );
          } else {
            expect(await next.rows(), restoredRows, reason: reason);
            expect(next.files(), restoredFiles, reason: reason);
            // A new id at the next start: the swap removed the file.
            expect(
              await FileDeviceIdStore(() async => next.root).read(),
              isNull,
              reason: reason,
            );
            final renewed = await _identity(next).ensure();
            expect(renewed, isNot(oldId), reason: reason);
          }
          expect(next.leftovers(), isEmpty, reason: reason);
          expect(await rowsAt(bak), oldRows, reason: reason);
          await next.close();
          steps.add(step);
          continue;
        }
        // Not frozen: it finished.
        expect(await app.rows(), isNot(oldRows));
        expect(app.files(), restoredFiles);
        expect(await rowsAt(bak), oldRows);
        await app.close();
        break;
      }
      expect(steps, [
        'write marker',
        'move aside documents',
        'move in documents',
        'move aside photos',
        'move in photos',
        // S06-1 (2026-12-08): built reports' folder. The phone has none yet,
        // so nothing is moved aside.
        'move in reports',
        'remove device_id',
        'move aside $databaseEntryName',
        'move in $databaseEntryName',
        'remove marker',
      ]);
      // Ten restores on disk: well inside 2 minutes alone, but past the
      // default 30 s under other agents' load (observation 173).
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('QA S03-26 AC7: stale -journal and -wal files beside the old '
        'database are removed before the restored one moves in, and it '
        'opens with the backup\'s rows', () async {
      final app = await usedPhone('sidecars');
      final seen = <String>[];
      final service = app.service(
        beforeSwapStep: (step) async {
          seen.add(step);
          if (step == 'remove device_id') {
            for (final suffix in ['-journal', '-wal']) {
              File(p.join(app.root.path, '$databaseEntryName$suffix'))
                  .writeAsBytesSync(List.filled(4096, 0x5a));
            }
          }
        },
      );
      await service.restore(await service.prepareRestore(backup));
      expect(seen, contains('remove $databaseEntryName-journal'));
      expect(seen, contains('remove $databaseEntryName-wal'));
      for (final suffix in ['-journal', '-wal', '-shm']) {
        expect(
          File(p.join(app.root.path, '$databaseEntryName$suffix')).existsSync(),
          isFalse,
        );
      }
      expect(await app.rows(), await source.rows());
      await app.close();
    });

    test('QA S03-26 AC7: a VACUUM INTO copy left half-written, and a staging '
        'folder with no marker, are cleaned up at the next start and the '
        'old data and the previous before-restore.bak stay', () async {
      final app = await usedPhone('half');
      final rows = await app.rows();
      final files = app.files();
      final bak = File(p.join(app.root.path, beforeRestoreName))
        ..writeAsStringSync('the previous copy');
      final prepared = await app.service().prepareRestore(backup);
      File('${bak.path}.part').writeAsStringSync('half a copy');
      // The phone stops here. The next start:
      await finishPendingRestore(() async => app.root);
      await app.service().cleanUp();
      expect(prepared.staging.existsSync(), isFalse);
      expect(File('${bak.path}.part').existsSync(), isFalse);
      expect(bak.readAsStringSync(), 'the previous copy');
      expect(await app.rows(), rows);
      expect(app.files(), files);
      await app.close();
    });

    // Observation 54, fixed (developer, 2026-12-01). These two tests
    // recorded the mix as it was: the app opened on the old database beside
    // the backup's documents. They now check that it never does.
    test('QA S03-26 AC7 (observation 54, fixed): when finishing fails at the '
        'next start too, and what the swap replaced can\'t all be found to '
        'undo it, the start is stuck: the marker stays and the app doesn\'t '
        'open its data; once the cause is gone, the next start finishes '
        'it', () async {
      final app = await usedPhone('mix');
      final restoredFiles = source.files();
      final frozen = Completer<void>();
      final service = app.service(
        beforeSwapStep: (step) {
          if (step == 'move aside photos') {
            frozen.complete();
            return Completer<void>().future;
          }
          return Future.value();
        },
      );
      final prepared = await service.prepareRestore(backup);
      unawaited(service.restore(prepared));
      await frozen.future;
      // Something at the next start makes the swap fail again: here the
      // folder the replaced data moves to can't be made, and the phone's
      // documents, already set aside, aren't where the swap put them.
      final replaced = p.join(prepared.staging.path, replacedFolderName);
      Directory(replaced).renameSync('$replaced-moved');
      File(replaced).writeAsStringSync('in the way');
      final recovery = await finishPendingRestore(() async => app.root);
      expect(recovery.result, RecoveryResult.stuck);
      expect(
        File(p.join(app.root.path, restoreMarkerName)).existsSync(),
        isTrue,
      );
      // main() shows the recovery screen; the app doesn't open its data.
      // Once the cause is gone, the start after that finishes it.
      File(replaced).deleteSync();
      Directory('$replaced-moved').renameSync(replaced);
      expect(
        (await finishPendingRestore(() async => app.root)).result,
        RecoveryResult.finished,
      );
      final third = BackupApp(app.dir);
      expect(await third.rows(), await source.rows());
      expect(third.files(), restoredFiles);
      await third.close();
    });

    test('QA S03-26 AC7 (observation 54, fixed): when the swap and its retry '
        'both fail and it can\'t be undone, the screen says to restart, and '
        'the database stays closed, so this session never reads a mix; the '
        'next start, with the cause gone, finishes it', () async {
      final app = await usedPhone('incomplete');
      final restoredFiles = source.files();
      late String replaced;
      var once = false;
      final service = app.service(
        beforeSwapStep: (step) async {
          if (step == 'move aside photos' && !once) {
            once = true;
            Directory(replaced).renameSync('$replaced-moved');
            File(replaced).writeAsStringSync('in the way');
            throw const FileSystemException('stopped');
          }
        },
      );
      final prepared = await service.prepareRestore(backup);
      replaced = p.join(prepared.staging.path, replacedFolderName);
      await expectLater(
        service.restore(prepared),
        _refused(BackupProblem.restoreIncomplete),
      );
      // Not reopened: the old rows beside the backup's documents are never
      // read.
      expect(app.reopened, 0);
      await expectLater(
        app.db.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      expect(
        File(p.join(app.root.path, restoreMarkerName)).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(app.root.path, beforeRestoreName)).existsSync(),
        isTrue,
      );
      // The next start, with the cause gone, finishes it.
      File(replaced).deleteSync();
      Directory('$replaced-moved').renameSync(replaced);
      await finishPendingRestore(() async => app.root);
      final next = BackupApp(app.dir);
      expect(await next.rows(), await source.rows());
      expect(next.files(), restoredFiles);
      await next.close();
    });
  });

  group('QA S03-26 AC4 AC6: the round trip', () {
    test('QA S03-26 AC4: every file in the manifest has the SHA-256 and '
        'size of the file on the source phone, the database first, and '
        'createdAt is UTC', () async {
      final manifest = _manifestOf(backup);
      expect(manifest['format'], 1);
      // S04-2: schema 4. S05-1 (2026-12-05): schema 5. S06-1 (2026-12-08): schema 6.
      // S07-1 (2026-12-12): schema 7.
      // S17-1 (2026-12-29): now 10.
      expect(manifest['schemaVersion'], 10);
      expect(manifest['createdAt'], '2026-03-14T20:42:00.000Z');
      final files = (manifest['files']! as List).cast<Map<String, Object?>>();
      expect(files.first['path'], databaseEntryName);
      final onPhone = source.files();
      expect({for (final f in files.skip(1)) f['path']}, onPhone.keys.toSet());
      final zipped = {for (final (n, d) in zipEntries(backup)) n: d};
      for (final f in files) {
        final path = f['path']! as String;
        final bytes = path == databaseEntryName
            ? zipped[path]!
            : onPhone[path]!;
        expect(f['sha256'], _sha(bytes), reason: path);
        expect(f['size'], bytes.length, reason: path);
        expect(_sha(zipped[path]!), _sha(bytes), reason: path);
      }
      // Nothing but the manifest, the database and the stored files.
      expect(zipped.keys.toSet(), {
        manifestEntryName,
        for (final f in files) f['path'],
      });
    });

    test('QA S03-26 AC4 AC6: export, a fresh install, restore: every table\'s '
        'rows and every file come back identical, with the same SHA-256s; '
        'the device id is new; the person (currentUserId) and the other '
        'settings are the backup\'s', () async {
      final sourceRows = await source.rows();
      final sourceSettings = _settings(sourceRows);
      final sourceDevice = await FileDeviceIdStore(() async => source.root)
          .read();
      // A fresh install that has started once.
      final phone = BackupApp(Directory(p.join(tmp.path, 'fresh')));
      final ownUser = await LocalSettingsRepository(
        phone.db,
        clock: () => backupTime,
      ).currentUserId();
      final ownDevice = await _identity(phone).ensure();
      expect(ownUser, isNot(sourceSettings[SettingKeys.currentUserId]));

      final service = phone.service(
        afterRestore: () async {
          await _identity(phone).renew();
          final settings = LocalSettingsRepository(
            phone.db,
            clock: () => backupTime,
          );
          for (final key in SettingKeys.clearedByRestore) {
            await settings.remove(key);
          }
        },
      );
      await service.restore(await service.prepareRestore(backup));

      final rows = await phone.rows();
      expect(_shared(rows), _shared(sourceRows));
      final settings = _settings(rows);
      final newDevice = await FileDeviceIdStore(() async => phone.root).read();
      expect(newDevice, isNotNull);
      expect(newDevice, isNot(sourceDevice));
      expect(newDevice, isNot(ownDevice));
      expect(settings[SettingKeys.deviceId], newDevice);
      expect(
        settings[SettingKeys.currentUserId],
        sourceSettings[SettingKeys.currentUserId],
      );
      expect(
        await LocalSettingsRepository(
          phone.db,
          clock: () => backupTime,
        ).currentUserId(),
        sourceSettings[SettingKeys.currentUserId],
      );
      expect(
        settings[SettingKeys.lastPropertyId],
        sourceSettings[SettingKeys.lastPropertyId],
      );
      expect(
        {...settings}..remove(SettingKeys.deviceId),
        {...sourceSettings}..remove(SettingKeys.deviceId),
      );
      // Q97: the only other settings that describe a phone are S03-5's
      // reminders.permissionAsked and, since D03-100's fix, ReminderSync's
      // reminders.scheduledAt (the instants this phone scheduled), neither of
      // which the source has. The location prompt's two records (S03-19
      // AC3) were added following D03-191 (Q130); the source has neither.
      // S07-9 (2026-12-15) added census.activeRun, the count the phone was
      // tallying (census.md 6.10); the source has none.
      expect(SettingKeys.clearedByRestore, [
        SettingKeys.remindersPermissionAsked,
        SettingKeys.remindersScheduledAt,
        SettingKeys.locationAskedForEntries,
        SettingKeys.locationPermissionAsked,
        SettingKeys.censusActiveRun,
      ]);
      expect(sourceSettings.containsKey(SettingKeys.censusActiveRun), isFalse);
      expect(
        sourceSettings.containsKey(SettingKeys.remindersScheduledAt),
        isFalse,
      );
      expect(
        sourceSettings.containsKey(SettingKeys.remindersPermissionAsked),
        isFalse,
      );

      final files = phone.files();
      expect(files, source.files());
      final listed = {
        for (final f
            in (_manifestOf(backup)['files']! as List)
                .cast<Map<String, Object?>>())
          f['path']: f['sha256'],
      };
      for (final MapEntry(:key, :value) in files.entries) {
        expect(_sha(value), listed[key], reason: key);
      }
      expect(phone.leftovers(), isEmpty);
      await phone.close();
    });

    test('QA S03-26 AC6: restoring onto a used phone: the phone\'s person is '
        'replaced by the backup\'s, so the restored rows still read as '
        'made by "you"', () async {
      final phone = await usedPhone('used');
      final sourceUser = _settings(
        await source.rows(),
      )[SettingKeys.currentUserId];
      final service = phone.service();
      await service.restore(await service.prepareRestore(backup));
      expect(
        await LocalSettingsRepository(
          phone.db,
          clock: () => backupTime,
        ).currentUserId(),
        sourceUser,
      );
      await phone.close();
    });
  });

  group('QA S03-26 AC6: an older backup, and one the app can\'t open', () {
    /// A schema v1 database file with one property, a plan with its source
    /// document, two entries (one deleted), and the person; and, when
    /// [brokenReference], an entry whose property doesn't exist.
    Future<List<(String, List<int>)>> v1Backup(
      String dir, {
      bool brokenReference = false,
    }) async {
      const user = 'local:11111111-2222-4333-8444-555555555555';
      const t0 = '2025-03-14T10:30:15.123Z';
      final property = newUuid();
      final document = newUuid();
      final version = newUuid();
      final file = File(p.join(dir, 'v1.sqlite'));
      Directory(dir).createSync(recursive: true);
      final db = v1.DatabaseAtV1(NativeDatabase(file));
      await db
          .into(db.properties)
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
      await db
          .into(db.documents)
          .insert(
            v1.DocumentsData(
              id: document,
              createdAt: t0,
              createdBy: user,
              updatedAt: t0,
              updatedBy: user,
              propertyId: property,
              kind: 'planSource',
              fileName: 'Plan.pdf',
              localPath: 'documents/$property/$document.pdf',
              mimeType: 'application/pdf',
              sizeBytes: 12,
            ),
          );
      await db
          .into(db.planVersions)
          .insert(
            v1.PlanVersionsData(
              id: version,
              createdAt: t0,
              createdBy: user,
              updatedAt: t0,
              updatedBy: user,
              propertyId: property,
              versionNumber: 1,
              status: 'active',
              effectiveFrom: '2025-01-01',
              startYear: 2025,
              targetSpecies: '[]',
              activities: '["census"]',
              sourceDocumentId: document,
            ),
          );
      for (final (i, owner) in [
        property,
        property,
        if (brokenReference) newUuid(),
      ].indexed) {
        await db
            .into(db.logEntries)
            .insert(
              v1.LogEntriesData(
                id: newUuid(),
                createdAt: t0,
                createdBy: user,
                updatedAt: t0,
                updatedBy: user,
                deletedAt: i == 1 ? t0 : null,
                propertyId: owner,
                activity: 'census',
                startDate: '2025-02-0${i + 1}',
                endDate: '2025-02-0${i + 1}',
                description: 'Count $i',
              ),
            );
      }
      await db
          .into(db.localSettings)
          .insert(
            const v1.LocalSettingsData(
              id: 'setting-1',
              createdAt: t0,
              createdBy: user,
              updatedAt: t0,
              updatedBy: user,
              key: 'currentUserId',
              value: user,
            ),
          );
      await db.close();
      return [
        (databaseEntryName, file.readAsBytesSync()),
        ('documents/$property/$document.pdf', utf8.encode('%PDF-1.4 old')),
      ];
    }

    test('QA S03-26 AC6: a schema v1 backup restores and is upgraded to v2 '
        'through the normal open: its rows, its plan file (now a '
        'plan_documents link) and its person are there', () async {
      final files = await v1Backup(p.join(tmp.path, 'v1'));
      final zip = _backupOf(
        p.join(tmp.path, 'v1.zip'),
        files,
        schemaVersion: 1,
      );
      final phone = await usedPhone('upgrade');
      final service = phone.service();
      await service.restore(await service.prepareRestore(zip));
      final version = await phone.db
          .customSelect('PRAGMA user_version')
          .getSingle();
      // S04-2: on to schema 4. S05-1 (2026-12-05): on to schema 5. S06-1
      // (2026-12-08): on to schema 6. S07-1 (2026-12-12): on to schema 7.
      // S17-1 (2026-12-29): now 10.
      expect(version.data.values.single, 10);
      final rows = await phone.rows();
      expect(rows['properties']!.single['name'], 'Old Ranch');
      expect(rows['log_entries'], hasLength(2));
      expect(rows['plan_documents'], hasLength(1));
      expect(
        rows['plan_documents']!.single['document_id'],
        rows['documents']!.single['id'],
      );
      expect(
        _settings(rows)[SettingKeys.currentUserId],
        'local:11111111-2222-4333-8444-555555555555',
      );
      expect(phone.files(), {files[1].$1: files[1].$2});
      // The repositories read it.
      final data = TestData(phone.db);
      expect((await data.properties.getAll()).single.name, 'Old Ranch');
      await phone.close();
    });

    test('QA S03-26 AC6 D03-52: a backup whose database passes '
        'integrity_check but can\'t be opened or upgraded is refused, or '
        'the phone keeps its data', () async {
      final phone = await usedPhone('unopenable');
      final oldRows = await phone.rows();
      // 1. A v1 database with an entry whose property doesn't exist: the
      //    upgrade's foreign key check fails (D9), on every start.
      final broken = _backupOf(
        p.join(tmp.path, 'v1-broken.zip'),
        await v1Backup(p.join(tmp.path, 'v1b'), brokenReference: true),
        schemaVersion: 1,
      );
      final service = phone.service();
      try {
        await service.restore(await service.prepareRestore(broken));
      } on Object {
        // Refused, or failed: either is fine if nothing changed.
      }
      final after = AppDatabase(NativeDatabase(phone.databaseFile));
      expect(await rowsOf(after), oldRows);
      await after.close();
    });

    // D03-52, fixed (developer, 2026-12-01). These two tests recorded the
    // defect as it was (everything replaced, then the app couldn't open its
    // data). They now check the refusal, before anything changes.
    test('QA S03-26 AC6 (D03-52, fixed): a v1 backup the upgrade refuses is '
        'refused as damaged before anything changes: the phone keeps its '
        'rows and files, no before-restore.bak is made, and nothing is left '
        'behind', () async {
      final phone = await usedPhone('unopenable-now');
      final oldRows = await phone.rows();
      final oldFiles = phone.files();
      final broken = _backupOf(
        p.join(tmp.path, 'v1-broken.zip'),
        await v1Backup(p.join(tmp.path, 'v1b'), brokenReference: true),
        schemaVersion: 1,
      );
      final service = phone.service();
      await expectLater(
        service.prepareRestore(broken),
        _refused(BackupProblem.damaged),
      );
      expect(await phone.rows(), oldRows);
      expect(phone.files(), oldFiles);
      expect(phone.leftovers(), isEmpty);
      expect(
        File(p.join(phone.root.path, beforeRestoreName)).existsSync(),
        isFalse,
      );
      // Every start still opens the phone's own database.
      for (var start = 0; start < 2; start++) {
        expect(await rowsAt(phone.databaseFile.path), oldRows);
      }
      await phone.close();
    });

    test('QA S03-26 AC6 (D03-52, fixed): a database at schema 2 with no '
        'tables is refused as damaged, and the phone keeps its tables and '
        'rows', () async {
      final phone = await usedPhone('empty-schema');
      final oldRows = await phone.rows();
      final file = File(p.join(tmp.path, 'empty', databaseEntryName));
      file.parent.createSync(recursive: true);
      final empty = AppDatabase(NativeDatabase(file));
      await empty.customSelect('SELECT 1').get();
      await empty.customStatement('PRAGMA foreign_keys = OFF');
      for (final table in empty.allTables) {
        await empty.customStatement('DROP TABLE "${table.actualTableName}"');
      }
      await empty.close();
      final zip = _backupOf(p.join(tmp.path, 'empty.zip'), [
        (databaseEntryName, file.readAsBytesSync()),
      ], schemaVersion: 4); // S04-2: the app's schema is 4.
      final service = phone.service(
        afterRestore: () async => _identity(phone).renew(),
      );
      await expectLater(
        service.prepareRestore(zip),
        _refused(BackupProblem.damaged),
      );
      expect(await phone.rows(), oldRows);
      expect((await TestData(phone.db).properties.getAll()), isNotEmpty);
      expect(phone.leftovers(), isEmpty);
      await phone.close();
    });
  });

  group('QA S03-26: the store lock', () {
    test('QA S03-26: a sweep and a restore started at the same moment, in '
        'either order, 10 times: the restored files all stay, even with a '
        'sweep that takes every unnamed file', () async {
      final restoredRows = await source.rows();
      final restoredFiles = source.files();
      for (var i = 0; i < 10; i++) {
        final phone = await usedPhone('race$i');
        final data = TestData(phone.db);
        final sweep = FileSweep(
          store: phone.store,
          documents: data.documents,
          planDocuments: data.planDocuments,
          // Far ahead: every file no row names is old enough to go.
          clock: () => DateTime.now().toUtc().add(const Duration(days: 30)),
          lock: phone.lock,
        );
        final service = phone.service();
        final prepared = await service.prepareRestore(backup);
        Future<void> swept() async {
          try {
            await sweep.run();
          } on Object {
            // After the restore, the sweep's database is closed; the start
            // catches that and sweeps next time.
          }
        }

        await Future.wait(
          i.isEven
              ? [swept(), service.restore(prepared)]
              : [service.restore(prepared), swept()],
        );
        expect(await phone.rows(), restoredRows, reason: 'run $i');
        expect(phone.files(), restoredFiles, reason: 'run $i');
        expect(phone.leftovers(), isEmpty, reason: 'run $i');
        await phone.close();
      }
      // Ten restores on disk: timed out once under heavy load (observation
      // 173, S03-15's handoff).
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('QA S03-26: the start\'s clean-up racing a check leaves the checked '
        'backup\'s staging folder for the dialog', () async {
      final phone = await usedPhone('cleanup');
      final service = phone.service();
      for (var i = 0; i < 5; i++) {
        final results = await Future.wait<Object?>([
          service.cleanUp(),
          service.prepareRestore(backup),
          service.cleanUp(),
        ]);
        final prepared = results[1]! as PreparedRestore;
        expect(prepared.staging.existsSync(), isTrue, reason: 'run $i');
        await service.discard(prepared);
      }
      expect(phone.leftovers(), isEmpty);
      await phone.close();
    });

    test('QA S03-26: an export started during a restore waits for it, and '
        'exports the restored data', () async {
      final phone = await usedPhone('export-race');
      final service = phone.service();
      final prepared = await service.prepareRestore(backup);
      final restore = service.restore(prepared);
      final export = service.export(localDate: DateTime(2026, 3, 15));
      await restore;
      final zip = await export;
      final copy = zipEntries(zip).firstWhere((e) => e.$1 == databaseEntryName);
      final file = File(p.join(tmp.path, 'exported.sqlite'))
        ..writeAsBytesSync(copy.$2);
      expect(await rowsAt(file.path), await source.rows());
      await phone.close();
    });
  });

  test('QA S03-26 AC3: the export holds only the database and the stored '
      'files: never before-restore.bak, the device id, a marker or a '
      'staging folder', () async {
    final phone = await usedPhone('export-only');
    File(p.join(phone.root.path, beforeRestoreName)).writeAsStringSync('bak');
    Directory(p.join(phone.root.path, 'restore-staging-x', 'documents'))
        .createSync(recursive: true);
    File(p.join(phone.root.path, 'restore-staging-x', 'documents', 'x.pdf'))
        .writeAsStringSync('staged');
    final zip = await phone.service().export(localDate: DateTime(2026, 3, 14));
    final names = zipEntries(zip).map((e) => e.$1).toSet();
    expect(names, {
      manifestEntryName,
      databaseEntryName,
      ...phone.files().keys,
    });
    await phone.close();
  });
}
