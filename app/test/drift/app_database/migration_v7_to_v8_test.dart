// S10-1: schema 8 (`entry_details`; D84; log details design 6.1) and the
// upgrade from version 7 (v0.7.3). The version 7 file has the committed v7
// dump's schema (`DatabaseAtV7`) and rows the app's own writers made:
// entries (one deleted), a count, a harvest, photos' files, a plan, a
// history. It is upgraded by the app's own `AppDatabase`, checked by
// drift's verifier, read back byte for byte, and stopped at every
// statement of the upgrade (D9).
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';

import '../../core/data/backup_support.dart';
import '../../support/census_helpers.dart';
import '../../support/report_rows.dart';
import 'generated/schema.dart';
import 'generated/schema_v7.dart' as v7;

/// Each table's rows: every value with its storage class and its bytes.
typedef _Rows = Map<String, List<Map<String, Object?>>>;

Future<List<String>> _tables(GeneratedDatabase db) async => [
  for (final row
      in await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%' ORDER BY name",
          )
          .get())
    row.read<String>('name'),
];

Future<List<String>> _columns(GeneratedDatabase db, String table) async => [
  for (final c in await db.customSelect('PRAGMA table_info($table)').get())
    c.read<String>('name'),
];

Future<_Rows> _snapshot(GeneratedDatabase db, Iterable<String> tables) async =>
    {
      for (final table in tables)
        table: await storedRows(db, table, await _columns(db, table)),
    };

/// Every object's statement, spaces and quotes aside (drift's snapshots
/// write them a little differently from the app's own CREATE).
Future<Map<String, String>> _objects(GeneratedDatabase db) async => {
  for (final row
      in await db
          .customSelect(
            "SELECT type || ' ' || name AS k, sql FROM sqlite_master "
            'WHERE sql IS NOT NULL',
          )
          .get())
    row.read<String>('k'): row
        .read<String>('sql')
        .replaceAll(RegExp(r'[\s"]'), ''),
};

Future<int> _userVersion(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// Counts the statements of the upgrade, and throws in place of statement
/// [failAt].
class _Stops extends QueryInterceptor {
  _Stops({this.failAt});

  final int? failAt;
  final statements = <String>[];

  void _next(String statement) {
    statements.add(statement);
    if (statements.length - 1 == failAt) throw _Stopped();
  }

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(_StoppedUser(user, this));

  @override
  TransactionExecutor beginTransaction(QueryExecutor parent) {
    _next('BEGIN');
    return parent.beginTransaction();
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    _next('COMMIT');
    return inner.send();
  }

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    _next(statement);
    return executor.runCustom(statement, args);
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    _next(statement);
    return executor.runSelect(statement, args);
  }
}

class _Stopped implements Exception {}

/// Runs the migration, and only that, through [stops].
class _StoppedUser implements QueryExecutorUser {
  _StoppedUser(this.inner, this.stops);
  final QueryExecutorUser inner;
  final _Stops stops;

  @override
  int get schemaVersion => inner.schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) =>
      inner.beforeOpen(executor.interceptWith(stops), details);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  late Directory tmp;
  late BackupApp source;
  late File v7File;
  late List<String> tables;
  late _Rows before;
  late String entryId;
  late String goneId;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s10_1_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    final c = CensusData(source.db);
    final ranch = (await c.data.properties.getAll()).single.id;
    entryId = (await c.data.entries.getForYear(ranch, 2026)).first.id;
    final route = await c.route(ranch);
    final count = await c.census.add(
      c.countEntry(ranch, amount: 1, notes: 'Clear — “still” ✓'),
      spotlight,
      featureIds: [route],
      counts: {bucks: 5, does: 9},
    );
    await c.census.add(c.countEntry(ranch), buck);
    c.tick();
    goneId = count.entry.id;
    await c.entryService.softDelete(goneId);
    await insertReportRow(source.db, id: newUuid(), propertyId: ranch);

    // The same rows in a file with the version 7 dump's schema.
    final path = p.join(tmp.path, 'v7.sqlite');
    v7File = File(path);
    final old = v7.DatabaseAtV7(NativeDatabase(v7File));
    tables = await _tables(old);
    await old.customStatement('ATTACH DATABASE ? AS app', [
      source.databaseFile.path,
    ]);
    for (final table in tables) {
      final columns = (await _columns(old, table)).join(', ');
      await old.customStatement(
        'INSERT INTO main.$table ($columns) SELECT $columns FROM app.$table',
      );
    }
    await old.customStatement('DETACH DATABASE app');
    await old.customStatement('PRAGMA user_version = 7');
    before = await _snapshot(old, tables);
    await old.close();
  });

  tearDown(() async {
    await source.close();
    await tmp.delete(recursive: true);
  });

  test('S10-1: in a fresh database entry_details is as design '
      '6.1 has it: the common columns, four more, two foreign keys, one CHECK '
      '(the key is not blank), two indexes and no UNIQUE', () async {
    final db = source.db;
    // S17-1 (2026-12-29): now 10.
    expect(db.schemaVersion, 10);
    expect(await _userVersion(db), 10);
    final columns = {
      for (final c
          in await db.customSelect('PRAGMA table_info(entry_details)').get())
        c.read<String>('name'): (
          c.read<String>('type'),
          c.read<int>('notnull'),
          c.readNullable<String>('dflt_value'),
        ),
    };
    expect(columns, {
      'id': ('TEXT', 1, null),
      'created_at': ('TEXT', 1, null),
      'created_by': ('TEXT', 1, null),
      'updated_at': ('TEXT', 1, null),
      'updated_by': ('TEXT', 1, null),
      'deleted_at': ('TEXT', 0, null),
      'property_id': ('TEXT', 1, null),
      'log_entry_id': ('TEXT', 1, null),
      'detail_key': ('TEXT', 1, null),
      'value': ('TEXT', 0, null),
    });
    final keys = await db
        .customSelect('PRAGMA foreign_key_list(entry_details)')
        .get();
    expect(
      [
        for (final k in keys)
          '${k.data['from']}->${k.data['table']}.${k.data['to']}',
      ],
      unorderedEquals([
        'property_id->properties.id',
        'log_entry_id->log_entries.id',
      ]),
    );
    final objects = await _objects(db);
    final sql = objects['table entry_details']!;
    expect(sql, contains('CHECK(length(trim(detail_key,char(9,10,13,32)))>0)'));
    expect('CHECK'.allMatches(sql), hasLength(1));
    expect(sql, isNot(contains('UNIQUE')));
    expect(
      {
        for (final MapEntry(:key, :value) in objects.entries)
          if (key.startsWith('index entry_details')) key: value,
      },
      {
        'index entry_details_entry':
            'CREATEINDEXentry_details_entryONentry_details(log_entry_id)',
        'index entry_details_property':
            'CREATEINDEXentry_details_propertyONentry_details(property_id)',
      },
    );
  });

  test('S10-1: the CHECK refuses a blank key and takes any other; a value is '
      'never checked; each foreign key holds', () async {
    final db = source.db;
    final ranch = (await db.select(db.properties).get()).single.id;
    var n = 0;
    Future<void> insert(
      String key,
      Object? value, {
      String? entry,
      String? property,
    }) => db.customStatement(
      'INSERT INTO entry_details (id, created_at, created_by, updated_at, '
      'updated_by, property_id, log_entry_id, detail_key, value) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'row-${n++}',
        reportRowTime,
        reportRowUser,
        reportRowTime,
        reportRowUser,
        property ?? ranch,
        entry ?? entryId,
        key,
        value,
      ],
    );
    for (final blank in ['', '  ', '\t', '\r\n']) {
      await expectLater(insert(blank, 'x'), throwsA(isA<SqliteException>()));
    }
    await expectLater(
      insert('a.b', 'x', entry: 'missing'),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      insert('a.b', 'x', property: 'missing'),
      throwsA(isA<SqliteException>()),
    );
    // Two rows for one question are taken too (no UNIQUE, D8).
    for (final value in ['', null, '{"new": 1}', 'x' * 5000]) {
      await insert('a key from a newer build', value);
    }
  });

  test('S10-1: the committed make-migrations files cover version 8', () {
    expect(GeneratedHelper.versions, contains(8));
    expect(
      File('drift_schemas/app_database/drift_schema_v8.json').existsSync(),
      isTrue,
    );
  });

  test('S10-1: from7To8 passes drift\'s schema check, keeps every row of a '
      'version 7 database byte for byte, adds only the table and its two '
      'indexes, and moves no data', () async {
    for (final (table, atLeast) in [
      ('properties', 1),
      ('plan_versions', 1),
      ('log_entries', 4),
      ('documents', 2),
      ('entry_features', 1),
      ('census_surveys', 1),
      ('census_counts', 2),
      ('harvest_records', 1),
      ('reports', 1),
    ]) {
      expect(
        before[table]!.length,
        greaterThanOrEqualTo(atLeast),
        reason: table,
      );
    }
    final old = v7.DatabaseAtV7(NativeDatabase(v7File));
    final oldObjects = await _objects(old);
    await old.close();

    final db = AppDatabase(NativeDatabase(v7File));
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 8);
    expect(await _userVersion(db), 8);
    expect(await _snapshot(db, tables), before);
    expect(await db.select(db.entryDetails).get(), isEmpty);
    expect(await _tables(db), [...tables, 'entry_details']..sort());
    final integrity = await db
        .customSelect('PRAGMA integrity_check')
        .getSingle();
    expect(integrity.data.values.single, 'ok');
    expect(await db.foreignKeyProblems(), 0);
    // S15-4 (2026-12-25): a fresh one is version 9, whose table this lacks.
    // S17-1 (2026-12-29): and version 10, whose two it lacks.
    expect(await db.schemaShape(), [
      for (final line in await source.db.schemaShape())
        if (!line.contains('feature_practices') &&
            !line.contains('nest_box_checks') &&
            !line.contains('feature_facts'))
          line,
    ]);

    final objects = await _objects(db);
    expect(objects.keys.toSet().difference(oldObjects.keys.toSet()), {
      'table entry_details',
      'index entry_details_entry',
      'index entry_details_property',
    });
    for (final key in oldObjects.keys) {
      expect(objects[key], oldObjects[key], reason: key);
    }
  });

  test('S10-1: an entry logged before the upgrade takes its first answer '
      'after it, and one deleted before it comes back with none', () async {
    final db = AppDatabase(NativeDatabase(v7File));
    addTearDown(db.close);
    final c = CensusData(db);
    final details = c.entryService.details;
    await details.applyChanges(
      entryId,
      const DetailChanges(
        now: {'brush.method': '["dozer"]'},
        kinds: {'brush.method': DetailKind.choices},
      ),
    );
    expect(await details.forEntries([entryId, goneId]), {
      entryId: {'brush.method': '["dozer"]'},
      goneId: <String, String>{},
    });
    final deletedAt = (await c.entryRow(goneId)).deletedAt!;
    expect(
      await c.entryService.restore(
        EntryDeletion(entryId: goneId, deletedAt: deletedAt),
      ),
      isTrue,
    );
    expect(await details.watchForEntry(goneId).first, isEmpty);
  });

  test('S10-1, D9: stopped at each statement of the upgrade, the file stays '
      'version 7 with every row as it was, and the next start upgrades '
      'it', () async {
    final template = v7File.readAsBytesSync();
    Future<(Object?, List<String>)> start(File file, {int? failAt}) async {
      final stops = _Stops(failAt: failAt);
      final db = AppDatabase(NativeDatabase(file).interceptWith(stops));
      try {
        await db.customSelect('SELECT 1').get();
        return (null, stops.statements);
      } catch (error) {
        return (error, stops.statements);
      } finally {
        await db.close();
      }
    }

    Future<(int, List<String>, _Rows)> state(File file) async {
      final db = v7.DatabaseAtV7(NativeDatabase(file));
      try {
        // Read through a plain connection: opening it as version 7 would
        // refuse a version 8 file.
        return (
          await _userVersion(db),
          await _tables(db),
          await _snapshot(db, tables),
        );
      } finally {
        await db.close();
      }
    }

    File copy(String name) =>
        File(p.join(tmp.path, name))..writeAsBytesSync(template);

    final (error, statements) = await start(copy('clean.sqlite'));
    expect(error, isNull);
    final commit = statements.lastIndexOf('COMMIT');
    expect(statements[0], contains('foreign_keys = OFF'));
    expect(
      statements.where((s) => s.contains('entry_details')),
      hasLength(3),
      reason: '$statements',
    );
    var stopped = 0;
    for (var i = 0; i <= commit; i++) {
      final at = 'statement $i: ${statements[i]}';
      final file = copy('stop-$i.sqlite');
      final (error, _) = await start(file, failAt: i);
      if (statements[i].contains('pragma user_version') ||
          statements[i].contains('pragma legacy_alter_table = 1')) {
        // drift's stepByStep goes on when this write fails, and writes the
        // version again at the end: the upgrade is complete. S15-4
        // (2026-12-25): so it does before a rebuild (map_features).
        expect(error, isNull, reason: at);
      } else {
        expect(error, isA<_Stopped>(), reason: at);
        expect(File('${file.path}-journal').existsSync(), isFalse, reason: at);
        final (version, names, rows) = await state(file);
        expect(version, 7, reason: at);
        expect(names, tables, reason: at);
        expect(rows, before, reason: at);
        expect((await start(file)).$1, isNull, reason: 'retry after $at');
        stopped++;
      }
      final db = AppDatabase(NativeDatabase(file));
      // S15-4 (2026-12-25): the start goes on to version 9, and S17-1
      // (2026-12-29) to version 10, whose statements are stopped at here too.
      expect(await db.storedSchemaVersion(), 10, reason: at);
      expect(await db.schemaShape(), await source.db.schemaShape(), reason: at);
      expect(await _snapshot(db, tables), before, reason: at);
      expect(await db.foreignKeyProblems(), 0, reason: at);
      await db.close();
    }
    // The pragma, BEGIN, the table, its indexes, the check and COMMIT.
    expect(stopped, greaterThanOrEqualTo(7));
  });

  test('S10-1 (design 6.9): a v0.7.3 backup is upgraded as it is restored, '
      'with every row and file as it was', () async {
    final phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    addTearDown(phone.close);
    final bytes = v7File.readAsBytesSync();
    final files = source.files();
    BackupFile listed(String path, List<int> data) => BackupFile(
      path: path,
      size: data.length,
      sha256: sha256.convert(data).toString(),
    );
    final zip = writeZip(p.join(tmp.path, 'v7.zip'), [
      ArchiveFile.string(
        manifestEntryName,
        BackupManifest(
          createdAt: backupTime,
          schemaVersion: 7,
          files: [
            listed(databaseEntryName, bytes),
            for (final MapEntry(:key, :value) in files.entries)
              listed(key, value),
          ],
        ).encode(),
      ),
      ArchiveFile.bytes(databaseEntryName, bytes),
      for (final MapEntry(:key, :value) in files.entries)
        ArchiveFile.bytes(key, value),
    ]);
    final service = phone.service();
    await service.restore(await service.prepareRestore(zip));
    // S17-1 (2026-12-29): now 10.
    expect(await phone.db.storedSchemaVersion(), 10);
    final after = await _snapshot(phone.db, tables);
    for (final table in tables) {
      if (table == 'local_settings') continue; // The phone's own.
      expect(after[table], before[table], reason: table);
    }
    expect(await phone.db.select(phone.db.entryDetails).get(), isEmpty);
    expect(phone.files(), files);
  });

  test('S10-1 (design 6.9): a schema 8 backup carries the details, a deleted '
      "entry's and one this build can't read too", () async {
    final phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    addTearDown(phone.close);
    final c = CensusData(source.db);
    await c.entryService.details.applyChanges(
      entryId,
      const DetailChanges(
        now: {'food_plot.crops': 'Milo, cowpeas', 'a.b': 'gone'},
        kinds: {'food_plot.crops': DetailKind.text, 'a.b': DetailKind.text},
      ),
    );
    await source.db.customStatement(
      "UPDATE entry_details SET detail_key = 'new kind!', value = '{\"x\":1}' "
      "WHERE detail_key = 'a.b'",
    );
    final rows = await source.rows();
    expect(rows['entry_details'], hasLength(2));
    final backup = await source.service().export(
      localDate: DateTime(2026, 12, 22),
    );
    final service = phone.service();
    await service.restore(await service.prepareRestore(backup));
    expect((await phone.rows())['entry_details'], rows['entry_details']);
  });
}
