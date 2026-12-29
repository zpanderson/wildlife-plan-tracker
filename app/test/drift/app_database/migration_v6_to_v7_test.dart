// S07-1 AC1 to AC6, AC10, AC11: schema 7 (the five census tables; D57 to
// D59, D61, D63; census design 6.2, 6.9) and the upgrade from version 6
// (v0.6.0). The version 6 file is built from the committed v6 schema dump
// (through the generated `DatabaseAtV6`), filled with raw SQL, upgraded by
// the app's own `AppDatabase`, checked by drift's schema verifier against
// a new version 7 schema (the v7 dump), and read back raw, every value with
// its storage class and bytes. O15: no copy of the file first and no
// stop-at-every-statement tests before v1.0.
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
import '../../support/report_rows.dart';
import 'generated/schema.dart';
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
const _t0 = '2026-03-14T10:30:15.123Z';
const _t1 = '2026-03-15T08:00:00.000Z';
const _t2 = '2026-03-16T09:15:30.500Z';

// UUIDs, so the stored files' paths are ones the store builds (D12).
const _property = '0b6f1f0e-1111-4aaa-8bbb-000000000001';
const _goneProperty = '0b6f1f0e-1111-4aaa-8bbb-000000000002';
const _version = '0b6f1f0e-2222-4aaa-8bbb-000000000001';
const _entry = '0b6f1f0e-3333-4aaa-8bbb-000000000001';
const _goneEntry = '0b6f1f0e-3333-4aaa-8bbb-000000000002';
const _feature = '0b6f1f0e-4444-4aaa-8bbb-000000000001';
const _route = '0b6f1f0e-4444-4aaa-8bbb-000000000002';
const _planFile = '0b6f1f0e-5555-4aaa-8bbb-000000000001';
const _receipt = '0b6f1f0e-5555-4aaa-8bbb-000000000002';
const _photo = '0b6f1f0e-6666-4aaa-8bbb-000000000001';
const _gonePhoto = '0b6f1f0e-6666-4aaa-8bbb-000000000002';
const _report = '0b6f1f0e-7777-4aaa-8bbb-000000000001';
const _survey = '0b6f1f0e-8888-4aaa-8bbb-000000000001';

const _point = '{"type":"Point","coordinates":[-98.68,30.75]}';
const _line =
    '{"type":"LineString","coordinates":[[-98.7,30.73],[-98.66,30.76]]}';
const _boundary =
    '{"type":"Polygon","coordinates":[[[-98.7,30.73],[-98.66,30.73],'
    '[-98.66,30.76],[-98.7,30.76],[-98.7,30.73]]]}';
final _hashA = 'a1' * 32;
final _hashB = 'b2' * 32;
final _hashC = 'c3' * 32;

/// The stored files the version 6 data names, by path, with their bytes.
final _files = <String, List<int>>{
  'documents/$_property/$_planFile.pdf': '%PDF-1.4 plan'.codeUnits,
  'documents/$_property/$_receipt.jpg': List.generate(300, (i) => i % 251),
  'photos/$_property/$_photo.jpg': 'original photo'.codeUnits,
  'photos/$_property/display/$_photo.jpg': 'display copy'.codeUnits,
  'reports/$_property/$_report.pdf': '%PDF-1.7 built report'.codeUnits,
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

/// Version 6 data, a row or more in every one of version 6's 21 tables: a
/// live and a deleted property, an active plan with a census practice and
/// its plan file, a live and a deleted census entry, a feeder and a
/// spotlight route with their placements, a link, the boundary, a receipt,
/// a photo on the entry and a deleted one on the feature, their
/// `file_states` rows and the built report's, an owner, an account, an
/// icon choice, a done mark, a reminder, a change, a setting, two answers
/// and a built report's row.
List<(String, List<Object?>)> _v6Data() => [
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
    'practice_key': 'spot-1',
    'activity': 'census',
    'catalog_key': 'spotlight_counts',
    'description': 'Spotlight counts',
    'target_amount': 3,
    'unit': 'each',
    'window_start_month': 8,
    'window_end_month': 10,
    'frequency_kind': 'times',
    'frequency_count': 3,
    'sort_order': 0,
  }),
  for (final (id, deleted) in [(_entry, null), (_goneEntry, _t2)])
    _row('log_entries', id, deleted: deleted, {
      'property_id': _property,
      'practice_key': 'spot-1',
      'activity': 'census',
      'plan_version_id': _version,
      'start_date': '2026-09-12',
      'end_date': '2026-09-12',
      'amount': 1,
      'unit': 'each',
      'hours': 2.25,
      'cost_cents': 1800,
      'performed_by': 'Pat, Sam',
      'notes': 'North route — “clear”, ✓\r\nline two',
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
  _row('map_features', _route, {
    'property_id': _property,
    'type': 'spotlightRoute',
    'geometry': _line,
    'name': 'North route',
    'activity': 'census',
  }),
  for (final (id, feature, shape) in [
    ('placement-1', _feature, _point),
    ('placement-2', _route, _line),
  ])
    _row('map_feature_placements', id, {
      'property_id': _property,
      'map_feature_id': feature,
      'effective_from': null,
      'geometry': shape,
    }),
  _row('property_boundaries', 'boundary-1', {
    'property_id': _property,
    'effective_from': '2025-06-01',
    'boundary': _boundary,
  }),
  _row('entry_features', 'link-1', {
    'property_id': _property,
    'log_entry_id': _entry,
    'map_feature_id': _route,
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
    'caption': 'Buck at the feeder, “8 points”',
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
    ('state-4', _report, 'report', 1, 0, null, null, null),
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
    'practice_key': 'spot-1',
    'year': 2026,
  }),
  _row('reminders', 'reminder-1', {
    'property_id': _property,
    'owner_id': _user,
    'rule_kind': 'weekly',
    'weekdays': '[1,4]',
    'time_of_day': 420,
    'title': 'Count deer',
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
  for (final (id, key, value, copied) in [
    ('answer-1', 'pwd888.part3.member', 'yes', 2025),
    ('answer-2', 'a.key.from.a.newer.form', '☐ 12,5 “x”', null),
  ])
    _row('report_answers', id, {
      'property_id': _property,
      'year': 2026,
      'field_key': key,
      'value': value,
      'copied_from_year': copied,
    }),
  _row('reports', _report, {
    'property_id': _property,
    'year': 2026,
    'plan_version_id': _version,
    'app_version': '0.6.0',
    'form_revision': '07/08',
    'sections': '["form","cover","summary","work"]',
    'page_count': 12,
    'size_bytes': _files['reports/$_property/$_report.pdf']!.length,
    'content_hash': _hashC,
    'filed_on': '2027-01-15',
  }),
];

/// Each table's rows: every value with its storage class and its bytes.
typedef _Rows = Map<String, List<Map<String, Object?>>>;

const _newTables = [
  'census_surveys',
  'census_counts',
  'harvest_records',
  'route_visibility',
  'property_species',
];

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

/// [table]'s `CREATE TABLE` statement.
Future<String> _tableSql(GeneratedDatabase db, String table) async {
  final row = await db
      .customSelect(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
        variables: [Variable<String>(table)],
      )
      .getSingle();
  return row.read<String>('sql');
}

String _squeezed(String sql) => sql.replaceAll(' ', '');

Future<int> _userVersion(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// One new table as design 6.2 has it: its columns beyond the common ones
/// (type, NOT NULL, default), its foreign keys, its CHECKs (all of them),
/// and its indexes with their columns.
typedef _TableShape = ({
  String table,
  Map<String, (String, int, String?)> columns,
  List<String> keys,
  List<String> checks,
  Map<String, List<String>> indexes,
});

const _notBlank = 'length(trim(#, char(9, 10, 13, 32))) > 0';

String _blankCheck(String column) =>
    'CHECK (${_notBlank.replaceAll('#', column)})';

final List<_TableShape> _shapes = [
  (
    table: 'census_surveys',
    columns: {
      'property_id': ('TEXT', 1, null),
      'log_entry_id': ('TEXT', 1, null),
      'method': ('TEXT', 1, null),
      'method_name': ('TEXT', 0, null),
      'start_minute': ('INTEGER', 0, null),
      'end_minute': ('INTEGER', 0, null),
      'observed_from': ('TEXT', 0, null),
      'temperature_f': ('INTEGER', 0, null),
      'wind_mph': ('INTEGER', 0, null),
      'wind_direction': ('TEXT', 0, null),
      'cloud_cover_pct': ('INTEGER', 0, null),
      'weather_notes': ('TEXT', 0, null),
    },
    keys: ['property_id->properties.id', 'log_entry_id->log_entries.id'],
    checks: [
      _blankCheck('method'),
      "CHECK (start_minute IS NULL OR (typeof(start_minute) = 'integer' "
          'AND start_minute BETWEEN 0 AND 1439))',
      "CHECK (end_minute IS NULL OR (typeof(end_minute) = 'integer' "
          'AND end_minute BETWEEN 0 AND 1439))',
      "CHECK (temperature_f IS NULL OR (typeof(temperature_f) = 'integer' "
          'AND temperature_f BETWEEN -200 AND 200))',
      "CHECK (wind_mph IS NULL OR (typeof(wind_mph) = 'integer' "
          'AND wind_mph BETWEEN 0 AND 1000))',
      'CHECK (cloud_cover_pct IS NULL OR (typeof(cloud_cover_pct) = '
          "'integer' AND cloud_cover_pct BETWEEN 0 AND 100))",
    ],
    indexes: {
      'census_surveys_entry': ['log_entry_id'],
      'census_surveys_property': ['property_id'],
    },
  ),
  (
    table: 'census_counts',
    columns: {
      'property_id': ('TEXT', 1, null),
      'survey_id': ('TEXT', 1, null),
      'species_key': ('TEXT', 1, null),
      'class_key': ('TEXT', 1, null),
      'count': ('INTEGER', 1, null),
    },
    keys: ['property_id->properties.id', 'survey_id->census_surveys.id'],
    checks: [
      _blankCheck('species_key'),
      _blankCheck('class_key'),
      "CHECK (typeof(count) = 'integer' AND count BETWEEN 0 AND 1000000000)",
    ],
    indexes: {
      'census_counts_survey': ['survey_id'],
    },
  ),
  (
    table: 'harvest_records',
    columns: {
      'property_id': ('TEXT', 1, null),
      'log_entry_id': ('TEXT', 1, null),
      'species_key': ('TEXT', 1, null),
      'quantity': ('INTEGER', 1, '1'),
      'sex': ('TEXT', 0, null),
      'age_years': ('REAL', 0, null),
      'age_class': ('TEXT', 0, null),
      'weight_lb': ('REAL', 0, null),
      'weight_kind': ('TEXT', 0, null),
      'lactating': ('INTEGER', 0, null),
      'measurements': ('TEXT', 1, "'{}'"),
    },
    keys: ['property_id->properties.id', 'log_entry_id->log_entries.id'],
    checks: [
      _blankCheck('species_key'),
      "CHECK (typeof(quantity) = 'integer' "
          'AND quantity BETWEEN 1 AND 1000000)',
      "CHECK (sex IS NULL OR sex IN ('male', 'female'))",
      "CHECK (age_years IS NULL OR (typeof(age_years) = 'real' "
          'AND age_years >= 0 AND age_years <= 1000))',
      "CHECK (weight_lb IS NULL OR (typeof(weight_lb) = 'real' "
          'AND weight_lb > 0 AND weight_lb <= 1000000))',
      "CHECK (lactating IS NULL OR (typeof(lactating) = 'integer' "
          'AND lactating IN (0, 1)))',
      'CHECK (json_valid(measurements) '
          "AND json_type(measurements) = 'object')",
    ],
    indexes: {
      'harvest_records_entry': ['log_entry_id'],
      'harvest_records_property': ['property_id'],
    },
  ),
  (
    table: 'route_visibility',
    columns: {
      'property_id': ('TEXT', 1, null),
      'map_feature_id': ('TEXT', 1, null),
      'effective_from': ('TEXT', 0, null),
      'visible_acres': ('REAL', 0, null),
      'readings': ('TEXT', 0, null),
      'route_miles': ('REAL', 0, null),
      'notes': ('TEXT', 0, null),
    },
    keys: ['property_id->properties.id', 'map_feature_id->map_features.id'],
    checks: [
      'CHECK (effective_from IS NULL OR effective_from GLOB '
          "'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
      "CHECK (visible_acres IS NULL OR (typeof(visible_acres) = 'real' "
          'AND visible_acres > 0 AND visible_acres <= 10000000))',
      'CHECK (readings IS NULL OR json_valid(readings))',
      "CHECK (route_miles IS NULL OR (typeof(route_miles) = 'real' "
          'AND route_miles > 0 AND route_miles <= 100000))',
    ],
    indexes: {
      'route_visibility_feature': ['map_feature_id'],
    },
  ),
  (
    table: 'property_species',
    columns: {
      'property_id': ('TEXT', 1, null),
      'species_key': ('TEXT', 1, null),
      'name': ('TEXT', 0, null),
      'species_group': ('TEXT', 0, null),
      'listed': ('INTEGER', 0, null),
    },
    keys: ['property_id->properties.id'],
    checks: [
      _blankCheck('species_key'),
      "CHECK (listed IS NULL OR (typeof(listed) = 'integer' "
          'AND listed IN (0, 1)))',
    ],
    indexes: {
      'property_species_property': ['property_id'],
    },
  ),
];

/// What AC1 to AC5 ask of [db], fresh or upgraded: the five tables, each
/// exactly as [_shapes] has it.
Future<void> _expectVersion7Shape(GeneratedDatabase db) async {
  // S17-1 (2026-12-29): now 10.
  expect(await _userVersion(db), 10);
  for (final shape in _shapes) {
    final table = shape.table;
    final found = {
      for (final c in await db.customSelect('PRAGMA table_info($table)').get())
        c.read<String>('name'): (
          c.read<String>('type'),
          c.read<int>('notnull'),
          c.readNullable<String>('dflt_value'),
        ),
    };
    expect(found, {
      'id': ('TEXT', 1, null),
      'created_at': ('TEXT', 1, null),
      'created_by': ('TEXT', 1, null),
      'updated_at': ('TEXT', 1, null),
      'updated_by': ('TEXT', 1, null),
      'deleted_at': ('TEXT', 0, null),
      ...shape.columns,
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
      unorderedEquals(shape.keys),
      reason: table,
    );
    final sql = _squeezed(await _tableSql(db, table));
    for (final check in shape.checks) {
      expect(sql, contains(_squeezed(check)), reason: '$table $check');
    }
    // Only those: no list CHECK on a method, class, species or group (D17).
    expect('CHECK'.allMatches(sql).length, shape.checks.length, reason: table);
    expect(sql, isNot(contains('UNIQUE')), reason: '$table: D8');
    final listed = await db.customSelect('PRAGMA index_list($table)').get();
    expect(
      {
        for (final i in listed)
          if (i.read<String>('origin') == 'c') i.read<String>('name'),
      },
      shape.indexes.keys.toSet(),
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
    for (final MapEntry(key: index, value: columns) in shape.indexes.entries) {
      final info = await db
          .customSelect(
            'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
            variables: [Variable<String>(index)],
          )
          .get();
      expect([for (final c in info) c.read<String>('name')], columns);
    }
  }
}

/// The parents every new table's rows need, on a fresh database: the live
/// property, the plan, the live entry, the feeder and the route.
List<(String, List<Object?>)> _parents() => [
  ..._v6Data().take(1),
  ..._v6Data().where(
    (row) =>
        row.$2.first == _version ||
        row.$2.first == _entry ||
        row.$2.first == _feature ||
        row.$2.first == _route,
  ),
  _row('census_surveys', _survey, {
    'property_id': _property,
    'log_entry_id': _entry,
    'method': 'spotlight',
  }),
];

/// A valid row of each new table, apart from what a test changes.
final _base = <String, Map<String, Object?>>{
  'census_surveys': {
    'property_id': _property,
    'log_entry_id': _entry,
    'method': 'spotlight',
  },
  'census_counts': {
    'property_id': _property,
    'survey_id': _survey,
    'species_key': 'white_tailed_deer',
    'class_key': 'adultMale',
    'count': 1,
  },
  'harvest_records': {
    'property_id': _property,
    'log_entry_id': _entry,
    'species_key': 'white_tailed_deer',
  },
  'route_visibility': {'property_id': _property, 'map_feature_id': _route},
  'property_species': {'property_id': _property, 'species_key': 'feral_hog'},
};

/// One CHECK's test (AC6): the values it refuses, with why, and the values
/// it takes. [check] is the CHECK as [_shapes] has it.
typedef _CheckCase = ({
  String table,
  String column,
  String check,
  List<(String, Object?)> refused,
  List<Object?> accepted,
});

String _checkOf(String table, String column) {
  final checks = _shapes.firstWhere((s) => s.table == table).checks;
  return checks.singleWhere(
    (c) => RegExp('\\b$column\\b').hasMatch(c),
    orElse: () => throw StateError('No one CHECK names $table.$column'),
  );
}

/// The blank texts a key refuses: spaces, tabs and line breaks (S06-1's
/// `trim(x, char(9, 10, 13, 32))`).
const _blanks = [
  ('empty', ''),
  ('spaces', '   '),
  ('a tab', '\t'),
  ('line breaks', '\r\n'),
  ('all four', ' \t\r\n'),
];

_CheckCase _keyCase(String table, String column) => (
  table: table,
  column: column,
  check: _checkOf(table, column),
  refused: _blanks,
  accepted: ['x', ' spotlight ', 'a word from a newer build', 'custom.x'],
);

_CheckCase _intCase(
  String table,
  String column,
  int low,
  int high, {
  bool nullable = true,
}) => (
  table: table,
  column: column,
  check: _checkOf(table, column),
  refused: [
    ('text', 'abc'),
    ('a fraction', low + 1.5),
    ('just below', low - 1),
    ('just above', high + 1),
    ('infinite', double.infinity),
    if (!nullable) ('null', null),
  ],
  accepted: [if (nullable) null, low, high],
);

_CheckCase _realCase(
  String table,
  String column, {
  required num lowestRefused,
  required num lowestAccepted,
  required num highest,
  required num justAbove,
}) => (
  table: table,
  column: column,
  check: _checkOf(table, column),
  refused: [
    ('text', 'abc'),
    ('just below', lowestRefused),
    ('just above', justAbove),
    ('infinite', double.infinity),
    ('minus infinite', double.negativeInfinity),
  ],
  // A whole number is stored as a REAL here (REAL affinity), so 5 is
  // taken as 5.5 is.
  accepted: [null, lowestAccepted, highest, 5, 5.5],
);

_CheckCase _yesNoCase(String table, String column) => (
  table: table,
  column: column,
  check: _checkOf(table, column),
  refused: [('text', 'abc'), ('a fraction', 0.5), ('-1', -1), ('2', 2)],
  accepted: [null, 0, 1],
);

final List<_CheckCase> _checkCases = [
  _keyCase('census_surveys', 'method'),
  _intCase('census_surveys', 'start_minute', 0, 1439),
  _intCase('census_surveys', 'end_minute', 0, 1439),
  _intCase('census_surveys', 'temperature_f', -200, 200),
  _intCase('census_surveys', 'wind_mph', 0, 1000),
  _intCase('census_surveys', 'cloud_cover_pct', 0, 100),
  _keyCase('census_counts', 'species_key'),
  _keyCase('census_counts', 'class_key'),
  _intCase('census_counts', 'count', 0, 1000000000, nullable: false),
  _keyCase('harvest_records', 'species_key'),
  _intCase('harvest_records', 'quantity', 1, 1000000, nullable: false),
  (
    table: 'harvest_records',
    column: 'sex',
    check: _checkOf('harvest_records', 'sex'),
    refused: [
      ('another word', 'other'),
      ('capitalized', 'Male'),
      ('a letter', 'm'),
      ('blank', ''),
      ('a number', 1),
    ],
    accepted: [null, 'male', 'female'],
  ),
  _realCase(
    'harvest_records',
    'age_years',
    lowestRefused: -0.1,
    lowestAccepted: 0,
    highest: 1000,
    justAbove: 1000.1,
  ),
  _realCase(
    'harvest_records',
    'weight_lb',
    lowestRefused: 0,
    lowestAccepted: 0.1,
    highest: 1000000,
    justAbove: 1000000.1,
  ),
  _yesNoCase('harvest_records', 'lactating'),
  (
    table: 'harvest_records',
    column: 'measurements',
    check: _checkOf('harvest_records', 'measurements'),
    refused: [
      ('invalid JSON', '{"points_left": 8'),
      ('text', 'abc'),
      ('empty', ''),
      ('a JSON array', '[]'),
      ('a JSON array of numbers', '[8, 9]'),
      ('a JSON number', '5'),
      ('a JSON string', '"x"'),
      ('JSON null', 'null'),
      ('null', null),
    ],
    accepted: [
      '{}',
      '{"points_left": 8, "inside_spread_in": 17.375}',
      '{"beard_in": 10.5, "points_left": "eight", "x": [1]}',
    ],
  ),
  (
    table: 'route_visibility',
    column: 'effective_from',
    check: _checkOf('route_visibility', 'effective_from'),
    refused: [
      ('slashes', '2026/09/01'),
      ('short', '2026-9-1'),
      ('with a time', '2026-09-01T00:00'),
      ('a two-digit year', '26-09-01'),
      ('blank', ''),
    ],
    // The shape only: a date that isn't a real one is read tolerantly.
    accepted: [null, '2026-09-01', '2026-02-30'],
  ),
  _realCase(
    'route_visibility',
    'visible_acres',
    lowestRefused: 0,
    lowestAccepted: 0.01,
    highest: 10000000,
    justAbove: 10000000.01,
  ),
  (
    table: 'route_visibility',
    column: 'readings',
    check: _checkOf('route_visibility', 'readings'),
    refused: [('invalid JSON', '[[120, 80],'), ('text', 'abc'), ('empty', '')],
    // Valid JSON of any shape: one that isn't a list of pairs of numbers
    // is read as no readings (D16).
    accepted: [null, '[]', '[[120, 80], [95.5, 0]]', '{"a": 1}', '"x"'],
  ),
  _realCase(
    'route_visibility',
    'route_miles',
    lowestRefused: 0,
    lowestAccepted: 0.01,
    highest: 100000,
    justAbove: 100000.01,
  ),
  _keyCase('property_species', 'species_key'),
  _yesNoCase('property_species', 'listed'),
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// Builds the version 6 database, upgrades it with the app's
  /// `AppDatabase` (checked by drift's verifier against a new version 7
  /// schema), and returns the tables and rows before, and the rows after.
  Future<(List<String>, _Rows, _Rows)> upgrade() async {
    final schema = await verifier.schemaAt(6);
    final old = v6.DatabaseAtV6(schema.newConnection());
    for (final (sql, args) in _v6Data()) {
      await old.customStatement(sql, args);
    }
    final tables = await _tables(old);
    final before = await _snapshot(old, tables);
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 7);
    expect(await db.foreignKeyProblems(), 0);
    await db.close();

    final upgraded = v7.DatabaseAtV7(schema.newConnection());
    addTearDown(upgraded.close);
    expect(await _userVersion(upgraded), 7);
    final after = await _snapshot(upgraded, [...tables, ..._newTables]);
    return (tables, before, after);
  }

  test('S07-1 AC1 to AC4: a fresh database is version 7, with the five '
      'census tables as design 6.2 has them: the common columns, the typed '
      'and required columns with their defaults, their foreign keys, their '
      'CHECKs only, the seven indexes, no UNIQUE', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    // S17-1 (2026-12-29): now 10.
    expect(db.schemaVersion, 10);
    await _expectVersion7Shape(db);
  });

  test(
    'S07-1 AC5 (D63): each INTEGER and REAL column of the five tables is '
    'named by exactly one CHECK, which states its type and its range '
    'together; every CHECK names one column (none spans two merge '
    'fields); and the database holds every CHECK the tables declare',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final declared = <String, List<String>>{
        'census_surveys': db.censusSurveys.customConstraints,
        'census_counts': db.censusCounts.customConstraints,
        'harvest_records': db.harvestRecords.customConstraints,
        'route_visibility': db.routeVisibility.customConstraints,
        'property_species': db.propertySpecies.customConstraints,
      };
      expect(declared.keys, _newTables);
      var numbers = 0;
      for (final shape in _shapes) {
        final table = shape.table;
        expect(declared[table], shape.checks, reason: table);
        final sql = _squeezed(await _tableSql(db, table));
        final columns = [
          for (final c
              in await db.customSelect('PRAGMA table_info($table)').get())
            (c.read<String>('name'), c.read<String>('type')),
        ];
        for (final check in shape.checks) {
          expect(sql, contains(_squeezed(check)), reason: check);
          final named = [
            for (final (name, _) in columns)
              if (RegExp('\\b$name\\b').hasMatch(check)) name,
          ];
          expect(named, hasLength(1), reason: '$table: $check');
        }
        for (final (name, type) in columns) {
          if (type != 'INTEGER' && type != 'REAL') continue;
          numbers++;
          final checks = [
            for (final check in shape.checks)
              if (RegExp('\\b$name\\b').hasMatch(check)) check,
          ];
          expect(checks, hasLength(1), reason: '$table.$name');
          expect(
            checks.single,
            contains("typeof($name) = '${type.toLowerCase()}'"),
            reason: '$table.$name states its type',
          );
          expect(
            checks.single,
            anyOf(contains('BETWEEN'), contains('IN (0, 1)'), contains('<=')),
            reason: '$table.$name states its range',
          );
        }
      }
      // start, end, temperature, wind, cloud; count; quantity, age, weight,
      // lactating; acres, miles; listed.
      expect(numbers, 13);
    },
  );

  test('S07-1 AC5: the ranges fixed by definition are exact and the others '
      "are Q250's widest (never a form's narrower range)", () {
    String check(String table, String column) => _checkOf(table, column);
    expect(
      check('census_surveys', 'start_minute'),
      contains('BETWEEN 0 AND 1439'),
    );
    expect(
      check('census_surveys', 'end_minute'),
      contains('BETWEEN 0 AND 1439'),
    );
    expect(
      check('census_surveys', 'cloud_cover_pct'),
      contains('BETWEEN 0 AND 100'),
    );
    expect(check('harvest_records', 'lactating'), contains('IN (0, 1)'));
    expect(check('property_species', 'listed'), contains('IN (0, 1)'));
    expect(
      check('census_counts', 'count'),
      contains('BETWEEN 0 AND 1000000000)'),
    );
    expect(
      check('harvest_records', 'quantity'),
      contains('BETWEEN 1 AND 1000000)'),
    );
    expect(
      check('census_surveys', 'temperature_f'),
      contains('BETWEEN -200 AND 200'),
    );
    expect(
      check('census_surveys', 'wind_mph'),
      contains('BETWEEN 0 AND 1000)'),
    );
    expect(
      check('harvest_records', 'age_years'),
      contains('age_years >= 0 AND age_years <= 1000)'),
    );
    expect(
      check('harvest_records', 'weight_lb'),
      contains('weight_lb > 0 AND weight_lb <= 1000000'),
    );
    expect(
      check('route_visibility', 'visible_acres'),
      contains('visible_acres > 0 AND visible_acres <= 10000000'),
    );
    expect(
      check('route_visibility', 'route_miles'),
      contains('route_miles > 0 AND route_miles <= 100000'),
    );
  });

  group('S07-1 AC6: each CHECK, one test each', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      for (final (sql, args) in _parents()) {
        await db.customStatement(sql, args);
      }
    });
    tearDown(() => db.close());

    test('S07-1 AC6: the cases cover every CHECK of the five tables once', () {
      expect(
        [for (final c in _checkCases) c.check],
        [for (final shape in _shapes) ...shape.checks],
      );
    });

    var n = 0;
    for (final c in _checkCases) {
      test(
        'S07-1 AC6: ${c.table}.${c.column}: ${c.check} refuses '
        '${[for (final (why, _) in c.refused) why].join(', ')}; and '
        'takes ${c.accepted.map((v) => v is String ? '"$v"' : '$v').join(', ')}',
        () async {
          Future<void> insert(Object? value) {
            final (sql, args) = _row(c.table, 'row-${n++}', {
              ..._base[c.table]!,
              c.column: value,
            });
            return db.customStatement(sql, args);
          }

          for (final (why, value) in c.refused) {
            await expectLater(
              insert(value),
              throwsA(isA<SqliteException>()),
              reason: '$why: $value',
            );
          }
          for (final value in c.accepted) {
            await insert(value);
          }
          final stored = await db
              .customSelect(
                'SELECT ${c.column} AS v, typeof(${c.column}) AS t '
                'FROM ${c.table} WHERE id LIKE ?',
                variables: [Variable<String>('row-%')],
              )
              .get();
          expect(stored, hasLength(c.accepted.length));
          for (final row in stored) {
            final type = row.read<String>('t');
            final declared = _shapes
                .firstWhere((s) => s.table == c.table)
                .columns[c.column]!
                .$1;
            if (row.data['v'] == null) continue;
            expect(type, switch (declared) {
              'INTEGER' => 'integer',
              'REAL' => 'real',
              _ => 'text',
            }, reason: '${c.column} stored as its type');
          }
        },
      );
    }

    test('S07-1 AC3: a harvest record with no quantity and no measurements '
        'takes 1 and {}', () async {
      final (sql, args) = _row('harvest_records', 'defaults', {
        ..._base['harvest_records']!,
      });
      await db.customStatement(sql, args);
      final row = await db
          .customSelect(
            'SELECT quantity, measurements FROM harvest_records '
            "WHERE id = 'defaults'",
          )
          .getSingle();
      expect(row.data, {'quantity': 1, 'measurements': '{}'});
    });

    test('S07-1 AC1 to AC4: each foreign key is checked, and two rows for '
        'one entry, line or species are taken (no UNIQUE, D8)', () async {
      for (final (table, column) in [
        ('census_surveys', 'property_id'),
        ('census_surveys', 'log_entry_id'),
        ('census_counts', 'property_id'),
        ('census_counts', 'survey_id'),
        ('harvest_records', 'log_entry_id'),
        ('route_visibility', 'map_feature_id'),
        ('property_species', 'property_id'),
      ]) {
        final (sql, args) = _row(table, 'missing-$table-$column', {
          ..._base[table]!,
          column: 'missing',
        });
        await expectLater(
          db.customStatement(sql, args),
          throwsA(isA<SqliteException>()),
          reason: '$table.$column',
        );
      }
      for (final table in _newTables) {
        for (final i in [1, 2]) {
          final (sql, args) = _row(table, 'twice-$i', _base[table]!);
          await db.customStatement(sql, args);
        }
        final count = await db
            .customSelect(
              "SELECT COUNT(*) AS n FROM $table WHERE id LIKE 'twice-%'",
            )
            .getSingle();
        expect(count.read<int>('n'), 2, reason: table);
      }
    });
  });

  test('S07-1 AC10: the committed make-migrations files cover version 7: '
      'the schema dump and the generated version 7 helper', () {
    // S10-1, S15-4, S17-1 (2026-12-29): and versions 8 to 10.
    expect(GeneratedHelper.versions, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    expect(
      File('drift_schemas/app_database/drift_schema_v7.json').existsSync(),
      isTrue,
    );
  });

  test('S07-1 AC10: from6To7 keeps every value of a version 6 database with '
      'properties, plans, entries, photos, documents, features with '
      'placements, a boundary, owners, accounts, answers and a built '
      "report's row, byte for byte; the five new tables are empty; the "
      "foreign key check, integrity_check and drift's schema check for 6 to "
      '7 pass', () async {
    final (tables, before, after) = await upgrade();
    expect(tables, hasLength(21));
    for (final table in _newTables) {
      expect(tables, isNot(contains(table)));
    }
    for (final table in tables) {
      expect(before[table], isNotEmpty, reason: '$table has no row');
      expect(after[table], before[table], reason: table);
    }
    for (final (table, count) in [
      ('properties', 2),
      ('log_entries', 2),
      ('photos', 2),
      ('documents', 2),
      ('map_features', 2),
      ('map_feature_placements', 2),
      ('property_boundaries', 1),
      ('file_states', 4),
      ('report_answers', 2),
      ('reports', 1),
    ]) {
      expect(before[table], hasLength(count), reason: table);
    }
    for (final table in _newTables) {
      expect(after[table], isEmpty, reason: table);
    }
    expect(after.keys.toSet(), {...tables, ..._newTables});

    // A version 6 file opened by this build is upgraded on open.
    final schema = await verifier.schemaAt(6);
    final old = v6.DatabaseAtV6(schema.newConnection());
    for (final (sql, args) in _v6Data()) {
      await old.customStatement(sql, args);
    }
    await old.close();
    final opened = AppDatabase(schema.newConnection());
    addTearDown(opened.close);
    // S17-1 (2026-12-29): now 10.
    expect(await opened.storedSchemaVersion(), 10);
    final integrity = await opened
        .customSelect('PRAGMA integrity_check')
        .getSingle();
    expect(integrity.data.values.single, 'ok');
    expect(await opened.foreignKeyProblems(), 0);
    // S10-1 (2026-12-22): and on to version 8, which adds one. S15-4
    // (2026-12-25): and version 9, which adds one. S17-1 (2026-12-29): and
    // version 10, which adds two.
    expect(
      await _tables(opened),
      [
        ...tables,
        ..._newTables,
        'entry_details',
        'feature_practices',
        'nest_box_checks',
        'feature_facts',
      ]..sort(),
    );
  });

  test('S07-1 AC10: a database upgraded from version 6 has the same version '
      '7 schema as a fresh one', () async {
    final schema = await verifier.schemaAt(6);
    final old = v6.DatabaseAtV6(schema.newConnection());
    for (final (sql, args) in _v6Data()) {
      await old.customStatement(sql, args);
    }
    await old.close();
    final upgraded = AppDatabase(schema.newConnection());
    addTearDown(upgraded.close);
    await _expectVersion7Shape(upgraded);
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    expect(await upgraded.schemaShape(), await fresh.schemaShape());
  });

  test('S07-1 AC10: on the upgraded file the census rows are stored and the '
      'CHECKs hold, as on a fresh one', () async {
    final schema = await verifier.schemaAt(6);
    final old = v6.DatabaseAtV6(schema.newConnection());
    for (final (sql, args) in _v6Data()) {
      await old.customStatement(sql, args);
    }
    await old.close();
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    for (final (sql, args) in [
      _row('census_surveys', _survey, _base['census_surveys']!),
      for (final table in _newTables.skip(1))
        _row(table, 'row-$table', _base[table]!),
    ]) {
      await db.customStatement(sql, args);
    }
    final (sql, args) = _row('census_counts', 'fraction', {
      ..._base['census_counts']!,
      'count': 1.5,
    });
    await expectLater(
      db.customStatement(sql, args),
      throwsA(isA<SqliteException>()),
    );
    expect(await db.foreignKeyProblems(), 0);
  });

  group('S07-1 AC11: a v0.6.0 backup', () {
    late Directory tmp;
    late BackupApp source;
    late BackupApp phone;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('s07_1_backup_');
      source = BackupApp(Directory(p.join(tmp.path, 'source')));
      phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    });
    tearDown(() async {
      await source.close();
      await phone.close();
      await tmp.delete(recursive: true);
    });

    test('S07-1 AC11: a schema 6 backup is upgraded through from6To7 as it '
        'is restored, with every row, photo, document and built report as '
        'it was, and the five new tables empty', () async {
      final file = File(p.join(tmp.path, 'v6', databaseEntryName));
      file.parent.createSync(recursive: true);
      final old = v6.DatabaseAtV6(NativeDatabase(file));
      for (final (sql, args) in _v6Data()) {
        await old.customStatement(sql, args);
      }
      await old.customStatement('PRAGMA user_version = 6');
      final tables = await _tables(old);
      final before = await _snapshot(old, tables);
      await old.close();
      final bytes = file.readAsBytesSync();
      final manifest = BackupManifest(
        createdAt: backupTime,
        schemaVersion: 6,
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
      );
      expect(manifest.format, 1, reason: "the backup's format doesn't change");
      final zip = writeZip(p.join(tmp.path, 'v6.zip'), [
        ArchiveFile.string(manifestEntryName, manifest.encode()),
        ArchiveFile.bytes(databaseEntryName, bytes),
        for (final MapEntry(key: path, value: data) in _files.entries)
          ArchiveFile.bytes(path, data),
      ]);

      final service = phone.service();
      await service.restore(await service.prepareRestore(zip));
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
    });
  });
}
