// S03-7 AC2, AC19 and AC22: upgrading a version 2 database (v0.2.0) to
// version 3. The version 2 file is built from the committed v2 schema dump
// (drift_schemas/app_database/drift_schema_v2.json, through the generated
// `DatabaseAtV2`), filled with raw SQL, upgraded by the app's own
// `AppDatabase`, checked by drift's schema verifier against a new version 3
// schema, and read back raw, value by value.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import 'generated/schema.dart';
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
const _t0 = '2026-03-14T10:30:15.123Z';
const _t1 = '2026-03-15T08:00:00.000Z';
const _t2 = '2026-03-16T09:15:30.500Z';

const _v2Tables = [
  'properties',
  'documents',
  'plan_versions',
  'planned_practices',
  'log_entries',
  'practice_completions',
  'local_settings',
  'plan_documents',
  'changes',
  'reminders',
];

const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

/// The properties of AC19 and AC22, by id: (owners, account_numbers,
/// county_fips, county).
const _properties = <String, (String, String, String?, String?)>{
  // AC19's and AC22's first property.
  'property-1': (
    '["Jane Doe","John Doe"]',
    '["R12345","0012-0004-0010-00"]',
    '48299',
    'Llano County',
  ),
  // No owners; Sprint 1's free-text county, no FIPS code.
  'property-2': ('[]', '["R1"]', null, 'llano'),
  // Blank items are skipped.
  'property-3': ('["","Ann Lee"]', '["","  ","R9"]', '48053', 'Burnet County'),
  // Not a JSON list of strings: no rows, and the upgrade goes on.
  'property-4': ('{"name":"Jane"}', '["R1",7]', '48299', 'Llano County'),
  'property-5': ('not json', '[]', null, null),
};

/// Version 2 data: AC2's property with an active plan, two plan files,
/// entries, entry changes, a reminder and settings, and AC19's and AC22's
/// properties.
List<(String, List<Object?>)> _v2Data() => [
  for (final MapEntry(key: id, value: (owners, accounts, fips, county))
      in _properties.entries)
    (
      'INSERT INTO properties ($_stamps, name, county, county_fips, '
          'appraisal_district, total_acres, wildlife_acres, ecoregion, '
          'ecoregion_key, account_numbers, owners, report_required, '
          'report_due_month, report_due_day) '
          'VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        _t0,
        _user,
        id == 'property-1' ? _t1 : _t0,
        id == 'property-1' ? _other : _user,
        'Ranch $id',
        county,
        fips,
        fips == null ? null : 'Llano CAD',
        1250.0,
        1200.5,
        'Edwards Plateau',
        'edwardsPlateau',
        accounts,
        owners,
        id == 'property-1' ? 'required' : 'unknown',
        id == 'property-1' ? 5 : null,
        id == 'property-1' ? 31 : null,
      ],
    ),
  (
    'INSERT INTO plan_versions ($_stamps, property_id, version_number, '
        'status, effective_from, start_year, end_year, target_species, '
        'preparer, prepared_by_owner, activities) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, 1, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      'version-1',
      _t0,
      _user,
      _t1,
      _user,
      'property-1',
      'active',
      '2026-01-01',
      2026,
      2028,
      '["White-tailed deer"]',
      'Jane Doe',
      0,
      '["habitatControl","census"]',
    ],
  ),
  for (final (i, deleted) in [(1, null), (2, _t2)])
    (
      'INSERT INTO documents ($_stamps, property_id, kind, file_name, '
          'local_path, mime_type, size_bytes) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'document-$i',
        _t0,
        _user,
        _t1,
        _user,
        deleted,
        'property-1',
        'planSource',
        'Plan part $i.PDF',
        'plan_files/property-1/document-$i.pdf',
        'application/pdf',
        2400000 + i,
      ],
    ),
  for (final i in [1, 2])
    (
      'INSERT INTO plan_documents ($_stamps, plan_version_id, document_id, '
          'position) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
      ['link-$i', _t0, _user, _t0, _user, 'version-1', 'document-$i', i],
    ),
  (
    'INSERT INTO planned_practices ($_stamps, plan_version_id, practice_key, '
        'activity, catalog_key, description, target_amount, unit, location, '
        'years, window_start_month, window_end_month, frequency_kind, '
        'frequency_count, sort_order) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      'practice-1',
      _t0,
      _user,
      _t0,
      _user,
      'version-1',
      'practice-key-1',
      'habitatControl',
      'prescribed_burning',
      'Prescribed burning',
      200.0,
      'acres',
      'North pasture',
      '[]',
      12,
      3,
      'once',
      null,
      0,
    ],
  ),
  for (final (i, date, deleted) in [
    (1, '2026-01-15', null),
    (2, '2026-02-01', null),
    (3, '2026-08-20', _t2),
  ])
    (
      'INSERT INTO log_entries ($_stamps, property_id, practice_key, '
          'activity, plan_version_id, start_date, end_date, amount, unit, '
          'description, hours, cost_cents, performed_by, notes) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'entry-$i',
        _t1,
        _user,
        i == 1 ? _t2 : _t1,
        _user,
        deleted,
        'property-1',
        i == 3 ? null : 'practice-key-1',
        i == 3 ? 'supplementalWater' : 'habitatControl',
        'version-1',
        date,
        date,
        i == 1 ? 12.5 : null,
        i == 1 ? 'acres' : null,
        i == 3 ? 'Filled the trough' : null,
        3.25,
        125000,
        'Pat',
        i == 2 ? 'Second pass' : null,
      ],
    ),
  for (final (i, field, before, after) in [
    (1, 'amount', '10.0', '12.5'),
    (2, 'notes', null, '"Burned the north unit"'),
  ])
    (
      'INSERT INTO changes ($_stamps, table_name, row_id, field, old_value, '
          'new_value) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?)',
      [
        'change-$i',
        _t2,
        _user,
        _t2,
        _user,
        'log_entries',
        'entry-1',
        field,
        before,
        after,
      ],
    ),
  (
    'INSERT INTO practice_completions ($_stamps, property_id, practice_key, '
        'year) VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?)',
    [
      'completion-1',
      _t2,
      _user,
      _t2,
      _user,
      'property-1',
      'practice-key-1',
      2026,
    ],
  ),
  (
    'INSERT INTO reminders ($_stamps, property_id, owner_id, practice_key, '
        'title, rule_kind, weekdays, day_of_month, time_of_day, enabled) '
        'VALUES (?, ?, ?, ?, ?, NULL, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      'reminder-1',
      _t1,
      _user,
      _t1,
      _user,
      'property-1',
      _user,
      null,
      'Fill the feeders',
      'weekly',
      '[1,4]',
      null,
      420,
      1,
    ],
  ),
  for (final (i, key, value) in [
    (1, 'currentUserId', _user),
    (2, 'lastPropertyId', 'property-1'),
    (3, 'deviceId', '3f8b2c1e-5d4a-4b6c-9e7f-1a2b3c4d5e6f'),
  ])
    (
      'INSERT INTO local_settings ($_stamps, key, value) '
          'VALUES (?, ?, ?, ?, ?, NULL, ?, ?)',
      ['setting-$i', _t0, _user, _t0, _user, key, value],
    ),
];

typedef _Rows = Map<String, List<Map<String, Object?>>>;

Future<_Rows> _snapshot(GeneratedDatabase db, Iterable<String> tables) async =>
    {
      for (final table in tables)
        table: [
          for (final row in await db
              .customSelect('SELECT * FROM $table ORDER BY id')
              .get())
            row.data,
        ],
    };

/// The columns version 3 adds to version 2 tables, with their value on an
/// upgraded row.
const _newColumns = <String, Map<String, Object?>>{
  'properties': {
    'boundary': null,
    'location_description': null,
    'legal_description': null,
    'additional_counties': '[]',
    'high_fence': null,
    'high_fence_note': null,
    'address_street': null,
    'address_city': null,
    'address_state': null,
    'address_zip': null,
    'map_point': null,
  },
  'documents': {'content_hash': null},
  'log_entries': {
    'logged_latitude': null,
    'logged_longitude': null,
    'logged_accuracy_m': null,
  },
  'changes': {'device_id': null, 'seq': null, 'property_id': null},
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// Builds AC2's version 2 database, upgrades it with the app's
  /// `AppDatabase` (checked by drift's verifier against a new version 3
  /// schema), and returns the rows before and after.
  Future<(_Rows, _Rows)> upgrade({
    List<(String, List<Object?>)> extra = const [],
  }) async {
    final schema = await verifier.schemaAt(2);
    final old = v2.DatabaseAtV2(schema.newConnection());
    for (final (sql, args) in [..._v2Data(), ...extra]) {
      await old.customStatement(sql, args);
    }
    final before = await _snapshot(old, _v2Tables);
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    await db.close();

    final upgraded = v3.DatabaseAtV3(schema.newConnection());
    final after = await _snapshot(upgraded, [
      ..._v2Tables,
      'photos',
      'file_states',
      'map_features',
      'entry_features',
      'property_owners',
      'appraisal_accounts',
    ]);
    final version = await upgraded
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.read<int>('user_version'), 3);
    await upgraded.close();
    return (before, after);
  }

  test('S03-7 AC2: every row and value of a version 2 database is unchanged '
      'in version 3, the rebuilt documents and log_entries included; the new '
      'columns are null, the new tables empty, and the schema equals a new '
      'version 3 one', () async {
    final (before, after) = await upgrade();
    for (final table in _v2Tables) {
      expect(before[table], isNotEmpty, reason: table);
      expect(
        after[table],
        [
          for (final row in before[table]!) {...row, ...?_newColumns[table]},
        ],
        reason: table,
      );
    }
    // Old changes rows have no device, order or property.
    for (final change in after['changes']!) {
      expect(change['device_id'], isNull);
      expect(change['seq'], isNull);
      expect(change['property_id'], isNull);
    }
    for (final table in [
      'photos',
      'file_states',
      'map_features',
      'entry_features',
    ]) {
      expect(after[table], isEmpty, reason: table);
    }
  });

  test('S03-7 AC19: owners become property_owners rows at positions 1 to '
      'n, with derived ids and the property\'s stamps; blank names are '
      'skipped, and a list that can\'t be read gives none', () async {
    final (before, after) = await upgrade();
    final owners = after['property_owners']!;
    Map<String, Object?> owner(String propertyId, int position, String name) {
      final property = before['properties']!.singleWhere(
        (p) => p['id'] == propertyId,
      );
      return {
        'id': derivedId(['property_owners', propertyId, '$position']),
        'created_at': property['created_at'],
        'created_by': property['created_by'],
        'updated_at': property['updated_at'],
        'updated_by': property['updated_by'],
        'deleted_at': null,
        'property_id': propertyId,
        'position': position,
        'name': name,
        'mailing_street': null,
        'mailing_city': null,
        'mailing_state': null,
        'mailing_zip': null,
        'phone': null,
      };
    }

    expect(
      owners,
      unorderedEquals([
        owner('property-1', 1, 'Jane Doe'),
        owner('property-1', 2, 'John Doe'),
        owner('property-3', 1, 'Ann Lee'),
      ]),
    );
    // The first property's are stamped with its own (updated by another
    // user), not the upgrade's.
    final jane = owners.singleWhere((o) => o['name'] == 'Jane Doe');
    expect(jane['updated_at'], _t1);
    expect(jane['updated_by'], _other);
    expect(
      jane['id'],
      derivedId(['property_owners', 'property-1', '1']),
      reason: 'the same id on every phone',
    );
    // Every property's owners and the other new columns: unchanged, `[]`
    // and null (checked value by value in AC2's test).
    for (final property in after['properties']!) {
      final old = before['properties']!.singleWhere(
        (p) => p['id'] == property['id'],
      );
      expect(property['owners'], old['owners']);
      expect(property['additional_counties'], '[]');
    }
  });

  test('S03-7 AC22: account numbers become appraisal_accounts rows at '
      'positions 1 to n, in the property\'s county, with derived ids and the '
      'property\'s stamps; blank numbers are skipped, and a list that can\'t '
      'be read gives none', () async {
    final (before, after) = await upgrade();
    Map<String, Object?> account(
      String propertyId,
      int position,
      String number,
      String? fips,
    ) {
      final property = before['properties']!.singleWhere(
        (p) => p['id'] == propertyId,
      );
      return {
        'id': derivedId(['appraisal_accounts', propertyId, '$position']),
        'created_at': property['created_at'],
        'created_by': property['created_by'],
        'updated_at': property['updated_at'],
        'updated_by': property['updated_by'],
        'deleted_at': null,
        'property_id': propertyId,
        'position': position,
        'account_number': number,
        'county_fips': fips,
      };
    }

    expect(
      after['appraisal_accounts'],
      unorderedEquals([
        account('property-1', 1, 'R12345', '48299'),
        account('property-1', 2, '0012-0004-0010-00', '48299'),
        // No FIPS code (Sprint 1's free-text county): no county.
        account('property-2', 1, 'R1', null),
        account('property-3', 1, 'R9', '48053'),
      ]),
    );
    for (final property in after['properties']!) {
      final old = before['properties']!.singleWhere(
        (p) => p['id'] == property['id'],
      );
      expect(property['account_numbers'], old['account_numbers']);
    }
  });

  test('S03-7 AC19, AC22: a deleted property\'s owners and accounts take its '
      'deletion (D3)', () async {
    final (_, after) = await upgrade(
      extra: [
        (
          'INSERT INTO properties ($_stamps, name, account_numbers, owners, '
              'report_required) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'property-6',
            _t0,
            _user,
            _t2,
            _user,
            _t2,
            'Sold ranch',
            '["R6"]',
            '["Old Owner"]',
            'unknown',
          ],
        ),
      ],
    );
    final owner = after['property_owners']!.singleWhere(
      (o) => o['property_id'] == 'property-6',
    );
    final account = after['appraisal_accounts']!.singleWhere(
      (a) => a['property_id'] == 'property-6',
    );
    expect(owner['deleted_at'], _t2);
    expect(account['deleted_at'], _t2);
  });

  test('S03-7 AC10, D9: a version 2 entry date that the new format CHECK '
      'refuses (only another writer could store one) stops the upgrade, which '
      'leaves version 2 as it was, in one transaction', () async {
    final schema = await verifier.schemaAt(2);
    final old = v2.DatabaseAtV2(schema.newConnection());
    for (final (sql, args) in _v2Data()) {
      await old.customStatement(sql, args);
    }
    // Only another writer could store this; the app's converter can't.
    await old.customStatement(
      "UPDATE log_entries SET start_date = '2026-1-15', end_date = '2026-1-15' "
      "WHERE id = 'entry-1'",
    );
    final before = await _snapshot(old, _v2Tables);
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await expectLater(db.customSelect('SELECT 1').get(), throwsA(anything));
    await db.close();

    final check = v2.DatabaseAtV2(schema.newConnection());
    addTearDown(check.close);
    final version = await check.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);
    expect(await _snapshot(check, _v2Tables), before);
    final tables = await check
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    expect(
      tables.map((t) => t.read<String>('name')),
      isNot(contains('map_features')),
    );
  });
}
