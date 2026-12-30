import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'data_test_helpers.dart';

const tables = [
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
  // Schema 3 (S03-7 AC1, AC18, AC21).
  'map_features',
  'entry_features',
  'photos',
  'file_states',
  'property_owners',
  'appraisal_accounts',
  // Schema 4 (S04-2 AC1).
  'map_symbol_choices',
  // S05-1 (2026-12-05): where features and the boundary were.
  'map_feature_placements',
  'property_boundaries',
  // S06-1 (2026-12-08): a year's report answers and the built reports.
  'report_answers',
  'reports',
  // S07-1 (2026-12-12): the census tables.
  'census_surveys',
  'census_counts',
  'harvest_records',
  'route_visibility',
  'property_species',
  // S10-1 (2026-12-22): what was said about each job.
  'entry_details',
  // S15-4 (2026-12-25): what each place is used for.
  'feature_practices',
  // S17-1 (2026-12-29): what was found in each box, and a place's own facts.
  'nest_box_checks',
  'feature_facts',
];

const commonColumns = [
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
];

Matcher throwsCheckFailure() => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('CHECK constraint failed'),
  ),
);

void main() {
  late TestData data;

  setUp(() => data = TestData());
  tearDown(() => data.close());

  group('schema', () {
    // S02-5 AC1 replaces S01-6 AC1's version 1 and adds three tables;
    // S03-7 AC1 makes it version 3 with six more; S04-2 AC1 version 4
    // with one more; S05-1 AC1 (2026-12-05) version 5 with two more;
    // S06-1 AC1 (2026-12-08) version 6 with two more; S07-1 AC1 to AC4
    // (2026-12-12) version 7 with five more; S10-1 (2026-12-22)
    // version 8 with one more; S15-4 (2026-12-25) version 9 with one;
    // S17-1 (2026-12-29) version 10 with two.
    test('S01-6 AC1, S02-5 AC1, S03-7 AC1, S04-2 AC1, S05-1 AC1, S06-1 AC1, '
        'S07-1 AC1, S10-1, S15-4, S17-1: the thirty tables exist and schemaVersion is 10', () async {
      final rows = await data.db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      expect(rows.map((r) => r.read<String>('name')).toSet(), tables.toSet());
      // S17-1 (2026-12-29): now 10.
      expect(data.db.schemaVersion, 10);
      final version = await data.db
          .customSelect('PRAGMA user_version')
          .getSingle();
      // S17-1 (2026-12-29): now 10.
      expect(version.read<int>('user_version'), 10);
    });

    test('S01-6 AC1: every table has the common columns', () async {
      for (final table in tables) {
        final info = await data.db
            .customSelect('PRAGMA table_info($table)')
            .get();
        final columns = {
          for (final row in info)
            row.read<String>('name'): (
              notNull: row.read<int>('notnull') == 1,
              pk: row.read<int>('pk') == 1,
            ),
        };
        for (final column in commonColumns) {
          expect(columns.keys, contains(column), reason: '$table.$column');
        }
        expect(columns['id']!.pk, isTrue, reason: '$table.id is the key');
        for (final column in commonColumns.skip(1).take(4)) {
          expect(columns[column]!.notNull, isTrue, reason: '$table.$column');
        }
        expect(columns['deleted_at']!.notNull, isFalse, reason: table);
      }
    });

    test('log_entries has the (property_id, start_date) index', () async {
      final info = await data.db
          .customSelect('PRAGMA index_info(log_entries_property_start)')
          .get();
      expect(info.map((r) => r.read<String>('name')), [
        'property_id',
        'start_date',
      ]);
    });
  });

  group('stored values', () {
    test(
      'S01-6 AC6: an entry for supplementalWater stores that text',
      () async {
        final property = await data.property();
        await data.entries.add(
          // S03-21 AC4: dated before the clock's today (2026-03-14), and
          // unplanned work says what was done.
          EntryFields(
            propertyId: property.id,
            activity: Activity.supplementalWater,
            startDate: DateTime.utc(2026, 3, 1),
            amount: 300,
            unit: PracticeUnit.gallons,
            description: 'Filled the trough',
          ),
        );
        final row = await data.db
            .customSelect('SELECT activity, unit FROM log_entries')
            .getSingle();
        expect(row.read<String>('activity'), 'supplementalWater');
        expect(row.read<String>('unit'), 'gallons');
      },
    );

    test(
      'S01-6 AC7: a 2026-12-31 start date reads back as that UTC date',
      () async {
        // S03-21 AC4: the clock is after the entry's date, and unplanned
        // work says what was done.
        data.stamps.now = DateTime.utc(2027, 1, 15, 12);
        final property = await data.property();
        final saved = await data.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.census,
            startDate: DateTime.utc(2026, 12, 31),
            description: 'Spotlight count',
          ),
        );
        final read = (await data.entries.getForYear(property.id, 2026)).single;
        expect(read.startDate, DateTime.utc(2026, 12, 31));
        expect(read.startDate.isUtc, isTrue);
        expect(read.endDate, DateTime.utc(2026, 12, 31));
        expect(saved.startDate, DateTime.utc(2026, 12, 31));
        final raw = await data.db
            .customSelect('SELECT start_date, end_date FROM log_entries')
            .getSingle();
        expect(raw.read<String>('start_date'), '2026-12-31');
        expect(raw.read<String>('end_date'), '2026-12-31');
      },
    );

    test('S01-6 AC7: timestamps read back as UTC with milliseconds', () async {
      data.stamps.now = DateTime.utc(2026, 3, 14, 10, 30, 15, 123);
      final property = await data.property();
      final read = (await data.properties.getById(property.id))!;
      expect(read.createdAt, DateTime.utc(2026, 3, 14, 10, 30, 15, 123));
      expect(read.createdAt.isUtc, isTrue);
      expect(read.createdAt.millisecond, 123);
      expect(read.updatedAt, read.createdAt);
      final raw = await data.db
          .customSelect('SELECT created_at FROM properties')
          .getSingle();
      expect(raw.read<String>('created_at'), '2026-03-14T10:30:15.123Z');
    });

    test(
      'S01-6 AC7: a local clock time is stored as the same UTC instant',
      () async {
        final local = DateTime(2026, 7, 4, 18, 5, 9, 250);
        data.stamps.now = local;
        final property = await data.property();
        final read = (await data.properties.getById(property.id))!;
        expect(read.createdAt.isUtc, isTrue);
        expect(read.createdAt, local.toUtc());
      },
    );

    test('lists of strings, ints and activities round-trip', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      final updated = await data.plans.updateDraft(
        draft.id,
        PlanVersionsCompanion(
          targetSpecies: const Value(['White-tailed deer', 'Bobwhite quail']),
          activities: const Value([Activity.census, Activity.habitatControl]),
        ),
      );
      expect(updated.targetSpecies, ['White-tailed deer', 'Bobwhite quail']);
      expect(updated.activities, [Activity.census, Activity.habitatControl]);
      final practice = await data.plans.addPractice(
        draft.id,
        PracticeFields(
          activity: Activity.census,
          description: 'Spotlight counts',
          unit: PracticeUnit.each,
          years: [2027, 2028],
          window: TimingWindow(8, 10),
          frequency: Frequency.times(3),
        ),
      );
      final read = (await data.plans.getPractices(draft.id)).single;
      expect(read.years, [2027, 2028]);
      expect(read.id, practice.id);
      final raw = await data.db
          .customSelect('SELECT activities FROM plan_versions')
          .getSingle();
      expect(raw.read<String>('activities'), '["census","habitatControl"]');
    });
  });

  group('CHECK constraints', () {
    late String propertyId;
    late String versionId;

    setUp(() async {
      propertyId = (await data.property()).id;
      versionId = (await data.plans.getOrCreateDraft(propertyId)).id;
    });

    Future<void> insertPractice({
      int startMonth = 1,
      int endMonth = 12,
      String activity = 'census',
      String unit = 'each',
      String kind = 'once',
      int? count,
    }) => data.db.customStatement(
      'INSERT INTO planned_practices (id, created_at, created_by, updated_at, '
      'updated_by, plan_version_id, practice_key, activity, description, '
      'unit, window_start_month, window_end_month, frequency_kind, '
      'frequency_count, sort_order) '
      "VALUES (?, '2026-01-01T00:00:00.000Z', 'u', "
      "'2026-01-01T00:00:00.000Z', 'u', ?, ?, ?, 'x', ?, ?, ?, ?, ?, 0)",
      [
        newRawId(),
        versionId,
        newRawId(),
        activity,
        unit,
        startMonth,
        endMonth,
        kind,
        count,
      ],
    );

    Future<void> insertVersion(String status) => data.db.customStatement(
      'INSERT INTO plan_versions (id, created_at, created_by, updated_at, '
      'updated_by, property_id, version_number, status) '
      "VALUES (?, '2026-01-01T00:00:00.000Z', 'u', "
      "'2026-01-01T00:00:00.000Z', 'u', ?, 2, ?)",
      [newRawId(), propertyId, status],
    );

    test('S01-6 AC8: a window start month of 13 fails the insert', () async {
      await expectLater(insertPractice(startMonth: 13), throwsCheckFailure());
      await expectLater(insertPractice(endMonth: 13), throwsCheckFailure());
      await expectLater(insertPractice(startMonth: 0), throwsCheckFailure());
      expect(await data.rawCount('planned_practices'), 0);
      await insertPractice(startMonth: 12, endMonth: 2);
      expect(await data.rawCount('planned_practices'), 1);
    });

    test(
      'S01-6 AC8: a plan version with status final fails the insert',
      () async {
        await expectLater(insertVersion('final'), throwsCheckFailure());
        expect(await data.rawCount('plan_versions'), 1);
        await insertVersion('superseded');
        expect(await data.rawCount('plan_versions'), 2);
      },
    );

    test('unknown activity, unit or frequency text fails the insert', () async {
      await expectLater(
        insertPractice(activity: 'water'),
        throwsCheckFailure(),
      );
      await expectLater(insertPractice(unit: 'pounds'), throwsCheckFailure());
      await expectLater(insertPractice(kind: 'daily'), throwsCheckFailure());
    });

    test('frequency_count is 2-99 for times and null otherwise', () async {
      await expectLater(insertPractice(kind: 'times'), throwsCheckFailure());
      await expectLater(
        insertPractice(kind: 'times', count: 1),
        throwsCheckFailure(),
      );
      await expectLater(
        insertPractice(kind: 'times', count: 100),
        throwsCheckFailure(),
      );
      await expectLater(
        insertPractice(kind: 'weekly', count: 3),
        throwsCheckFailure(),
      );
      await insertPractice(kind: 'times', count: 3);
      await insertPractice(kind: 'weekly');
      expect(await data.rawCount('planned_practices'), 2);
    });

    test('every enum value passes its CHECK list', () async {
      for (final activity in Activity.values) {
        await insertPractice(activity: activity.name);
      }
      for (final unit in PracticeUnit.values) {
        await insertPractice(unit: unit.name);
      }
      for (final kind in FrequencyKind.values) {
        await insertPractice(
          kind: kind.name,
          count: kind == FrequencyKind.times ? 2 : null,
        );
      }
      for (final kind in DocumentKind.values) {
        await data.documents.add(
          propertyId: propertyId,
          kind: kind,
          fileName: 'f',
          localPath: 'documents/f',
        );
      }
      for (final status in ['active', 'superseded']) {
        await insertVersion(status);
      }
      expect(
        await data.rawCount('planned_practices'),
        Activity.values.length +
            PracticeUnit.values.length +
            FrequencyKind.values.length,
      );
    });

    test(
      'an entry range must end on or after its start, in one year',
      () async {
        // S03-21 AC4: LogEntryRepository refuses these ranges before the
        // database; the write path below it still meets the CHECKs.
        Future<void> add(DateTime start, DateTime end) async {
          await data.writer.insert(
            data.db.logEntries,
            LogEntriesCompanion(
              propertyId: Value(propertyId),
              activity: const Value(Activity.habitatControl),
              startDate: Value(start),
              endDate: Value(end),
            ),
            data.stamps.stamp,
          );
        }

        await expectLater(
          add(DateTime.utc(2026, 3, 2), DateTime.utc(2026, 3, 1)),
          throwsCheckFailure(),
        );
        await expectLater(
          add(DateTime.utc(2026, 12, 30), DateTime.utc(2027, 1, 2)),
          throwsCheckFailure(),
        );
        await add(DateTime.utc(2026, 3, 1), DateTime.utc(2026, 3, 3));
        expect(await data.rawCount('log_entries'), 1);
      },
    );

    test('a foreign key to a missing property fails the insert', () async {
      await expectLater(
        data.plans.getOrCreateDraft('no-such-property'),
        throwsA(isA<SqliteException>()),
      );
    });
  });
}

var _rawIds = 0;
String newRawId() => 'raw-${_rawIds++}';
