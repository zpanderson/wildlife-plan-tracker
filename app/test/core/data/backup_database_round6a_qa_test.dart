// QA, Sprint 3 round 6a: S03-26 AC5 and AC6, the D03-52 re-check. Before
// the commit point the staged database is opened and upgraded with the
// app's own code, and its version, schema and foreign keys are checked.
// These probes try what the developer's tests don't: a database whose
// user_version lies, and schema objects the shape could miss (a trigger or
// view under SQLite's reserved "sqlite_" prefix, a table's CHECK
// constraint), each written into an otherwise good backup.
//
// Round 7 (S03-7 raised the schema to 3): every version here was a
// hard-coded 2, the current version when round 6a wrote it. They are now
// the app's current version ([AppDatabase.schemaVersion], read from the
// phone's database), so a crafted database is at the current schema and the
// open path reaches the check each test is about, whatever the version is.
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
import '../../drift/app_database/generated/schema_v2.dart' as v2;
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
  required int version,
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
  // The app's current schema version (3 since S03-7).
  late int current;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s03_26_r6a_db_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    await phone.seed(name: 'Phone Ranch');
    oldRows = await phone.rows();
    oldFiles = phone.files();
    current = phone.db.schemaVersion;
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
  /// as a backup whose manifest gives [schemaVersion] (default: the
  /// current version) and whose file says [userVersion] (default: the
  /// current version).
  Future<File> crafted(
    String name,
    List<String> statements, {
    int? schemaVersion,
    int? userVersion,
  }) async {
    schemaVersion ??= current;
    userVersion ??= current;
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

  /// A schema v2 database (v0.2.0's) with a property, from the committed
  /// v2 schema dump.
  Future<String> v2Database(String name) async {
    final file = File(p.join(tmp.path, name, 'v2.sqlite'));
    file.parent.createSync(recursive: true);
    final db = v2.DatabaseAtV2(NativeDatabase(file));
    await db.customStatement(
      'INSERT INTO properties (id, created_at, created_by, updated_at, '
      'updated_by, name, county, account_numbers, owners) VALUES '
      "('${newUuid()}', '2025-03-14T10:30:15.123Z', 'local:qa', "
      "'2025-03-14T10:30:15.123Z', 'local:qa', 'Old Ranch', 'Llano', "
      "'[\"R1\"]', '[\"Ann Lee\"]')",
    );
    await db.close();
    return file.path;
  }

  group('QA S03-26 AC5 AC6 D03-52 re-check: a user_version that lies', () {
    // Round 7: was "a schema 2 database that says it is at 1"; the source's
    // database is now at the current schema, so it says each earlier
    // version in turn (1, and 2 since S03-7), and the upgrade from there
    // fails on it.
    test('QA S03-26 AC6 D03-52: a current-schema database that says it is '
        'at any earlier version (manifest the same) is refused as damaged: '
        'the upgrade from that version fails on it, before anything '
        'changes', () async {
      expect(current, greaterThanOrEqualTo(3));
      for (var says = 1; says < current; says++) {
        await expectLater(
          phone.service().prepareRestore(
            await crafted(
              'current-says-$says',
              [],
              schemaVersion: says,
              userVersion: says,
            ),
          ),
          // The upgrade itself fails, in the staging folder.
          _refused(BackupProblem.damaged, 'open: '),
          reason: 'says $says',
        );
        await expectUnchanged('current schema says $says');
      }
    });

    // Round 7: was "a schema 1 database that says it is at 2 (manifest 2
    // too)". At schema 3 that database runs the 2 to 3 upgrade, which
    // fails first ("no such column county_fips"), so the schema check was
    // never reached. Now a schema 1 and a schema 2 database each say the
    // current version: no upgrade runs, and the schema check refuses it.
    test('QA S03-26 AC6 D03-52: a schema 1 or schema 2 database that says it '
        'is at the current version (manifest the same) is refused as '
        'damaged: no upgrade runs, and its schema isn\'t the app\'s', () async {
      for (final (name, path) in [
        ('v1', await v1Database('v1-says-current')),
        ('v2', await v2Database('v2-says-current')),
      ]) {
        await _raw(path, [], version: current);
        await expectLater(
          phone.service().prepareRestore(
            _backupOf(p.join(tmp.path, '$name-says-current.zip'), [
              (databaseEntryName, File(path).readAsBytesSync()),
            ], schemaVersion: current),
          ),
          _refused(BackupProblem.damaged, 'schema: missing'),
          reason: name,
        );
        await expectUnchanged('$name says $current');
      }
    });

    // Round 7: the manifest was a hard-coded 2; it is now the current
    // version.
    test('QA S03-26 AC5 D03-52: user_version 0, -1 or 2^31-1 under a '
        'manifest that says the current version is refused (damaged, or a newer version), '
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

    // Round 7: the manifest that disagrees is now each later version up to
    // the current one (was 2 only), and the upgraded version expected is
    // the current one (was 2).
    test('QA S03-26 AC6 D03-52: a schema 1 database that says 1 and whose '
        'manifest says a later version is damaged; with a manifest of 1 it '
        'upgrades to the current version and restores', () async {
      final path = await v1Database('v1');
      final bytes = File(path).readAsBytesSync();
      for (var manifest = 2; manifest <= current; manifest++) {
        await expectLater(
          phone.service().prepareRestore(
            _backupOf(p.join(tmp.path, 'v1-m$manifest.zip'), [
              (databaseEntryName, bytes),
            ], schemaVersion: manifest),
          ),
          _refused(BackupProblem.damaged, 'schema 1, manifest $manifest'),
          reason: 'manifest $manifest',
        );
        await expectUnchanged('v1, manifest $manifest');
      }
      final service = phone.service();
      await service.restore(
        await service.prepareRestore(
          _backupOf(p.join(tmp.path, 'v1-m1.zip'), [
            (databaseEntryName, bytes),
          ], schemaVersion: 1),
        ),
      );
      expect((await phone.rows())['properties']!.single['name'], 'Old Ranch');
      expect(await phone.db.storedSchemaVersion(), current);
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
      // Round 7: at 63914c3 this still passed, but for another reason: the
      // database said 2, so the 2 to 3 upgrade ran and failed ("index
      // map_features_property already exists") before the schema check.
      // The crafted database is now at the current version, and the
      // refusal must come from the schema check.
      await expectLater(
        phone.service().prepareRestore(zip),
        _refused(BackupProblem.damaged, 'schema: '),
      );
      await expectUnchanged('sqlite_ trigger');
    });

    test('QA S03-26 AC5 D03-52 (D03-71, fixed): a trigger named "sqlite_qa" '
        'is refused as damaged, never restored, so editing an entry keeps '
        'every done mark', () async {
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
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'trigger'")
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
    });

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
