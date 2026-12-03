// QA, Sprint 3 round 7: the S03-26 re-check of D03-71, and S03-7's schema
// v3 in a backup.
//
// D03-71's fix lists every `sqlite_master` row except SQLite's own, which
// it matches by `type` and exact name. SQLite, though, builds each object
// from the row's `sql`, not from its `type`: a row written with
// `PRAGMA writable_schema` whose `type` says `table` and whose name is
// `sqlite_stat1` can hold `CREATE TRIGGER …`. These probes write such rows
// into an otherwise good backup, at the app's current schema version, and
// check the restore refuses them, and that nothing on the phone changes.
//
// S03-7: a v2 backup (v0.2.0) whose owners and account numbers are blank,
// odd JSON or on a deleted property is upgraded on restore, with the same
// derived ids as an upgrade on the phone.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart'
    show OpeningDetails, QueryExecutor, QueryExecutorUser, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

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

/// Runs [statements] on the database at [path] on a plain connection (no
/// drift migration), leaving its user_version at [version].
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

/// A `sqlite_master` row written with writable_schema: [type] and [name]
/// as given, and [sql] as SQLite will build it.
List<String> _schemaRow(String type, String name, String table, String sql) => [
  'PRAGMA writable_schema = ON',
  'INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql) '
      "VALUES ('$type', '$name', '$table', 0, '${sql.replaceAll("'", "''")}')",
  'PRAGMA writable_schema = OFF',
];

const _wipeTrigger =
    'AFTER UPDATE ON log_entries BEGIN DELETE FROM practice_completions; END';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late BackupApp phone;
  late Map<String, List<Map<String, Object?>>> oldRows;
  late Map<String, List<int>> oldFiles;
  late int current;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_r7_backup_');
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

  /// The source's database, at the current version, changed on a raw
  /// connection by [statements], as a backup.
  Future<File> crafted(String name, List<String> statements) async {
    final copy = p.join(tmp.path, name, databaseEntryName);
    Directory(p.dirname(copy)).createSync(recursive: true);
    await source.db.vacuumInto(copy);
    await _raw(copy, statements, version: current);
    return _backupOf(p.join(tmp.path, '$name.zip'), [
      (databaseEntryName, File(copy).readAsBytesSync()),
    ], schemaVersion: current);
  }

  /// The number of done marks on the phone.
  Future<int> marks() async =>
      (await phone.db
              .customSelect('SELECT count(*) AS c FROM practice_completions')
              .getSingle())
          .read<int>('c');

  group('QA S03-26 AC5 D03-71 re-check: a sqlite_master row whose type '
      'doesn\'t match its SQL', () {
    // Each row's type and name are those the fix leaves out as SQLite's
    // own; its SQL makes a trigger or a view. If SQLite loaded it, the
    // schema check would never see it.
    for (final (type, name, sql) in [
      ('table', 'sqlite_stat1', 'CREATE TRIGGER sqlite_stat1 $_wipeTrigger'),
      ('table', 'sqlite_sequence', 'CREATE TRIGGER qa_t $_wipeTrigger'),
      ('table', 'sqlite_stat4', 'CREATE VIEW sqlite_stat4 AS SELECT 1'),
    ]) {
      test('QA S03-26 AC5 D03-71: a row of type "$type" named "$name" whose '
          'SQL is "${sql.split(' ').take(3).join(' ')} …" is refused as '
          'damaged, and nothing changes', () async {
        final zip = await crafted('lying-$name', [
          ..._schemaRow(type, name, 'log_entries', sql),
        ]);
        final before = await marks();
        expect(before, greaterThan(0));
        Object? outcome;
        try {
          final service = phone.service();
          await service.restore(await service.prepareRestore(zip));
          outcome = 'restored';
        } on BackupException catch (e) {
          outcome = e;
        }
        if (outcome == 'restored') {
          // What a restore of it does: an edit of an entry, as RowWriter
          // makes one, then the done marks.
          await phone.db.customStatement(
            "UPDATE log_entries SET notes = 'edited' WHERE rowid = "
            '(SELECT min(rowid) FROM log_entries)',
          );
          final after = await marks();
          fail('restored; an edit then leaves $after of $before done marks');
        }
        // SQLite itself won't load the row ("malformed database schema"),
        // so the check before the open refuses it.
        expect(
          outcome,
          isA<BackupException>()
              .having((e) => e.problem, 'problem', BackupProblem.damaged)
              .having((e) => e.detail, 'detail', contains('malformed')),
        );
        await expectUnchanged(name);
      });
    }

    test('QA S03-26 AC5 D03-71: an index row named "sqlite_autoindex_…" '
        'that has SQL (a trigger) is an extra, whatever its name', () async {
      final zip = await crafted('autoindex-trigger', [
        ..._schemaRow(
          'index',
          'sqlite_autoindex_qa_1',
          'log_entries',
          'CREATE TRIGGER sqlite_autoindex_qa_1 $_wipeTrigger',
        ),
      ]);
      await expectLater(
        phone.service().prepareRestore(zip),
        _refused(BackupProblem.damaged),
      );
      await expectUnchanged('autoindex trigger');
    });

    test('QA S03-26 AC5 D03-71: an ordinary trigger on each new v3 table, '
        'and a view over one, are refused as damaged', () async {
      for (final (name, sql) in [
        (
          'qa_features',
          'CREATE TRIGGER qa_features AFTER INSERT ON map_features '
              'BEGIN DELETE FROM entry_features; END',
        ),
        (
          'qa_links',
          'CREATE TRIGGER qa_links AFTER UPDATE ON entry_features '
              'BEGIN DELETE FROM photos; END',
        ),
        (
          'qa_owners',
          'CREATE TRIGGER qa_owners BEFORE INSERT ON property_owners '
              "BEGIN SELECT RAISE(ABORT, 'no'); END",
        ),
        ('qa_view', 'CREATE VIEW qa_view AS SELECT * FROM appraisal_accounts'),
      ]) {
        await expectLater(
          phone.service().prepareRestore(await crafted('v3-$name', [sql])),
          _refused(BackupProblem.damaged, 'schema: '),
          reason: name,
        );
        await expectUnchanged(name);
      }
    });
  });

  group('QA S03-7 S03-26 AC6: a v2 backup with odd owners and account '
      'numbers', () {
    test('QA S03-7 AC19 AC22 S03-26 AC6: a v2 backup with blank names, odd '
        'JSON and a deleted property restores, with the owner and account '
        'rows an upgrade on the phone makes (same derived ids)', () async {
      final file = File(p.join(tmp.path, 'v2', 'v2.sqlite'));
      file.parent.createSync(recursive: true);
      final old = v2.DatabaseAtV2(NativeDatabase(file));
      const t0 = '2025-03-14T10:30:15.123Z';
      const t1 = '2025-06-01T08:00:00.000Z';
      const user = 'local:11111111-2222-4333-8444-555555555555';
      final ids = [for (var i = 0; i < 5; i++) newUuid()];
      for (final (i, owners, accounts, fips, deleted) in [
        (0, '["Jane Doe"," ","José Ñúñez"]', '["R1"," R2 "]', '48299', null),
        (1, 'null', '"R1"', null, null),
        (2, '["Ann",null]', '[["R1"]]', '48053', null),
        (3, '["Sold"]', '["R9"]', '48299', t1),
        (4, '[]', '[]', null, null),
      ]) {
        await old.customStatement(
          'INSERT INTO properties (id, created_at, created_by, updated_at, '
          'updated_by, deleted_at, name, county_fips, account_numbers, '
          'owners) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            ids[i],
            t0,
            user,
            t1,
            user,
            deleted,
            'Ranch $i',
            fips,
            accounts,
            owners,
          ],
        );
      }
      await old.close();
      final service = phone.service();
      await service.restore(
        await service.prepareRestore(
          _backupOf(p.join(tmp.path, 'v2.zip'), [
            (databaseEntryName, file.readAsBytesSync()),
          ], schemaVersion: 2),
        ),
      );
      expect(await phone.db.storedSchemaVersion(), current);
      final rows = await phone.rows();
      final owners = {
        for (final o in rows['property_owners']!)
          o['id']: (
            o['property_id'],
            o['position'],
            o['name'],
            o['deleted_at'],
          ),
      };
      expect(owners, {
        derivedId(['property_owners', ids[0], '1']): (
          ids[0],
          1,
          'Jane Doe',
          null,
        ),
        derivedId(['property_owners', ids[0], '2']): (
          ids[0],
          2,
          'José Ñúñez',
          null,
        ),
        derivedId(['property_owners', ids[3], '1']): (ids[3], 1, 'Sold', t1),
      });
      final accounts = {
        for (final a in rows['appraisal_accounts']!)
          a['id']: (
            a['property_id'],
            a['position'],
            a['account_number'],
            a['county_fips'],
            a['deleted_at'],
          ),
      };
      expect(accounts, {
        derivedId(['appraisal_accounts', ids[0], '1']): (
          ids[0],
          1,
          'R1',
          '48299',
          null,
        ),
        // Copied as stored, unchecked.
        derivedId(['appraisal_accounts', ids[0], '2']): (
          ids[0],
          2,
          ' R2 ',
          '48299',
          null,
        ),
        derivedId(['appraisal_accounts', ids[3], '1']): (
          ids[3],
          1,
          'R9',
          '48299',
          t1,
        ),
      });
      // Stamps are the property's, as stored.
      for (final row in [
        ...rows['property_owners']!,
        ...rows['appraisal_accounts']!,
      ]) {
        expect(
          [
            row['created_at'],
            row['created_by'],
            row['updated_at'],
            row['updated_by'],
          ],
          [t0, user, t1, user],
        );
      }
    });
  });
}
