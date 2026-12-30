// S06-1 AC1, AC3 to AC5: schema 6 (a year's report answers and the built
// reports; D50, D51; reports design 6.2, 6.3) and the upgrade from version
// 5 (v0.5.0). The version 5 file is built from the committed v5 schema
// dump (through the generated `DatabaseAtV5`), filled with raw SQL, upgraded
// by the app's own `AppDatabase`, checked by drift's schema verifier
// against a new version 6 schema (the v6 dump), and read back raw, every
// value with its storage class and bytes. O15: no copy of the file first
// and no stop-at-every-statement tests before v1.0.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';

import '../../core/data/backup_support.dart';
import '../../support/report_rows.dart';
import 'generated/schema.dart';
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
const _t0 = '2026-03-14T10:30:15.123Z';
const _t1 = '2026-03-15T08:00:00.000Z';
const _t2 = '2026-03-16T09:15:30.500Z';

const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

// UUIDs, so the stored files' paths are ones the store builds (D12).
const _property = '0b6f1f0e-1111-4aaa-8bbb-000000000001';
const _goneProperty = '0b6f1f0e-1111-4aaa-8bbb-000000000002';
const _version = '0b6f1f0e-2222-4aaa-8bbb-000000000001';
const _entry = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
const _goneEntry = '0b6f1f0e-3333-4aaa-8bbb-000000000002';
const _feature = '0b6f1f0e-4444-4aaa-8bbb-000000000001';
const _planFile = '0b6f1f0e-5555-4aaa-8bbb-000000000001';
const _receipt = '0b6f1f0e-5555-4aaa-8bbb-000000000002';
const _photo = '0b6f1f0e-6666-4aaa-8bbb-000000000001';
const _gonePhoto = '0b6f1f0e-6666-4aaa-8bbb-000000000002';

const _point = '{"type":"Point","coordinates":[-98.68,30.75]}';
const _boundary =
    '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';
final _hashA = 'a1' * 32;
final _hashB = 'b2' * 32;

/// The stored files the version 5 data names, by path, with their bytes.
final _files = <String, List<int>>{
  'documents/$_property/$_planFile.pdf': '%PDF-1.4 plan'.codeUnits,
  'documents/$_property/$_receipt.jpg': List.generate(300, (i) => i % 251),
  'photos/$_property/$_photo.jpg': 'original photo'.codeUnits,
  'photos/$_property/display/$_photo.jpg': 'display copy'.codeUnits,
};

/// A row of [table] with [values] by column, as an `INSERT` and its
/// arguments; the stamps are added in front.
(String, List<Object?>) _row(
  String table,
  String id,
  Map<String, Object?> values, {
  String created = _t0,
  String updated = _t1,
  String by = _other,
  String? deleted,
}) {
  final all = {
    'id': id,
    'created_at': created,
    'created_by': _user,
    'updated_at': updated,
    'updated_by': by,
    'deleted_at': deleted,
    ...values,
  };
  return (
    'INSERT INTO $table (${all.keys.join(', ')}) '
        'VALUES (${List.filled(all.length, '?').join(', ')})',
    all.values.toList(),
  );
}

/// Version 5 data: a live and a deleted property, an active plan with a
/// practice and its plan file, a live and a deleted entry, a feature with
/// its placement and a link to the entry, the boundary, a receipt, a photo
/// on the entry and a deleted one on the feature, their `file_states` rows
/// (photo, photo, document), an owner, an account, an icon choice, a done
/// mark, a reminder, a change and a setting.
List<(String, List<Object?>)> _v5Data() => [
  for (final (id, deleted) in [(_property, null), (_goneProperty, _t2)])
    _row('properties', id, deleted: deleted, {
      'name': 'Ranch “$id” ✓',
      'county': 'Llano',
      'county_fips': '48299',
      'total_acres': 1250,
      'wildlife_acres': 1200.5,
      'boundary': id == _property ? _boundary : null,
      'additional_counties': '["48053"]',
    }),
  _row('plan_versions', _version, {
    'property_id': _property,
    'version_number': 1,
    'status': 'active',
    'effective_from': '2026-01-01',
    'start_year': 2026,
    'end_year': 2028,
    'activities': '["habitatControl","census"]',
  }),
  _row('planned_practices', 'practice-1', {
    'plan_version_id': _version,
    'practice_key': 'brush-1',
    'activity': 'habitatControl',
    'description': 'Brush management',
    'target_amount': 40.5,
    'unit': 'acres',
    'window_start_month': 12,
    'window_end_month': 2,
    'frequency_kind': 'once',
    'sort_order': 0,
  }),
  for (final (id, deleted) in [(_entry, null), (_goneEntry, _t2)])
    _row('log_entries', id, deleted: deleted, {
      'property_id': _property,
      'practice_key': 'brush-1',
      'activity': 'habitatControl',
      'plan_version_id': _version,
      'start_date': '2026-03-01',
      'end_date': '2026-03-04',
      'amount': 12.25,
      'unit': 'acres',
      'hours': 6.5,
      'cost_cents': 12345,
      'notes': 'North pasture — “quoted”, ✓\r\nline two',
      'logged_latitude': 30.7512345678,
      'logged_longitude': -98.6798765432,
      'logged_accuracy_m': 4.2,
    }),
  _row('map_features', _feature, {
    'property_id': _property,
    'type': 'feeder',
    'geometry': _point,
    'name': 'Feeder',
  }),
  _row('map_feature_placements', 'placement-1', {
    'property_id': _property,
    'map_feature_id': _feature,
    'effective_from': null,
    'geometry': _point,
  }),
  _row('property_boundaries', 'boundary-1', {
    'property_id': _property,
    'effective_from': '2025-06-01',
    'boundary': _boundary,
  }),
  _row('entry_features', 'link-1', {
    'property_id': _property,
    'log_entry_id': _entry,
    'map_feature_id': _feature,
  }),
  _row('documents', _planFile, {
    'property_id': _property,
    'kind': 'planSource',
    'file_name': 'Plan 2026.PDF',
    'local_path': 'documents/$_property/$_planFile.pdf',
    'mime_type': 'application/pdf',
    'size_bytes': _files['documents/$_property/$_planFile.pdf']!.length,
    'content_hash': _hashA,
  }),
  _row('documents', _receipt, {
    'property_id': _property,
    'log_entry_id': _entry,
    'kind': 'receipt',
    'file_name': 'Feed receipt.jpg',
    'local_path': 'documents/$_property/$_receipt.jpg',
    'mime_type': 'image/jpeg',
    'size_bytes': 300,
    'content_hash': _hashB,
  }),
  _row('plan_documents', 'plan-document-1', {
    'plan_version_id': _version,
    'document_id': _planFile,
    'position': 1,
  }),
  _row('photos', _photo, {
    'property_id': _property,
    'log_entry_id': _entry,
    'position': 1,
    'origin': 'camera',
    'file_name': 'IMG_0001.jpg',
    'mime_type': 'image/jpeg',
    'size_bytes': 14,
    'width': 4032,
    'height': 3024,
    'orientation': 6,
    'content_hash': _hashA,
    'taken_at': _t0,
    'taken_at_source': 'device',
    'latitude': 30.75,
    'longitude': -98.68,
    'location_source': 'device',
    'location_accuracy_m': 3.5,
    'caption': 'Feeder at dawn, “full”',
    'include_in_report': 1,
  }),
  _row('photos', _gonePhoto, deleted: _t2, {
    'property_id': _property,
    'map_feature_id': _feature,
    'position': 1,
    'origin': 'gallery',
    'file_name': 'old.heic',
    'mime_type': 'image/heic',
    'size_bytes': 2048,
    'content_hash': _hashB,
    'include_in_report': 0,
  }),
  for (final (id, file, kind, original, display, size, upload, gallery) in [
    ('state-1', _photo, 'photo', 1, 1, 12, 'queued', 'saved'),
    ('state-2', _gonePhoto, 'photo', 0, 0, null, null, null),
    ('state-3', _receipt, 'document', 1, 0, null, 'uploaded', null),
  ])
    _row('file_states', id, by: _user, {
      'file_id': file,
      'kind': kind,
      'has_original': original,
      'has_display': display,
      'display_size_bytes': size,
      'upload_state': upload,
      'gallery_copy': gallery,
    }),
  _row('property_owners', 'owner-1', {
    'property_id': _property,
    'position': 1,
    'name': 'Pat Example',
    'mailing_street': '1 Example Road',
    'mailing_city': 'Anytown',
    'mailing_state': 'TX',
    'mailing_zip': '12345',
    'phone': '555-0100',
  }),
  _row('appraisal_accounts', 'account-1', {
    'property_id': _property,
    'position': 1,
    'account_number': 'R-0001',
    'county_fips': '48299',
  }),
  _row('map_symbol_choices', 'choice-1', {
    'property_id': _property,
    'symbol': 'feeder',
    'picture': 'x:y',
  }),
  _row('practice_completions', 'done-1', {
    'property_id': _property,
    'practice_key': 'brush-1',
    'year': 2026,
  }),
  _row('reminders', 'reminder-1', {
    'property_id': _property,
    'owner_id': _user,
    'rule_kind': 'weekly',
    'weekdays': '[1,4]',
    'time_of_day': 420,
    'title': 'Fill feeders',
  }),
  _row('changes', 'change-1', created: _t1, {
    'table_name': 'log_entries',
    'row_id': _entry,
    'field': 'notes',
    'old_value': 'before',
    'new_value': 'after',
    'device_id': 'device-1',
    'seq': 7,
    'property_id': _property,
  }),
  _row('local_settings', 'setting-1', by: _user, {
    'key': 'lastPropertyId',
    'value': _property,
  }),
];

/// Each table's rows: every value with its storage class and its bytes.
typedef _Rows = Map<String, List<Map<String, Object?>>>;

const _newTables = ['report_answers', 'reports'];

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

/// Every row of [tables], each value as `typeof` and `hex`, in id order:
/// equal snapshots hold the same values, byte for byte.
Future<_Rows> _snapshot(GeneratedDatabase db, Iterable<String> tables) async {
  final rows = <String, List<Map<String, Object?>>>{};
  for (final table in tables) {
    final columns = [
      for (final c in await db.customSelect('PRAGMA table_info($table)').get())
        c.read<String>('name'),
    ];
    rows[table] = await storedRows(db, table, columns);
  }
  return rows;
}

/// [table]'s `CREATE TABLE` statement with every space taken out.
Future<String> _tableSql(GeneratedDatabase db, String table) async {
  final row = await db
      .customSelect(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
        variables: [Variable<String>(table)],
      )
      .getSingle();
  return row.read<String>('sql').replaceAll(' ', '');
}

Matcher _hasCheck(String check) => contains(check.replaceAll(' ', ''));

Future<int> _userVersion(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// What AC1 and AC3 ask of [db], fresh or upgraded: the two new tables and
/// `file_states.kind` without its list CHECK.
///
/// S07-1 (2026-12-12): [db] is the app's database, now at the latest
/// version, 7; version 6's shape stays in version 7.
Future<void> _expectVersion6Shape(GeneratedDatabase db) async {
  // S17-1 (2026-12-29): now 10.
  expect(await _userVersion(db), 10);
  for (final (table, columns, keys, checks, index) in [
    (
      'report_answers',
      {
        'property_id': ('TEXT', 1),
        'year': ('INTEGER', 1),
        'field_key': ('TEXT', 1),
        'value': ('TEXT', 0),
        'copied_from_year': ('INTEGER', 0),
      },
      ['property_id->properties.id'],
      ['CHECK (length(trim(field_key, char(9, 10, 13, 32))) > 0)'],
      'report_answers_property_year',
    ),
    (
      'reports',
      {
        'property_id': ('TEXT', 1),
        'year': ('INTEGER', 1),
        'plan_version_id': ('TEXT', 0),
        'app_version': ('TEXT', 1),
        'form_revision': ('TEXT', 0),
        'sections': ('TEXT', 1),
        'page_count': ('INTEGER', 1),
        'size_bytes': ('INTEGER', 1),
        'content_hash': ('TEXT', 1),
        'filed_on': ('TEXT', 0),
        'drive_file_id': ('TEXT', 0),
      },
      ['property_id->properties.id', 'plan_version_id->plan_versions.id'],
      [
        'CHECK (length(trim(app_version, char(9, 10, 13, 32))) > 0)',
        'CHECK (json_valid(sections))',
        'CHECK (page_count > 0)',
        'CHECK (size_bytes > 0)',
        'CHECK (length(content_hash) = 64 AND '
            "content_hash NOT GLOB '*[^0-9a-f]*')",
        'CHECK (filed_on IS NULL OR filed_on GLOB '
            "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
      ],
      'reports_property_year',
    ),
  ]) {
    final found = {
      for (final c in await db.customSelect('PRAGMA table_info($table)').get())
        c.read<String>('name'): (
          c.read<String>('type'),
          c.read<int>('notnull'),
        ),
    };
    expect(found, {
      'id': ('TEXT', 1),
      'created_at': ('TEXT', 1),
      'created_by': ('TEXT', 1),
      'updated_at': ('TEXT', 1),
      'updated_by': ('TEXT', 1),
      'deleted_at': ('TEXT', 0),
      ...columns,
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
    for (final check in checks) {
      expect(sql, _hasCheck(check), reason: '$table $check');
    }
    // Only those: no list CHECK on field_key, value or sections (D17).
    expect('CHECK'.allMatches(sql).length, checks.length, reason: table);
    expect(sql, isNot(contains('UNIQUE')), reason: '$table: D8');
    final listed = await db.customSelect('PRAGMA index_list($table)').get();
    expect(
      {
        for (final i in listed)
          if (i.read<String>('origin') == 'c') i.read<String>('name'),
      },
      {index},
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
    final info = await db
        .customSelect(
          'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
          variables: [Variable<String>(index)],
        )
        .get();
    expect(
      [for (final c in info) c.read<String>('name')],
      ['property_id', 'year'],
    );
  }
  final states = await _tableSql(db, 'file_states');
  expect(
    states,
    _hasCheck('CHECK (length(trim(kind, char(9, 10, 13, 32))) > 0)'),
  );
  expect(states, isNot(contains("'document'")), reason: 'no list CHECK');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// Builds the version 5 database, upgrades it with the app's
  /// `AppDatabase` (checked by drift's verifier against a new version 6
  /// schema), and returns the tables and rows before, and the rows after.
  Future<(List<String>, _Rows, _Rows)> upgrade() async {
    final schema = await verifier.schemaAt(5);
    final old = v5.DatabaseAtV5(schema.newConnection());
    for (final (sql, args) in _v5Data()) {
      await old.customStatement(sql, args);
    }
    final tables = await _tables(old);
    final before = await _snapshot(old, tables);
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 6);
    expect(await db.foreignKeyProblems(), 0);
    await db.close();

    final upgraded = v6.DatabaseAtV6(schema.newConnection());
    addTearDown(upgraded.close);
    expect(await _userVersion(upgraded), 6);
    final after = await _snapshot(upgraded, [...tables, ..._newTables]);
    return (tables, before, after);
  }

  test(
    'S06-1 AC1: a fresh database is version 6, with report_answers and '
    'reports as design 6.2 has them: the common columns, the typed and '
    'required columns, foreign keys to properties (and plan_versions), '
    'their CHECKs only, an index on (property_id, year), no UNIQUE',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      // S07-1 (2026-12-12): the latest is 7.
      // S17-1 (2026-12-29): now 10.
      expect(db.schemaVersion, 10);
      await _expectVersion6Shape(db);
    },
  );

  group('S06-1 AC1, AC3: the CHECKs', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      for (final (sql, args) in _v5Data().take(3)) {
        await db.customStatement(sql, args);
      }
    });
    tearDown(() => db.close());

    test('S06-1 AC1: report_answers refuses a key that is blank once '
        'trimmed, and takes any other key, any value (none, empty, yes, '
        'no, text a field can\'t hold) and a copied year (no list CHECK, '
        'D17)', () async {
      for (final (i, key) in ['', '   ', '\t\n', ' \r\n '].indexed) {
        await expectLater(
          insertAnswerRow(
            db,
            id: 'blank-$i',
            propertyId: _property,
            fieldKey: key,
          ),
          throwsA(anything),
          reason: '"$key"',
        );
      }
      for (final (i, (key, value)) in [
        ('pwd888.part3.member', null),
        ('pwd888.part3.member', ''),
        ('pwd888.part2.habitat', 'yes'),
        ('pwd888.part2.habitat', 'no'),
        ('pwd888.part2.habitat', 'maybe'),
        ('a.key.from.a.newer.form', '☐ 12,5 “x”'),
      ].indexed) {
        await insertAnswerRow(
          db,
          id: 'answer-$i',
          propertyId: _property,
          fieldKey: key,
          value: value,
          copiedFromYear: i.isEven ? 2025 : null,
        );
      }
      // Two rows for one field: no UNIQUE (D8).
      expect(
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM report_answers')
                .getSingle())
            .read<int>('n'),
        6,
      );
      await expectLater(
        insertAnswerRow(
          db,
          id: 'no-property',
          propertyId: 'missing',
          fieldKey: 'k',
        ),
        throwsA(anything),
        reason: 'foreign key',
      );
    });

    test('S06-1 AC1: reports refuses a blank app version, sections that '
        "aren't JSON, a page count or size of 0 or less, a hash that isn't "
        '64 lowercase hex characters and a filed date in another form; it '
        'takes valid JSON that isn\'t a list (no list CHECK, D17)', () async {
      var n = 0;
      Future<void> report({
        String appVersion = '0.6.0',
        String sections = '["form"]',
        int pageCount = 1,
        int sizeBytes = 1,
        String? contentHash,
        String? filedOn,
        String? planVersionId,
      }) => insertReportRow(
        db,
        id: 'report-${n++}',
        propertyId: _property,
        appVersion: appVersion,
        sections: sections,
        pageCount: pageCount,
        sizeBytes: sizeBytes,
        contentHash: contentHash,
        filedOn: filedOn,
        planVersionId: planVersionId,
      );
      for (final (reason, write) in <(String, Future<void> Function())>[
        ('blank app version', () => report(appVersion: '')),
        ('spaces app version', () => report(appVersion: '  ')),
        ('tab app version', () => report(appVersion: '\t\n')),
        ('not JSON', () => report(sections: 'form,cover')),
        ('empty sections', () => report(sections: '')),
        ('no pages', () => report(pageCount: 0)),
        ('negative pages', () => report(pageCount: -1)),
        ('no bytes', () => report(sizeBytes: 0)),
        ('uppercase hash', () => report(contentHash: 'AB' * 32)),
        ('short hash', () => report(contentHash: 'ab' * 31)),
        ('long hash', () => report(contentHash: '${'ab' * 32}0')),
        ('not hex', () => report(contentHash: 'g${'a' * 63}')),
        ('slashed date', () => report(filedOn: '2027/01/15')),
        ('short date', () => report(filedOn: '2027-1-15')),
        ('date and time', () => report(filedOn: '2027-01-15T00:00')),
        ('no such version', () => report(planVersionId: 'missing')),
      ]) {
        await expectLater(write(), throwsA(anything), reason: reason);
      }
      await report(
        planVersionId: _version,
        contentHash: '0123456789abcdef' * 4,
        filedOn: '2027-01-15',
        pageCount: 38,
        sizeBytes: 4200000,
      );
      await report(sections: '[]');
      await report(sections: '{"form":1}');
      await report(sections: '["form","cover","a newer section"]');
      await report(sections: '[1, null]');
      expect(
        (await db.customSelect('SELECT COUNT(*) AS n FROM reports').getSingle())
            .read<int>('n'),
        5,
      );
    });

    test('S06-1 AC3: file_states stores a report row, or any other '
        'non-blank kind, and the CHECK refuses a blank kind', () async {
      Future<void> state(String id, String kind) => db.customStatement(
        'INSERT INTO file_states ($_stamps, file_id, kind) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
        [id, _t0, _user, _t0, _user, 'file-$id', kind],
      );
      for (final kind in ['photo', 'document', 'report', 'mapTiles', 'x']) {
        await state(kind, kind);
      }
      for (final (i, kind) in ['', ' ', '\t', '\n\r'].indexed) {
        await expectLater(
          state('blank-$i', kind),
          throwsA(anything),
          reason: '"$kind"',
        );
      }
      expect(
        [
          for (final row
              in await db
                  .customSelect('SELECT kind FROM file_states ORDER BY kind')
                  .get())
            row.read<String>('kind'),
        ],
        ['document', 'mapTiles', 'photo', 'report', 'x'],
      );
    });
  });

  test('S06-1 AC4: the committed make-migrations files cover version 6: '
      'the schema dump and the generated version 6 helper', () {
    // S07-1 (2026-12-12): and version 7.
    // S10-1, S15-4, S17-1 (2026-12-29): and versions 8 to 10.
    expect(GeneratedHelper.versions, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect(
      File('drift_schemas/app_database/drift_schema_v6.json').existsSync(),
      isTrue,
    );
  });

  test('S06-1 AC4: from5To6 keeps every value of a version 5 database with '
      'photos, documents, their file_states rows, placements and boundary '
      'rows, byte for byte (file_states rebuilt, every row copied as '
      'stored); both new tables are empty; the foreign key check and '
      "drift's schema check for 5 to 6 pass", () async {
    final (tables, before, after) = await upgrade();
    expect(tables, isNot(contains('reports')));
    expect(tables, isNot(contains('report_answers')));
    for (final table in tables) {
      expect(after[table], before[table], reason: table);
    }
    for (final (table, count) in [
      ('photos', 2),
      ('documents', 2),
      ('file_states', 3),
      ('map_feature_placements', 1),
      ('property_boundaries', 1),
      ('log_entries', 2),
      ('properties', 2),
    ]) {
      expect(before[table], hasLength(count), reason: table);
    }
    for (final table in _newTables) {
      expect(after[table], isEmpty, reason: table);
    }
  });

  test('S06-1 AC4: a database upgraded from version 5 has the same version '
      '6 schema as a fresh one', () async {
    await upgrade();
    final upgradedApp = AppDatabase(
      (await verifier.schemaAt(5)).newConnection(),
    );
    addTearDown(upgradedApp.close);
    await _expectVersion6Shape(upgradedApp);
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    expect(await upgradedApp.schemaShape(), await fresh.schemaShape());
  });

  test('S06-1 AC3, AC4: on the upgraded file a report row is stored in '
      'file_states, and a blank kind is refused', () async {
    final schema = await verifier.schemaAt(5);
    final old = v5.DatabaseAtV5(schema.newConnection());
    for (final (sql, args) in _v5Data()) {
      await old.customStatement(sql, args);
    }
    await old.close();
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await db.customStatement(
      'INSERT INTO file_states ($_stamps, file_id, kind) '
      'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
      ['state-r', _t0, _user, _t0, _user, 'report-file', 'report'],
    );
    await expectLater(
      db.customStatement(
        'INSERT INTO file_states ($_stamps, file_id, kind) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
        ['state-b', _t0, _user, _t0, _user, 'blank-file', ' '],
      ),
      throwsA(anything),
    );
    // S07-1 (2026-12-12): the app opens it on to version 7.
    // S17-1 (2026-12-29): now 10.
    expect(await db.storedSchemaVersion(), 10);
  });

  group('S06-1 AC5: a v0.5.0 backup', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp phone;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('s06_1_backup_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    });
    tearDown(() async {
      await source.close();
      await phone.close();
      await tmp.delete(recursive: true);
    });

    test('S06-1 AC5: a schema 5 backup is upgraded as it is restored, with '
        'the same rows, photos, documents and file states', () async {
      final file = File(p.join(tmp.path, 'v5', databaseEntryName));
      file.parent.createSync(recursive: true);
      final old = v5.DatabaseAtV5(NativeDatabase(file));
      for (final (sql, args) in _v5Data()) {
        await old.customStatement(sql, args);
      }
      await old.customStatement('PRAGMA user_version = 5');
      final tables = await _tables(old);
      final before = await _snapshot(old, tables);
      await old.close();
      final bytes = file.readAsBytesSync();
      final zip = writeZip(p.join(tmp.path, 'v5.zip'), [
        ArchiveFile.string(
          manifestEntryName,
          BackupManifest(
            createdAt: backupTime,
            schemaVersion: 5,
            files: [
              BackupFile(
                path: databaseEntryName,
                size: bytes.length,
                sha256: sha256.convert(bytes).toString(),
              ),
              for (final MapEntry(key: path, value: data) in _files.entries)
                BackupFile(
                  path: path,
                  size: data.length,
                  sha256: sha256.convert(data).toString(),
                ),
            ],
          ).encode(),
        ),
        ArchiveFile.bytes(databaseEntryName, bytes),
        for (final MapEntry(key: path, value: data) in _files.entries)
          ArchiveFile.bytes(path, data),
      ]);

      final service = phone.service();
      await service.restore(await service.prepareRestore(zip));
      // S07-1 (2026-12-12): on to version 7.
      // S17-1 (2026-12-29): now 10.
      expect(await phone.db.storedSchemaVersion(), 10);
      expect(await phone.db.schemaShape(), await source.db.schemaShape());
      final after = await _snapshot(phone.db, [...tables, ..._newTables]);
      for (final table in tables) {
        if (table == 'local_settings') continue; // The phone's own.
        expect(after[table], before[table], reason: table);
      }
      for (final table in _newTables) {
        expect(after[table], isEmpty, reason: table);
      }
      expect(phone.files(), _files);

      // As the photo and sweep code reads them.
      final states = PhotoFileStates(phone.db);
      expect(
        (await states.photoStates()).keys,
        unorderedEquals([_photo, _gonePhoto]),
      );
      expect((await states.documentStates()).keys, [_receipt]);
      final photo = (await states.allIncludingDeleted()).firstWhere(
        (row) => row.id == _photo,
      );
      expect(photo.originalKey!.relativePath, 'photos/$_property/$_photo.jpg');
    });
  });

  group('QA S06-1 (round 1): the upgrade on a full version 5 file', () {
    /// The version 5 file with [_v5Data], upgraded by the app.
    Future<AppDatabase> upgraded() async {
      final schema = await verifier.schemaAt(5);
      final old = v5.DatabaseAtV5(schema.newConnection());
      for (final (sql, args) in _v5Data()) {
        await old.customStatement(sql, args);
      }
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      // S07-1 (2026-12-12): the app opens it on to version 7.
      // S17-1 (2026-12-29): now 10.
      expect(await db.storedSchemaVersion(), 10);
      return db;
    }

    test('QA S06-1 AC4 (round 1): the version 5 data has rows in every one '
        'of version 5\'s 19 tables, so "every existing value unchanged" '
        'covers each; after the upgrade each table keeps its count, only '
        'the two new tables are added, and the integrity and foreign key '
        'checks pass', () async {
      final (tables, before, after) = await upgrade();
      expect(tables, hasLength(19));
      for (final table in tables) {
        expect(before[table], isNotEmpty, reason: '$table has no row');
        expect(after[table], hasLength(before[table]!.length), reason: table);
      }
      expect(after.keys.toSet(), {...tables, ..._newTables});
      final db = await upgraded();
      // S07-1 (2026-12-12): the app opens it on to version 7, which adds
      // the five census tables.
      expect(
        await _tables(db),
        [
          ...tables,
          ..._newTables,
          'census_surveys',
          'census_counts',
          'harvest_records',
          'route_visibility',
          'property_species',
          'entry_details', // S10-1 (2026-12-22): and on to version 8.
          'feature_practices', // S15-4 (2026-12-25): and version 9.
          'nest_box_checks', // S17-1 (2026-12-29): and version 10.
          'feature_facts',
        ]..sort(),
      );
      final integrity = await db
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      expect(integrity.data.values.single, 'ok');
      expect(await db.foreignKeyProblems(), 0);
    });

    test('QA S06-1 AC4 (round 1): the rebuilt file_states keeps its other '
        'rules: a second row for a file is refused (UNIQUE), as are a '
        'display copy without a size, an upload state or gallery copy off '
        'the list; the three rows read back through the photo code', () async {
      final db = await upgraded();
      Future<void> state(String id, Map<String, Object?> values) {
        final all = {'file_id': 'file-$id', 'kind': 'photo', ...values};
        return db.customStatement(
          'INSERT INTO file_states ($_stamps, ${all.keys.join(', ')}) '
          'VALUES (?, ?, ?, ?, ?, NULL${', ?' * all.length})',
          [id, _t0, _user, _t0, _user, ...all.values],
        );
      }

      for (final (reason, values) in <(String, Map<String, Object?>)>[
        ('the photo again', {'file_id': _photo, 'kind': 'report'}),
        ('the receipt again', {'file_id': _receipt, 'kind': 'document'}),
      ]) {
        await expectLater(
          state('dup-${values['file_id']}', values),
          throwsA(anything),
          reason: reason,
        );
      }
      for (final (i, values) in <Map<String, Object?>>[
        {'has_display': 1},
        {'has_display': 0, 'display_size_bytes': 5},
        {'upload_state': 'sent'},
        {'gallery_copy': 'maybe'},
      ].indexed) {
        await expectLater(
          state('bad-$i', values),
          throwsA(anything),
          reason: '$values',
        );
      }
      // A built report's row is taken, as it is on a fresh file.
      await state('report-state', {'kind': 'report'});
      final states = PhotoFileStates(db);
      expect(
        (await states.photoStates()).keys,
        unorderedEquals([_photo, _gonePhoto]),
      );
      expect((await states.documentStates()).keys, [_receipt]);
    });
  });

  group('QA S06-1 AC1, AC3 (round 1): "not blank once trimmed"', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      for (final (sql, args) in _v5Data().take(3)) {
        await db.customStatement(sql, args);
      }
    });
    tearDown(() => db.close());

    /// Every text of 1 to 3 characters made of spaces, tabs, carriage
    /// returns and line feeds (84).
    final blanks = [
      for (final a in [' ', '\t', '\r', '\n']) ...[
        a,
        for (final b in [' ', '\t', '\r', '\n']) ...[
          '$a$b',
          for (final c in [' ', '\t', '\r', '\n']) '$a$b$c',
        ],
      ],
    ];

    test(
      'QA S06-1 AC1, AC3 (round 1): field_key, app_version and '
      "file_states' kind each refuse all 84 blank texts of spaces, tabs "
      'and line breaks, and take the same characters around a word',
      () async {
        expect(blanks, hasLength(84));
        var n = 0;
        final writes = <String, Future<void> Function(String)>{
          'field_key': (text) => insertAnswerRow(
            db,
            id: 'a${n++}',
            propertyId: _property,
            fieldKey: text,
          ),
          'app_version': (text) => insertReportRow(
            db,
            id: 'r${n++}',
            propertyId: _property,
            appVersion: text,
          ),
          'kind': (text) => db.customStatement(
            'INSERT INTO file_states ($_stamps, file_id, kind) '
            'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
            ['s${n++}', _t0, _user, _t0, _user, 'file-$n', text],
          ),
        };
        for (final MapEntry(key: column, value: write) in writes.entries) {
          for (final blank in blanks) {
            await expectLater(
              write(blank),
              throwsA(anything),
              reason: '$column ${blank.codeUnits}',
            );
          }
          await write(' \tx\r\n');
          await write('\nreport\t');
        }
        for (final table in ['report_answers', 'reports', 'file_states']) {
          final count = await db
              .customSelect('SELECT COUNT(*) AS n FROM $table')
              .getSingle();
          expect(count.read<int>('n'), 2, reason: table);
        }
      },
    );
  });
}
