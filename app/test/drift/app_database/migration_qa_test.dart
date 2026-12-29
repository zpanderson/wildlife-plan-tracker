// QA tests for S02-5 AC2: upgrading a version 1 database file to version 2.
//
// The developer's migration_test.dart checks AC2's data set through drift's
// data classes. These tests seed a more varied version 1 file with raw SQL
// (several properties and versions, Sprint 1 free text, year-end dates,
// a wrapping window, deleted rows, a version without a document and a
// document without a version), compare every raw value before and after,
// reopen the file, use it through the version 2 repositories, and probe
// what happens when an upgrade can't finish.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../core/data/data_test_helpers.dart' show ReleaseIfUnlinked;
import 'generated/schema_v1.dart' as v1;

final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

const _v1Tables = [
  'properties',
  'documents',
  'plan_versions',
  'planned_practices',
  'log_entries',
  'practice_completions',
  'local_settings',
];

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _other = 'local:99999999-8888-4777-8666-555555555555';
final _longName = 'Rancho ${'Grande y Hermoso ' * 18}'.trim();
final _longNotes = [
  'Burned the "north" unit; wind 5 mph.',
  r'Backslash \ and percent % and underscore _',
  'Line two\nLine three\ttabbed',
  'Accents: Peña, crème; emoji: \u{1F98C}',
  'x' * 3000,
].join('\n');

/// A version 1 file with the data below, built with the committed v1
/// schema (generated from drift_schemas/app_database/drift_schema_v1.json).
Future<File> _v1File(
  Directory dir, {
  bool brokenReference = false,
  List<String> extraSql = const [],
}) async {
  final file = File('${dir.path}/v1.sqlite');
  final old = v1.DatabaseAtV1(NativeDatabase(file));
  Future<void> sql(String statement, [List<Object?> args = const []]) =>
      old.customStatement(statement, args);
  const stamps =
      'id, created_at, created_by, updated_at, updated_by, deleted_at';

  // Properties: Sprint 1 free text; a long name, all optional fields null
  // and deleted; zero wildlife acres.
  await sql(
    'INSERT INTO properties ($stamps, name, county, appraisal_district, '
    'total_acres, wildlife_acres, ecoregion, account_numbers, owners) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      'property-1',
      '2025-01-02T03:04:05.006Z',
      _user,
      '2026-11-28T23:59:59.999Z',
      _other,
      null,
      'Home Ranch',
      'llano',
      'Llano CAD',
      1250.5,
      0.25,
      'Hill Country',
      '["A-1","B 2","\\"quoted\\""]',
      '["Jane Doe","John Doe"]',
    ],
  );
  await sql(
    'INSERT INTO properties ($stamps, name) VALUES (?, ?, ?, ?, ?, ?, ?)',
    [
      'property-2',
      '2025-06-01T00:00:00.000Z',
      _user,
      '2025-06-02T00:00:00.000Z',
      _user,
      '2025-06-03T00:00:00.000Z',
      _longName,
    ],
  );
  await sql(
    'INSERT INTO properties ($stamps, name, total_acres, wildlife_acres) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      'property-3',
      '2026-01-01T00:00:00.000Z',
      _user,
      '2026-01-01T00:00:00.000Z',
      _user,
      null,
      'Zero Ranch',
      10.0,
      0.0,
    ],
  );

  // Documents: the plans' files, a replaced one (deleted) and one that no
  // version links.
  for (final (id, property, name, mime, size, deleted) in [
    (
      'document-1',
      'property-1',
      'Plan 2026.PDF',
      'application/pdf',
      2400000,
      null,
    ),
    (
      'document-2',
      'property-1',
      'Plan 2025.docx',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      51234,
      null,
    ),
    (
      'document-3',
      'property-1',
      'Replaced.pdf',
      'application/pdf',
      10,
      '2026-02-01T00:00:00.000Z',
    ),
    ('document-4', 'property-3', 'Unlinked.pdf', null, null, null),
  ]) {
    await sql(
      'INSERT INTO documents ($stamps, property_id, kind, file_name, '
      'local_path, mime_type, size_bytes) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '2025-12-31T23:59:59.000Z',
        _user,
        '2026-01-01T00:00:00.001Z',
        _user,
        deleted,
        property,
        'planSource',
        name,
        'documents/$property/$id.bin',
        mime,
        size,
      ],
    );
  }

  // Plan versions: a superseded 2025 version and the active 2026 one (each
  // with a file), a deleted draft with a deleted file, and another
  // property's draft with no file.
  Future<void> version(
    String id,
    String property,
    int number,
    String status, {
    String? from,
    String? to,
    int? startYear,
    int? endYear,
    String? preparer,
    String? note,
    String activities = '[]',
    String? document,
    int? step,
    String? deleted,
    String createdAt = '2025-01-02T03:04:05.006Z',
  }) => sql(
    'INSERT INTO plan_versions ($stamps, property_id, version_number, '
    'status, effective_from, effective_to, start_year, end_year, '
    'target_species, preparer, change_note, activities, source_document_id, '
    'import_step) VALUES '
    '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    [
      id,
      createdAt,
      _user,
      '2026-03-04T05:06:07.008Z',
      _other,
      deleted,
      property,
      number,
      status,
      from,
      to,
      startYear,
      endYear,
      '["White-tailed deer","Bobwhite quail"]',
      preparer,
      note,
      activities,
      document,
      step,
    ],
  );
  await version(
    'version-1',
    'property-1',
    1,
    'superseded',
    from: '2025-01-01',
    to: '2025-12-31',
    startYear: 2025,
    endYear: 2027,
    preparer: 'TPWD biologist',
    activities: '["habitatControl","census"]',
    document: 'document-2',
    createdAt: '2025-01-02T03:04:05.006Z',
  );
  await version(
    'version-2',
    'property-1',
    2,
    'active',
    from: '2026-01-01',
    startYear: 2025,
    note: 'Added water',
    activities: '["habitatControl","census","supplementalWater"]',
    document: 'document-1',
    createdAt: '2026-01-01T00:00:00.000Z',
  );
  await version(
    'version-3',
    'property-1',
    3,
    'draft',
    document: 'document-3',
    step: 3,
    deleted: '2026-02-01T00:00:00.000Z',
    createdAt: '2026-01-15T00:00:00.000Z',
  );
  await version(
    'version-4',
    'property-3',
    1,
    'draft',
    step: 1,
    createdAt: '2026-01-01T00:00:00.000Z',
  );

  // Practices: one key carried over from version 1 to 2 (PLN-8), a window
  // that wraps the year (Dec to Feb), limited years and a "times" count.
  var practice = 0;
  for (final (versionId, key, activity, window, years, kind, count) in [
    (
      'version-1',
      'key-burn',
      'habitatControl',
      (12, 2),
      '[2025,2027]',
      'once',
      null,
    ),
    ('version-1', 'key-count', 'census', (8, 10), '[]', 'times', 3),
    (
      'version-2',
      'key-burn',
      'habitatControl',
      (12, 2),
      '[2026]',
      'once',
      null,
    ),
    ('version-2', 'key-count', 'census', (8, 10), '[]', 'times', 99),
    (
      'version-2',
      'key-water',
      'supplementalWater',
      (1, 12),
      '[]',
      'weekly',
      null,
    ),
  ]) {
    practice++;
    await sql(
      'INSERT INTO planned_practices ($stamps, plan_version_id, '
      'practice_key, activity, catalog_key, description, target_amount, '
      'unit, location, years, window_start_month, window_end_month, '
      'frequency_kind, frequency_count, sort_order) VALUES '
      '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'practice-$practice',
        '2025-01-02T03:04:05.006Z',
        _user,
        '2025-01-02T03:04:05.006Z',
        _user,
        null,
        versionId,
        key,
        activity,
        practice.isOdd ? 'prescribed_burning' : null,
        practice == 5 ? _longName : 'Practice $practice',
        practice.isOdd ? 200.25 : null,
        practice.isOdd ? 'acres' : 'each',
        practice == 1 ? 'North pasture' : null,
        years,
        window.$1,
        window.$2,
        kind,
        count,
        practice,
      ],
    );
  }

  // Entries: the last day of 2025 and the first of 2026, an unplanned
  // range, a deleted one, zero values, a long note and no version.
  var entry = 0;
  for (final (
        property,
        key,
        activity,
        version,
        start,
        end,
        amount,
        notes,
        deleted,
      )
      in [
        (
          'property-1',
          'key-burn',
          'habitatControl',
          'version-1',
          '2025-12-31',
          '2025-12-31',
          12.5,
          null,
          null,
        ),
        (
          'property-1',
          'key-burn',
          'habitatControl',
          'version-2',
          '2026-01-01',
          '2026-01-01',
          0.0,
          _longNotes,
          null,
        ),
        (
          'property-1',
          null,
          'predatorControl',
          'version-2',
          '2026-03-01',
          '2026-03-31',
          null,
          'Unplanned hog trapping',
          null,
        ),
        (
          'property-1',
          'key-water',
          'supplementalWater',
          'version-2',
          '2026-07-04',
          '2026-07-04',
          300.0,
          null,
          '2026-07-05T00:00:00.000Z',
        ),
        (
          'property-3',
          null,
          'census',
          null,
          '2024-12-31',
          '2024-12-31',
          null,
          null,
          null,
        ),
      ]) {
    entry++;
    await sql(
      'INSERT INTO log_entries ($stamps, property_id, practice_key, '
      'activity, plan_version_id, start_date, end_date, amount, unit, '
      'description, hours, cost_cents, performed_by, notes) VALUES '
      '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        'entry-$entry',
        '2026-03-14T10:30:15.123Z',
        _user,
        '2026-03-15T08:00:00.000Z',
        entry.isEven ? _other : _user,
        deleted,
        property,
        key,
        activity,
        version,
        start,
        end,
        amount,
        amount == null ? null : 'acres',
        key == null ? 'What was done' : null,
        entry == 2 ? 0.0 : 3.25,
        entry == 2 ? 0 : 125000,
        entry == 3 ? 'Neighbor\'s crew' : null,
        notes,
      ],
    );
  }

  // Done marks: one per year for the same key, one deleted.
  for (final (id, year, deleted) in [
    ('completion-1', 2025, null),
    ('completion-2', 2026, '2026-05-01T00:00:00.000Z'),
  ]) {
    await sql(
      'INSERT INTO practice_completions ($stamps, property_id, practice_key, '
      'year) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '2026-01-01T00:00:00.000Z',
        _user,
        '2026-01-01T00:00:00.000Z',
        _user,
        deleted,
        'property-1',
        'key-count',
        year,
      ],
    );
  }

  for (final (id, key, value) in [
    ('setting-1', 'currentUserId', _user),
    ('setting-2', 'lastPropertyId', 'property-1'),
  ]) {
    await sql(
      'INSERT INTO local_settings ($stamps, key, value) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '2025-01-01T00:00:00.000Z',
        'local',
        '2025-01-01T00:00:00.000Z',
        'local',
        null,
        key,
        value,
      ],
    );
  }

  if (brokenReference) {
    // Foreign keys are off on this connection, as on any connection before
    // the app's beforeOpen turns them on.
    await sql(
      'INSERT INTO log_entries ($stamps, property_id, activity, '
      'plan_version_id, start_date, end_date) VALUES '
      "(?, ?, ?, ?, ?, ?, ?, 'census', ?, '2026-01-01', '2026-01-01')",
      [
        'entry-orphan',
        '2026-01-01T00:00:00.000Z',
        _user,
        '2026-01-01T00:00:00.000Z',
        _user,
        null,
        'property-1',
        'no-such-version',
      ],
    );
  }
  for (final statement in extraSql) {
    await sql(statement);
  }
  final userVersion = await old.customSelect('PRAGMA user_version').getSingle();
  expect(userVersion.read<int>('user_version'), 1);
  await old.close();
  return file;
}

Future<Map<String, List<Map<String, Object?>>>> _rawTables(
  GeneratedDatabase db,
  List<String> tables,
) async => {
  for (final table in tables)
    table: [
      for (final row
          in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
        Map.of(row.data),
    ],
};

Future<int> _userVersion(GeneratedDatabase db) async =>
    (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
      'user_version',
    );

/// The schema as SQLite reports it: every table's columns and foreign
/// keys, and every index's columns.
Future<Map<String, Object?>> _schemaShape(GeneratedDatabase db) async {
  final shape = <String, Object?>{};
  final tables = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  for (final t in tables) {
    final name = t.read<String>('name');
    shape['$name columns'] = {
      for (final c in await db.customSelect('PRAGMA table_info($name)').get())
        '${c.data['name']} ${c.data['type']} notnull=${c.data['notnull']} '
            'default=${c.data['dflt_value']} pk=${c.data['pk']}',
    };
    shape['$name foreign keys'] = {
      for (final k
          in await db.customSelect('PRAGMA foreign_key_list($name)').get())
        '${k.data['from']}->${k.data['table']}.${k.data['to']}',
    };
  }
  final indexes = await db
      .customSelect(
        "SELECT name, tbl_name FROM sqlite_master WHERE type = 'index' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      )
      .get();
  for (final i in indexes) {
    final name = i.read<String>('name');
    shape['index $name'] = [
      i.read<String>('tbl_name'),
      for (final c in await db.customSelect('PRAGMA index_info($name)').get())
        c.data['name'],
    ];
  }
  return shape;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('qa_s02_5_migration');
  });
  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('QA S02-5 AC2: every raw value of a varied version 1 file is unchanged after the upgrade, apart from source_document_id', () async {
    final file = await _v1File(dir);
    final old = v1.DatabaseAtV1(NativeDatabase(file));
    final before = await _rawTables(old, _v1Tables);
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final after = await _rawTables(db, [..._v1Tables, 'plan_documents']);

    // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
    // S06-1 (2026-12-08): the latest version is 6. S07-1 (2026-12-12): 7.
    // S17-1 (2026-12-29): now 10.
    expect(await _userVersion(db), 10);
    for (final table in _v1Tables) {
      final oldRows = before[table]!;
      final newRows = after[table]!;
      expect(
        newRows.map((r) => r['id']),
        oldRows.map((r) => r['id']),
        reason: '$table ids',
      );
      for (final (i, oldRow) in oldRows.indexed) {
        for (final MapEntry(key: column, :value) in oldRow.entries) {
          if (column == 'source_document_id') continue;
          final newValue = newRows[i][column];
          // Equal, and stored with the same SQLite type (REAL stays REAL).
          expect(
            (newValue, newValue.runtimeType),
            (value, value.runtimeType),
            reason: '$table ${oldRow['id']} $column',
          );
        }
      }
    }
    expect(
      before['log_entries']!.firstWhere((r) => r['id'] == 'entry-2')['notes'],
      _longNotes,
    );

    // The new columns: null, except report_required and prepared_by_owner.
    for (final row in after['properties']!) {
      for (final column in [
        'county_fips',
        'appraisal_district_website',
        'appraisal_district_phone',
        'appraisal_district_address',
        'ecoregion_key',
        'report_due_month',
        'report_due_day',
      ]) {
        expect(row[column], isNull, reason: '${row['id']} $column');
      }
      expect(row['report_required'], 'unknown');
    }
    for (final row in after['plan_versions']!) {
      expect(row.containsKey('source_document_id'), isFalse);
      expect(row['prepared_by_owner'], 0);
      expect(row['based_on_version_id'], isNull);
    }

    // One link per version that had a source document, at position 1, with
    // the version's stamps and deletion; none for version-4.
    final versions = {for (final v in before['plan_versions']!) v['id']: v};
    final links = after['plan_documents']!;
    expect(
      {for (final l in links) l['plan_version_id']: l['document_id']},
      {
        'version-1': 'document-2',
        'version-2': 'document-1',
        'version-3': 'document-3',
      },
    );
    for (final link in links) {
      final version = versions[link['plan_version_id']]!;
      expect(link['id'], matches(_uuidV4));
      expect(link['position'], 1);
      for (final column in [
        'created_at',
        'created_by',
        'updated_at',
        'updated_by',
        'deleted_at',
      ]) {
        expect(
          link[column],
          version[column],
          reason: '${link['plan_version_id']} $column',
        );
      }
    }
    expect(links.map((l) => l['id']).toSet(), hasLength(3));
    expect(await db.select(db.changes).get(), isEmpty);
    expect(await db.select(db.reminders).get(), isEmpty);
  });

  test('QA S02-5 AC2: after the upgrade foreign keys are on, checked and enforced, and the schema equals a new version 2 database', () async {
    final file = await _v1File(dir);
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);

    expect(
      (await db.customSelect('PRAGMA foreign_keys').getSingle()).read<int>(
        'foreign_keys',
      ),
      1,
    );
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(
      (await db.customSelect('PRAGMA integrity_check').getSingle())
          .data
          .values
          .single,
      'ok',
    );
    // The rebuilt tables kept their names, and the references to them
    // (from documents, log_entries, plan_documents, ...) still resolve.
    final temporary = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE sql LIKE '%tmp_for_copy%' "
          "OR name LIKE 'tmp_for_copy%'",
        )
        .get();
    expect(temporary, isEmpty);
    expect(await _schemaShape(db), await _schemaShape(fresh));

    // Enforced: each of these refers to a row that doesn't exist.
    for (final statement in [
      'INSERT INTO plan_documents (id, created_at, created_by, updated_at, '
          "updated_by, plan_version_id, document_id, position) VALUES ('x1', "
          "'2026-01-01T00:00:00.000Z', 'u', '2026-01-01T00:00:00.000Z', 'u', "
          "'no-version', 'document-1', 1)",
      'INSERT INTO plan_documents (id, created_at, created_by, updated_at, '
          "updated_by, plan_version_id, document_id, position) VALUES ('x2', "
          "'2026-01-01T00:00:00.000Z', 'u', '2026-01-01T00:00:00.000Z', 'u', "
          "'version-2', 'no-document', 1)",
      "UPDATE plan_versions SET based_on_version_id = 'no-version' "
          "WHERE id = 'version-4'",
      "UPDATE log_entries SET property_id = 'no-property' WHERE id = 'entry-1'",
      "UPDATE documents SET property_id = 'no-property' "
          "WHERE id = 'document-4'",
      'INSERT INTO reminders (id, created_at, created_by, updated_at, '
          'updated_by, property_id, owner_id, title, rule_kind, weekdays, '
          "time_of_day) VALUES ('x3', '2026-01-01T00:00:00.000Z', 'u', "
          "'2026-01-01T00:00:00.000Z', 'u', 'no-property', 'u', 'T', "
          "'weekly', '[1]', 420)",
    ]) {
      await expectLater(
        db.customStatement(statement),
        throwsA(
          isA<SqliteException>().having(
            (e) => e.message,
            'message',
            contains('FOREIGN KEY constraint failed'),
          ),
        ),
        reason: statement,
      );
    }
    // A rebuilt parent can't lose a row that others refer to either:
    // properties and plan_versions are referenced after their rebuild.
    await expectLater(
      db.customStatement("DELETE FROM properties WHERE id = 'property-1'"),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement("DELETE FROM plan_versions WHERE id = 'version-2'"),
      throwsA(isA<SqliteException>()),
    );
    // The new CHECKs apply to migrated rows.
    await expectLater(
      db.customStatement(
        'UPDATE properties SET report_due_month = 2, report_due_day = 30 '
        "WHERE id = 'property-1'",
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement(
        "UPDATE plan_versions SET prepared_by_owner = 1 WHERE id = 'version-1'",
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('QA S02-5 AC2: the upgraded file reopens as version 2 without upgrading again, and the version 2 repositories work on its rows', () async {
    final file = await _v1File(dir);
    final first = AppDatabase(NativeDatabase(file));
    final linksAfterUpgrade = await _rawTables(first, ['plan_documents']);
    await first.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
    // S06-1 (2026-12-08): the latest version is 6. S07-1 (2026-12-12): 7.
    // S17-1 (2026-12-29): now 10.
    expect(await _userVersion(db), 10);
    // Same links, not copied a second time.
    expect(await _rawTables(db, ['plan_documents']), linksAfterUpgrade);

    var now = DateTime.utc(2026, 11, 29, 12);
    DateTime clock() => now;
    Future<String> user() async => _user;
    final files = PlanDocumentRepository(db, clock: clock, currentUserId: user);
    final entries = LogEntryRepository(db, clock: clock, currentUserId: user);

    expect(
      [for (final d in await files.documentsFor('version-2')) d.id],
      ['document-1'],
    );
    expect(
      [for (final d in await files.documentsFor('version-1')) d.id],
      ['document-2'],
    );
    // The deleted draft's link copied its deletion; its file stays deleted.
    expect(await files.documentsFor('version-3'), isEmpty);
    expect(await files.documentsFor('version-4'), isEmpty);
    expect(await files.releaseIfUnlinked('document-3'), isNull);
    // A migrated link takes part in the list like a new one.
    await files.link('version-2', ['document-2']);
    expect(
      [for (final l in await files.linksFor('version-2')) l.position],
      [1, 2],
    );
    await files.move('version-2', 'document-2', 1);
    expect(
      [for (final d in await files.documentsFor('version-2')) d.id],
      ['document-2', 'document-1'],
    );
    // document-2 is still linked by version-1 and version-2.
    await files.unlink('version-2', 'document-2');
    expect(await files.releaseIfUnlinked('document-2'), isNull);

    // A migrated entry can be edited, with its history recorded.
    final migrated = (await entries.getEntry('entry-1'))!;
    expect(migrated.startDate, DateTime.utc(2025, 12, 31));
    now = now.add(const Duration(hours: 1));
    final updated = await entries.update(
      'entry-1',
      EntryFields(
        propertyId: 'property-1',
        practiceKey: 'key-burn',
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2025, 12, 31),
        amount: 15,
        unit: migrated.unit,
        hours: migrated.hours,
        costCents: migrated.costCents,
      ),
    );
    expect(updated.planVersionId, 'version-1');
    final changes = await db.select(db.changes).get();
    expect(
      [for (final c in changes) (c.field, c.oldValue, c.newValue)],
      [('amount', '12.5', '15.0')],
    );
    expect(await entries.getEntry('entry-4'), isNull);
  });

  test('QA S02-5 AC2: a version 1 file with a broken reference fails to open with a StateError naming the foreign key check', () async {
    final file = await _v1File(dir, brokenReference: true);
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          allOf(contains('foreign keys'), contains('log_entries')),
        ),
      ),
    );
  });

  // NFR-4 (traced by S02-5): local writes are transactional, and nothing is
  // lost if the app is killed. The upgrade isn't one transaction, so when it
  // stops partway (here a leftover table makes its last step fail, as a
  // crash at that point would) the earlier steps stay, version 1 stays in
  // user_version, and the next start runs the whole upgrade again. Today
  // that fails with "index plan_documents_version_position already exists"
  // on every start, so the app can't open its database.
  test('QA S02-5 D02-2: an upgrade that stops partway leaves the version 1 file as it was, and the next start upgrades it', () async {
    final file = await _v1File(
      dir,
      extraSql: [
        // Drift's rebuild of plan_versions copies into this name; a table
        // already there with other columns makes that step fail.
        'CREATE TABLE tmp_for_copy_plan_versions (x TEXT)',
      ],
    );
    final old = v1.DatabaseAtV1(NativeDatabase(file));
    final before = await _rawTables(old, _v1Tables);
    final schemaBefore = await _schemaShape(old);
    await old.close();

    final failed = AppDatabase(NativeDatabase(file));
    Object? firstError;
    try {
      await failed.customSelect('SELECT 1').get();
    } catch (e) {
      firstError = e;
    }
    await failed.close();
    expect(firstError, isNotNull, reason: 'the leftover table should stop it');

    // What the failed start left behind.
    final check = v1.DatabaseAtV1(NativeDatabase(file));
    final schemaAfterFailure = await _schemaShape(check);
    final rowsAfterFailure = await _rawTables(check, _v1Tables);
    final versionAfterFailure = await _userVersion(check);
    // The cause goes away (as after a crash), and the app starts again.
    await check.customStatement('DROP TABLE tmp_for_copy_plan_versions');
    await check.close();
    final retried = AppDatabase(NativeDatabase(file));
    addTearDown(retried.close);
    Object? retryError;
    try {
      await retried.customSelect('SELECT 1').get();
    } catch (e) {
      retryError = e;
    }

    schemaBefore.remove('tmp_for_copy_plan_versions columns');
    schemaBefore.remove('tmp_for_copy_plan_versions foreign keys');
    schemaAfterFailure.remove('tmp_for_copy_plan_versions columns');
    schemaAfterFailure.remove('tmp_for_copy_plan_versions foreign keys');
    printOnFailure('First start: $firstError');
    printOnFailure('user_version after it: $versionAfterFailure');
    printOnFailure(
      'Changed by it: ${[
        for (final key in {...schemaBefore.keys, ...schemaAfterFailure.keys})
          if ('${schemaBefore[key]}' != '${schemaAfterFailure[key]}') key,
      ]}',
    );
    printOnFailure('Next start: $retryError');
    expect(versionAfterFailure, 1);
    expect(rowsAfterFailure, before);
    expect(
      schemaAfterFailure,
      schemaBefore,
      reason: 'the failed upgrade should leave the version 1 schema',
    );
    expect(retryError, isNull, reason: 'the next start should upgrade');
    // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
    // S06-1 (2026-12-08): the latest version is 6. S07-1 (2026-12-12): 7.
    // S17-1 (2026-12-29): now 10.
    expect(await _userVersion(retried), 10);
  });

  // The developer's safety net: beforeOpen runs `PRAGMA foreign_key_check`
  // after an upgrade and throws. But drift's stepByStep has already saved
  // user_version 2 when the step ended, so only the first start sees the
  // check; the next one opens the database with the broken reference.
  test('QA S02-5 D02-3: a database whose foreign key check failed after the upgrade does not open on the next start either', () async {
    final file = await _v1File(dir, brokenReference: true);

    final first = AppDatabase(NativeDatabase(file));
    Object? firstError;
    try {
      await first.customSelect('SELECT 1').get();
    } catch (e) {
      firstError = e;
    }
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    Object? secondError;
    try {
      await second.customSelect('SELECT 1').get();
    } catch (e) {
      secondError = e;
    }
    printOnFailure('First start: $firstError');
    printOnFailure('Second start: $secondError');
    if (secondError == null) {
      final keys = await second.customSelect('PRAGMA foreign_keys').getSingle();
      final broken = await second
          .customSelect('PRAGMA foreign_key_check')
          .get();
      printOnFailure(
        'The second start opened it: user_version '
        '${await _userVersion(second)}, foreign_keys '
        '${keys.data.values.single}, foreign_key_check '
        '${[for (final row in broken) row.data]}',
      );
    }

    expect(
      firstError,
      isA<StateError>().having(
        (e) => e.message,
        'message',
        contains('foreign keys'),
      ),
    );
    expect(
      secondError,
      isA<StateError>().having(
        (e) => e.message,
        'message',
        contains('foreign keys'),
      ),
      reason: 'the broken reference is still there',
    );
  });
}
