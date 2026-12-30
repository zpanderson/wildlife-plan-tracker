// S15-4: schema 9 (`feature_practices`; D102; plan places design 4.1) and
// the upgrade from version 8 (v0.11.0). The version 8 file has the
// committed v8 dump's schema (`DatabaseAtV8`) and rows the app's own
// writers made, with `map_features.practice_key` as v0.11.0 wrote it. The
// upgrade stopped at each statement is migration_v7_to_v8_test's: it runs
// through to this version.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_practice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../core/data/backup_support.dart';
import '../../support/census_helpers.dart';
import 'generated/schema.dart';
import 'generated/schema_v8.dart' as v8;

typedef _Rows = Map<String, List<Map<String, Object?>>>;

Future<_Rows> _rows(GeneratedDatabase db, List<String> tables) async => {
  for (final table in tables)
    table: [
      for (final row
          in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
        row.data,
    ],
};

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

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;
  late Directory tmp;
  late BackupApp source;
  late File v8File;
  late List<String> tables;
  late _Rows before;
  late String ranch;

  /// The plan's practice, and one no plan row has.
  late String saved;
  const gone = 'a practice no plan has';

  /// The features by name.
  final ids = <String, String>{};

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s15_4_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    final c = CensusData(source.db);
    ranch = (await c.data.properties.getAll()).single.id;
    saved = (await source.db.select(source.db.plannedPractices).get())
        .first
        .practiceKey;
    for (final (name, activity) in [
      ('North plot', Activity.supplementalFood),
      ('South plot', Activity.supplementalFood),
      ('Deleted plot', Activity.supplementalFood),
      ('Old plot', Activity.supplementalFood),
      ('Blank', Activity.supplementalFood),
      ('Gate', null),
    ]) {
      c.tick();
      ids[name] = (await c.features.add(
        ranch,
        MapFeatureFields(
          type: MapFeatureType.gate,
          name: name,
          activity: activity,
          geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
        ),
      )).id;
    }
    c.tick();
    await c.features.softDelete(ids['Deleted plot']!);

    // The same rows in a file with the version 8 dump's schema, and the
    // practices v0.11.0's form wrote.
    v8File = File(p.join(tmp.path, 'v8.sqlite'));
    final old = v8.DatabaseAtV8(NativeDatabase(v8File));
    tables = await _tables(old);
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
    for (final (name, key) in [
      ('North plot', saved),
      ('South plot', saved),
      ('Deleted plot', saved),
      ('Old plot', gone),
      ('Blank', ' \t'),
    ]) {
      await old.customStatement(
        'UPDATE map_features SET practice_key = ? WHERE id = ?',
        [key, ids[name]],
      );
    }
    await old.customStatement('PRAGMA user_version = 8');
    before = await _rows(old, tables);
    await old.close();
  });

  tearDown(() async {
    await source.close();
    await tmp.delete(recursive: true);
  });

  /// [db] is version [version] (S17-1, 2026-12-29: the app goes on to 10)
  /// with v0.11.0's rows as they were (but [except]'s) and
  /// one use for each feature that had a practice.
  Future<void> expectUpgraded(
    AppDatabase db, {
    Set<String> except = const {},
    int version = 10,
  }) async {
    expect(await db.storedSchemaVersion(), version);
    final after = await _rows(db, tables);
    for (final table in tables) {
      if (except.contains(table)) continue;
      expect(after[table], before[table], reason: table);
    }
    final uses = {
      for (final row
          in await db.customSelect('SELECT * FROM feature_practices').get())
        row.data['id']: row.data,
    };
    final features = {
      for (final row in before['map_features']!) row['id']: row,
    };
    Map<String, Object?> use(String name, String key) {
      final feature = features[ids[name]]!;
      return {
        'id': featurePracticeId(ids[name]!, key),
        for (final column in [
          'created_at',
          'created_by',
          'updated_at',
          'updated_by',
        ])
          column: feature[column],
        // Live, as a deleted feature's links are.
        'deleted_at': null,
        'property_id': ranch,
        'map_feature_id': ids[name],
        'practice_key': key,
      };
    }

    expect(
      uses.values,
      unorderedEquals([
        use('North plot', saved),
        use('South plot', saved),
        use('Deleted plot', saved),
        use('Old plot', gone),
      ]),
    );
    expect(await db.foreignKeyProblems(), 0);
    expect(await db.schemaShape(), [
      for (final line in await source.db.schemaShape())
        if (version == 10 ||
            !line.contains('nest_box_checks') &&
                !line.contains('feature_facts'))
          line,
    ]);
  }

  test('S15-4: a fresh database is version 9, and feature_practices is as '
      'design 4.1 has it: the common columns, three more, two foreign keys, '
      'one CHECK (the key is not blank), two indexes and no UNIQUE', () async {
    final db = source.db;
    // S17-1 (2026-12-29): now 10.
    expect(db.schemaVersion, 10);
    expect(GeneratedHelper.versions, contains(9));
    expect(
      [
        for (final line in await db.schemaShape())
          if (line.contains('feature_practices')) line,
      ],
      [
        for (final (name, notNull) in [
          ('created_at', 1),
          ('created_by', 1),
          ('deleted_at', 0),
        ])
          'column feature_practices.$name type=TEXT notnull=$notNull '
              'default=null pk=0 hidden=0',
        'column feature_practices.id type=TEXT notnull=1 default=null pk=1 '
            'hidden=0',
        for (final name in [
          'map_feature_id',
          'practice_key',
          'property_id',
          'updated_at',
          'updated_by',
        ])
          'column feature_practices.$name type=TEXT notnull=1 default=null '
              'pk=0 hidden=0',
        'foreign key feature_practices.map_feature_id -> map_features.id '
            'id=0 seq=0 on update NO ACTION on delete NO ACTION match NONE',
        'foreign key feature_practices.property_id -> properties.id id=1 '
            'seq=0 on update NO ACTION on delete NO ACTION match NONE',
        'index feature_practices_feature on feature_practices',
        'index feature_practices_property on feature_practices',
        'index on feature_practices feature_practices_feature unique=0 '
            'partial=0 (map_feature_id)',
        'index on feature_practices feature_practices_property unique=0 '
            'partial=0 (property_id)',
        'index on feature_practices origin=pk unique=1 partial=0 (id)',
        'table feature_practices on feature_practices',
      ],
    );
    Future<void> insert(String id, String key) => db.customStatement(
      'INSERT INTO feature_practices (id, created_at, created_by, '
      'updated_at, updated_by, property_id, map_feature_id, practice_key) '
      "VALUES (?, 't', 'u', 't', 'u', ?, ?, ?)",
      [id, ranch, ids['Gate'], key],
    );
    for (final blank in ['', '  ', '\t', '\r\n']) {
      await expectLater(insert('x', blank), throwsA(isA<SqliteException>()));
    }
    await insert('a', 'k');
    await insert('b', 'k');
  });

  test("S15-4: from8To9 passes drift's schema check: one use for every "
      'feature that names a practice, a deleted one too, none for the '
      'others, and every other row as it was', () async {
    final db = AppDatabase(NativeDatabase(v8File));
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 9);
    await expectUpgraded(db, version: 9);
  });

  test('S15-4: after the upgrade the uses read both ways, a place whose old '
      'column still names a practice can take "No activity", and its restored '
      'neighbor has its use again', () async {
    final db = AppDatabase(NativeDatabase(v8File));
    addTearDown(db.close);
    final c = CensusData(db);
    final uses = FeaturePracticeRepository(
      db,
      clock: c.stamps.clock,
      currentUserId: c.stamps.currentUserId,
    );
    final read = await uses.getForProperty(ranch);
    expect(read.placesOf(saved), {ids['North plot'], ids['South plot']});
    expect(read.practicesOf(ids['Old plot']), {gone});

    final north = await c.features.update(
      ids['North plot']!,
      const MapFeatureFields(type: MapFeatureType.gate, name: 'North plot'),
    );
    expect(north.row.activity, isNull);
    expect(north.row.retiredPracticeKey, saved);

    final deleted = (await c.features.getFeature(ids['Deleted plot']!))!;
    await c.features.restore(deleted.id, deleted.deletedAt!);
    expect((await uses.getForProperty(ranch)).placesOf(saved), {
      ids['North plot'],
      ids['South plot'],
      ids['Deleted plot'],
    });
    expect(readGeometry(deleted.row.geometry).geometry, isNotNull);
  });

  test('S15-4: a v0.11.0 backup is upgraded as it is restored, with the same '
      'uses', () async {
    final phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    addTearDown(phone.close);
    final bytes = v8File.readAsBytesSync();
    final files = source.files();
    BackupFile listed(String path, List<int> data) => BackupFile(
      path: path,
      size: data.length,
      sha256: sha256.convert(data).toString(),
    );
    final zip = writeZip(p.join(tmp.path, 'v8.zip'), [
      ArchiveFile.string(
        manifestEntryName,
        BackupManifest(
          createdAt: backupTime,
          schemaVersion: 8,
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

    // And out of a version 9 backup, onto another phone.
    final backup = await phone.service().export(
      localDate: DateTime(2026, 12, 25),
    );
    final other = BackupApp(Directory(p.join(tmp.path, 'other')));
    addTearDown(other.close);
    await other.service().restore(await other.service().prepareRestore(backup));
    await expectUpgraded(other.db, except: {'local_settings'});
  });
}
