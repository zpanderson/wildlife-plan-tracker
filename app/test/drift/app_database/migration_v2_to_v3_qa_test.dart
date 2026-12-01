// QA, Sprint 3 round 7: S03-7 AC2, AC19 and AC22, the 2 to 3 upgrade with
// real-looking version 2 data. Each version 2 file is built from the
// committed v2 schema dump, filled with raw SQL, and upgraded by the app's
// own AppDatabase, which drift's verifier checks against a new version 3.
//
// - owners and account lists with blanks, odd JSON, odd types, unicode,
//   long and many items;
// - two phones upgrading the same file make the same rows (D1, D9);
// - every value of every version 2 table, compared with quote(), so a
//   value's type counts too;
// - what a reference the new foreign key refuses does to the upgrade.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import 'generated/schema.dart';
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _t0 = '2025-03-14T10:30:15.123Z';
const _t1 = '2025-12-31T23:59:59.999Z';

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

/// Every column of every row of [table], each as SQLite's quote() gives it
/// (`1250.0`, `'text'`, `X'5B5D'`, `NULL`), so a changed type shows.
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

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// A version 2 database filled by [statements], upgraded by the app.
  /// Returns the rows (quoted) of each v2 table before, by table and
  /// column, and the version 3 connection, open.
  Future<(Map<String, List<Map<String, Object?>>>, v3.DatabaseAtV3)> upgrade(
    List<(String, List<Object?>)> statements,
  ) async {
    final schema = await verifier.schemaAt(2);
    final old = v2.DatabaseAtV2(schema.newConnection());
    for (final (sql, args) in statements) {
      await old.customStatement(sql, args);
    }
    final before = {
      for (final table in _v2Tables) table: await _quoted(old, table),
    };
    await old.close();
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);
    await db.close();
    final upgraded = v3.DatabaseAtV3(schema.newConnection());
    addTearDown(upgraded.close);
    return (before, upgraded);
  }

  (String, List<Object?>) property(
    String id, {
    Object? owners = '[]',
    Object? accounts = '[]',
    String? fips,
    String? deleted,
    Object? totalAcres,
  }) => (
    'INSERT INTO properties (id, created_at, created_by, updated_at, '
        'updated_by, deleted_at, name, county_fips, total_acres, '
        'account_numbers, owners) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      _t0,
      _user,
      _t1,
      _user,
      deleted,
      'Ranch $id',
      fips,
      totalAcres,
      accounts,
      owners,
    ],
  );

  Future<Map<String, List<(int, String)>>> ownersByProperty(
    GeneratedDatabase db,
    String table,
    String column,
  ) async {
    final found = <String, List<(int, String)>>{};
    for (final row
        in await db
            .customSelect(
              'SELECT property_id, position, $column AS v, id FROM $table '
              'ORDER BY property_id, position',
            )
            .get()) {
      final propertyId = row.read<String>('property_id');
      final position = row.read<int>('position');
      expect(
        row.read<String>('id'),
        derivedId([table, propertyId, '$position']),
      );
      found.putIfAbsent(propertyId, () => []).add((
        position,
        row.read<String>('v'),
      ));
    }
    return found;
  }

  test('QA S03-7 AC19 AC22: owners and account lists that are odd JSON, an '
      'odd type, or hold a non-string give no rows; blanks (spaces, a tab, '
      'a no-break space) are skipped; unicode, quotes, inner spaces, '
      'repeats, a 5,000-character name and 60 owners are copied as stored, '
      'at positions 1 to n; and the upgrade succeeds', () async {
    final long = 'L' * 5000;
    final many = [for (var i = 1; i <= 60; i++) '"Owner $i"'].join(',');
    final (_, db) = await upgrade([
      property('a-null', owners: 'null', accounts: 'null'),
      property('b-string', owners: '"Jane"', accounts: '"R1"'),
      property('c-nested', owners: '[["Jane"]]', accounts: '[["R1"]]'),
      property('d-null-item', owners: '["Ann",null]', accounts: '["R1",null]'),
      property('e-number', owners: 5, accounts: 7),
      property('f-blob', owners: Uint8List.fromList('["Ann"]'.codeUnits)),
      property('g-object', owners: '{"0":"Ann"}', accounts: '{}'),
      property('h-truncated', owners: '["Ann"', accounts: '["R1",'),
      property(
        'i-blanks',
        owners: '["", " ", "\\t", "\\u00a0", "Ann Lee"]',
        accounts: '["\\n", "R9"]',
        fips: '48053',
      ),
      property(
        'j-kept',
        owners:
            ' [ "O\'Brien" , "José Ñúñez", "  Pat  ", "Zoë 👩‍🌾", '
            '"Pat \\"Red\\" Smith" ] ',
        accounts: '["R1", "R1", "r1 ", "0012-0004-0010-00"]',
        fips: '48299',
      ),
      property('k-long', owners: '["$long"]', accounts: '["${'9' * 64}"]'),
      property('l-many', owners: '[$many]'),
    ]);
    final owners = await ownersByProperty(db, 'property_owners', 'name');
    final accounts = await ownersByProperty(
      db,
      'appraisal_accounts',
      'account_number',
    );
    expect(owners, {
      'i-blanks': [(1, 'Ann Lee')],
      'j-kept': [
        (1, "O'Brien"),
        (2, 'José Ñúñez'),
        (3, '  Pat  '),
        (4, 'Zoë 👩‍🌾'),
        (5, 'Pat "Red" Smith'),
      ],
      'k-long': [(1, long)],
      'l-many': [for (var i = 1; i <= 60; i++) (i, 'Owner $i')],
    });
    expect(accounts, {
      'i-blanks': [(1, 'R9')],
      'j-kept': [(1, 'R1'), (2, 'R1'), (3, 'r1 '), (4, '0012-0004-0010-00')],
      'k-long': [(1, '9' * 64)],
    });
    // Each property's accounts are in its county.
    final fips = await db
        .customSelect(
          'SELECT DISTINCT a.property_id, a.county_fips IS p.county_fips AS same '
          'FROM appraisal_accounts a JOIN properties p ON p.id = a.property_id',
        )
        .get();
    expect(fips.every((r) => r.read<int>('same') == 1), isTrue);
  });

  test('QA S03-7 D1 D9: two phones upgrading copies of one version 2 file '
      'make the same owner and account rows; an owner\'s and an account\'s '
      'ids at one position differ', () async {
    final statements = [
      property(
        'p1',
        owners: '["Jane","John"]',
        accounts: '["R1"]',
        fips: '48299',
      ),
    ];
    Future<List<Map<String, Object?>>> rowsOnAPhone() async {
      final (_, db) = await upgrade(statements);
      return [
        ...await _quoted(db, 'property_owners'),
        ...await _quoted(db, 'appraisal_accounts'),
      ];
    }

    final first = await rowsOnAPhone();
    final second = await rowsOnAPhone();
    expect(first, hasLength(3));
    expect(second, first);
    expect(
      derivedId(['property_owners', 'p1', '1']),
      isNot(derivedId(['appraisal_accounts', 'p1', '1'])),
    );
  });

  test('QA S03-7 AC2: every value of every version 2 table, quoted (type '
      'included), is unchanged: edge values such as 0, a whole number in a '
      'REAL column, Dec 31, long and unicode text and a soft-deleted entry '
      'with a receipt', () async {
    final long = 'Notes ✓ ${'x' * 10000}';
    final (before, db) = await upgrade([
      property('p1', owners: '["Jane"]', fips: '48299', totalAcres: 640),
      (
        'INSERT INTO log_entries (id, created_at, created_by, updated_at, '
            'updated_by, deleted_at, property_id, activity, start_date, '
            'end_date, amount, unit, description, hours, cost_cents, '
            'performed_by, notes) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'e1',
          _t0,
          _user,
          _t1,
          _user,
          _t1,
          'p1',
          'census',
          '2025-12-31',
          '2025-12-31',
          0,
          'head',
          'Count "doe" 🦌',
          0.0,
          9007199254740991,
          "O'Brien",
          long,
        ],
      ),
      (
        'INSERT INTO documents (id, created_at, created_by, updated_at, '
            'updated_by, property_id, log_entry_id, kind, file_name, '
            'local_path, mime_type, size_bytes) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'd1',
          _t0,
          _user,
          _t0,
          _user,
          'p1',
          'e1',
          'receipt',
          'Receipt (1).PDF',
          'documents/p1/d1.pdf',
          null,
          null,
        ],
      ),
      (
        'INSERT INTO local_settings (id, created_at, created_by, updated_at, '
            'updated_by, key, value) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['s1', _t0, _user, _t0, _user, 'map.filters.p1', '{"odd":true}'],
      ),
    ]);
    for (final table in _v2Tables) {
      final columns = before[table]!.isEmpty ? null : before[table]!.first.keys;
      expect(
        await _quoted(db, table, columns: columns),
        before[table],
        reason: table,
      );
    }
    expect(before['log_entries'], hasLength(1));
    expect(before['documents'], hasLength(1));
  });

  test('QA S03-7 AC2: an empty version 2 database (no rows at all) '
      'upgrades, with every new table empty', () async {
    final (_, db) = await upgrade([]);
    for (final table in [
      'map_features',
      'entry_features',
      'photos',
      'file_states',
      'property_owners',
      'appraisal_accounts',
    ]) {
      expect(await _quoted(db, table), isEmpty, reason: table);
    }
  });

  test('QA S03-7 AC2 (as it is now): a version 2 document whose '
      'log_entry_id names no entry (v0.2.0 never sets it; only another '
      'writer could) breaks the new foreign key, so the upgrade rolls back '
      'and leaves version 2 as it was, at every start', () async {
    final schema = await verifier.schemaAt(2);
    final old = v2.DatabaseAtV2(schema.newConnection());
    for (final (sql, args) in [
      property('p1'),
      (
        'INSERT INTO documents (id, created_at, created_by, updated_at, '
            'updated_by, property_id, log_entry_id, kind, file_name, '
            'local_path) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'd1',
          _t0,
          _user,
          _t0,
          _user,
          'p1',
          'no-such-entry',
          'receipt',
          'r.pdf',
          'documents/p1/d1.pdf',
        ],
      ),
    ]) {
      await old.customStatement(sql, args);
    }
    await old.close();
    for (var start = 1; start <= 2; start++) {
      final db = AppDatabase(schema.newConnection());
      await expectLater(
        db.customSelect('SELECT 1').get(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('broke 1 foreign keys'),
          ),
        ),
        reason: 'start $start',
      );
      await db.close();
      final check = v2.DatabaseAtV2(schema.newConnection());
      final version = await check
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.read<int>('user_version'), 2, reason: 'start $start');
      final tables = await check
          .customSelect(
            "SELECT name FROM sqlite_master WHERE name = 'property_owners'",
          )
          .get();
      expect(tables, isEmpty, reason: 'start $start');
      await check.close();
    }
  });
}
