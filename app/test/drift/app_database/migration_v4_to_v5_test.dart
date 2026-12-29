// S05-1 AC1 to AC3: upgrading a version 4 database (v0.4.0) to version 5,
// where features and the boundary were (D35, D36; map history design 6.2,
// 6.7). The version 4 file is built from the committed v4 schema dump
// (through the generated `DatabaseAtV4`), filled with raw SQL, upgraded by
// the app's own `AppDatabase`, checked by drift's schema verifier against
// a new version 5 schema (the v5 dump), and read back raw, value by value.
// O15: no copy of the file first and no stop-at-every-statement tests
// before v1.0.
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
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';

import '../../core/data/backup_support.dart';
import 'generated/schema.dart';
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
const _t0 = '2026-03-14T10:30:15.123Z';
const _t1 = '2026-03-15T08:00:00.000Z';
const _t2 = '2026-03-16T09:15:30.500Z';

const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

const _boundary =
    '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';

/// A boundary in a form another writer might use, copied as stored.
const _spacedBoundary =
    '{ "type": "Polygon", "coordinates": [[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.73]]] }';

/// JSON this version can't read as a shape (D16).
const _unreadable = '{"type":"Hexagon","coordinates":[1,2,3]}';

/// The properties, by id: (boundary, deleted_at).
const _properties = <String, (String?, String?)>{
  // A boundary.
  'property-1': (_boundary, null),
  // None.
  'property-2': (null, null),
  // A boundary in another form; deleted.
  'property-3': (_spacedBoundary, _t2),
};

/// The features, by id: (property, type, geometry, created_at, updated_at,
/// updated_by, deleted_at).
const _features =
    <String, (String, String, String, String, String, String, String?)>{
      // Live.
      'feature-1': (
        'property-1',
        'feeder',
        '{"type":"Point","coordinates":[-98.68,30.75]}',
        _t0,
        _t1,
        _other,
        null,
      ),
      // Deleted.
      'feature-2': (
        'property-1',
        'fence',
        '{"type":"LineString","coordinates":[[-98.68,30.75],[-98.67,30.76]]}',
        _t0,
        _t2,
        _user,
        _t2,
      ),
      // A shape this version can't read.
      'feature-3': (
        'property-1',
        'otherPoint',
        _unreadable,
        _t1,
        _t1,
        _user,
        null,
      ),
      // On the property with no boundary.
      'feature-4': (
        'property-2',
        'gate',
        '{ "type": "Point", "coordinates": [ -98.5, 30.5 ] }',
        _t1,
        _t2,
        _other,
        null,
      ),
    };

/// Version 4 data: the properties and features above, a link and a photo
/// on the first feature, and a setting.
List<(String, List<Object?>)> _v4Data() => [
  for (final MapEntry(key: id, value: (boundary, deleted))
      in _properties.entries)
    (
      'INSERT INTO properties ($_stamps, name, account_numbers, owners, '
          'report_required, boundary, additional_counties) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        _t0,
        _user,
        _t1,
        _other,
        deleted,
        'Ranch $id',
        '[]',
        '[]',
        'unknown',
        boundary,
        '[]',
      ],
    ),
  for (final MapEntry(
        key: id,
        value: (property, type, geometry, created, updated, by, deleted),
      )
      in _features.entries)
    (
      'INSERT INTO map_features ($_stamps, property_id, type, geometry, name) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        created,
        _user,
        updated,
        by,
        deleted,
        property,
        type,
        geometry,
        'Feature $id',
      ],
    ),
  (
    'INSERT INTO log_entries ($_stamps, property_id, activity, start_date, '
        'end_date) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
    [
      'entry-1',
      _t0,
      _user,
      _t0,
      _user,
      'property-1',
      'supplementalFood',
      '2026-03-01',
      '2026-03-01',
    ],
  ),
  (
    'INSERT INTO entry_features ($_stamps, property_id, log_entry_id, '
        'map_feature_id) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
    ['link-1', _t0, _user, _t0, _user, 'property-1', 'entry-1', 'feature-1'],
  ),
  (
    'INSERT INTO local_settings ($_stamps, key, value) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
    ['setting-1', _t0, _user, _t0, _user, 'lastPropertyId', 'property-1'],
  ),
];

typedef _Rows = Map<String, List<Map<String, Object?>>>;

const _newTables = ['map_feature_placements', 'property_boundaries'];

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

Future<_Rows> _snapshot(
  GeneratedDatabase db,
  Iterable<String> tables,
) async => {
  for (final table in tables)
    table: [
      for (final row
          in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
        row.data,
    ],
};

/// [table]'s `CREATE TABLE` statement with every space taken out.
Future<String?> _tableSql(GeneratedDatabase db, String table) async {
  final row = await db
      .customSelect(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
        variables: [Variable<String>(table)],
      )
      .getSingleOrNull();
  return row?.read<String>('sql').replaceAll(' ', '');
}

Matcher _hasCheck(String check) => contains(check.replaceAll(' ', ''));

Future<int> _userVersion(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// What AC1 asks of the two new tables in [db], fresh or upgraded.
/// S06-1 (2026-12-08): [db] is the app's database, now at the latest version, 6.
/// S07-1 (2026-12-12): now at the latest version, 7.
Future<void> _expectVersion5Shape(GeneratedDatabase db) async {
  // S17-1 (2026-12-29): now 10.
  expect(await _userVersion(db), 10);
  for (final (table, shape, keys, indexes) in [
    (
      'map_feature_placements',
      'geometry',
      ['property_id->properties.id', 'map_feature_id->map_features.id'],
      {
        'map_feature_placements_property': ['property_id'],
        'map_feature_placements_feature': ['map_feature_id'],
      },
    ),
    (
      'property_boundaries',
      'boundary',
      ['property_id->properties.id'],
      {
        'property_boundaries_property': ['property_id'],
      },
    ),
  ]) {
    final columns = {
      for (final c in await db.customSelect('PRAGMA table_info($table)').get())
        c.read<String>('name'): (
          c.read<String>('type'),
          c.read<int>('notnull'),
        ),
    };
    expect(columns, {
      'id': ('TEXT', 1),
      'created_at': ('TEXT', 1),
      'created_by': ('TEXT', 1),
      'updated_at': ('TEXT', 1),
      'updated_by': ('TEXT', 1),
      'deleted_at': ('TEXT', 0),
      'property_id': ('TEXT', 1),
      if (table == 'map_feature_placements') 'map_feature_id': ('TEXT', 1),
      'effective_from': ('TEXT', 0),
      shape: ('TEXT', 0),
    }, reason: table);
    final foreign = await db
        .customSelect('PRAGMA foreign_key_list($table)')
        .get();
    expect(
      [
        for (final k in foreign)
          '${k.read<String>('from')}->${k.read<String>('table')}.'
              '${k.read<String>('to')}',
      ],
      unorderedEquals(keys),
      reason: table,
    );
    final sql = await _tableSql(db, table);
    expect(
      sql,
      _hasCheck(
        'CHECK (effective_from IS NULL OR effective_from GLOB '
        "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
      ),
      reason: table,
    );
    expect(
      sql,
      _hasCheck('CHECK ($shape IS NULL OR json_valid($shape))'),
      reason: table,
    );
    // Only those two CHECKs: none joins the date and the shape (D8).
    expect('CHECK'.allMatches(sql!).length, 2, reason: table);
    expect(sql, isNot(contains('UNIQUE')), reason: 'D8');
    final listed = await db.customSelect('PRAGMA index_list($table)').get();
    expect(
      {
        for (final i in listed)
          if (i.read<String>('origin') == 'c') i.read<String>('name'),
      },
      indexes.keys.toSet(),
      reason: table,
    );
    expect(
      [
        for (final i in listed)
          if (i.read<int>('unique') == 1 && i.read<String>('origin') != 'pk')
            i.read<String>('name'),
      ],
      isEmpty,
      reason: '$table: no UNIQUE (D8)',
    );
    for (final MapEntry(key: index, value: on) in indexes.entries) {
      final info = await db
          .customSelect(
            'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
            variables: [Variable<String>(index)],
          )
          .get();
      expect([for (final c in info) c.read<String>('name')], on);
    }
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// Builds the version 4 database, upgrades it with the app's
  /// `AppDatabase` (checked by drift's verifier against a new version 5
  /// schema), and returns the tables and rows before, and the rows after.
  Future<(List<String>, _Rows, _Rows)> upgrade() async {
    final schema = await verifier.schemaAt(4);
    final old = v4.DatabaseAtV4(schema.newConnection());
    for (final (sql, args) in _v4Data()) {
      await old.customStatement(sql, args);
    }
    final tables = await _tables(old);
    final before = await _snapshot(old, tables);
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 5);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    await db.close();

    final upgraded = v5.DatabaseAtV5(schema.newConnection());
    addTearDown(upgraded.close);
    final after = await _snapshot(upgraded, [...tables, ..._newTables]);
    return (tables, before, after);
  }

  test(
    'S05-1 AC1: a fresh database is version 5, with '
    'map_feature_placements and property_boundaries: the common columns, '
    'required property_id (and map_feature_id) with foreign keys, '
    'nullable effective_from and shape, a date CHECK and a json_valid '
    'CHECK only, an index on property_id (and map_feature_id), no UNIQUE',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      // S06-1 (2026-12-08): the latest is 6. S07-1 (2026-12-12): 7.
      // S17-1 (2026-12-29): now 10.
      expect(db.schemaVersion, 10);
      await _expectVersion5Shape(db);
    },
  );

  test('S05-1 AC1: the CHECKs refuse a date in another form and a shape '
      'that isn\'t JSON, and allow a date with no shape, a shape with no '
      'date, and neither (no CHECK joins them, D8)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (final (sql, args) in _v4Data().take(5)) {
      await db.customStatement(sql, args);
    }
    Future<void> place(String id, String? from, String? shape) =>
        db.customStatement(
          'INSERT INTO map_feature_placements ($_stamps, property_id, '
          'map_feature_id, effective_from, geometry) '
          'VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
          [id, _t0, _user, _t0, _user, 'property-1', 'feature-1', from, shape],
        );
    Future<void> border(String id, String? from, String? shape) =>
        db.customStatement(
          'INSERT INTO property_boundaries ($_stamps, property_id, '
          'effective_from, boundary) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
          [id, _t0, _user, _t0, _user, 'property-1', from, shape],
        );
    for (final write in [place, border]) {
      final tag = write == place ? 'p' : 'b';
      await expectLater(
        write('$tag-bad-date', '2024/06/01', null),
        throwsA(anything),
      );
      await expectLater(
        write('$tag-short-date', '2024-6-1', null),
        throwsA(anything),
      );
      await expectLater(
        write('$tag-bad-shape', null, 'not json'),
        throwsA(anything),
      );
      await write('$tag-date-only', '2024-06-01', null);
      await write('$tag-shape-only', null, _boundary);
      await write('$tag-neither', null, null);
      // The pattern is the one log_entries uses: a day that doesn't exist
      // passes it, and is read tolerantly (AC8).
      await write('$tag-no-such-day', '2024-02-30', _unreadable);
    }
  });

  test('S05-1 AC1: a database upgraded from version 4 has the same version '
      '5 schema as a fresh one', () async {
    await upgrade();
    final upgradedApp = AppDatabase(
      (await verifier.schemaAt(4)).newConnection(),
    );
    addTearDown(upgradedApp.close);
    await _expectVersion5Shape(upgradedApp);
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    expect(await upgradedApp.schemaShape(), await fresh.schemaShape());
  });

  test('S05-1 AC2: the committed make-migrations files cover version 5: the '
      'schema dump and the generated version 5 helper', () {
    // S06-1 (2026-12-08): and version 6. S07-1 (2026-12-12): and version 7.
    // S10-1, S15-4, S17-1 (2026-12-29): and versions 8 to 10.
    expect(GeneratedHelper.versions, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect(
      File('drift_schemas/app_database/drift_schema_v5.json').existsSync(),
      isTrue,
    );
  });

  test('S05-1 AC2: from4To5 gives every feature, deleted ones included, '
      'exactly one placement with the derived id, its property, its stamps '
      'and deleted_at as stored, no date and its shape\'s text unchanged; '
      'the property with a boundary gets one boundary row the same way, the '
      'other none; drift\'s schema check for 4 to 5 passes', () async {
    final (_, _, after) = await upgrade();
    final placements = after['map_feature_placements']!;
    expect(placements, hasLength(_features.length));
    for (final MapEntry(
          key: id,
          value: (property, _, geometry, created, updated, by, deleted),
        )
        in _features.entries) {
      final rows = [
        for (final row in placements)
          if (row['map_feature_id'] == id) row,
      ];
      expect(rows, [
        {
          'id': firstPlacementId(id),
          'created_at': created,
          'created_by': _user,
          'updated_at': updated,
          'updated_by': by,
          'deleted_at': deleted,
          'property_id': property,
          'map_feature_id': id,
          'effective_from': null,
          'geometry': geometry,
        },
      ], reason: id);
    }
    expect(firstPlacementId('feature-1'), isNot(firstBoundaryId('feature-1')));

    expect(
      after['property_boundaries'],
      unorderedEquals([
        for (final MapEntry(key: id, value: (boundary, deleted))
            in _properties.entries)
          if (boundary != null)
            {
              'id': firstBoundaryId(id),
              'created_at': _t0,
              'created_by': _user,
              'updated_at': _t1,
              'updated_by': _other,
              'deleted_at': deleted,
              'property_id': id,
              'effective_from': null,
              'boundary': boundary,
            },
      ]),
    );
    expect([
      for (final row in after['property_boundaries']!) row['property_id'],
    ], isNot(contains('property-2')));
  });

  test('S05-1 AC2: no existing row changes: every table of the version 4 '
      'file reads the same, value by value', () async {
    final (tables, before, after) = await upgrade();
    expect(tables, isNot(contains('map_feature_placements')));
    for (final table in tables) {
      expect(after[table], before[table], reason: table);
    }
    expect(before['map_features'], hasLength(_features.length));
  });

  test('S05-1 AC2 (D9): upgrading two copies of the file gives the same '
      'rows', () async {
    final (_, _, first) = await upgrade();
    final (_, _, second) = await upgrade();
    for (final table in _newTables) {
      expect(second[table], first[table], reason: table);
      expect(first[table], isNotEmpty, reason: table);
    }
  });

  group('S05-1 AC3: a v0.4.0 backup', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp phone;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('s05_1_backup_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    });
    tearDown(() async {
      await source.close();
      await phone.close();
      await tmp.delete(recursive: true);
    });

    test('S05-1 AC3: a version 4 backup restores on this version through '
        'the same step, and the map shows the same features and boundary '
        'as before', () async {
      final file = File(p.join(tmp.path, 'v4', databaseEntryName));
      file.parent.createSync(recursive: true);
      final old = v4.DatabaseAtV4(NativeDatabase(file));
      for (final (sql, args) in _v4Data()) {
        await old.customStatement(sql, args);
      }
      await old.customStatement('PRAGMA user_version = 4');
      final tables = await _tables(old);
      final before = await _snapshot(old, tables);
      await old.close();
      final bytes = file.readAsBytesSync();
      final zip = writeZip(p.join(tmp.path, 'v4.zip'), [
        ArchiveFile.string(
          manifestEntryName,
          BackupManifest(
            createdAt: backupTime,
            schemaVersion: 4,
            files: [
              BackupFile(
                path: databaseEntryName,
                size: bytes.length,
                sha256: sha256.convert(bytes).toString(),
              ),
            ],
          ).encode(),
        ),
        ArchiveFile.bytes(databaseEntryName, bytes),
      ]);

      final service = phone.service();
      await service.restore(await service.prepareRestore(zip));
      // S06-1 (2026-12-08): on to version 6. S07-1 (2026-12-12): on to 7.
      // S17-1 (2026-12-29): now 10.
      expect(await phone.db.storedSchemaVersion(), 10);
      expect(await phone.db.schemaShape(), await source.db.schemaShape());
      final rows = await phone.rows();
      for (final table in tables) {
        if (table == 'local_settings') continue; // The phone's own.
        expect(rows[table], before[table], reason: table);
      }
      expect(rows['map_feature_placements'], hasLength(_features.length));
      expect(rows['property_boundaries'], hasLength(2));

      // The map, as the repositories hand it out: the same live features
      // with the same shapes, each from the beginning, and the same
      // boundary.
      final db = phone.db;
      final features = MapFeatureRepository(
        db,
        clock: () => DateTime.utc(2026, 4),
        currentUserId: () async => _user,
      );
      final properties = PropertyRepository(
        db,
        clock: () => DateTime.utc(2026, 4),
        currentUserId: () async => _user,
      );
      final shown = await features.watchForProperty('property-1').first;
      expect(shown.map((f) => f.id), ['feature-1', 'feature-3']);
      for (final feature in shown) {
        final stored = _features[feature.id]!.$3;
        expect(feature.row.geometry, stored);
        final place = feature.placements.single;
        expect(place.id, firstPlacementId(feature.id));
        expect(place.isFromTheBeginning, isTrue);
        expect(place.shapeText, stored);
        expect(place.geometry, feature.info.geometry);
      }
      expect(
        shown.first.info.geometry,
        geometryFromGeoJson(_features['feature-1']!.$3),
      );
      expect(shown.last.info.geometry, isNull, reason: 'D16');
      expect(shown.last.placements.single.unreadableReason, isNotNull);

      final property = (await properties.getById('property-1'))!;
      expect(property.boundary, _boundary);
      expect((await properties.getBoundary('property-1')).area, isNotNull);
      final boundaryRows = await properties.getBoundaryRows('property-1');
      expect(boundaryRows.single.id, firstBoundaryId('property-1'));
      expect(boundaryRows.single.shapeText, _boundary);
      expect(await properties.getBoundaryRows('property-2'), isEmpty);
      expect((await properties.getById('property-2'))!.boundary, isNull);
      expect(
        (await features.watchForProperty('property-2').first).single.id,
        'feature-4',
      );
    });
  });
}
