import 'dart:io';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/converters.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'data_test_helpers.dart';

Matcher throwsSqlite(String text) => throwsA(
  isA<SqliteException>().having((e) => e.message, 'message', contains(text)),
);

final throwsForeignKeyFailure = throwsSqlite('FOREIGN KEY constraint failed');
final throwsCheckFailure = throwsSqlite('CHECK constraint failed');

const _stamp =
    "'2026-01-01T00:00:00.000Z', 'u', '2026-01-01T00:00:00.000Z', 'u'";

var _rawIds = 0;
String rawId() => 'qa-raw-${_rawIds++}';

PracticeFields brush() => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Brush management',
  unit: PracticeUnit.acres,
  targetAmount: 60,
);

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  // Updated by S02-5 for schema version 2: the new property and plan
  // version columns, no `source_document_id`, and the three new tables.
  test('QA S01-6 AC1: each table has the common columns plus exactly the '
      'columns in the developer notes', () async {
    const common = [
      'id',
      'created_at',
      'created_by',
      'updated_at',
      'updated_by',
      'deleted_at',
    ];
    const expected = {
      'properties': [
        'name',
        'county',
        'county_fips',
        'appraisal_district',
        'appraisal_district_website',
        'appraisal_district_phone',
        'appraisal_district_address',
        'total_acres',
        'wildlife_acres',
        'ecoregion',
        'ecoregion_key',
        'account_numbers',
        'owners',
        'report_required',
        'report_due_month',
        'report_due_day',
        // Schema 3 (S03-7 AC1, AC18).
        'boundary',
        'location_description',
        'legal_description',
        'additional_counties',
        'high_fence',
        'high_fence_note',
        'address_street',
        'address_city',
        'address_state',
        'address_zip',
        'map_point',
        'address_point', // Schema 4 (S04-2 AC1).
      ],
      'documents': [
        'property_id',
        'log_entry_id',
        'kind',
        'file_name',
        'local_path',
        'mime_type',
        'size_bytes',
        'drive_file_id',
        'content_hash', // Schema 3 (S03-7 AC1).
      ],
      'plan_versions': [
        'property_id',
        'version_number',
        'status',
        'effective_from',
        'effective_to',
        'start_year',
        'end_year',
        'target_species',
        'preparer',
        'prepared_by_owner',
        'change_note',
        'activities',
        'based_on_version_id',
        'import_step',
      ],
      'planned_practices': [
        'plan_version_id',
        'practice_key',
        'activity',
        'catalog_key',
        'description',
        'target_amount',
        'unit',
        'location',
        'years',
        'window_start_month',
        'window_end_month',
        'frequency_kind',
        'frequency_count',
        'sort_order',
      ],
      'log_entries': [
        'property_id',
        'practice_key',
        'activity',
        'plan_version_id',
        'start_date',
        'end_date',
        'amount',
        'unit',
        'description',
        'hours',
        'cost_cents',
        'performed_by',
        'notes',
        // Schema 3 (S03-7 AC1).
        'logged_latitude',
        'logged_longitude',
        'logged_accuracy_m',
      ],
      'practice_completions': ['property_id', 'practice_key', 'year'],
      'local_settings': ['key', 'value'],
      'plan_documents': ['plan_version_id', 'document_id', 'position'],
      'changes': [
        'table_name',
        'row_id',
        'field',
        'old_value',
        'new_value',
        // Schema 3 (S03-7 AC11).
        'device_id',
        'seq',
        'property_id',
      ],
      'reminders': [
        'property_id',
        'owner_id',
        'practice_key',
        'title',
        'rule_kind',
        'weekdays',
        'day_of_month',
        'time_of_day',
        'enabled',
      ],
    };
    final notNull = <String, bool>{};
    for (final MapEntry(key: table, value: columns) in expected.entries) {
      final info = await data.db
          .customSelect('PRAGMA table_info($table)')
          .get();
      expect(info.map((r) => r.read<String>('name')).toSet(), {
        ...common,
        ...columns,
      }, reason: table);
      for (final r in info) {
        notNull['$table.${r.read<String>('name')}'] =
            r.read<int>('notnull') == 1;
      }
    }
    for (final column in [
      'properties.name',
      'planned_practices.practice_key',
      'planned_practices.description',
      'log_entries.start_date',
      'log_entries.end_date',
      'local_settings.key',
    ]) {
      expect(notNull[column], isTrue, reason: column);
    }
    for (final column in [
      'log_entries.practice_key',
      'log_entries.plan_version_id',
      'plan_versions.end_year',
      'planned_practices.target_amount',
      'documents.log_entry_id',
    ]) {
      expect(notNull[column], isFalse, reason: column);
    }
    final unique = await data.db
        .customSelect('PRAGMA index_list(local_settings)')
        .get();
    expect(
      unique.where(
        (r) => r.read<int>('unique') == 1 && r.read<String>('origin') == 'u',
      ),
      hasLength(1),
    );
  });

  group('foreign keys', () {
    test('QA S01-6 AC1: foreign keys are on and every parent column is a '
        'foreign key', () async {
      final pragma = await data.db
          .customSelect('PRAGMA foreign_keys')
          .getSingle();
      expect(pragma.read<int>('foreign_keys'), 1);

      Future<Set<String>> keysOf(String table) async {
        final rows = await data.db
            .customSelect('PRAGMA foreign_key_list($table)')
            .get();
        return {
          for (final r in rows)
            '${r.read<String>('from')}->'
                '${r.read<String>('table')}.${r.read<String>('to')}',
        };
      }

      expect(await keysOf('properties'), isEmpty);
      expect(await keysOf('local_settings'), isEmpty);
      expect(await keysOf('documents'), {
        'property_id->properties.id',
        // Schema 3 (S03-7 AC1).
        'log_entry_id->log_entries.id',
      });
      expect(await keysOf('plan_versions'), {
        'property_id->properties.id',
        'based_on_version_id->plan_versions.id',
      });
      expect(await keysOf('plan_documents'), {
        'plan_version_id->plan_versions.id',
        'document_id->documents.id',
      });
      expect(await keysOf('changes'), isEmpty);
      expect(await keysOf('reminders'), {'property_id->properties.id'});
      expect(await keysOf('planned_practices'), {
        'plan_version_id->plan_versions.id',
      });
      expect(await keysOf('log_entries'), {
        'property_id->properties.id',
        'plan_version_id->plan_versions.id',
      });
      expect(await keysOf('practice_completions'), {
        'property_id->properties.id',
      });
    });

    test('QA S01-6: every repository write to a missing parent fails and '
        'stores nothing', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);

      await expectLater(
        data.documents.add(
          propertyId: 'missing',
          kind: DocumentKind.planSource,
          fileName: 'plan.pdf',
          localPath: 'documents/plan.pdf',
        ),
        throwsForeignKeyFailure,
      );
      // Since the D01-2 fix, PlanRepository refuses a practice for any version
      // that isn't a live draft before reaching the database, so a missing
      // version fails with StateError. The planned_practices foreign key itself
      // is still checked by the key listing test above.
      await expectLater(
        data.plans.addPractice('missing-version', brush()),
        throwsStateError,
      );
      await expectLater(
        data.entries.add(
          // S03-21 AC4: valid fields (dated before the clock's today, and
          // saying what was done), so only the missing property fails.
          EntryFields(
            propertyId: 'missing',
            activity: Activity.census,
            startDate: DateTime.utc(2026, 3, 1),
            description: 'Spotlight count',
          ),
        ),
        throwsForeignKeyFailure,
      );
      await expectLater(
        data.completions.markDone('missing', 'key', 2026),
        throwsForeignKeyFailure,
      );
      await expectLater(
        data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(basedOnVersionId: Value('missing')),
        ),
        throwsForeignKeyFailure,
      );
      await expectLater(
        data.db.customStatement(
          'INSERT INTO log_entries (id, created_at, created_by, updated_at, '
          'updated_by, property_id, activity, plan_version_id, start_date, '
          "end_date) VALUES (?, $_stamp, ?, 'census', 'missing', "
          "'2026-05-01', '2026-05-01')",
          [rawId(), property.id],
        ),
        throwsForeignKeyFailure,
      );

      expect(await data.rawCount('documents'), 0);
      expect(await data.rawCount('planned_practices'), 0);
      expect(await data.rawCount('log_entries'), 0);
      expect(await data.rawCount('practice_completions'), 0);
      expect((await data.plans.getVersion(draft.id))!.basedOnVersionId, isNull);
    });

    test('QA S01-6: foreign keys stay on after a file database is closed and '
        'reopened', () async {
      final dir = await Directory.systemTemp.createTemp('wpt_qa_fk_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/app.sqlite');

      final first = AppDatabase(NativeDatabase(file));
      await first.customSelect('SELECT 1').get();
      await first.close();

      final second = AppDatabase(NativeDatabase(file));
      addTearDown(second.close);
      final pragma = await second
          .customSelect('PRAGMA foreign_keys')
          .getSingle();
      expect(pragma.read<int>('foreign_keys'), 1);
      await expectLater(
        second.customStatement(
          'INSERT INTO practice_completions (id, created_at, created_by, '
          'updated_at, updated_by, property_id, practice_key, year) VALUES '
          "(?, $_stamp, 'missing', 'k', 2026)",
          [rawId()],
        ),
        throwsForeignKeyFailure,
      );
    });
  });

  group('CHECK constraints', () {
    test('QA S01-6 AC8: an UPDATE to status final or import step 0 or 6 also '
        'fails', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      await expectLater(
        data.db.customStatement(
          "UPDATE plan_versions SET status = 'final' WHERE id = ?",
          [draft.id],
        ),
        throwsCheckFailure,
      );
      for (final step in [0, 6]) {
        await expectLater(
          data.plans.updateDraft(
            draft.id,
            PlanVersionsCompanion(importStep: Value(step)),
          ),
          throwsCheckFailure,
          reason: 'import step $step',
        );
      }
      final read = (await data.plans.getVersion(draft.id))!;
      expect(read.status, PlanVersionStatus.draft);
      expect(read.importStep, 1);
    });

    test('QA S01-6 AC8: version 0, an entry unit of pounds and a document kind '
        'of photo fail the insert', () async {
      final property = await data.property();
      await expectLater(
        data.db.customStatement(
          'INSERT INTO plan_versions (id, created_at, created_by, updated_at, '
          'updated_by, property_id, version_number, status) VALUES '
          "(?, $_stamp, ?, 0, 'draft')",
          [rawId(), property.id],
        ),
        throwsCheckFailure,
      );
      await expectLater(
        data.db.customStatement(
          'INSERT INTO log_entries (id, created_at, created_by, updated_at, '
          'updated_by, property_id, activity, unit, start_date, end_date) '
          "VALUES (?, $_stamp, ?, 'census', 'pounds', '2026-05-01', "
          "'2026-05-01')",
          [rawId(), property.id],
        ),
        throwsCheckFailure,
      );
      await expectLater(
        data.db.customStatement(
          'INSERT INTO documents (id, created_at, created_by, updated_at, '
          'updated_by, property_id, kind, file_name, local_path) VALUES '
          "(?, $_stamp, ?, 'photo', 'a.jpg', 'documents/a.jpg')",
          [rawId(), property.id],
        ),
        throwsCheckFailure,
      );
      expect(await data.rawCount('plan_versions'), 0);
      expect(await data.rawCount('log_entries'), 0);
      expect(await data.rawCount('documents'), 0);
    });
  });

  group('dates and timestamps (AC7)', () {
    test('QA S01-6 AC7: a start or end date with a time of day is refused and '
        'nothing is stored', () async {
      final property = await data.property();
      await expectLater(
        data.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 3, 14, 10),
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        data.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 3, 14),
            endDate: DateTime.utc(2026, 3, 15, 0, 0, 0, 1),
          ),
        ),
        throwsArgumentError,
      );
      expect(await data.rawCount('log_entries'), 0);
    });

    test(
      'QA S01-6 AC7: a local midnight date keeps its calendar date',
      () async {
        // S03-21 AC4: the clock is after the entry's date, and unplanned
        // work says what was done.
        data.stamps.now = DateTime.utc(2027, 1, 15, 12);
        final property = await data.property();
        final saved = await data.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: DateTime(2026, 12, 31),
            description: 'Spotlight count',
          ),
        );
        expect(saved.startDate, DateTime.utc(2026, 12, 31));
        expect(saved.startDate.isUtc, isTrue);
        final raw = await data.db
            .customSelect('SELECT start_date FROM log_entries')
            .getSingle();
        expect(raw.read<String>('start_date'), '2026-12-31');
      },
    );

    test('QA S01-6 AC7: entries on Jan 1 and Dec 31 belong to their own year '
        'in getForYear', () async {
      // S03-21 AC4: the clock is after the entries' dates, and unplanned
      // work says what was done.
      data.stamps.now = DateTime.utc(2027, 1, 15, 12);
      final property = await data.property();
      Future<LogEntry> add(DateTime day) {
        data.stamps.advance(const Duration(seconds: 1));
        return data.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: day,
            description: 'Spotlight count',
          ),
        );
      }

      final dec2025 = await add(DateTime.utc(2025, 12, 31));
      final jan2026 = await add(DateTime.utc(2026, 1, 1));
      final dec2026 = await add(DateTime.utc(2026, 12, 31));
      final jan2027 = await add(DateTime.utc(2027, 1, 1));
      Future<List<String>> ids(int year) async => [
        for (final e in await data.entries.getForYear(property.id, year)) e.id,
      ];
      expect(await ids(2025), [dec2025.id]);
      expect(await ids(2026), [dec2026.id, jan2026.id]);
      expect(await ids(2027), [jan2027.id]);
    });

    test('QA S01-6 AC7: microseconds are cut, milliseconds kept, and stored '
        'timestamps sort by time as text', () async {
      final times = [
        DateTime.utc(2026, 3, 14, 10, 30, 15, 123, 456),
        DateTime.utc(2026, 3, 14, 10, 30, 15),
        DateTime.utc(2026, 3, 14, 10, 30, 15, 500),
        DateTime.utc(2026, 3, 14, 9, 59, 59, 999),
        DateTime.utc(2026, 3, 14, 10, 30, 16),
      ];
      for (final (i, time) in times.indexed) {
        data.stamps.now = time;
        await data.properties.create(PropertyFields(name: 'P$i'));
      }
      final p0 = (await data.properties.getAll()).firstWhere(
        (p) => p.name == 'P0',
      );
      expect(p0.createdAt, DateTime.utc(2026, 3, 14, 10, 30, 15, 123));
      expect(p0.createdAt.microsecond, 0);
      expect(p0.createdAt.isUtc, isTrue);

      final raw = await data.db
          .customSelect(
            'SELECT name, created_at FROM properties ORDER BY created_at',
          )
          .get();
      expect(raw.map((r) => r.read<String>('name')), [
        'P3',
        'P1',
        'P0',
        'P2',
        'P4',
      ]);
      expect(raw[1].read<String>('created_at'), '2026-03-14T10:30:15.000Z');
      expect(raw[2].read<String>('created_at'), '2026-03-14T10:30:15.123Z');
    });

    test('QA S01-6 AC7: a local clock just after local midnight is stored as '
        'the UTC instant', () async {
      final local = DateTime(2027, 1, 1, 0, 0, 30);
      data.stamps.now = local;
      final property = await data.property();
      final raw = await data.db
          .customSelect(
            'SELECT created_at FROM properties WHERE id = ?',
            variables: [Variable.withString(property.id)],
          )
          .getSingle();
      final text = raw.read<String>('created_at');
      expect(text, endsWith('Z'));
      expect(DateTime.parse(text), local.toUtc());
      expect(property.createdAt.isUtc, isTrue);
    });

    test('QA S01-6 AC7: the date converter rejects text that is not '
        'YYYY-MM-DD', () {
      const converter = DateOnlyConverter();
      for (final bad in [
        '2026-1-5',
        '2026-01-05T00:00:00Z',
        '',
        '05/01/2026',
      ]) {
        expect(
          () => converter.fromSql(bad),
          throwsFormatException,
          reason: bad,
        );
      }
      expect(converter.fromSql('2026-12-31'), DateTime.utc(2026, 12, 31));
      expect(converter.toSql(DateTime.utc(999, 1, 1)), '0999-01-01');
    });
  });

  group('transactions roll back (NFR-4)', () {
    test('QA S01-6: a CHECK failure later in a transaction undoes the earlier '
        'insert', () async {
      await expectLater(
        data.db.transaction(() async {
          final p = await data.properties.create(
            const PropertyFields(name: 'Tx Ranch'),
          );
          // S03-21 AC4: LogEntryRepository refuses this range before the
          // database; the write path below it still meets the CHECK.
          await data.writer.insert(
            data.db.logEntries,
            LogEntriesCompanion(
              propertyId: Value(p.id),
              activity: const Value(Activity.habitatControl),
              startDate: Value(DateTime.utc(2026, 12, 30)),
              endDate: Value(DateTime.utc(2027, 1, 2)),
            ),
            data.stamps.stamp,
          );
        }),
        throwsCheckFailure,
      );
      expect(await data.rawCount('properties'), 0);
      expect(await data.rawCount('log_entries'), 0);
    });

    test('QA S01-6: a foreign key failure later in a transaction undoes the '
        'draft and its practice', () async {
      final property = await data.property();
      await expectLater(
        data.db.transaction(() async {
          final draft = await data.plans.getOrCreateDraft(property.id);
          await data.plans.addPractice(draft.id, brush());
          await data.plans.updateDraft(
            draft.id,
            const PlanVersionsCompanion(basedOnVersionId: Value('missing')),
          );
        }),
        throwsForeignKeyFailure,
      );
      expect(await data.rawCount('plan_versions'), 0);
      expect(await data.rawCount('planned_practices'), 0);
    });

    test('QA S01-6 AC11: activateDraft inside an outer transaction that fails '
        'leaves the draft as it was', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl]),
          importStep: Value(5),
        ),
      );
      await data.plans.addPractice(draft.id, brush());
      await expectLater(
        data.db.transaction(() async {
          await data.plans.activateDraft(draft.id);
          throw StateError('interrupted');
        }),
        throwsStateError,
      );
      final read = (await data.plans.getVersion(draft.id))!;
      expect(read.status, PlanVersionStatus.draft);
      expect(read.effectiveFrom, isNull);
      expect(read.importStep, 5);
      expect(await data.plans.getVersions(property.id), isEmpty);
    });
  });

  test('QA S01-6 AC12 (NFR-3): the year query uses the (property_id, '
      'start_date) index', () async {
    final plan = await data.db
        .customSelect(
          'EXPLAIN QUERY PLAN SELECT * FROM log_entries '
          'WHERE property_id = ? AND start_date BETWEEN ? AND ? '
          'AND deleted_at IS NULL '
          'ORDER BY start_date DESC, created_at DESC, id DESC',
          variables: [
            Variable.withString('p'),
            Variable.withString('2026-01-01'),
            Variable.withString('2026-12-31'),
          ],
        )
        .get();
    final detail = plan.map((r) => r.read<String>('detail')).join('\n');
    expect(detail, contains('log_entries_property_start'));
  });
}
