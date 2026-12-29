// S17-1: schema 10 (`nest_box_checks` and `feature_facts`; D78, D79, D109;
// nest box design 5.3) and the upgrade from version 9 (v0.12.1). The version
// 9 file has the committed v9 dump's schema (`DatabaseAtV9`) and rows the
// app's own writers made. The upgrade stopped at each statement is
// migration_v7_to_v8_test's: it runs through to this version.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../core/data/backup_support.dart';
import '../../support/census_helpers.dart';
import 'generated/schema.dart';
import 'generated/schema_v9.dart' as v9;

const _newTables = ['feature_facts', 'nest_box_checks'];

typedef _Rows = Map<String, List<Map<String, Object?>>>;

Future<_Rows> _rows(GeneratedDatabase db, List<String> tables) async => {
  for (final table in tables)
    table: [
      for (final row
          in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
        row.data,
    ],
};

/// Every table, index, trigger and view with its CREATE statement.
Future<Map<String, String?>> _objects(GeneratedDatabase db) async => {
  for (final row
      in await db
          .customSelect(
            'SELECT type, name, sql FROM sqlite_master '
            "WHERE name NOT LIKE 'sqlite_%'",
          )
          .get())
    '${row.read<String>('type')} ${row.read<String>('name')}': row
        .readNullable<String>('sql'),
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  late Directory tmp;
  late BackupApp source;
  late File v9File;
  late List<String> tables;
  late _Rows before;
  late Map<String, String?> objectsBefore;
  late String ranch;
  late String box;
  late String round;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s17_1_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    final c = CensusData(source.db);
    ranch = (await c.data.properties.getAll()).single.id;
    c.tick();
    box = (await c.features.add(
      ranch,
      const MapFeatureFields(
        type: MapFeatureType.nestBox,
        name: 'Box 1',
        geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
      ),
    )).id;
    round = (await c.entryService.add(
      c.countEntry(ranch),
      featureIds: [box],
    )).id;

    v9File = File(p.join(tmp.path, 'v9.sqlite'));
    final old = v9.DatabaseAtV9(NativeDatabase(v9File));
    tables = [
      for (final row
          in await old
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'table' "
                "AND name NOT LIKE 'sqlite_%' ORDER BY name",
              )
              .get())
        row.read<String>('name'),
    ];
    await old.customStatement('ATTACH DATABASE ? AS app', [
      source.databaseFile.path,
    ]);
    for (final table in tables) {
      final columns = [
        for (final c
            in await old.customSelect('PRAGMA table_info($table)').get())
          c.read<String>('name'),
      ].join(', ');
      await old.customStatement(
        'INSERT INTO main.$table ($columns) SELECT $columns FROM app.$table',
      );
    }
    await old.customStatement('DETACH DATABASE app');
    await old.customStatement('PRAGMA user_version = 9');
    before = await _rows(old, tables);
    objectsBefore = await _objects(old);
    await old.close();
  });

  tearDown(() async {
    await source.close();
    await tmp.delete(recursive: true);
  });

  /// [db] is version 10 with v0.12.1's rows as they were (but [except]'s)
  /// and the two new tables empty.
  Future<void> expectUpgraded(
    AppDatabase db, {
    Set<String> except = const {},
  }) async {
    expect(await db.storedSchemaVersion(), 10);
    final after = await _rows(db, [...tables, ..._newTables]);
    for (final table in tables) {
      if (except.contains(table)) continue;
      expect(after[table], before[table], reason: table);
    }
    for (final table in _newTables) {
      expect(after[table], isEmpty, reason: table);
    }
    expect(await db.foreignKeyProblems(), 0);
    expect(await db.schemaShape(), await source.db.schemaShape());
  }

  test('S17-1: a fresh database is version 10, with nest_box_checks and '
      'feature_facts as design 5.3 and D109 have them: two foreign keys and '
      'two indexes each, and no UNIQUE', () async {
    final db = source.db;
    expect(db.schemaVersion, 10);
    expect(GeneratedHelper.versions.last, 10);
    final shape = [
      for (final line in await db.schemaShape())
        if (_newTables.any(line.contains)) line,
    ];
    String column(String name, {String type = 'TEXT', bool notNull = false}) =>
        'column $name type=$type notnull=${notNull ? 1 : 0} default=null '
        'pk=0 hidden=0';
    List<String> common(String table) => [
      for (final name in ['created_at', 'created_by', 'updated_at'])
        column('$table.$name', notNull: true),
      column('$table.updated_by', notNull: true),
      column('$table.deleted_at'),
      column('$table.property_id', notNull: true),
      'column $table.id type=TEXT notnull=1 default=null pk=1 hidden=0',
      'table $table on $table',
      'index on $table origin=pk unique=1 partial=0 (id)',
      'index on $table ${table}_property unique=0 partial=0 (property_id)',
      'index ${table}_property on $table',
      'foreign key $table.property_id -> properties.id id=1 seq=0 '
          'on update NO ACTION on delete NO ACTION match NONE',
    ];
    expect(
      shape,
      unorderedEquals([
        ...common('nest_box_checks'),
        column('nest_box_checks.entry_feature_id', notNull: true),
        column('nest_box_checks.status', notNull: true),
        column('nest_box_checks.species_key'),
        for (final name in ['adults', 'eggs', 'young'])
          column('nest_box_checks.$name', type: 'INTEGER'),
        "column nest_box_checks.actions type=TEXT notnull=1 default='[]' "
            'pk=0 hidden=0',
        column('nest_box_checks.notes'),
        'foreign key nest_box_checks.entry_feature_id -> entry_features.id '
            'id=0 seq=0 on update NO ACTION on delete NO ACTION match NONE',
        'index nest_box_checks_link on nest_box_checks',
        'index on nest_box_checks nest_box_checks_link unique=0 partial=0 '
            '(entry_feature_id)',
        ...common('feature_facts'),
        column('feature_facts.map_feature_id', notNull: true),
        column('feature_facts.fact_key', notNull: true),
        column('feature_facts.value'),
        'foreign key feature_facts.map_feature_id -> map_features.id id=0 '
            'seq=0 on update NO ACTION on delete NO ACTION match NONE',
        'index feature_facts_feature on feature_facts',
        'index on feature_facts feature_facts_feature unique=0 partial=0 '
            '(map_feature_id)',
      ]),
    );
  });

  test('S17-1: the CHECKs refuse a blank status, species or key, a number '
      'that is text, a fraction, below zero or past its widest range, and '
      'actions that are no list; an unknown word is stored', () async {
    final db = source.db;
    final link = (await (db.select(
      db.entryFeatures,
    )..where((l) => l.logEntryId.equals(round))).getSingle()).id;
    var next = 0;
    Future<void> check(Map<String, Object?> values) {
      final all = {'status': 'eggs', ...values};
      return db.customStatement(
        'INSERT INTO nest_box_checks (id, created_at, created_by, '
        'updated_at, updated_by, property_id, entry_feature_id, '
        "${all.keys.join(', ')}) VALUES ('c${next++}', 't', 'u', 't', 'u', "
        "?, ?, ${all.keys.map((_) => '?').join(', ')})",
        [ranch, link, ...all.values],
      );
    }

    final refused = throwsA(isA<SqliteException>());
    for (final blank in ['', ' ', '\t', '\r\n']) {
      await expectLater(check({'status': blank}), refused);
      await expectLater(check({'species_key': blank}), refused);
      await expectLater(
        db.customStatement(
          'INSERT INTO feature_facts (id, created_at, created_by, '
          'updated_at, updated_by, property_id, map_feature_id, fact_key) '
          "VALUES ('f', 't', 'u', 't', 'u', ?, ?, ?)",
          [ranch, box, blank],
        ),
        refused,
      );
    }
    for (final (column, most) in [
      ('adults', 1000000000),
      ('eggs', 1000000),
      ('young', 1000000),
    ]) {
      for (final bad in ['many', 4.5, -1, most + 1]) {
        await expectLater(
          check({column: bad}),
          refused,
          reason: '$column $bad',
        );
      }
      await check({column: 0});
      await check({column: most});
    }
    for (final bad in ['', '{}', '"cleaned"', '[']) {
      await expectLater(check({'actions': bad}), refused, reason: bad);
    }
    await check({'status': 'abandoned', 'actions': '["painted"]'});
  });

  test("S17-1: from9To10 passes drift's schema check, keeps every row of a "
      'version 9 database and changes no existing table or index', () async {
    final db = AppDatabase(NativeDatabase(v9File));
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 10);
    await expectUpgraded(db);
    final objects = await _objects(db);
    expect(objects.keys.toSet().difference(objectsBefore.keys.toSet()), {
      for (final table in _newTables) ...{
        'table $table',
        'index ${table}_property',
      },
      'index nest_box_checks_link',
      'index feature_facts_feature',
    });
    for (final MapEntry(:key, :value) in objectsBefore.entries) {
      expect(objects[key], value, reason: key);
    }
  });

  test('S17-1: after the upgrade an entry and a box from before it take a '
      'check and a species', () async {
    final db = AppDatabase(NativeDatabase(v9File));
    addTearDown(db.close);
    final c = CensusData(db);
    final checks = c.entryService.boxChecks;
    await checks.save(round, box, BoxFinding(status: BoxStatuses.eggs));
    expect((await checks.getForProperty(ranch)).single.featureId, box);
    final facts = c.featureService.facts;
    await facts.set(box, FeatureFactKeys.targetSpecies, 'purple_martin');
    expect(
      await facts.get(box, FeatureFactKeys.targetSpecies),
      'purple_martin',
    );
  });

  test('S17-1: a v0.12.1 backup is upgraded as it is restored, and a version '
      '10 backup carries the checks and the facts', () async {
    final phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    addTearDown(phone.close);
    final bytes = v9File.readAsBytesSync();
    final files = source.files();
    BackupFile listed(String path, List<int> data) => BackupFile(
      path: path,
      size: data.length,
      sha256: sha256.convert(data).toString(),
    );
    final zip = writeZip(p.join(tmp.path, 'v9.zip'), [
      ArchiveFile.string(
        manifestEntryName,
        BackupManifest(
          createdAt: backupTime,
          schemaVersion: 9,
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
    // local_settings is the phone's own.
    await expectUpgraded(phone.db, except: {'local_settings'});

    final c = CensusData(phone.db);
    await c.entryService.boxChecks.save(
      round,
      box,
      BoxFinding(status: BoxStatuses.young, young: 4),
    );
    await c.featureService.facts.set(
      box,
      FeatureFactKeys.targetSpecies,
      'wood_duck',
    );
    final saved = await _rows(phone.db, _newTables);
    final backup = await phone.service().export(
      localDate: DateTime(2026, 12, 29),
    );
    final other = BackupApp(Directory(p.join(tmp.path, 'other')));
    addTearDown(other.close);
    await other.service().restore(await other.service().prepareRestore(backup));
    expect(saved.values.every((rows) => rows.length == 1), isTrue);
    expect(await _rows(other.db, _newTables), saved);
  });
}
