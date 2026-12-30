// S04-2 AC1, AC2: upgrading a version 3 database (v0.3.0) to version 4. The
// version 3 file is built from the committed v3 schema dump
// (drift_schemas/app_database/drift_schema_v3.json, through the generated
// `DatabaseAtV3`), filled with raw SQL, upgraded by the app's own
// `AppDatabase`, checked by drift's schema verifier against a new version 4
// schema (the v4 dump), and read back raw, value by value. D9's
// interruption tests for the new pair are here too.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';

import '../../core/data/backup_support.dart';
import 'generated/schema.dart';
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _t0 = '2026-03-14T10:30:15.123Z';
const _t1 = '2026-03-15T08:00:00.000Z';

const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

const _boundary =
    '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';
const _placed = '{"type":"Point","coordinates":[-98.67541,30.75102]}';

/// The properties of AC2, by id: (boundary, map_point, street, city, state,
/// zip, deleted_at).
const _properties =
    <String, (String?, String?, String?, String?, String?, String?, String?)>{
      // A boundary, a placed point and an address.
      'property-1': (
        _boundary,
        _placed,
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
        null,
      ),
      // A placed point only.
      'property-2': (null, _placed, null, null, null, null, null),
      // An address only.
      'property-3': (null, null, '1 Main St', 'Mason', 'TX', '76856', null),
      // Nothing; deleted.
      'property-4': (null, null, null, null, null, null, _t1),
      // A boundary only, in a form another writer might use.
      'property-5': (
        '{ "type": "Polygon", "coordinates": [[[-98.7,30.73],[-98.66,30.73],'
            '[-98.66,30.76]]] }',
        null,
        null,
        null,
        null,
        null,
        null,
      ),
    };

/// Version 3 data: AC2's properties, a feature, an owner and an account on
/// the first.
List<(String, List<Object?>)> _v3Data() => [
  for (final MapEntry(
        key: id,
        value: (boundary, point, street, city, state, zip, deleted),
      )
      in _properties.entries)
    (
      'INSERT INTO properties ($_stamps, name, account_numbers, owners, '
          'report_required, boundary, map_point, address_street, '
          'address_city, address_state, address_zip, additional_counties) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        _t0,
        _user,
        _t1,
        _user,
        deleted,
        'Ranch $id',
        '[]',
        '[]',
        'unknown',
        boundary,
        point,
        street,
        city,
        state,
        zip,
        id == 'property-1' ? '["48053"]' : '[]',
      ],
    ),
  (
    'INSERT INTO map_features ($_stamps, property_id, type, geometry, name, '
        'activity) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?)',
    [
      'feature-1',
      _t0,
      _user,
      _t0,
      _user,
      'property-1',
      'feeder',
      '{"type":"Point","coordinates":[-98.68,30.75]}',
      'Feeder 1',
      'supplementalFood',
    ],
  ),
  (
    'INSERT INTO property_owners ($_stamps, property_id, position, name) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
    ['owner-1', _t0, _user, _t0, _user, 'property-1', 1, 'Jane Doe'],
  ),
  (
    'INSERT INTO appraisal_accounts ($_stamps, property_id, position, '
        'account_number, county_fips) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?)',
    ['account-1', _t0, _user, _t0, _user, 'property-1', 1, 'R1', '48299'],
  ),
  (
    'INSERT INTO local_settings ($_stamps, key, value) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
    ['setting-1', _t0, _user, _t0, _user, 'lastPropertyId', 'property-1'],
  ),
];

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

/// [table]'s `CREATE TABLE` statement with every space taken out, since a
/// rebuilt table's SQL spaces its CHECKs differently from a fresh one's.
Future<String?> _tableSql(GeneratedDatabase db, String table) async {
  final row = await db
      .customSelect(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
        variables: [Variable<String>(table)],
      )
      .getSingleOrNull();
  return row?.read<String>('sql').replaceAll(' ', '');
}

/// Matches a [_tableSql] that holds [check].
Matcher _hasCheck(String check) => contains(check.replaceAll(' ', ''));

Future<int> _userVersion(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// Whether opening [db] fails, and with what.
Future<Object?> _openError(AppDatabase db) async {
  try {
    await db.customSelect('SELECT 1').get();
    return null;
  } catch (e) {
    return e;
  }
}

/// What AC1 asks of `properties.address_point` and `map_symbol_choices` in
/// [db], fresh or upgraded.
///
/// S05-1 (2026-12-05): [version] is the file's `user_version`: 5, the
/// latest, for a database the app opens; 4 for one drift's verifier
/// upgraded only to version 4. Version 4's shape stays in version 5.
/// S06-1 (2026-12-08): the latest is 6, and the shape stays in version 6.
/// S07-1 (2026-12-12): the latest is 7, and the shape stays in version 7.
Future<void> _expectVersion4Shape(
  GeneratedDatabase db, {
  // S17-1 (2026-12-29): now 10.
  int version = 10,
}) async {
  expect(await _userVersion(db), version);
  final column = (await db.customSelect('PRAGMA table_info(properties)').get())
      .singleWhere((c) => c.read<String>('name') == 'address_point');
  expect(column.read<String>('type'), 'TEXT');
  expect(column.read<int>('notnull'), 0);
  expect(column.data['dflt_value'], isNull);
  expect(
    await _tableSql(db, 'properties'),
    _hasCheck('CHECK (address_point IS NULL OR json_valid(address_point))'),
  );

  final choices = {
    for (final c
        in await db.customSelect('PRAGMA table_info(map_symbol_choices)').get())
      c.read<String>('name'): (c.read<String>('type'), c.read<int>('notnull')),
  };
  expect(choices, {
    'id': ('TEXT', 1),
    'created_at': ('TEXT', 1),
    'created_by': ('TEXT', 1),
    'updated_at': ('TEXT', 1),
    'updated_by': ('TEXT', 1),
    'deleted_at': ('TEXT', 0),
    'property_id': ('TEXT', 1),
    'symbol': ('TEXT', 1),
    'picture': ('TEXT', 0),
  });
  final keys = await db
      .customSelect('PRAGMA foreign_key_list(map_symbol_choices)')
      .get();
  expect(
    [
      for (final k in keys)
        '${k.read<String>('from')}->${k.read<String>('table')}.'
            '${k.read<String>('to')}',
    ],
    ['property_id->properties.id'],
  );
  final sql = await _tableSql(db, 'map_symbol_choices');
  expect(sql, _hasCheck('CHECK (length(trim(symbol)) > 0)'));
  expect(
    sql,
    _hasCheck('CHECK (picture IS NULL OR length(trim(picture)) > 0)'),
  );
  expect(sql, isNot(contains('UNIQUE')), reason: 'D8');
  final index = await db
      .customSelect(
        'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
        variables: [Variable<String>('map_symbol_choices_property')],
      )
      .get();
  expect([for (final c in index) c.read<String>('name')], ['property_id']);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// Builds AC2's version 3 database, upgrades it with the app's
  /// `AppDatabase` (checked by drift's verifier against a new version 4
  /// schema), and returns the tables and rows before, and the rows after.
  Future<(List<String>, _Rows, _Rows, v4.DatabaseAtV4)> upgrade() async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    for (final (sql, args) in _v3Data()) {
      await old.customStatement(sql, args);
    }
    final tables = await _tables(old);
    final before = await _snapshot(old, tables);
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 4);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    await db.close();

    final upgraded = v4.DatabaseAtV4(schema.newConnection());
    addTearDown(upgraded.close);
    final after = await _snapshot(upgraded, [...tables, 'map_symbol_choices']);
    return (tables, before, after, upgraded);
  }

  test('S04-2 AC1: a fresh database is version 4, with '
      'properties.address_point (nullable text, json_valid CHECK) and '
      'map_symbol_choices (common columns, a required property_id foreign '
      'key, a required symbol, a nullable picture, both CHECKs and its index '
      'on property_id)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    // S05-1 (2026-12-05): the latest is 5. S06-1 (2026-12-08): the latest is 6.
    // S07-1 (2026-12-12): the latest is 7.
    // S17-1 (2026-12-29): now 10.
    expect(db.schemaVersion, 10);
    await _expectVersion4Shape(db);
  });

  test('S04-2 AC1: a database upgraded from version 3 has the same version '
      '4 schema as a fresh one (the committed dump), with the same column, '
      'table, CHECKs, foreign key and index', () async {
    final (_, _, _, upgraded) = await upgrade();
    await _expectVersion4Shape(upgraded, version: 4);
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final upgradedApp = AppDatabase(
      (await verifier.schemaAt(3)).newConnection(),
    );
    addTearDown(upgradedApp.close);
    expect(await upgradedApp.schemaShape(), await fresh.schemaShape());
  });

  test('S04-2 AC1: the committed make-migrations files cover version 4: the '
      'schema dump and the generated version 4 helper', () {
    // S05-1 (2026-12-05): and version 5. S06-1 (2026-12-08): and version 6.
    // S07-1 (2026-12-12): and version 7.
    // S10-1, S15-4, S17-1 (2026-12-29): and versions 8 to 10.
    expect(GeneratedHelper.versions, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect(
      File('drift_schemas/app_database/drift_schema_v4.json').existsSync(),
      isTrue,
    );
  });

  test('S04-2 AC2: every row and value of a version 3 database (properties '
      'with and without boundaries, placed points and addresses) reads the '
      'same in version 4, with no address point, and map_symbol_choices is '
      'empty', () async {
    final (tables, before, after, _) = await upgrade();
    for (final table in tables) {
      expect(after[table], [
        for (final row in before[table]!)
          {...row, if (table == 'properties') 'address_point': null},
      ], reason: table);
    }
    expect(before['properties'], hasLength(_properties.length));
    expect(after['map_symbol_choices'], isEmpty);
    // The texts are copied as stored, not rewritten.
    expect(
      after['properties']!.singleWhere(
        (r) => r['id'] == 'property-5',
      )['boundary'],
      _properties['property-5']!.$1,
    );
  });

  test(
    'S04-2 AC1, D9: the step runs inside the one upgrade transaction: '
    'when the properties rebuild fails, the file stays version 3 exactly '
    'as it was, with no map_symbol_choices, and the next start upgrades',
    () async {
      final schema = await verifier.schemaAt(3);
      final old = v3.DatabaseAtV3(schema.newConnection());
      for (final (sql, args) in _v3Data()) {
        await old.customStatement(sql, args);
      }
      final tables = await _tables(old);
      final before = await _snapshot(old, tables);
      // drift rebuilds properties through this name, so a leftover table
      // makes the step fail after map_symbol_choices is created, as a crash
      // at that point would.
      await old.customStatement(
        'CREATE TABLE tmp_for_copy_properties (x TEXT)',
      );

      final failed = AppDatabase(schema.newConnection());
      expect(await _openError(failed), isNotNull);

      expect(await _userVersion(old), 3);
      expect(
        await _tables(old),
        [...tables, 'tmp_for_copy_properties']..sort(),
      );
      expect(await _tables(old), isNot(contains('map_symbol_choices')));
      expect(await _snapshot(old, tables), before);
      expect(
        await _tableSql(old, 'properties'),
        isNot(contains('address_point')),
      );

      await old.customStatement('DROP TABLE tmp_for_copy_properties');
      final retried = AppDatabase(schema.newConnection());
      addTearDown(retried.close);
      expect(await _openError(retried), isNull);
      // S05-1 (2026-12-05): the latest version is 5. S06-1 (2026-12-08): the latest
      // version is 6. S07-1 (2026-12-12): the latest version is 7.
      // S17-1 (2026-12-29): now 10.
      expect(await _userVersion(retried), 10);
      await _expectVersion4Shape(retried);
    },
  );

  test('S04-2 AC1, D9: the foreign key check runs before the commit: a '
      'version 3 row whose property is missing stops every start and leaves '
      'version 3', () async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    for (final (sql, args) in _v3Data()) {
      await old.customStatement(sql, args);
    }
    // Only another writer, with foreign keys off, could store this.
    await old.customStatement('PRAGMA foreign_keys = OFF');
    await old.customStatement(
      "UPDATE map_features SET property_id = 'no-such-property' "
      "WHERE id = 'feature-1'",
    );

    for (final start in ['first', 'second']) {
      final db = AppDatabase(schema.newConnection());
      final error = await _openError(db);
      expect(
        error,
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('foreign key'),
        ),
        reason: start,
      );
      expect(await _userVersion(old), 3, reason: start);
      expect(await _tables(old), isNot(contains('map_symbol_choices')));
    }
  });

  group('S04-2 AC2: a v0.3.0 backup', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp phone;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('s04_2_backup_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    });
    tearDown(() async {
      await source.close();
      await phone.close();
      await tmp.delete(recursive: true);
    });

    test('S04-2 AC2: a version 3 backup (v0.3.0) restores on this version '
        'through the same step: every row as it was, no address point and no '
        'icon choices', () async {
      final file = File(p.join(tmp.path, 'v3', databaseEntryName));
      file.parent.createSync(recursive: true);
      final old = v3.DatabaseAtV3(NativeDatabase(file));
      for (final (sql, args) in _v3Data()) {
        await old.customStatement(sql, args);
      }
      await old.customStatement('PRAGMA user_version = 3');
      final tables = await _tables(old);
      final before = await _snapshot(old, tables);
      await old.close();
      final bytes = file.readAsBytesSync();
      final zip = writeZip(p.join(tmp.path, 'v3.zip'), [
        ArchiveFile.string(
          manifestEntryName,
          BackupManifest(
            createdAt: backupTime,
            schemaVersion: 3,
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
      // S05-1 (2026-12-05): on to version 5. S06-1 (2026-12-08): on to version 6.
      // S07-1 (2026-12-12): on to version 7.
      // S17-1 (2026-12-29): now 10.
      expect(await phone.db.storedSchemaVersion(), 10);
      expect(await phone.db.schemaShape(), await source.db.schemaShape());
      final rows = await phone.rows();
      expect(rows['map_symbol_choices'], isEmpty);
      for (final table in tables) {
        if (table == 'local_settings') continue; // The phone's own.
        expect(rows[table], [
          for (final row in before[table]!)
            {...row, if (table == 'properties') 'address_point': null},
        ], reason: table);
      }
    });
  });
}
