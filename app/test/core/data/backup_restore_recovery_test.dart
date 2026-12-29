// S03-26 AC5 to AC7: D03-52 and observation 54.
// - D03-52: before anything is replaced, the backup's database is opened
//   and upgraded through the app's own open path in the staging folder,
//   and its schema must be the app's. After the commit point, a failure
//   ends finished, undone or stuck, never in a false "nothing changed".
// - Observation 54: the app never opens on a mix of the old data and the
//   restored data. The start finishes a stopped restore, or undoes it, or
//   says it is stuck.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';

import '../../drift/app_database/generated/schema_v1.dart' as v1;
import 'backup_support.dart';

Matcher _refused(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

/// A backup zip at [path] holding [files] and a manifest for them.
File _backupOf(
  String path,
  List<(String, List<int>)> files, {
  // S04-2: the app's schema is 4. S05-1 (2026-12-05): it is 5. S06-1
  // (2026-12-08): it is 6. S07-1 (2026-12-12): it is 7.
  // S17-1 (2026-12-29): now 10.
  int schemaVersion = 10,
}) {
  final manifest = BackupManifest(
    createdAt: backupTime,
    schemaVersion: schemaVersion,
    files: [
      for (final (name, bytes) in files)
        BackupFile(
          path: name,
          size: bytes.length,
          sha256: sha256.convert(bytes).toString(),
        ),
    ],
  ).encode();
  return writeZip(path, [
    ArchiveFile.string(manifestEntryName, manifest),
    for (final (name, bytes) in files) ArchiveFile.bytes(name, bytes),
  ]);
}

/// Runs [statements] on the database file at [path] with foreign keys off,
/// as a crafted or damaged backup could hold it.
Future<void> _alter(String path, List<String> statements) async {
  final db = AppDatabase(NativeDatabase(File(path)));
  await db.customSelect('SELECT 1').get();
  await db.customStatement('PRAGMA foreign_keys = OFF');
  for (final sql in statements) {
    await db.customStatement(sql);
  }
  await db.close();
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late File backup;
  late BackupApp phone;
  late String oldDeviceId;
  late Map<String, List<Map<String, Object?>>> oldRows;
  late Map<String, List<int>> oldFiles;

  DeviceIdentity identity(BackupApp app) => DeviceIdentity(
    store: FileDeviceIdStore(() async => app.root),
    settings: LocalSettingsRepository(app.db, clock: () => backupTime),
  );

  Future<String?> deviceIdFile(BackupApp app) =>
      FileDeviceIdStore(() async => app.root).read();

  bool markerThere(BackupApp app) =>
      File(p.join(app.root.path, restoreMarkerName)).existsSync();

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s03_26_recovery_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    backup = (await source.service().export(localDate: DateTime(2026, 3, 14)))
        .copySync(p.join(tmp.path, 'backup.zip'));
    phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    await phone.seed(name: 'Phone Ranch');
    oldDeviceId = await identity(phone).ensure();
    oldRows = await phone.rows();
    oldFiles = phone.files();
  });

  tearDown(() async {
    await source.close();
    try {
      await phone.close();
    } on Object {
      // Closed by the test.
    }
    await tmp.delete(recursive: true);
  });

  /// The phone is as it was before the restore: rows, files, device id,
  /// and nothing of the restore left once the start's clean-up has run.
  Future<void> expectOldData(BackupApp app) async {
    expect(await app.rows(), oldRows);
    expect(app.files(), oldFiles);
    expect(await deviceIdFile(app), oldDeviceId);
    expect(markerThere(app), isFalse);
    await app.service().cleanUp();
    expect(app.leftovers(), isEmpty);
  }

  /// A copy of the source's database, changed by [statements], as a backup.
  Future<File> alteredBackup(String name, List<String> statements) async {
    final copy = p.join(tmp.path, name, databaseEntryName);
    Directory(p.dirname(copy)).createSync(recursive: true);
    await source.db.vacuumInto(copy);
    await _alter(copy, statements);
    return _backupOf(p.join(tmp.path, '$name.zip'), [
      (databaseEntryName, File(copy).readAsBytesSync()),
    ]);
  }

  /// A schema v1 database (v0.1.0's) with a property and an entry, and,
  /// when [brokenReference], an entry whose property doesn't exist.
  Future<File> v1BackupZip(String name, {bool brokenReference = false}) async {
    const user = 'local:11111111-2222-4333-8444-555555555555';
    const t0 = '2025-03-14T10:30:15.123Z';
    final property = newUuid();
    final file = File(p.join(tmp.path, name, 'v1.sqlite'));
    file.parent.createSync(recursive: true);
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
    for (final owner in [property, if (brokenReference) newUuid()]) {
      await db
          .into(db.logEntries)
          .insert(
            v1.LogEntriesData(
              id: newUuid(),
              createdAt: t0,
              createdBy: user,
              updatedAt: t0,
              updatedBy: user,
              propertyId: owner,
              activity: 'census',
              startDate: '2025-02-01',
              endDate: '2025-02-01',
              description: 'Count',
            ),
          );
    }
    await db.close();
    return _backupOf(p.join(tmp.path, '$name.zip'), [
      (databaseEntryName, file.readAsBytesSync()),
    ], schemaVersion: 1);
  }

  group('S03-26 AC5 AC6 D03-52: the backup\'s database opens as the app\'s '
      'before anything changes', () {
    test('S03-26 AC6 D03-52: the staged database is opened, and upgraded, '
        'through the app\'s open path in the staging folder, before the '
        'dialog; the restore then swaps in the upgraded file', () async {
      final opened = <String>[];
      final service = phone.service(
        openDatabase: (path) {
          opened.add(path);
          return AppDatabase(NativeDatabase(File(path)));
        },
      );
      final prepared = await service.prepareRestore(await v1BackupZip('v1'));
      final staged = p.join(prepared.staging.path, databaseEntryName);
      expect(opened, [staged]);
      final check = AppDatabase(NativeDatabase(File(staged)));
      // S04-2: on to 4. S05-1 (2026-12-05): on to 5. S06-1 (2026-12-08):
      // on to 6. S07-1 (2026-12-12): on to 7.
      // S17-1 (2026-12-29): now 10.
      expect(await check.storedSchemaVersion(), 10);
      expect(await check.schemaShape(), await phone.db.schemaShape());
      await check.close();
      await service.restore(prepared);
      expect((await phone.rows())['properties']!.single['name'], 'Old Ranch');
    });

    test(
      'S03-26 AC6 D03-52: a v1 backup whose upgrade fails its foreign key '
      'check is refused as damaged, and nothing on the phone changes',
      () async {
        await expectLater(
          phone.service().prepareRestore(
            await v1BackupZip('broken', brokenReference: true),
          ),
          _refused(BackupProblem.damaged),
        );
        await expectOldData(phone);
        expect(
          File(p.join(phone.root.path, beforeRestoreName)).existsSync(),
          isFalse,
        );
      },
    );

    test('S03-26 AC6 D03-52: the source\'s own database passes the schema '
        'check (so each case below fails for its change alone)', () async {
      final service = phone.service();
      await service.discard(
        await service.prepareRestore(await alteredBackup('same', [])),
      );
    });

    test(
      'S03-26 AC5 D03-52: a schema 2 database whose schema isn\'t the '
      'app\'s is refused as damaged, and nothing on the phone changes',
      () async {
        final cases = <String, List<String>>{
          'no tables': [
            for (final table in source.db.allTables)
              'DROP TABLE "${table.actualTableName}"',
          ],
          'a table missing': ['DROP TABLE reminders'],
          'an extra table': ['CREATE TABLE extra (id TEXT)'],
          'a column missing': ['ALTER TABLE log_entries DROP COLUMN notes'],
          'an extra column': ['ALTER TABLE log_entries ADD COLUMN extra TEXT'],
          'an index missing': ['DROP INDEX plan_documents_version_position'],
          'an extra index': ['CREATE INDEX extra ON log_entries (notes)'],
          'a view': ['CREATE VIEW extra AS SELECT id FROM log_entries'],
          'a trigger': [
            'CREATE TRIGGER extra AFTER INSERT ON log_entries '
                'BEGIN DELETE FROM properties; END',
          ],
          'a row that breaks a foreign key': [
            "UPDATE log_entries SET property_id = 'nowhere'",
          ],
        };
        for (final MapEntry(key: name, value: statements) in cases.entries) {
          final zip = await alteredBackup(
            name.replaceAll(' ', '-'),
            statements,
          );
          await expectLater(
            phone.service().prepareRestore(zip),
            _refused(BackupProblem.damaged),
            reason: name,
          );
          expect(phone.leftovers(), isEmpty, reason: name);
        }
        await expectOldData(phone);
      },
    );

    test(
      'S03-26 AC5 D03-71: a trigger or view whose name starts with '
      '"sqlite_" (written with writable_schema, which SQLite loads), or '
      'that takes the exact name of one of SQLite\'s own objects of another '
      'type, is refused as damaged, and nothing on the phone changes',
      () async {
        // Each row goes into sqlite_master directly, as SQLite itself
        // refuses to create an object with the reserved prefix.
        String row(String type, String name, String table, String sql) =>
            'INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql) '
            "VALUES ('$type', '$name', '$table', 0, '$sql')";
        final cases = <String, String>{
          'a sqlite_ trigger': row(
            'trigger',
            'sqlite_dev',
            'log_entries',
            'CREATE TRIGGER sqlite_dev AFTER UPDATE ON log_entries '
                'BEGIN DELETE FROM practice_completions; END',
          ),
          'a trigger named sqlite_stat1': row(
            'trigger',
            'sqlite_stat1',
            'properties',
            'CREATE TRIGGER sqlite_stat1 AFTER INSERT ON properties '
                'BEGIN DELETE FROM log_entries; END',
          ),
          'a trigger named sqlite_autoindex_…': row(
            'trigger',
            'sqlite_autoindex_qa_1',
            'properties',
            'CREATE TRIGGER sqlite_autoindex_qa_1 AFTER INSERT ON properties '
                'BEGIN DELETE FROM log_entries; END',
          ),
          'a sqlite_ view': row(
            'view',
            'sqlite_dev_view',
            'sqlite_dev_view',
            'CREATE VIEW sqlite_dev_view AS SELECT id FROM log_entries',
          ),
          'a view named sqlite_sequence': row(
            'view',
            'sqlite_sequence',
            'sqlite_sequence',
            'CREATE VIEW sqlite_sequence AS SELECT id FROM log_entries',
          ),
        };
        for (final MapEntry(key: name, value: sql) in cases.entries) {
          final zip = await alteredBackup(
            name.replaceAll(RegExp('[^a-z0-9]+'), '-'),
            [
              'PRAGMA writable_schema = ON',
              sql,
              'PRAGMA writable_schema = OFF',
            ],
          );
          await expectLater(
            phone.service().prepareRestore(zip),
            _refused(BackupProblem.damaged),
            reason: name,
          );
          expect(phone.leftovers(), isEmpty, reason: name);
        }
        await expectOldData(phone);
      },
    );

    test('S03-26 AC5 D03-71: the shape lists every object a fresh database '
        'has except SQLite\'s own autoindexes, and lists a sqlite_ trigger '
        'like any other', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      // An object's line is "<type> <name> on <table>"; each index's
      // columns are on an "index on <table> …" line of their own.
      final objects = (await fresh.schemaShape()).where(
        (line) =>
            RegExp('^(table|index|view|trigger) ').hasMatch(line) &&
            !line.startsWith('index on '),
      );
      final names = await fresh
          .customSelect(
            'SELECT type, name FROM sqlite_master WHERE name NOT LIKE '
            "'sqlite\\_autoindex\\_%' ESCAPE '\\'",
          )
          .get();
      expect(objects.map((line) => line.split(' ').take(2).join(' ')).toSet(), {
        for (final r in names) '${r.data['type']} ${r.data['name']}',
      });

      final path = p.join(tmp.path, 'shape', 'db.sqlite');
      Directory(p.dirname(path)).createSync(recursive: true);
      await source.db.vacuumInto(path);
      await _alter(path, [
        'PRAGMA writable_schema = ON',
        'INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql) '
            "VALUES ('trigger', 'sqlite_dev', 'log_entries', 0, "
            "'CREATE TRIGGER sqlite_dev AFTER UPDATE ON log_entries "
            "BEGIN DELETE FROM practice_completions; END')",
        'PRAGMA writable_schema = OFF',
      ]);
      final crafted = AppDatabase(NativeDatabase(File(path)));
      addTearDown(crafted.close);
      expect(
        await crafted.schemaShape(),
        contains('trigger sqlite_dev on log_entries'),
      );
    });

    test('S03-26 AC5 D03-71: SQLite\'s own statistics tables (ANALYZE, '
        'PRAGMA optimize) still pass the schema check', () async {
      final zip = await alteredBackup('analyzed', ['ANALYZE']);
      final copy = AppDatabase(
        NativeDatabase(File(p.join(tmp.path, 'analyzed', databaseEntryName))),
      );
      final stats = await copy
          .customSelect(
            "SELECT name FROM sqlite_master WHERE name LIKE 'sqlite_stat%'",
          )
          .get();
      await copy.close();
      expect(stats, isNotEmpty);
      final service = phone.service();
      await service.discard(await service.prepareRestore(zip));
    });
  });

  group('S03-26 AC6 AC7 D03-52: a failure after the commit point', () {
    test('S03-26 AC6 D03-52: when the restored database won\'t open after the '
        'swap, everything is put back: "Nothing on this phone was changed." '
        'is then true, and the old database is open again', () async {
      var opens = 0;
      final service = phone.service(
        beforeReopen: () async {
          // The open after the swap and its retry fail; reopening the old
          // database works.
          if (++opens <= 2) throw StateError('migration failed');
        },
      );
      await expectLater(
        service.restore(await service.prepareRestore(backup)),
        _refused(BackupProblem.restoreFailed),
      );
      expect(opens, 3);
      await expectOldData(phone);
      // Open on the old data.
      // S04-2: schema 4. S05-1 (2026-12-05): schema 5. S06-1 (2026-12-08):
      // schema 6. S07-1 (2026-12-12): schema 7.
      // S17-1 (2026-12-29): now 10.
      expect(await phone.db.storedSchemaVersion(), 10);
    });

    test('S03-26 AC6 D03-52: an open that fails once after the swap is tried '
        'again, and the restore finishes', () async {
      var opens = 0;
      final service = phone.service(
        beforeReopen: () async {
          if (++opens == 1) throw StateError('busy');
        },
      );
      await service.restore(await service.prepareRestore(backup));
      expect(await phone.rows(), await source.rows());
      expect(phone.files(), source.files());
      expect(markerThere(phone), isFalse);
      expect(phone.leftovers(), isEmpty);
    });

    test('S03-26 AC7 observation 54: when the swap fails twice it is undone, '
        'and the phone has all of its own data back', () async {
      final service = phone.service(
        beforeSwapStep: (step) async {
          if (step == 'move in photos') throw const FileSystemException('x');
        },
      );
      await expectLater(
        service.restore(await service.prepareRestore(backup)),
        _refused(BackupProblem.restoreFailed),
      );
      await expectOldData(phone);
    });

    test('S03-26 AC7 observation 54: when it can be neither finished nor '
        'undone, restore says so and leaves the database closed and the '
        'marker; a start that can\'t either is stuck, and one that can '
        'finishes', () async {
      late String aside;
      final service = phone.service(
        beforeSwapStep: (step) async {
          if (step == 'move in photos') {
            // The phone's documents, already set aside, go missing.
            final replaced = p.join(aside, replacedFolderName, 'documents');
            Directory(replaced).renameSync(p.join(tmp.path, 'lost'));
            throw const FileSystemException('x');
          }
        },
      );
      final prepared = await service.prepareRestore(backup);
      aside = prepared.staging.path;
      await expectLater(
        service.restore(prepared),
        _refused(BackupProblem.restoreIncomplete),
      );
      expect(phone.reopened, 0);
      await expectLater(
        phone.db.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      expect(markerThere(phone), isTrue);

      // A start whose open fails too: it can't finish, and the phone's
      // documents can't be found to undo it.
      final stuck = await finishPendingRestore(
        () async => phone.root,
        opens: (path) async => throw StateError('no'),
      );
      expect(stuck.result, RecoveryResult.stuck);
      expect(markerThere(phone), isTrue);
      // The start's clean-up leaves the staging folder.
      await phone.service().cleanUp();
      expect(Directory(aside).existsSync(), isTrue);

      final finished = await finishPendingRestore(() async => phone.root);
      expect(finished.result, RecoveryResult.finished);
      final next = BackupApp(phone.dir);
      expect(await next.rows(), await source.rows());
      expect(next.files(), source.files());
      expect(await deviceIdFile(next), isNull);
      await next.close();
    });
  });

  group('S03-26 AC7 observation 54: the next start', () {
    /// Commits the swap as a restore does and stops it before [stopAt], as
    /// a kill would; the database copy is made first, as restore makes it.
    Future<void> stopped(String stopAt) async {
      final prepared = await phone.service().prepareRestore(backup);
      final copy = File(p.join(phone.root.path, beforeRestoreName));
      if (copy.existsSync()) copy.deleteSync();
      await phone.db.vacuumInto(copy.path);
      await phone.db.close();
      try {
        await RestoreSwap(
          phone.root,
          beforeStep: (step) async {
            if (step == stopAt) throw const FileSystemException('killed');
          },
        ).commit(prepared.staging);
      } on FileSystemException {
        // The phone stopped here.
      }
    }

    test('S03-26 AC7 observation 54: a restore stopped mid-swap whose '
        'database won\'t open at the next start is undone: the old rows, '
        'files and device id come back', () async {
      for (final step in [
        'move in documents',
        'move aside photos',
        'move in photos',
        'remove device_id',
        'move aside $databaseEntryName',
        'move in $databaseEntryName',
        'remove marker',
      ]) {
        await stopped(step);
        expect(markerThere(phone), isTrue, reason: step);
        final recovery = await finishPendingRestore(
          () async => phone.root,
          opens: (path) async => throw StateError('no'),
        );
        expect(recovery.result, RecoveryResult.rolledBack, reason: step);
        phone.db = phone.open();
        await expectOldData(phone);
      }
    });

    test('S03-26 AC7 observation 54: undoing falls back on '
        'before-restore.bak when the database set aside is missing', () async {
      await stopped('remove marker');
      final staging = phone.root
          .listSync()
          .firstWhere(
            (e) => p.basename(e.path).startsWith(restoreStagingPrefix),
          )
          .path;
      File(p.join(staging, replacedFolderName, databaseEntryName)).deleteSync();
      final recovery = await finishPendingRestore(
        () async => phone.root,
        opens: (path) async => throw StateError('no'),
      );
      expect(recovery.result, RecoveryResult.rolledBack);
      phone.db = phone.open();
      await expectOldData(phone);
    });

    test('S03-26 AC7 observation 54: a marker that doesn\'t say what was '
        'there can be finished but not undone: the start is stuck, and the '
        'marker stays', () async {
      await stopped('move aside photos');
      final marker = File(p.join(phone.root.path, restoreMarkerName));
      final json = jsonDecode(marker.readAsStringSync()) as Map;
      marker.writeAsStringSync(jsonEncode({'staging': json['staging']}));
      final recovery = await finishPendingRestore(
        () async => phone.root,
        opens: (path) async => throw StateError('no'),
      );
      expect(recovery.result, RecoveryResult.stuck);
      expect(markerThere(phone), isTrue);
      expect(
        (await finishPendingRestore(() async => phone.root)).result,
        RecoveryResult.finished,
      );
      phone.db = phone.open();
      expect(await phone.rows(), await source.rows());
    });

    test('S03-26 AC7 observation 54: when the app\'s folder can\'t be '
        'found, the start is stuck rather than opening unknown data', () async {
      final recovery = await finishPendingRestore(
        () async => throw const FileSystemException('no folder'),
      );
      expect(recovery.result, RecoveryResult.stuck);
    });

    test('S03-26 AC7: with no restore waiting, the start opens as '
        'usual', () async {
      expect(
        (await finishPendingRestore(() async => phone.root)).result,
        RecoveryResult.nothingPending,
      );
    });
  });
}
