// QA round 3 for S02-5: the re-check of D02-2 and D02-3.
//
// The fix runs the version 1 to 2 upgrade, and the foreign key check, in
// one transaction (after turning foreign keys off outside it). These tests
// try to break that:
// - the upgrade is stopped at every one of its statements, by an exception
//   and by a simulated crash (the file and its journal as they are on disk
//   at that moment), on the same isolate and on a background isolate as the
//   app opens it;
// - version 1 data with a broken reference of each kind;
// - soft-deleted rows in every table;
// - a large file (5 years, 5,000 entries);
// - second and third starts after a failed one;
// - and whether foreign keys are back on after every kind of start.
//
// A probe (a drift QueryInterceptor) sees the statements that the upgrade
// sends through the executor that drift gives `beforeOpen`.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import 'generated/schema_v1.dart' as v1;

const _v1Tables = [
  'properties',
  'documents',
  'plan_versions',
  'planned_practices',
  'log_entries',
  'practice_completions',
  'local_settings',
];

const _v2Tables = [..._v1Tables, 'plan_documents', 'changes', 'reminders'];

const _user = 'local:11111111-2222-4333-8444-555555555555';
const _stamps =
    'id, created_at, created_by, updated_at, updated_by, deleted_at';

String _pad(int n, [int width = 5]) => n.toString().padLeft(width, '0');

/// A version 1 file in [dir], seeded with raw SQL through the committed v1
/// schema. [years] plan years, each with its own plan version and source
/// document, starting in 2026 − years + 1; [entriesPerYear] entries a
/// year. Every table also has soft-deleted rows, and a deleted property
/// still owns live rows. [extraSql] runs last (foreign keys are off here).
Future<File> _v1File(
  Directory dir, {
  String name = 'v1.sqlite',
  int years = 2,
  int entriesPerYear = 6,
  List<String> extraSql = const [],
}) async {
  final file = File('${dir.path}/$name');
  final old = v1.DatabaseAtV1(NativeDatabase(file));
  Future<void> sql(String statement, [List<Object?> args = const []]) =>
      old.customStatement(statement, args);
  final firstYear = 2026 - years + 1;

  await old.transaction(() async {
    // Properties: Sprint 1 text; a deleted one that still owns live rows;
    // a minimal one with a draft and no file.
    for (final (id, name, county, total, wildlife, deleted) in [
      ('property-1', 'Home Ranch', 'llano', 1250.5, 1200.25, null),
      (
        'property-2',
        'Sold Ranch \u{1F98C}',
        'Mason',
        300.0,
        0.0,
        '2026-02-01T00:00:00.000Z',
      ),
      ('property-3', 'Zero Ranch', null, null, null, null),
    ]) {
      await sql(
        'INSERT INTO properties ($_stamps, name, county, appraisal_district, '
        'total_acres, wildlife_acres, ecoregion, account_numbers, owners) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          '2021-01-02T03:04:05.006Z',
          _user,
          '2026-11-28T23:59:59.999Z',
          _user,
          deleted,
          name,
          county,
          county == null ? null : '$county CAD',
          total,
          wildlife,
          id == 'property-1' ? 'Hill Country' : null,
          '["R12345","0012-0004"]',
          '["Jane Doe","John Doe"]',
        ],
      );
    }

    Future<void> document(
      String id,
      String property,
      String name, {
      String? deleted,
    }) => sql(
      'INSERT INTO documents ($_stamps, property_id, kind, file_name, '
      'local_path, mime_type, size_bytes) '
      "VALUES (?, ?, ?, ?, ?, ?, ?, 'planSource', ?, ?, 'application/pdf', ?)",
      [
        id,
        '2021-12-31T23:59:59.000Z',
        _user,
        '2022-01-01T00:00:00.001Z',
        _user,
        deleted,
        property,
        name,
        'documents/$property/$id.pdf',
        2400000,
      ],
    );

    Future<void> version(
      String id,
      String property,
      int number,
      String status, {
      String? from,
      String? to,
      int? startYear,
      String? document,
      String? deleted,
      int? step,
    }) => sql(
      'INSERT INTO plan_versions ($_stamps, property_id, version_number, '
      'status, effective_from, effective_to, start_year, end_year, '
      'target_species, preparer, change_note, activities, '
      'source_document_id, import_step) VALUES '
      '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [
        id,
        '2021-01-02T03:04:05.006Z',
        _user,
        '2022-03-04T05:06:07.008Z',
        _user,
        deleted,
        property,
        number,
        status,
        from,
        to,
        startYear,
        null,
        '["White-tailed deer","Bobwhite quail"]',
        'TPWD biologist',
        number > 1 ? 'Version $number' : null,
        '["habitatControl","predatorControl","supplementalWater","census"]',
        document,
        step,
      ],
    );

    // One version a year for property-1, each with its own file; the last
    // is active. A deleted draft with a deleted file.
    for (var y = firstYear; y <= 2026; y++) {
      final n = y - firstYear + 1;
      await document('document-$y', 'property-1', 'Plan $y.PDF');
      await version(
        'version-$y',
        'property-1',
        n,
        y == 2026 ? 'active' : 'superseded',
        from: '$y-01-01',
        to: y == 2026 ? null : '$y-12-31',
        startYear: firstYear,
        document: 'document-$y',
      );
    }
    await document(
      'document-draft',
      'property-1',
      'Draft.pdf',
      deleted: '2026-03-01T00:00:00.000Z',
    );
    await version(
      'version-draft',
      'property-1',
      years + 1,
      'draft',
      document: 'document-draft',
      deleted: '2026-03-01T00:00:00.000Z',
      step: 3,
    );
    // The deleted property's live version links a live file; a live
    // version of property-1 can't link a deleted file in v1 without a
    // deleted version, so property-2's file is deleted while its version
    // is not.
    await document(
      'document-sold',
      'property-2',
      'Sold.pdf',
      deleted: '2026-02-01T00:00:00.000Z',
    );
    await version(
      'version-sold',
      'property-2',
      1,
      'active',
      from: '2025-01-01',
      startYear: 2025,
      document: 'document-sold',
    );
    await version('version-empty', 'property-3', 1, 'draft', step: 1);
    await document('document-unlinked', 'property-3', 'Unlinked.pdf');

    // Practices: four carried over in every version (PLN-8), a Dec–Feb
    // window, limited years, a "times" count, and one deleted per version.
    final versions = [
      for (var y = firstYear; y <= 2026; y++) 'version-$y',
      'version-sold',
    ];
    var practice = 0;
    for (final versionId in versions) {
      for (final (key, activity, start, end, years, kind, count, deleted) in [
        (
          'key-burn',
          'habitatControl',
          12,
          2,
          '[2024,2026]',
          'once',
          null,
          null,
        ),
        ('key-hog', 'predatorControl', 1, 12, '[]', 'ongoing', null, null),
        ('key-water', 'supplementalWater', 5, 9, '[]', 'weekly', null, null),
        ('key-count', 'census', 8, 10, '[]', 'times', 3, null),
        (
          'key-gone',
          'census',
          11,
          1,
          '[]',
          'once',
          null,
          '2026-01-01T00:00:00.000Z',
        ),
      ]) {
        practice++;
        await sql(
          'INSERT INTO planned_practices ($_stamps, plan_version_id, '
          'practice_key, activity, catalog_key, description, target_amount, '
          'unit, location, years, window_start_month, window_end_month, '
          'frequency_kind, frequency_count, sort_order) VALUES '
          '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'practice-${_pad(practice)}',
            '2021-01-02T03:04:05.006Z',
            _user,
            '2021-01-02T03:04:05.006Z',
            _user,
            deleted,
            versionId,
            key,
            activity,
            key == 'key-burn' ? 'prescribed_burning' : null,
            'Practice $key',
            key == 'key-burn' ? 200.25 : null,
            key == 'key-burn' ? 'acres' : 'each',
            key == 'key-burn' ? 'North pasture' : null,
            years,
            start,
            end,
            kind,
            count,
            practice,
          ],
        );
      }
    }

    // Entries: spread over each year from Jan 1 to Dec 31, under that
    // year's version; unplanned ones, ranges within a month, zero amounts,
    // long notes with an emoji, and every seventh deleted.
    var entry = 0;
    const keys = ['key-burn', 'key-hog', 'key-water', 'key-count', null];
    for (var y = firstYear; y <= 2026; y++) {
      for (var i = 0; i < entriesPerYear; i++) {
        entry++;
        final dayOfYear = entriesPerYear == 1
            ? 0
            : (i * 364) ~/ (entriesPerYear - 1);
        final start = DateTime.utc(y, 1, 1).add(Duration(days: dayOfYear));
        final range = i % 5 == 2 && start.day < 20;
        final end = range ? start.add(const Duration(days: 3)) : start;
        String date(DateTime d) => d.toIso8601String().substring(0, 10);
        final key = keys[i % keys.length];
        final amount = switch (i % 4) {
          0 => null,
          1 => 0.0,
          2 => 12.5,
          _ => 1000000.0,
        };
        await sql(
          'INSERT INTO log_entries ($_stamps, property_id, practice_key, '
          'activity, plan_version_id, start_date, end_date, amount, unit, '
          'description, hours, cost_cents, performed_by, notes) VALUES '
          '(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'entry-${_pad(entry)}',
            '${date(start)}T10:30:15.123Z',
            _user,
            '${date(end)}T11:00:00.000Z',
            _user,
            entry % 7 == 0 ? '2026-11-01T00:00:00.000Z' : null,
            'property-1',
            key,
            key == null ? 'predatorControl' : _activityOf(key),
            'version-$y',
            date(start),
            date(end),
            amount,
            amount == null ? null : 'acres',
            key == null ? 'Unplanned hog trapping $entry' : null,
            i.isEven ? 3.25 : 0.0,
            i.isEven ? 125000 : 0,
            i % 3 == 0 ? "Neighbor's crew" : null,
            i % 6 == 0 ? 'Notes "quoted", Peña \u{1F98C}\nline two' : null,
          ],
        );
      }
    }
    // The deleted property still owns an entry.
    await sql(
      'INSERT INTO log_entries ($_stamps, property_id, practice_key, '
      'activity, plan_version_id, start_date, end_date) VALUES '
      "(?, ?, ?, ?, ?, ?, ?, 'key-hog', 'predatorControl', 'version-sold', "
      "'2025-06-01', '2025-06-01')",
      [
        'entry-sold',
        '2025-06-01T00:00:00.000Z',
        _user,
        '2025-06-01T00:00:00.000Z',
        _user,
        null,
        'property-2',
      ],
    );

    // Done marks: each key in each year; every third deleted.
    var completion = 0;
    for (var y = firstYear; y <= 2026; y++) {
      for (final key in ['key-hog', 'key-count']) {
        completion++;
        await sql(
          'INSERT INTO practice_completions ($_stamps, property_id, '
          'practice_key, year) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'completion-${_pad(completion)}',
            '$y-12-01T00:00:00.000Z',
            _user,
            '$y-12-01T00:00:00.000Z',
            _user,
            completion % 3 == 0 ? '$y-12-02T00:00:00.000Z' : null,
            'property-1',
            key,
            y,
          ],
        );
      }
    }

    for (final (id, key, value, deleted) in [
      ('setting-1', 'currentUserId', _user, null),
      ('setting-2', 'lastPropertyId', 'property-1', null),
      ('setting-3', 'oldSetting', 'x', '2025-01-01T00:00:00.000Z'),
    ]) {
      await sql(
        'INSERT INTO local_settings ($_stamps, key, value) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          '2021-01-01T00:00:00.000Z',
          'local',
          '2021-01-01T00:00:00.000Z',
          'local',
          deleted,
          key,
          value,
        ],
      );
    }
  });
  for (final statement in extraSql) {
    await sql(statement);
  }
  expect(await _userVersion(old), 1);
  await old.close();
  return file;
}

String _activityOf(String key) => switch (key) {
  'key-burn' => 'habitatControl',
  'key-hog' => 'predatorControl',
  'key-water' => 'supplementalWater',
  _ => 'census',
};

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

/// The v2 rows, with each plan_documents link's random id left out and the
/// links ordered by version and position, so two upgrades compare equal.
Future<Map<String, List<Map<String, Object?>>>> _v2Content(
  GeneratedDatabase db,
) async {
  final tables = await _rawTables(db, _v2Tables);
  final links = [
    for (final link in tables['plan_documents']!) {...link}..remove('id'),
  ];
  links.sort(
    (a, b) => '${a['plan_version_id']} ${a['position']}'.compareTo(
      '${b['plan_version_id']} ${b['position']}',
    ),
  );
  return {...tables, 'plan_documents': links};
}

Future<int> _pragmaInt(GeneratedDatabase db, String pragma) async {
  final row = await db.customSelect('PRAGMA $pragma').getSingle();
  return row.data.values.single as int;
}

Future<int> _userVersion(GeneratedDatabase db) =>
    _pragmaInt(db, 'user_version');

/// Every table's columns and foreign keys, and every index's columns, as
/// SQLite reports them, plus each object's SQL.
Future<Map<String, Object?>> _schemaShape(GeneratedDatabase db) async {
  final shape = <String, Object?>{};
  final objects = await db
      .customSelect(
        'SELECT type, name, tbl_name, sql FROM sqlite_master '
        "WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
      )
      .get();
  for (final o in objects) {
    final name = o.read<String>('name');
    shape['${o.read<String>('type')} $name'] = o.readNullable<String>('sql');
    if (o.read<String>('type') == 'table') {
      shape['$name columns'] = [
        for (final c in await db.customSelect('PRAGMA table_info($name)').get())
          c.data,
      ];
      shape['$name foreign keys'] = [
        for (final k
            in await db.customSelect('PRAGMA foreign_key_list($name)').get())
          k.data,
      ];
    }
  }
  return shape;
}

/// Thrown by [_Probe] to stop the upgrade at a statement.
class _Interrupted implements Exception {
  _Interrupted(this.index, this.statement);
  final int index;
  final String statement;
  @override
  String toString() => 'Interrupted at statement $index: $statement';
}

/// Records the statements sent while the database opens (through the
/// executor drift gives `beforeOpen`, where migrations run), and can call
/// [onStatement] before each one or throw at [failAt] / [failWhen].
class _Probe extends QueryInterceptor {
  _Probe({this.failAt, this.failWhen, this.onStatement});

  final int? failAt;
  final bool Function(String statement)? failWhen;
  final Future<void> Function(int index, String statement)? onStatement;

  final statements = <String>[];
  int depth = 0;
  int maxDepth = 0;

  /// Statements are recorded only while `beforeOpen` runs.
  bool opening = false;

  Future<void> _before(String statement) async {
    if (!opening) return;
    final index = statements.length;
    statements.add('$depth $statement');
    await onStatement?.call(index, statement);
    if (index == failAt || (failWhen?.call(statement) ?? false)) {
      throw _Interrupted(index, statement);
    }
  }

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(_ProbedUser(user, this));

  @override
  TransactionExecutor beginTransaction(QueryExecutor parent) {
    if (opening) {
      final index = statements.length;
      statements.add('$depth BEGIN');
      // A failure to start the transaction or savepoint.
      if (index == failAt) throw _Interrupted(index, 'BEGIN');
      depth++;
      if (depth > maxDepth) maxDepth = depth;
    }
    return parent.beginTransaction();
  }

  @override
  Future<void> commitTransaction(TransactionExecutor inner) async {
    if (opening) depth--;
    await _before('COMMIT');
    return inner.send();
  }

  @override
  Future<void> rollbackTransaction(TransactionExecutor inner) {
    if (opening) {
      depth--;
      statements.add('$depth ROLLBACK');
    }
    return inner.rollback();
  }

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await _before(statement);
    return executor.runCustom(statement, args);
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await _before(statement);
    return executor.runSelect(statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await _before(statement);
    return executor.runInsert(statement, args);
  }

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await _before(statement);
    return executor.runUpdate(statement, args);
  }

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    await _before(statement);
    return executor.runDelete(statement, args);
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) async {
    await _before('BATCH ${statements.statements.join('; ')}');
    return executor.runBatched(statements);
  }
}

class _ProbedUser implements QueryExecutorUser {
  _ProbedUser(this.inner, this.probe);
  final QueryExecutorUser inner;
  final _Probe probe;

  @override
  int get schemaVersion => inner.schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {
    probe.opening = true;
    try {
      await inner.beforeOpen(executor.interceptWith(probe), details);
    } finally {
      probe.opening = false;
    }
  }
}

typedef _Opener = QueryExecutor Function(File file);

QueryExecutor _sameIsolate(File file) => NativeDatabase(file);
QueryExecutor _backgroundIsolate(File file) =>
    NativeDatabase.createInBackground(file);

/// Starts the app's database on [file] and returns the error of the first
/// query, or null when it opened. The database is closed either way.
Future<Object?> _start(
  File file, {
  _Opener opener = _sameIsolate,
  _Probe? probe,
  Future<void> Function(AppDatabase db)? whenOpen,
}) async {
  final executor = opener(file);
  final db = AppDatabase(
    probe == null ? executor : executor.interceptWith(probe),
  );
  try {
    await db.customSelect('SELECT 1').get();
    await whenOpen?.call(db);
    return null;
  } catch (e) {
    return e;
  } finally {
    await db.close();
  }
}

/// The v1 rows and schema of [file], read without upgrading it.
Future<(Map<String, List<Map<String, Object?>>>, Map<String, Object?>, int)>
_v1State(File file) async {
  final old = v1.DatabaseAtV1(NativeDatabase(file));
  try {
    return (
      await _rawTables(old, _v1Tables),
      await _schemaShape(old),
      await _userVersion(old),
    );
  } finally {
    await old.close();
  }
}

/// What a clean upgrade of [file] gives (on a copy).
Future<Map<String, List<Map<String, Object?>>>> _cleanUpgrade(
  File file,
  Directory dir,
) async {
  final copy = file.copySync('${dir.path}/clean-${file.uri.pathSegments.last}');
  final db = AppDatabase(NativeDatabase(copy));
  try {
    return await _v2Content(db);
  } finally {
    await db.close();
  }
}

/// Checks that [file] is a complete, healthy version 2 database with
/// [expected] content, and foreign keys on and enforced.
Future<void> _expectHealthyV2(
  File file,
  Map<String, List<Map<String, Object?>>> expected, {
  required String reason,
}) async {
  final db = AppDatabase(NativeDatabase(file));
  try {
    // S03-7: the app upgrades to the latest version through version 2;
    // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
    // S06-1 (2026-12-08): the latest version is 6. S07-1 (2026-12-12): 7.
    // S17-1 (2026-12-29): now 10.
    expect(await _userVersion(db), 10, reason: reason);
    expect(await _pragmaInt(db, 'foreign_keys'), 1, reason: reason);
    expect(await _pragmaInt(db, 'legacy_alter_table'), 0, reason: reason);
    expect(
      await db.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
      reason: reason,
    );
    expect(
      (await db.customSelect('PRAGMA integrity_check').getSingle())
          .data
          .values
          .single,
      'ok',
      reason: reason,
    );
    expect(await _v2Content(db), expected, reason: reason);
    await expectLater(
      db.customStatement(
        "UPDATE log_entries SET plan_version_id = 'no-such-version' "
        "WHERE id = 'entry-00001'",
      ),
      throwsA(isA<SqliteException>()),
      reason: '$reason: foreign keys enforced',
    );
  } finally {
    await db.close();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('qa_s02_5_recheck');
  });
  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('QA S02-5 D02-2 re-check: foreign keys go off before one transaction that holds every step, the user_version write and the foreign key check; they go on after it', () async {
    final file = await _v1File(dir);
    final probe = _Probe();
    expect(await _start(file, probe: probe), isNull);

    final statements = probe.statements;
    printOnFailure(statements.join('\n'));
    // Outside any transaction: foreign keys off first, on last.
    expect(statements.first, '0 PRAGMA foreign_keys = OFF');
    expect(statements[1], '0 BEGIN');
    expect(statements.last, '0 PRAGMA foreign_keys = ON');
    final commit = statements.lastIndexOf('0 COMMIT');
    expect(commit, statements.length - 2);
    // Everything between is inside the transaction (depth 1 or a savepoint
    // at depth 2), including the version and the check.
    for (final statement in statements.sublist(2, commit)) {
      expect(statement, isNot(startsWith('0 ')), reason: statement);
    }
    final inside = statements.sublist(2, commit).join('\n');
    expect(inside, contains('CREATE TABLE IF NOT EXISTS "plan_documents"'));
    expect(inside, contains('INSERT INTO plan_documents'));
    expect(inside, contains('ALTER TABLE "tmp_for_copy_properties"'));
    expect(inside, contains('ALTER TABLE "tmp_for_copy_plan_versions"'));
    expect(inside, contains('1 pragma user_version = 2'));
    expect(inside, contains('1 PRAGMA foreign_key_check'));
    expect(probe.maxDepth, 2, reason: 'each alterTable is a savepoint');
    expect(statements.where((s) => s.endsWith('ROLLBACK')), isEmpty);
    // drift's alterTable found foreign keys off, so it didn't try to turn
    // them off inside the transaction (where SQLite would ignore it).
    expect(
      statements.where((s) => s.contains('PRAGMA foreign_keys = OFF;')),
      isEmpty,
    );
  });

  for (final (mode, opener) in [
    ('on the same isolate', _sameIsolate),
    ('on a background isolate, as the app opens it', _backgroundIsolate),
  ]) {
    test(
      'QA S02-5 D02-2 re-check: stopped by an error at each statement of the upgrade ($mode), the file stays version 1 exactly as it was, and the next start upgrades it',
      () async {
        final template = await _v1File(dir, name: 'template.sqlite');
        final (rowsBefore, schemaBefore, _) = await _v1State(template);
        final expected = await _cleanUpgrade(template, dir);

        final recorder = _Probe();
        final count = File(template.copySync('${dir.path}/count.sqlite').path);
        expect(await _start(count, opener: opener, probe: recorder), isNull);
        final total = recorder.statements.length;
        expect(total, greaterThan(30));

        final commit = recorder.statements.lastIndexOf('0 COMMIT');
        expect(commit, total - 2);
        final succeeded = <int>[];
        for (var i = 0; i < total; i++) {
          final file = template.copySync('${dir.path}/stop-$i.sqlite');
          final probe = _Probe(failAt: i);
          final error = await _start(file, opener: opener, probe: probe);
          final at = recorder.statements[i];
          if (i > commit) {
            // After the commit (beforeOpen turning foreign keys on): this
            // start fails, but the upgrade is saved, and the next start opens
            // the file without upgrading again.
            expect(error, isNotNull, reason: 'statement $i: $at');
            expect(await _start(file, opener: opener), isNull);
            await _expectHealthyV2(file, expected, reason: 'statement $i: $at');
            continue;
          }
          if (error == null) {
            // drift ignores a failure of these two statements by design
            // (stepByStep's user_version write, and alterTable's
            // legacy_alter_table switch, which falls back to another way).
            // The upgrade then completes: a full version 2.
            expect(
              at,
              anyOf(
                // S04-2: 2, 3, then 4. S05-1 (2026-12-05): then 5. S06-1
                // (2026-12-08): then 6. S07-1 (2026-12-12): then 7.
                contains('pragma user_version = '),
                contains('pragma legacy_alter_table = 1'),
              ),
              reason: 'statement $i: $at',
            );
            await _expectHealthyV2(file, expected, reason: 'statement $i: $at');
            succeeded.add(i);
            continue;
          }
          // On a background isolate the error comes back wrapped in a
          // DriftRemoteException.
          expect(
            '$error',
            contains('Interrupted at statement $i'),
            reason: 'statement $i: $at',
          );
          final (rows, schema, version) = await _v1State(file);
          expect(version, 1, reason: 'statement $i: $at');
          expect(schema, schemaBefore, reason: 'statement $i: $at');
          expect(rows, rowsBefore, reason: 'statement $i: $at');
          expect(File('${file.path}-journal').existsSync(), isFalse);

          // The next start upgrades it, with the same result as a clean one.
          expect(
            await _start(file, opener: opener),
            isNull,
            reason: 'retry after statement $i: $at',
          );
          await _expectHealthyV2(file, expected, reason: 'retry after $i: $at');
        }
        // Every statement before the commit stopped the start, except the
        // three whose failure drift ignores (user_version, and
        // legacy_alter_table in each of the two rebuilds).
        expect(succeeded, [
          for (final (i, s) in recorder.statements.indexed)
            if (s.contains('pragma user_version = ') ||
                s.contains('pragma legacy_alter_table = 1'))
              i,
        ]);
        // S03-7: the upgrade now runs on to version 3, so two user_version
        // writes and five rebuilds (two to version 2, three to version 3).
        // S04-2: and on to version 4, one more user_version write and one
        // more rebuild (properties). S05-1 (2026-12-05): and on to version
        // 5, one more user_version write (no rebuild). S06-1 (2026-12-08):
        // and on to version 6, one more user_version write and one more
        // rebuild (file_states). S07-1 (2026-12-12): and on to version 7,
        // one more user_version write (no rebuild). S10-1 (2026-12-22): and
        // on to version 8, one more user_version write (no rebuild). S15-4
        // (2026-12-25): and on to version 9, one more user_version write and
        // one more rebuild (map_features). S17-1 (2026-12-29): and on to
        // version 10, one more user_version write (no rebuild).
        expect(succeeded, hasLength(17));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  }

  test('QA S02-5 NFR-4: a crash at each statement of the upgrade (the file and its journal as they are on disk then) opens as version 1 with nothing changed, and that start upgrades it', () async {
    final template = await _v1File(dir, name: 'template.sqlite');
    final (rowsBefore, schemaBefore, _) = await _v1State(template);
    final expected = await _cleanUpgrade(template, dir);
    final file = template.copySync('${dir.path}/crash.sqlite');
    final snapshots = <(int, String, Directory)>[];
    final probe = _Probe(
      onStatement: (index, statement) async {
        // The state a power cut right before this statement would leave.
        final snapshot = Directory('${dir.path}/snap-$index')..createSync();
        for (final suffix in ['', '-journal', '-wal']) {
          final part = File('${file.path}$suffix');
          if (part.existsSync()) {
            part.copySync('${snapshot.path}/crash.sqlite$suffix');
          }
        }
        snapshots.add((index, statement, snapshot));
      },
    );
    expect(await _start(file, probe: probe), isNull);
    expect(
      snapshots.length,
      probe.statements.where((s) => !s.endsWith('BEGIN')).length,
    );
    final commit = probe.statements.lastIndexOf('0 COMMIT');

    var withJournal = 0;
    for (final (index, statement, snapshot) in snapshots) {
      final copy = File('${snapshot.path}/crash.sqlite');
      if (File('${copy.path}-journal').existsSync()) withJournal++;
      final reason = 'crash before statement $index: $statement';
      if (index <= commit) {
        // Not committed: SQLite rolls the journal back on open.
        final (rows, schema, version) = await _v1State(copy);
        expect(version, 1, reason: reason);
        expect(schema, schemaBefore, reason: reason);
        expect(rows, rowsBefore, reason: reason);
        expect(await _start(copy), isNull, reason: 'restart after $reason');
      } else {
        // Committed: already version 2; the start doesn't upgrade again.
        final restart = _Probe();
        expect(await _start(copy, probe: restart), isNull, reason: reason);
        expect(restart.statements, ['0 PRAGMA foreign_keys = ON']);
      }
      await _expectHealthyV2(copy, expected, reason: reason);
    }
    // Most snapshots were taken while the transaction had written to its
    // journal, so they really test the rollback.
    expect(withJournal, greaterThan(snapshots.length ~/ 2));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('QA S02-5 D02-2 re-check: while the cause stays, the second and third starts fail the same way (never "already exists") and leave version 1; once it goes, the next start upgrades', () async {
    final file = await _v1File(
      dir,
      extraSql: ['CREATE TABLE tmp_for_copy_plan_versions (x TEXT)'],
    );
    final (rowsBefore, schemaBefore, _) = await _v1State(file);
    final errors = <String>[];
    for (var start = 1; start <= 3; start++) {
      final error = await _start(file);
      expect(error, isNotNull, reason: 'start $start');
      errors.add('$error');
      expect('$error', isNot(contains('already exists')), reason: '$error');
      final (rows, schema, version) = await _v1State(file);
      expect(version, 1, reason: 'start $start');
      expect(schema, schemaBefore, reason: 'start $start');
      expect(rows, rowsBefore, reason: 'start $start');
    }
    expect(errors.toSet(), hasLength(1), reason: errors.join('\n'));
    expect(errors.first, contains('tmp_for_copy_plan_versions'));

    final old = v1.DatabaseAtV1(NativeDatabase(file));
    await old.customStatement('DROP TABLE tmp_for_copy_plan_versions');
    await old.close();
    expect(await _start(file), isNull);
    final cleanTemplate = await _v1File(dir, name: 'clean.sqlite');
    await _expectHealthyV2(
      file,
      await _cleanUpgrade(cleanTemplate, dir),
      reason: 'after the cause went away',
    );
  });

  group('QA S02-5 D02-3 re-check: a broken reference of each kind in version 1 data', () {
    for (final (kind, orphanSql, table, repairSql) in [
      (
        'an entry whose plan version is missing',
        "UPDATE log_entries SET plan_version_id = 'no-version' WHERE id = 'entry-00002'",
        'log_entries',
        "UPDATE log_entries SET plan_version_id = 'version-2026' WHERE id = 'entry-00002'",
      ),
      (
        'an entry whose property is missing',
        "UPDATE log_entries SET property_id = 'no-property' WHERE id = 'entry-00003'",
        'log_entries',
        "UPDATE log_entries SET property_id = 'property-1' WHERE id = 'entry-00003'",
      ),
      (
        'a practice whose plan version is missing',
        "UPDATE planned_practices SET plan_version_id = 'no-version' WHERE id = 'practice-00001'",
        'planned_practices',
        "DELETE FROM planned_practices WHERE id = 'practice-00001'",
      ),
      (
        'a plan version whose property is missing',
        "UPDATE plan_versions SET property_id = 'no-property' WHERE id = 'version-empty'",
        'plan_versions',
        "UPDATE plan_versions SET property_id = 'property-3' WHERE id = 'version-empty'",
      ),
      (
        "a plan version's source document that is missing (it becomes a plan_documents link)",
        "UPDATE plan_versions SET source_document_id = 'no-document' WHERE id = 'version-2025'",
        'plan_',
        "UPDATE plan_versions SET source_document_id = 'document-2025' WHERE id = 'version-2025'",
      ),
      (
        'a document whose property is missing',
        "UPDATE documents SET property_id = 'no-property' WHERE id = 'document-unlinked'",
        'documents',
        "UPDATE documents SET property_id = 'property-3' WHERE id = 'document-unlinked'",
      ),
      (
        'a done mark whose property is missing',
        "UPDATE practice_completions SET property_id = 'no-property' WHERE id = 'completion-00001'",
        'practice_completions',
        "UPDATE practice_completions SET property_id = 'property-1' WHERE id = 'completion-00001'",
      ),
    ]) {
      test(
        'QA S02-5 D02-3 re-check: $kind stops every start with the foreign key error and leaves version 1; once repaired, the next start upgrades',
        () async {
          final file = await _v1File(dir, extraSql: [orphanSql]);
          final (rowsBefore, schemaBefore, _) = await _v1State(file);
          for (final start in ['first', 'second', 'third']) {
            final error = await _start(file);
            expect(
              error,
              isA<StateError>().having(
                (e) => e.message,
                'message',
                allOf(contains('foreign keys'), contains(table)),
              ),
              reason: '$start start: $error',
            );
            final (rows, schema, version) = await _v1State(file);
            expect(version, 1, reason: '$start start');
            expect(schema, schemaBefore, reason: '$start start');
            expect(rows, rowsBefore, reason: '$start start');
          }

          final old = v1.DatabaseAtV1(NativeDatabase(file));
          await old.customStatement(repairSql);
          await old.close();
          final error = await _start(
            file,
            whenOpen: (db) async {
              // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
              // S06-1 (2026-12-08): the latest version is 6.
              // S07-1 (2026-12-12): 7.
              // S17-1 (2026-12-29): now 10.
              expect(await _userVersion(db), 10);
              expect(await _pragmaInt(db, 'foreign_keys'), 1);
              expect(
                await db.customSelect('PRAGMA foreign_key_check').get(),
                isEmpty,
              );
            },
          );
          expect(error, isNull);
        },
      );
    }
  });

  test('QA S02-5 AC2: soft-deleted rows in every table, and live rows under a deleted property, come through unchanged and stay hidden from the version 2 repositories', () async {
    final file = await _v1File(dir);
    final (before, _, _) = await _v1State(file);
    for (final table in _v1Tables) {
      expect(
        before[table]!.where((r) => r['deleted_at'] != null),
        isNotEmpty,
        reason: '$table has soft-deleted rows',
      );
    }

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final after = await _rawTables(db, _v2Tables);
    for (final table in _v1Tables) {
      for (final (i, oldRow) in before[table]!.indexed) {
        final newRow = after[table]![i];
        for (final MapEntry(key: column, :value) in oldRow.entries) {
          if (column == 'source_document_id') continue;
          expect(
            (newRow[column], newRow[column].runtimeType),
            (value, value.runtimeType),
            reason: '$table ${oldRow['id']} $column',
          );
        }
      }
    }
    // Each link copies its version's deletion, not its document's.
    final versions = {for (final v in before['plan_versions']!) v['id']: v};
    for (final link in after['plan_documents']!) {
      final version = versions[link['plan_version_id']]!;
      expect(link['deleted_at'], version['deleted_at']);
      expect(link['document_id'], version['source_document_id']);
    }
    expect({
      for (final l in after['plan_documents']!) l['plan_version_id'],
    }, {...versions.keys}..remove('version-empty'));

    DateTime clock() => DateTime.utc(2026, 11, 29, 12);
    Future<String> user() async => _user;
    final files = PlanDocumentRepository(db, clock: clock, currentUserId: user);
    final entries = LogEntryRepository(db, clock: clock, currentUserId: user);
    final properties = PropertyRepository(
      db,
      clock: clock,
      currentUserId: user,
    );
    // The deleted property is hidden; its live version's link points at a
    // deleted file, which the list keeps, marked deleted (changed by
    // S03-31 AC2, Q110: it shows as "<name> (deleted)").
    expect([
      for (final p in await properties.getAll()) p.id,
    ], unorderedEquals(['property-1', 'property-3']));
    final sold = await files.documentsFor('version-sold');
    expect(sold, hasLength(1));
    expect(sold.single.deletedAt, isNotNull);
    // The deleted draft's link is deleted with it.
    expect(await files.documentsFor('version-draft'), isEmpty);
    expect(
      [for (final d in await files.documentsFor('version-2026')) d.id],
      ['document-2026'],
    );
    // A deleted entry reads as null; a live one reads.
    expect(await entries.getEntry('entry-00007'), isNull);
    expect(await entries.getEntry('entry-00001'), isNotNull);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test('QA S02-5 AC2 NFR-3: a large version 1 file (5 years, 5,000 entries) upgrades in one go with every value kept; stopped at its last step it rolls back fully, and the next start upgrades', () async {
    final template = await _v1File(
      dir,
      name: 'large.sqlite',
      years: 5,
      entriesPerYear: 1000,
    );
    final (before, schemaBefore, _) = await _v1State(template);
    expect(before['log_entries'], hasLength(5001));
    expect(before['plan_versions'], hasLength(8));

    // Stopped at the last rebuild's rename, deep into the transaction.
    final stopped = template.copySync('${dir.path}/large-stopped.sqlite');
    final error = await _start(
      stopped,
      probe: _Probe(failWhen: (s) => s.contains('RENAME TO "plan_versions"')),
    );
    expect('$error', contains('Interrupted'));
    final (rows, schema, version) = await _v1State(stopped);
    expect(version, 1);
    expect(schema, schemaBefore);
    expect(rows, before);

    final watch = Stopwatch()..start();
    final db = AppDatabase(NativeDatabase(stopped));
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    watch.stop();
    // ignore: avoid_print
    print(
      'QA S02-5: upgrading 5,000 entries took ${watch.elapsedMilliseconds} ms on this host',
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 10)));

    final after = await _rawTables(db, _v2Tables);
    for (final table in _v1Tables) {
      expect(after[table], hasLength(before[table]!.length), reason: table);
      for (final (i, oldRow) in before[table]!.indexed) {
        final newRow = after[table]![i];
        for (final MapEntry(key: column, :value) in oldRow.entries) {
          if (column == 'source_document_id') continue;
          if (newRow[column] != value) {
            fail('$table ${oldRow['id']} $column: ${newRow[column]} != $value');
          }
        }
      }
    }
    expect(after['plan_documents'], hasLength(7));
    // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
    // S06-1 (2026-12-08): the latest version is 6. S07-1 (2026-12-12): 7.
    // S17-1 (2026-12-29): now 10.
    expect(await _userVersion(db), 10);
    expect(await _pragmaInt(db, 'foreign_keys'), 1);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));

  group('QA S02-5: foreign keys are on after every kind of start', () {
    Future<void> expectOnAndEnforced(AppDatabase db, String reason) async {
      expect(await _pragmaInt(db, 'foreign_keys'), 1, reason: reason);
      await expectLater(
        db.customStatement(
          'INSERT INTO plan_documents (id, created_at, created_by, '
          'updated_at, updated_by, plan_version_id, document_id, position) '
          "VALUES ('x', 't', 'u', 't', 'u', 'no-version', 'no-document', 1)",
        ),
        // A SqliteException, or on a background isolate the
        // DriftRemoteException that carries it.
        throwsA(
          predicate(
            (Object e) => '$e'.contains('FOREIGN KEY constraint failed'),
            'a FOREIGN KEY constraint failure',
          ),
        ),
        reason: reason,
      );
    }

    test('QA S02-5: a new database, an upgraded one, a reopened one and one upgraded on its second start', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await expectOnAndEnforced(fresh, 'new database');

      final file = await _v1File(dir);
      expect(
        await _start(
          file,
          whenOpen: (db) => expectOnAndEnforced(db, 'upgraded'),
        ),
        isNull,
      );
      expect(
        await _start(
          file,
          whenOpen: (db) => expectOnAndEnforced(db, 'reopened'),
        ),
        isNull,
      );

      final second = await _v1File(
        dir,
        name: 'second.sqlite',
        extraSql: ['CREATE TABLE tmp_for_copy_properties (x TEXT)'],
      );
      expect(await _start(second), isNotNull);
      final old = v1.DatabaseAtV1(NativeDatabase(second));
      await old.customStatement('DROP TABLE tmp_for_copy_properties');
      await old.close();
      expect(
        await _start(
          second,
          whenOpen: (db) => expectOnAndEnforced(db, 'second start'),
        ),
        isNull,
      );
    });

    test('QA S02-5: on a background isolate (the app), and on a connection that turns foreign keys on as it opens', () async {
      final file = await _v1File(dir);
      expect(
        await _start(
          file,
          opener: _backgroundIsolate,
          whenOpen: (db) => expectOnAndEnforced(db, 'background isolate'),
        ),
        isNull,
      );

      // If foreign keys were on when the rebuild dropped `properties`,
      // SQLite would delete its rows and fail on their children. The
      // upgrade turns them off before its transaction, so this works too.
      final eager = await _v1File(dir, name: 'eager.sqlite');
      expect(
        await _start(
          eager,
          opener: (file) => NativeDatabase(
            file,
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON'),
          ),
          whenOpen: (db) async {
            await expectOnAndEnforced(db, 'foreign keys on at setup');
            // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
            // S06-1 (2026-12-08): the latest version is 6.
            // S07-1 (2026-12-12): 7.
            // S17-1 (2026-12-29): now 10.
            expect(await _userVersion(db), 10);
            expect(
              (await db
                      .customSelect('SELECT COUNT(*) AS n FROM properties')
                      .getSingle())
                  .read<int>('n'),
              3,
            );
          },
        ),
        isNull,
      );
    });
  });
}
