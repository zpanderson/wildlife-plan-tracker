// QA, Sprint 3 round 6a: S03-26 AC5 and AC6, the D03-52 re-check. Before
// the commit point the staged database is opened and upgraded with the
// app's own code, and its version, schema and foreign keys are checked.
// These probes try what the developer's tests don't: a database whose
// user_version lies, and schema objects the shape could miss (a trigger or
// view under SQLite's reserved "sqlite_" prefix, a table's CHECK
// constraint), each written into an otherwise good backup.
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart'
    show OpeningDetails, QueryExecutor, QueryExecutorUser, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';

import '../../drift/app_database/generated/schema_v1.dart' as v1;
import 'backup_support.dart';

Matcher _refused(BackupProblem problem, [Pattern? detail]) => throwsA(
  isA<BackupException>()
      .having((e) => e.problem, 'problem', problem)
      .having(
        (e) => e.detail ?? '',
        'detail',
        detail == null ? anything : contains(detail),
      ),
);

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

/// Runs [statements] on the database file at [path] on a plain SQLite
/// connection (no drift migration), as a crafted backup could hold it, and
/// leaves its user_version at [version] (drift's open sets it).
Future<void> _raw(
  String path,
  List<String> statements, {
  int version = 2,
}) async {
  final db = NativeDatabase(File(path));
  await db.ensureOpen(_NoUser(version));
  for (final sql in statements) {
    await db.runCustom(sql);
  }
  await db.close();
}

/// [NativeDatabase.ensureOpen] needs a user; this one never migrates.
class _NoUser implements QueryExecutorUser {
  _NoUser(this.schemaVersion);

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late BackupApp phone;
  late Map<String, List<Map<String, Object?>>> oldRows;
  late Map<String, List<int>> oldFiles;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s03_26_r6a_db_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    await phone.seed(name: 'Phone Ranch');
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

  Future<void> expectUnchanged(String reason) async {
    expect(await phone.rows(), oldRows, reason: reason);
    expect(phone.files(), oldFiles, reason: reason);
    expect(phone.leftovers(), isEmpty, reason: reason);
    expect(
      File(p.join(phone.root.path, beforeRestoreName)).existsSync(),
      isFalse,
      reason: reason,
    );
  }

  /// The source's database, changed on a raw connection by [statements],
  /// as a backup whose manifest gives [schemaVersion].
  Future<File> crafted(
    String name,
    List<String> statements, {
    int schemaVersion = 2,
    int userVersion = 2,
  }) async {
    final copy = p.join(tmp.path, name, databaseEntryName);
    Directory(p.dirname(copy)).createSync(recursive: true);
    await source.db.vacuumInto(copy);
    await _raw(copy, statements, version: userVersion);
    // What the file says, read from its header (offset 60, big-endian):
    // the probe is what it means to be.
    final header = File(copy).readAsBytesSync().sublist(60, 64);
    expect(
      ByteData.sublistView(Uint8List.fromList(header)).getInt32(0),
      userVersion,
    );
    return _backupOf(p.join(tmp.path, '$name.zip'), [
      (databaseEntryName, File(copy).readAsBytesSync()),
    ], schemaVersion: schemaVersion);
  }

  /// A schema v1 database with a property and an entry.
  Future<String> v1Database(String name) async {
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
    await db
        .into(db.logEntries)
        .insert(
          v1.LogEntriesData(
            id: newUuid(),
            createdAt: t0,
            createdBy: user,
            updatedAt: t0,
            updatedBy: user,
            propertyId: property,
            activity: 'census',
            startDate: '2025-02-01',
            endDate: '2025-02-01',
            description: 'Count',
          ),
        );
    await db.close();
    return file.path;
  }

  group('QA S03-26 AC5 AC6 D03-52 re-check: a user_version that lies', () {
    test('QA S03-26 AC6 D03-52: a schema 2 database that says it is at 1 '
        '(manifest 1 too) is refused as damaged: the 1 to 2 upgrade fails '
        'on it, before anything changes', () async {
      await expectLater(
        phone.service().prepareRestore(
          await crafted('v2-says-1', [], schemaVersion: 1, userVersion: 1),
        ),
        // The upgrade itself fails, in the staging folder.
        _refused(BackupProblem.damaged, 'open: '),
      );
      await expectUnchanged('v2 says 1');
    });

    test('QA S03-26 AC6 D03-52: a schema 1 database that says it is at 2 '
        '(manifest 2 too) is refused as damaged: no upgrade runs, and its '
        'schema isn\'t the app\'s', () async {
      final path = await v1Database('v1-says-2');
      await _raw(path, [], version: 2);
      await expectLater(
        phone.service().prepareRestore(
          _backupOf(p.join(tmp.path, 'v1-says-2.zip'), [
            (databaseEntryName, File(path).readAsBytesSync()),
          ], schemaVersion: 2),
        ),
        _refused(BackupProblem.damaged, 'schema: missing'),
      );
      await expectUnchanged('v1 says 2');
    });

    test('QA S03-26 AC5 D03-52: user_version 0, -1 or 2^31-1 under a '
        'manifest that says 2 is refused (damaged, or a newer version), '
        'before anything changes', () async {
      for (final (version, problem) in [
        (0, BackupProblem.damaged),
        (-1, BackupProblem.damaged),
        (0x7fffffff, BackupProblem.newerVersion),
      ]) {
        await expectLater(
          phone.service().prepareRestore(
            await crafted('uv$version', [], userVersion: version),
          ),
          _refused(problem),
          reason: '$version',
        );
        await expectUnchanged('user_version $version');
      }
    });

    test('QA S03-26 AC6 D03-52: a schema 1 database that says 1 and whose '
        'manifest says 2 is damaged; with a manifest of 1 it upgrades and '
        'restores', () async {
      final path = await v1Database('v1');
      final bytes = File(path).readAsBytesSync();
      await expectLater(
        phone.service().prepareRestore(
          _backupOf(p.join(tmp.path, 'v1-m2.zip'), [
            (databaseEntryName, bytes),
          ], schemaVersion: 2),
        ),
        _refused(BackupProblem.damaged),
      );
      await expectUnchanged('v1, manifest 2');
      final service = phone.service();
      await service.restore(
        await service.prepareRestore(
          _backupOf(p.join(tmp.path, 'v1-m1.zip'), [
            (databaseEntryName, bytes),
          ], schemaVersion: 1),
        ),
      );
      expect((await phone.rows())['properties']!.single['name'], 'Old Ranch');
      expect(await phone.db.storedSchemaVersion(), 2);
    });
  });

  group('QA S03-26 AC5 D03-52 re-check: schema objects the shape could '
      'miss', () {
    test('QA S03-26 AC5 D03-52: an extra table, column, index, view or '
        'trigger with an ordinary name is damaged (the developer\'s list, '
        'made on a raw connection)', () async {
      for (final (name, sql) in [
        ('table', 'CREATE TABLE qa_extra (id TEXT)'),
        ('column', 'ALTER TABLE properties ADD COLUMN qa TEXT'),
        ('index', 'CREATE UNIQUE INDEX qa_i ON properties (name)'),
        ('view', 'CREATE VIEW qa_v AS SELECT 1'),
        (
          'trigger',
          'CREATE TRIGGER qa_t AFTER UPDATE ON log_entries '
              'BEGIN DELETE FROM practice_completions; END',
        ),
      ]) {
        await expectLater(
          phone.service().prepareRestore(await crafted('o-$name', [sql])),
          _refused(BackupProblem.damaged, 'schema: missing [], extra'),
          reason: name,
        );
        await expectUnchanged(name);
      }
    });

    test('QA S03-26 AC5 D03-52 (D03-71): a trigger whose name starts with '
        '"sqlite_" (written with writable_schema, which SQLite loads) is '
        'refused as damaged', () async {
      final zip = await crafted('sqlite-trigger', [
        'PRAGMA writable_schema = ON',
        'INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql) '
            "VALUES ('trigger', 'sqlite_qa', 'log_entries', 0, "
            "'CREATE TRIGGER sqlite_qa AFTER UPDATE ON log_entries "
            "BEGIN DELETE FROM practice_completions; END')",
        'PRAGMA writable_schema = OFF',
      ]);
      await expectLater(
        phone.service().prepareRestore(zip),
        _refused(BackupProblem.damaged),
      );
      await expectUnchanged('sqlite_ trigger');
    });

    test(
      'QA S03-26 AC5 D03-52 (D03-71, fixed): a trigger named "sqlite_qa" '
      'is refused as damaged, never restored, so editing an entry keeps '
      'every done mark',
      () async {
        final zip = await crafted('sqlite-trigger-now', [
          'PRAGMA writable_schema = ON',
          'INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql) '
              "VALUES ('trigger', 'sqlite_qa', 'log_entries', 0, "
              "'CREATE TRIGGER sqlite_qa AFTER UPDATE ON log_entries "
              "BEGIN DELETE FROM practice_completions; END')",
          'PRAGMA writable_schema = OFF',
        ]);
        await expectLater(
          phone.service().prepareRestore(zip),
          _refused(
            BackupProblem.damaged,
            'extra [trigger sqlite_qa on log_entries]',
          ),
        );
        await expectUnchanged('sqlite_ trigger');
        final completions = await phone.db
            .customSelect('SELECT count(*) AS c FROM practice_completions')
            .getSingle();
        expect(completions.data['c'], greaterThan(0));
        // No trigger reached the app's database.
        final triggers = await phone.db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'trigger'",
            )
            .get();
        expect(triggers, isEmpty);
        // Any update of an entry, as the app's RowWriter makes one.
        await phone.db.customStatement(
          "UPDATE log_entries SET notes = 'edited' WHERE rowid = "
          '(SELECT min(rowid) FROM log_entries)',
        );
        final after = await phone.db
            .customSelect('SELECT count(*) AS c FROM practice_completions')
            .getSingle();
        expect(after.data['c'], completions.data['c']);
      },
    );

    test('QA S03-26 AC5 D03-52 (observation 71): a CHECK constraint added to '
        'a table (its columns unchanged) passes the schema check and is '
        'restored; the phone can then never delete a property', () async {
      final zip = await crafted('check', [
        'PRAGMA writable_schema = ON',
        'UPDATE sqlite_master SET sql = substr(sql, 1, length(sql) - 1) || '
            "', CHECK (deleted_at IS NULL))' "
            "WHERE type = 'table' AND name = 'properties'",
        'PRAGMA writable_schema = OFF',
      ]);
      final service = phone.service();
      await service.restore(await service.prepareRestore(zip));
      final sql = await phone.db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE name = 'properties'",
          )
          .getSingle();
      expect(sql.data['sql'], contains('CHECK (deleted_at IS NULL)'));
      await expectLater(
        phone.db.customStatement(
          "UPDATE properties SET deleted_at = '2026-12-01T00:00:00.000Z'",
        ),
        throwsA(anything),
      );
    });
  });
}
