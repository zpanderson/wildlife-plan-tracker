// QA, Sprint 4 round 2: S04-2 AC1 and AC2, the 3 to 4 upgrade with
// real-looking version 3 data in every table. Each version 3 file is built
// from the committed v3 schema dump (`DatabaseAtV3`), filled with raw SQL,
// and upgraded by the app's own AppDatabase, which drift's verifier checks
// against a new version 4 (the committed v4 dump).
//
// - every value of every one of the sixteen version 3 tables, compared with
//   quote(), so a value's type counts too, with every properties column
//   filled and edge values (Dec 31, unicode, long text, a whole number in a
//   REAL column, a soft-deleted row);
// - the rebuilt properties table still enforces its old CHECKs and the new
//   one, and map_symbol_choices on an upgraded file enforces AC9's CHECKs
//   and its foreign key, as a fresh one does;
// - every version 3 index survives the rebuild of properties;
// - the committed v4 dump, a fresh database and an upgraded one have the
//   same CREATE statements;
// - an empty version 3 database upgrades;
// - a version 3 backup with a row in every table restores through the
//   step.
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
const _t1 = '2026-12-31T23:59:59.999Z';
const _hash =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

const _v3Tables = [
  'appraisal_accounts',
  'changes',
  'documents',
  'entry_features',
  'file_states',
  'local_settings',
  'log_entries',
  'map_features',
  'photos',
  'plan_documents',
  'plan_versions',
  'planned_practices',
  'practice_completions',
  'properties',
  'property_owners',
  'reminders',
];

const _v3Indexes = [
  'appraisal_accounts_property',
  'changes_device_seq',
  'changes_table_row',
  'entry_features_entry',
  'entry_features_feature',
  'log_entries_property_start',
  'map_features_property',
  'photos_entry_position',
  'photos_feature_position',
  'photos_property',
  'plan_documents_version_position',
  'property_owners_property',
];

const _stamps = 'id, created_at, created_by, updated_at, updated_by';

const _boundary =
    '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';
const _placed = '{"type":"Point","coordinates":[-98.67541,30.75102]}';

/// One insert: [table], its columns after the stamps, and their values
/// after the stamps.
(String, List<Object?>) _row(
  String table,
  String id,
  Map<String, Object?> values, {
  String? deletedAt,
}) {
  final columns = values.keys.join(', ');
  final marks = List.filled(values.length + 6, '?').join(', ');
  return (
    'INSERT INTO $table ($_stamps, deleted_at, $columns) VALUES ($marks)',
    [id, _t0, _user, _t1, _user, deletedAt, ...values.values],
  );
}

/// A version 3 database with at least one row in every table, linked as
/// the app links them, with every properties column filled on p1.
List<(String, List<Object?>)> _everyTable() {
  final long = 'Notes ✓ 🦌 ${'x' * 5000}';
  return [
    _row('properties', 'p1', {
      'name': 'Hill Country Ranch, "the old place" ✓',
      'county': 'Llano',
      'county_fips': '48299',
      'appraisal_district': 'Llano CAD',
      'appraisal_district_website': 'https://llanocad.net',
      'appraisal_district_phone': '(325) 247-3065',
      'appraisal_district_address': '103 E Sandstone St, Llano, TX 78643',
      'total_acres': 1250, // A whole number in a REAL column.
      'wildlife_acres': 0.5,
      'ecoregion': 'Edwards Plateau',
      'ecoregion_key': 'edwardsPlateau',
      'account_numbers': '["R1","R2"]',
      'owners': '["Jane Doe"]',
      'report_required': 'required',
      'report_due_month': 12,
      'report_due_day': 31,
      'boundary': _boundary,
      'location_description': long,
      'legal_description': 'ABS 123, SUR 45\nTract 6',
      'additional_counties': '["48053"]',
      'high_fence': 'partial',
      'high_fence_note': 'North side only',
      'address_street': '1234 County Road 102',
      'address_city': 'Llano',
      'address_state': 'TX',
      'address_zip': '78643-1234',
      'map_point': _placed,
    }),
    _row('properties', 'p2', {
      'name': 'Deleted ranch',
      'account_numbers': '[]',
      'owners': '[]',
      'report_required': 'unknown',
      'additional_counties': '[]',
      'map_point': '{"type":"Point","coordinates":[-99,31],"x":1}',
    }, deletedAt: _t1),
    _row('plan_versions', 'pv1', {
      'property_id': 'p1',
      'version_number': 1,
      'status': 'active',
      'effective_from': '2026-01-01',
      'start_year': 2026,
      'end_year': 2030,
      'target_species': '["whiteTailedDeer"]',
      'preparer': 'TPWD biologist',
      'prepared_by_owner': 0,
      'activities': '["census"]',
    }),
    _row('planned_practices', 'pp1', {
      'plan_version_id': 'pv1',
      'practice_key': 'k1',
      'activity': 'census',
      'description': 'Spotlight counts',
      'target_amount': 3,
      'unit': 'each',
      'years': '[2026]',
      'window_start_month': 12,
      'window_end_month': 2,
      'frequency_kind': 'times',
      'frequency_count': 3,
      'sort_order': 0,
    }),
    _row('log_entries', 'e1', {
      'property_id': 'p1',
      'practice_key': 'k1',
      'activity': 'census',
      'plan_version_id': 'pv1',
      'start_date': '2026-12-31',
      'end_date': '2026-12-31',
      'amount': 0,
      'unit': 'head',
      'description': 'Count "doe" 🦌',
      'hours': 0.0,
      'cost_cents': 9007199254740991,
      'performed_by': "O'Brien",
      'notes': long,
      'logged_latitude': 30.75,
      'logged_longitude': -98.67,
      'logged_accuracy_m': 0.0,
    }),
    _row('documents', 'd1', {
      'property_id': 'p1',
      'log_entry_id': 'e1',
      'kind': 'receipt',
      'file_name': 'Receipt (1).PDF',
      'local_path': 'documents/p1/d1.pdf',
      'content_hash': _hash,
    }),
    _row('plan_documents', 'pd1', {
      'plan_version_id': 'pv1',
      'document_id': 'd1',
      'position': 1,
    }),
    _row('practice_completions', 'pc1', {
      'property_id': 'p1',
      'practice_key': 'k1',
      'year': 2026,
    }),
    _row('map_features', 'f1', {
      'property_id': 'p1',
      'type': 'someNewType', // A newer build's type (D17).
      'geometry': '{"type":"Point","coordinates":[-98.68,30.75]}',
      'name': 'Feeder ✓',
      'notes': null,
      'activity': 'supplementalFood',
      'practice_key': null,
    }),
    _row('entry_features', 'ef1', {
      'property_id': 'p1',
      'log_entry_id': 'e1',
      'map_feature_id': 'f1',
    }, deletedAt: _t1),
    _row('photos', 'ph1', {
      'property_id': 'p1',
      'map_feature_id': 'f1',
      'position': 1,
      'origin': 'camera',
      'file_name': 'IMG_0001.jpg',
      'mime_type': 'image/jpeg',
      'size_bytes': 123456,
      'width': 4000,
      'height': 3000,
      'orientation': 6,
      'content_hash': _hash,
      'taken_at': _t0,
      'taken_at_source': 'exif',
      'latitude': 30.75,
      'longitude': -98.67,
      'location_source': 'device',
      'location_accuracy_m': 12.5,
      'caption': 'Feeder at dawn',
      'include_in_report': 1,
    }),
    _row('file_states', 'fs1', {
      'file_id': 'ph1',
      'kind': 'photo',
      'has_original': 1,
      'has_display': 1,
      'display_size_bytes': 2048,
      'upload_state': 'queued',
      'gallery_copy': 'saved',
    }),
    _row('property_owners', 'po1', {
      'property_id': 'p1',
      'position': 1,
      'name': 'Jane Doe',
      'mailing_street': 'PO Box 12',
      'mailing_city': 'Llano',
      'mailing_state': 'TX',
      'mailing_zip': '78643',
      'phone': '325-555-0100',
    }),
    _row('appraisal_accounts', 'aa1', {
      'property_id': 'p1',
      'position': 1,
      'account_number': 'R1',
      'county_fips': '48299',
    }),
    _row('changes', 'c1', {
      'table_name': 'properties',
      'row_id': 'p1',
      'field': 'address_city',
      'old_value': '"Kingsland"',
      'new_value': '"Llano"',
      'device_id': 'device-1',
      'seq': 7,
      'property_id': 'p1',
    }),
    _row('reminders', 'r1', {
      'property_id': 'p1',
      'owner_id': _user,
      'practice_key': 'k1',
      'title': null,
      'rule_kind': 'monthly',
      'weekdays': '[]',
      'day_of_month': 31,
      'time_of_day': 1439,
      'enabled': 0,
    }),
    _row('local_settings', 's1', {
      'key': 'map.filters.p1',
      'value': '{"odd":true}',
    }),
  ];
}

/// Every column of every row of [table], each as SQLite's quote() gives it,
/// so a changed type shows.
Future<List<Map<String, Object?>>> _quoted(
  GeneratedDatabase db,
  String table, {
  Iterable<String>? columns,
}) async {
  final names =
      columns ??
      [
        for (final c
            in await db
                .customSelect(
                  'SELECT name FROM pragma_table_info(?)',
                  variables: [Variable<String>(table)],
                )
                .get())
          c.read<String>('name'),
      ];
  final rows = await db
      .customSelect(
        'SELECT ${names.map((n) => 'quote("$n") AS "$n"').join(', ')} '
        'FROM "$table" ORDER BY id',
      )
      .get();
  return [for (final r in rows) r.data];
}

Future<List<String>> _names(GeneratedDatabase db, String type) async => [
  for (final row
      in await db
          .customSelect(
            'SELECT name FROM sqlite_master WHERE type = ? '
            "AND name NOT LIKE 'sqlite_%' ORDER BY name",
            variables: [Variable<String>(type)],
          )
          .get())
    row.read<String>('name'),
];

Matcher _refused(String what) => throwsA(
  isA<SqliteException>().having((e) => e.message, 'message', contains(what)),
);

/// S05-1 (2026-12-05): the tables and indexes version 5 adds.
const _v5Tables = ['map_feature_placements', 'property_boundaries'];
const _v5Indexes = [
  'map_feature_placements_feature',
  'map_feature_placements_property',
  'property_boundaries_property',
];

/// S06-1 (2026-12-08): the tables and indexes version 6 adds.
const _v6Tables = ['report_answers', 'reports'];
const _v6Indexes = ['report_answers_property_year', 'reports_property_year'];

/// S07-1 (2026-12-12): the tables and indexes version 7 adds.
const _v7Tables = [
  'census_surveys',
  'census_counts',
  'harvest_records',
  'route_visibility',
  'property_species',
];
const _v7Indexes = [
  'census_surveys_entry',
  'census_surveys_property',
  'census_counts_survey',
  'harvest_records_entry',
  'harvest_records_property',
  'route_visibility_feature',
  'property_species_property',
];

/// S10-1 (2026-12-22): the table and indexes version 8 adds.
const _v8Tables = ['entry_details'];
const _v8Indexes = ['entry_details_entry', 'entry_details_property'];

/// S15-4 (2026-12-25): the table and indexes version 9 adds.
const _v9Tables = ['feature_practices'];
const _v9Indexes = ['feature_practices_feature', 'feature_practices_property'];

/// S17-1 (2026-12-29): the tables and indexes version 10 adds.
const _v10Tables = ['nest_box_checks', 'feature_facts'];
const _v10Indexes = [
  'nest_box_checks_link',
  'nest_box_checks_property',
  'feature_facts_feature',
  'feature_facts_property',
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// A version 3 database filled by [statements], upgraded by the app and
  /// validated against version 4. Returns each v3 table's rows (quoted)
  /// before, and the upgraded app database, open.
  Future<(Map<String, List<Map<String, Object?>>>, AppDatabase)> upgrade(
    List<(String, List<Object?>)> statements,
  ) async {
    final schema = await verifier.schemaAt(3);
    final old = v3.DatabaseAtV3(schema.newConnection());
    for (final (sql, args) in statements) {
      await old.customStatement(sql, args);
    }
    expect(await _names(old, 'table'), _v3Tables);
    expect(await _names(old, 'index'), _v3Indexes);
    final before = {
      for (final table in _v3Tables) table: await _quoted(old, table),
    };
    await old.close();
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 4);
    await db.close();
    final upgraded = AppDatabase(schema.newConnection());
    addTearDown(upgraded.close);
    return (before, upgraded);
  }

  test('QA S04-2 AC2: every value of every one of the sixteen version 3 '
      'tables, quoted (type included), reads the same in version 4, with '
      'every properties column filled, a soft-deleted property with an odd '
      'map point, and edge values; address_point is NULL on each property '
      'and map_symbol_choices is empty', () async {
    final (before, db) = await upgrade(_everyTable());
    for (final table in _v3Tables) {
      expect(before[table], isNotEmpty, reason: table);
      final columns = before[table]!.first.keys;
      expect(
        await _quoted(db, table, columns: columns),
        before[table],
        reason: table,
      );
    }
    expect(await _quoted(db, 'properties', columns: ['id', 'address_point']), [
      {'id': "'p1'", 'address_point': 'NULL'},
      {'id': "'p2'", 'address_point': 'NULL'},
    ]);
    expect(await _quoted(db, 'map_symbol_choices'), isEmpty);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('QA S04-2 AC1: every version 3 index survives the rebuild of '
      'properties, and version 4 adds only map_symbol_choices_property; '
      'version 4 adds only the map_symbol_choices table', () async {
    final (_, db) = await upgrade(_everyTable());
    // S05-1 (2026-12-05): the upgrade runs on to version 5, which adds
    // map_feature_placements and property_boundaries and their indexes.
    // S06-1 (2026-12-08): and on to version 6, which adds report_answers
    // and reports and their indexes. S07-1 (2026-12-12): and on to version
    // 7, which adds the five census tables and their indexes.
    expect(
      await _names(db, 'index'),
      [
        ..._v3Indexes,
        'map_symbol_choices_property',
        ..._v5Indexes,
        ..._v6Indexes,
        ..._v7Indexes,
        ..._v8Indexes, // S10-1 (2026-12-22).
        ..._v9Indexes, // S15-4 (2026-12-25).
        ..._v10Indexes, // S17-1 (2026-12-29).
      ]..sort(),
    );
    expect(
      await _names(db, 'table'),
      [
        ..._v3Tables,
        'map_symbol_choices',
        ..._v5Tables,
        ..._v6Tables,
        ..._v7Tables,
        ..._v8Tables, // S10-1 (2026-12-22).
        ..._v9Tables, // S15-4 (2026-12-25).
        ..._v10Tables, // S17-1 (2026-12-29).
      ]..sort(),
    );
    expect(await _names(db, 'trigger'), isEmpty);
  });

  test('QA S04-2 AC1: on an upgraded file, the rebuilt properties table '
      'still refuses what version 3 refused, and refuses an address_point '
      'that is not JSON while accepting a Point and NULL', () async {
    final (_, db) = await upgrade(_everyTable());
    Future<void> set(String sql) => db.customStatement(sql);

    await expectLater(
      set("UPDATE properties SET county_fips = '12345' WHERE id = 'p1'"),
      _refused('CHECK constraint failed'),
    );
    await expectLater(
      set("UPDATE properties SET map_point = 'not json' WHERE id = 'p1'"),
      _refused('CHECK constraint failed'),
    );
    await expectLater(
      set("UPDATE properties SET address_point = 'not json' WHERE id = 'p1'"),
      _refused('CHECK constraint failed'),
    );
    await expectLater(
      set("UPDATE properties SET address_point = '' WHERE id = 'p1'"),
      _refused('CHECK constraint failed'),
    );
    await set(
      'UPDATE properties SET address_point = '
      '\'{"type":"Point","coordinates":[-98.6754,30.7509]}\' '
      "WHERE id = 'p1'",
    );
    await set("UPDATE properties SET address_point = NULL WHERE id = 'p1'");
    // The rebuild kept the other tables' links to properties.
    await expectLater(
      set("UPDATE map_features SET property_id = 'none' WHERE id = 'f1'"),
      _refused('FOREIGN KEY constraint failed'),
    );
  });

  test('QA S04-2 AC1, AC9: on an upgraded file, map_symbol_choices refuses '
      'a blank symbol or picture and a missing property, and accepts a NULL '
      'picture and names no build knows, as a fresh one does', () async {
    final (_, db) = await upgrade(_everyTable());
    Future<void> insert(
      String id,
      String property,
      String symbol,
      String? picture,
    ) => db.customStatement(
      'INSERT INTO map_symbol_choices (id, created_at, created_by, '
      'updated_at, updated_by, property_id, symbol, picture) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [id, _t0, _user, _t0, _user, property, symbol, picture],
    );

    for (final (i, blank) in ['', ' ', '    '].indexed) {
      await expectLater(
        insert('s$i', 'p1', blank, null),
        _refused('CHECK constraint failed'),
        reason: 'symbol "$blank"',
      );
      await expectLater(
        insert('q$i', 'p1', 'feeder', blank),
        _refused('CHECK constraint failed'),
        reason: 'picture "$blank"',
      );
    }
    await expectLater(
      insert('x', 'no-such-property', 'feeder', null),
      _refused('FOREIGN KEY constraint failed'),
    );
    await insert('a', 'p1', 'feeder', null);
    await insert('b', 'p1', 'someNewType', 'game-icons:not-yet');
    // A deleted property can still hold choices (D3 keeps its rows).
    await insert('c', 'p2', 'gate', 'mdi:gate');
    expect(
      await _quoted(db, 'map_symbol_choices', columns: ['id', 'picture']),
      [
        {'id': "'a'", 'picture': 'NULL'},
        {'id': "'b'", 'picture': "'game-icons:not-yet'"},
        {'id': "'c'", 'picture': "'mdi:gate'"},
      ],
    );
  });

  test('QA S04-2 AC1: the committed version 4 dump is today\'s schema: a '
      'database built from it has the same CREATE statements (spaces '
      'aside) as a fresh AppDatabase, and the upgraded one has the same '
      'statements too', () async {
    Future<Map<String, String>> statements(GeneratedDatabase db) async => {
      for (final row
          in await db
              .customSelect(
                'SELECT name, sql FROM sqlite_master WHERE name NOT LIKE '
                "'sqlite_%' AND sql IS NOT NULL",
              )
              .get())
        row.read<String>('name'): row
            .read<String>('sql')
            .replaceAll(RegExp(r'\s+'), '')
            .replaceAll('"', ''),
    };
    // S05-1 (2026-12-05): today's schema is version 5, which is version 4
    // and S05-1's two tables and their indexes, compared apart from them.
    // S06-1 (2026-12-08): today's is version 6: S06-1's two tables and
    // their indexes are left out too, and file_states is compared with
    // S06-1's one change undone (kind's list CHECK became "not blank").
    // S07-1 (2026-12-12): today's is version 7: S07-1's five tables and
    // their indexes are left out too (it changes no existing table).
    String undoS061(String key, String value) => key != 'file_states'
        ? value
        : value
              .replaceFirst(
                'kindTEXTNOTNULL,',
                "kindTEXTNOTNULLCHECK(kindIN('photo','document')),",
              )
              .replaceFirst(
                'CHECK(length(trim(kind,char(9,10,13,32)))>0),',
                '',
              );
    // S15-4 (2026-12-25): version 9 drops map_features' CHECK that a feature
    // with a practice has an activity.
    const practiceCheck = 'CHECK(practice_keyISNULLORactivityISNOTNULL)';
    String undoS154(String key, String value) =>
        key != 'map_features' || value.contains(practiceCheck)
        ? value
        : value.replaceFirst(RegExp(r'\)$'), ',$practiceCheck)');
    Map<String, String> v4Part(Map<String, String> all) => {
      for (final MapEntry(:key, :value) in all.entries)
        if (![
          ..._v5Tables,
          ..._v5Indexes,
          ..._v6Tables,
          ..._v6Indexes,
          ..._v7Tables,
          ..._v7Indexes,
          ..._v8Tables, // S10-1 (2026-12-22): left out too.
          ..._v8Indexes,
          ..._v9Tables, // S15-4 (2026-12-25): left out too.
          ..._v9Indexes,
          ..._v10Tables, // S17-1 (2026-12-29): left out too.
          ..._v10Indexes,
        ].contains(key))
          key: undoS154(key, undoS061(key, value)),
    };
    final dump = v4.DatabaseAtV4((await verifier.schemaAt(4)).newConnection());
    addTearDown(dump.close);
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final fromDump = await statements(dump);
    final freshStatements = await statements(fresh);
    expect(fromDump, v4Part(freshStatements));
    expect(freshStatements.keys, containsAll([..._v5Tables, ..._v5Indexes]));
    expect(fromDump.keys, contains('map_symbol_choices'));
    expect(fromDump.keys, contains('map_symbol_choices_property'));

    final (_, upgraded) = await upgrade(_everyTable());
    expect(v4Part(await statements(upgraded)), fromDump);
  });

  test('QA S04-2 AC2: an empty version 3 database (no rows at all) '
      'upgrades, with every table empty', () async {
    final (before, db) = await upgrade([]);
    for (final table in [..._v3Tables, 'map_symbol_choices']) {
      expect(await _quoted(db, table), isEmpty, reason: table);
    }
    expect(before.values.every((rows) => rows.isEmpty), isTrue);
  });

  group('QA S04-2 AC2: a v0.3.0 backup with a row in every table', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp phone;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('qa_s04_2_backup_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    });
    tearDown(() async {
      await source.close();
      await phone.close();
      await tmp.delete(recursive: true);
    });

    test('QA S04-2 AC2: it restores on this version through the same step: '
        'every value as it was (quoted), address_point NULL and no icon '
        'choices', () async {
      final file = File(p.join(tmp.path, 'v3', databaseEntryName));
      file.parent.createSync(recursive: true);
      final old = v3.DatabaseAtV3(NativeDatabase(file));
      for (final (sql, args) in _everyTable()) {
        await old.customStatement(sql, args);
      }
      await old.customStatement('PRAGMA user_version = 3');
      final before = {
        for (final table in _v3Tables) table: await _quoted(old, table),
      };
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
      for (final table in _v3Tables) {
        if (table == 'local_settings') continue; // The phone's own.
        final columns = before[table]!.first.keys;
        expect(
          await _quoted(phone.db, table, columns: columns),
          before[table],
          reason: table,
        );
      }
      expect(
        await _quoted(phone.db, 'properties', columns: ['address_point']),
        [
          {'address_point': 'NULL'},
          {'address_point': 'NULL'},
        ],
      );
      expect(await _quoted(phone.db, 'map_symbol_choices'), isEmpty);
    });
  });
}
