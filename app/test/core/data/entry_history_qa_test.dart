// QA tests for S02-5 AC5–AC8 and AC10: the history of entry edits and
// deletes in the append-only `changes` table.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Property property;

  setUp(() async {
    data = TestData();
    // S03-21 AC4: an entry can't be dated after the clock's today, so the
    // clock starts after this file's dates (up to 2026-12-31).
    data.stamps.now = DateTime.utc(2027, 1, 15, 10, 30, 15, 123);
    property = await data.property();
  });
  tearDown(() => data.close());

  EntryFields fields({
    String? practiceKey = 'key-1',
    Activity activity = Activity.habitatControl,
    DateTime? start,
    DateTime? end,
    double? amount = 12.5,
    PracticeUnit? unit = PracticeUnit.acres,
    String? description,
    double? hours,
    int? costCents,
    String? performedBy,
    String? notes,
  }) => EntryFields(
    propertyId: property.id,
    practiceKey: practiceKey,
    activity: activity,
    startDate: start ?? DateTime.utc(2026, 6, 15),
    endDate: end,
    amount: amount,
    unit: unit,
    description: description,
    hours: hours,
    costCents: costCents,
    performedBy: performedBy,
    notes: notes,
  );

  Future<Map<String, (String?, String?)>> changesOf(String rowId) async => {
    for (final c in await (data.db.select(
      data.db.changes,
    )..where((c) => c.changedRowId.equals(rowId))).get())
      c.field: (c.oldValue, c.newValue),
  };

  /// [f]'s columns, as the write path takes them.
  LogEntriesCompanion columnsOf(EntryFields f) => LogEntriesCompanion(
    practiceKey: Value(f.practiceKey),
    activity: Value(f.activity),
    startDate: Value(f.startDate),
    endDate: Value(f.endDate),
    amount: Value(f.amount),
    unit: Value(f.unit),
    description: Value(f.description),
    hours: Value(f.hours),
    costCents: Value(f.costCents),
    performedBy: Value(f.performedBy),
    notes: Value(f.notes),
  );

  // S03-21 AC4: LogEntryRepository refuses values the forms refuse (a zero
  // or negative amount, zero hours). The tests that store such values to
  // check how `changes` encodes them, or that an equal update writes
  // nothing, write through the write path below the repository instead,
  // which now does the comparing and recording (S03-21 AC2, AC3).

  /// Stores an entry with [f]'s values through the write path.
  Future<LogEntry> writeEntry(EntryFields f) => data.writer.insert(
    data.db.logEntries,
    columnsOf(f).copyWith(propertyId: Value(f.propertyId)),
    data.stamps.stamp,
  );

  /// Writes [f]'s values over entry [id] through the write path.
  Future<LogEntry> rewriteEntry(String id, EntryFields f) async => (await data
      .writer
      .update(data.db.logEntries, id, columnsOf(f), data.stamps.stamp))!;

  /// A trigger that makes every insert into `changes` fail, so a write that
  /// isn't in the same transaction as its history would show.
  Future<void> failChangeInserts() => data.db.customStatement(
    'CREATE TRIGGER qa_fail_changes BEFORE INSERT ON changes '
    "BEGIN SELECT RAISE(ABORT, 'QA: changes insert refused'); END",
  );

  Future<Map<String, Object?>> rawEntry(String id) async => Map.of(
    (await data.db
            .customSelect(
              'SELECT * FROM log_entries WHERE id = ?',
              variables: [Variable(id)],
            )
            .getSingle())
        .data,
  );

  test('QA S02-5 AC5: when its changes row can\'t be written, the entry update is undone too', () async {
    final added = await data.entries.add(fields());
    final before = await rawEntry(added.id);
    await failChangeInserts();
    data.stamps.advance(const Duration(hours: 1));

    await expectLater(
      data.entries.update(added.id, fields(amount: 15, notes: 'Second pass')),
      throwsA(isA<SqliteException>()),
    );

    expect(await rawEntry(added.id), before);
    expect(await data.rawCount('changes'), 0);
  });

  test('QA S02-5 AC8: when its changes row can\'t be written, the soft delete is undone too', () async {
    final added = await data.entries.add(fields());
    final before = await rawEntry(added.id);
    await failChangeInserts();
    data.stamps.advance(const Duration(hours: 1));

    await expectLater(
      data.entries.softDelete(added.id),
      throwsA(isA<SqliteException>()),
    );

    expect(await rawEntry(added.id), before);
    expect(await data.entries.getEntry(added.id), isNotNull);
  });

  test('QA S02-5 AC5: every editable field is recorded with its column name and JSON value', () async {
    final added = await data.entries.add(
      fields(
        practiceKey: 'key-1',
        amount: 12.5,
        hours: 3.25,
        costCents: 125000,
        performedBy: 'Pat',
        notes: 'First',
      ),
    );
    data.stamps.advance(const Duration(hours: 1));
    data.stamps.user = 'user-2';

    // Unplanned work now: practice key and amount cleared, a description,
    // another activity and unit, a range. (Zero hours: the write path.)
    await rewriteEntry(
      added.id,
      fields(
        practiceKey: null,
        activity: Activity.supplementalWater,
        start: DateTime.utc(2026, 6, 15),
        end: DateTime.utc(2026, 6, 20),
        amount: null,
        unit: PracticeUnit.gallons,
        description: 'Filled the "big" trough',
        hours: 0,
        costCents: 0,
        performedBy: null,
        notes: null,
      ),
    );

    expect(await changesOf(added.id), {
      'practice_key': ('"key-1"', null),
      'activity': ('"habitatControl"', '"supplementalWater"'),
      'end_date': ('"2026-06-15"', '"2026-06-20"'),
      'amount': ('12.5', null),
      'unit': ('"acres"', '"gallons"'),
      'description': (null, r'"Filled the \"big\" trough"'),
      'hours': ('3.25', '0.0'),
      'cost_cents': ('125000', '0'),
      'performed_by': ('"Pat"', null),
      'notes': ('"First"', null),
    });
    // Cleared values are SQL NULL, not the text "null".
    expect(
      await data.rawCount(
        'changes',
        "new_value IS NULL AND field IN ('practice_key', 'amount', "
            "'performed_by', 'notes')",
      ),
      4,
    );
    expect(await data.rawCount('changes', "new_value = 'null'"), 0);
    for (final change in await data.db.select(data.db.changes).get()) {
      expect(change.createdBy, 'user-2');
      expect(change.updatedBy, 'user-2');
      expect(change.createdAt, change.updatedAt);
      expect(change.id, isUuidV4);
    }
  });

  test('QA S02-5 AC5: zero, negative and whole amounts, and long text with quotes and newlines, are stored as JSON that decodes back', () async {
    final notes = [
      'Line one',
      'Line "two"\twith a tab',
      r'Back\slash',
      'Peña \u{1F98C}',
      'y' * 5000,
    ].join('\n');
    final added = await writeEntry(fields(amount: 0));
    for (final (amount, text) in [
      (-2.5, notes),
      (15.0, notes),
      (0.1 + 0.2, 'short'),
    ]) {
      data.stamps.advance(const Duration(minutes: 1));
      await rewriteEntry(added.id, fields(amount: amount, notes: text));
    }

    final rows = await (data.db.select(
      data.db.changes,
    )..where((c) => c.field.equals('amount'))).get();
    rows.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    expect(
      [for (final r in rows) (r.oldValue, r.newValue)],
      [('0.0', '-2.5'), ('-2.5', '15.0'), ('15.0', '0.30000000000000004')],
    );
    final noteRows = await (data.db.select(
      data.db.changes,
    )..where((c) => c.field.equals('notes'))).get();
    noteRows.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    expect(noteRows, hasLength(2));
    expect(noteRows.first.oldValue, isNull);
    expect(jsonDecode(noteRows.first.newValue!), notes);
    expect(jsonDecode(noteRows.last.oldValue!), notes);
    expect(jsonDecode(noteRows.last.newValue!), 'short');
    expect((await data.entries.getEntry(added.id))!.notes, 'short');
  });

  group('QA S02-5 AC6: plan_version_id follows the start date', () {
    late PlanVersion v1;
    late PlanVersion v2;

    // v1 to 2026-06-30, v2 from 2026-07-01, as in AC6.
    setUp(() async {
      v1 = await data.activePlan(property.id, startYear: 2025);
      final draft = await data.plans.getOrCreateDraft(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2025),
          activities: Value([Activity.habitatControl]),
        ),
      );
      await data.db.customStatement(
        "UPDATE plan_versions SET status = 'superseded', "
        "effective_from = '2025-01-01', effective_to = '2026-06-30' "
        'WHERE id = ?',
        [v1.id],
      );
      await data.db.customStatement(
        "UPDATE plan_versions SET status = 'active', "
        "effective_from = '2026-07-01', import_step = NULL WHERE id = ?",
        [draft.id],
      );
      v2 = (await data.plans.getVersion(draft.id))!;
    });

    // Changed by S02-12 AC17 (F4, D7): plan_version_id still follows the
    // date, but its change is no longer recorded.
    test('QA S02-5 AC6 (changed by S02-12 AC17): the last day of v1 and the first of v2, both ways, and a move within v1; no version change is recorded', () async {
      final entry = await data.entries.add(
        fields(start: DateTime.utc(2026, 6, 30)),
      );
      expect(entry.planVersionId, v1.id);

      data.stamps.advance(const Duration(minutes: 1));
      final forward = await data.entries.update(
        entry.id,
        fields(start: DateTime.utc(2026, 7, 1)),
      );
      expect(forward.planVersionId, v2.id);

      data.stamps.advance(const Duration(minutes: 1));
      final back = await data.entries.update(
        entry.id,
        fields(start: DateTime.utc(2026, 6, 30)),
      );
      expect(back.planVersionId, v1.id);

      data.stamps.advance(const Duration(minutes: 1));
      await data.entries.update(
        entry.id,
        fields(start: DateTime.utc(2026, 1, 1)),
      );

      final rows =
          await (data.db.select(data.db.changes)
                ..where((c) => c.changedRowId.equals(entry.id))
                ..orderBy([(c) => OrderingTerm.asc(c.createdAt)]))
              .get();
      expect([
        for (final r in rows)
          if (r.field == 'plan_version_id') (r.oldValue, r.newValue),
      ], isEmpty);
      expect((await data.entries.getEntry(entry.id))!.planVersionId, v1.id);
      expect(
        [
          for (final r in rows)
            if (r.field == 'start_date') (r.oldValue, r.newValue),
        ],
        [
          ('"2026-06-30"', '"2026-07-01"'),
          ('"2026-07-01"', '"2026-06-30"'),
          ('"2026-06-30"', '"2026-01-01"'),
        ],
      );
    });

    test('QA S02-5 AC6 (changed by S02-12 AC17): moving across the year end into the earlier plan, and before any plan (no version, SQL NULL), with no version change recorded', () async {
      final entry = await data.entries.add(
        fields(start: DateTime.utc(2026, 1, 1)),
      );
      expect(entry.planVersionId, v1.id);
      data.stamps.advance(const Duration(minutes: 1));
      final lastYear = await data.entries.update(
        entry.id,
        fields(start: DateTime.utc(2025, 12, 31)),
      );
      expect(lastYear.planVersionId, v1.id);

      data.stamps.advance(const Duration(minutes: 1));
      final before = await data.entries.update(
        entry.id,
        fields(start: DateTime.utc(2024, 12, 31)),
      );
      expect(before.planVersionId, isNull);
      final versionChanges =
          await (data.db.select(data.db.changes)..where(
                (c) =>
                    c.changedRowId.equals(entry.id) &
                    c.field.equals('plan_version_id'),
              ))
              .get();
      expect(versionChanges, isEmpty);
      expect((await data.entries.getEntry(entry.id))!.planVersionId, isNull);
    });

    test('QA S02-5 AC6: a range that would cross the year end is refused and nothing is written', () async {
      final entry = await data.entries.add(
        fields(start: DateTime.utc(2025, 12, 20)),
      );
      data.stamps.advance(const Duration(minutes: 1));
      // S03-21 AC4: LogEntryRepository.update now refuses this range with an
      // ArgumentError before writing; the write path below it still meets
      // the CHECK, the database's backstop (D8).
      await expectLater(
        data.writer.update(
          data.db.logEntries,
          entry.id,
          LogEntriesCompanion(endDate: Value(DateTime.utc(2026, 1, 5))),
          data.stamps.stamp,
        ),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        data.entries.update(
          entry.id,
          fields(
            start: DateTime.utc(2025, 12, 20),
            end: DateTime.utc(2026, 1, 5),
          ),
        ),
        throwsArgumentError,
      );
      expect(await data.rawCount('changes'), 0);
      expect(
        (await data.entries.getEntry(entry.id))!.endDate,
        DateTime.utc(2025, 12, 20),
      );
    });
  });

  test('QA S02-5 AC7: an update equal to the stored row, field for field, writes nothing, even after the clock and user change', () async {
    final added = await writeEntry(
      fields(
        practiceKey: null,
        activity: Activity.census,
        start: DateTime.utc(2026, 12, 31),
        amount: 0,
        unit: PracticeUnit.head,
        description: 'Spotlight count',
        hours: 1.5,
        costCents: 0,
        performedBy: 'Pat',
        notes: 'Same',
      ),
    );
    data.stamps.advance(const Duration(days: 30));
    data.stamps.user = 'user-2';

    final result = await rewriteEntry(
      added.id,
      fields(
        practiceKey: null,
        activity: Activity.census,
        start: DateTime.utc(2026, 12, 31),
        end: DateTime.utc(2026, 12, 31),
        amount: 0.0,
        unit: PracticeUnit.head,
        description: 'Spotlight count',
        hours: 1.5,
        costCents: 0,
        performedBy: 'Pat',
        notes: 'Same',
      ),
    );

    expect(result.updatedAt, added.updatedAt);
    expect(result.updatedBy, 'user-1');
    expect(await data.rawCount('changes'), 0);
  });

  test('QA S02-5 AC8: the deleted_at value is the UTC timestamp with milliseconds, also for a local clock and whole seconds', () async {
    final added = await data.entries.add(fields());
    // A clock that gives local time with no milliseconds.
    final local = DateTime(2026, 11, 29, 6, 5, 4);
    final repository = LogEntryRepository(
      data.db,
      clock: () => local,
      currentUserId: () async => 'user-3',
    );

    await repository.softDelete(added.id);

    final change = await (data.db.select(
      data.db.changes,
    )..where((c) => c.changedRowId.equals(added.id))).getSingle();
    final expected = local.toUtc().toIso8601String();
    expect(expected, endsWith('.000Z'));
    expect(change.newValue, '"$expected"');
    expect(change.createdBy, 'user-3');
    final raw = await rawEntry(added.id);
    expect(raw['deleted_at'], expected);
    expect(raw['updated_at'], expected);
    expect(raw['updated_by'], 'user-3');
    expect(await data.entries.getEntry(added.id), isNull);
    expect(await data.entries.getEntry('no-such-entry'), isNull);
    expect(await data.entries.watchEntry('no-such-entry').first, isNull);
    // Deleting a missing entry writes nothing.
    await data.entries.softDelete('no-such-entry');
    expect(await data.rawCount('changes'), 1);
  });

  test('QA S02-5 AC8: a deleted entry is gone from the year list and recent practices, and can\'t be edited', () async {
    final keep = await data.entries.add(fields(practiceKey: 'key-keep'));
    final gone = await data.entries.add(fields(practiceKey: 'key-gone'));
    data.stamps.advance(const Duration(minutes: 1));
    await data.entries.softDelete(gone.id);

    expect(
      [for (final e in await data.entries.getForYear(property.id, 2026)) e.id],
      [keep.id],
    );
    expect(await data.entries.getRecentPracticeKeys(property.id), ['key-keep']);
    await expectLater(
      data.entries.update(gone.id, fields(amount: 1)),
      throwsStateError,
    );
    expect(await data.rawCount('changes'), 1);
  });

  test('QA S02-5 AC10: earlier changes rows stay byte for byte as later edits and the delete are added', () async {
    final added = await data.entries.add(fields());
    Future<List<Map<String, Object?>>> rawChanges() async => [
      for (final row
          in await data.db
              .customSelect('SELECT * FROM changes ORDER BY created_at, id')
              .get())
        Map.of(row.data),
    ];

    final snapshots = <List<Map<String, Object?>>>[];
    for (final (amount, notes) in [
      (15.0, 'One'),
      (20.0, 'Two'),
      (25.0, 'Three'),
    ]) {
      data.stamps.advance(const Duration(minutes: 1));
      await data.entries.update(added.id, fields(amount: amount, notes: notes));
      snapshots.add(await rawChanges());
    }
    data.stamps.advance(const Duration(minutes: 1));
    await data.entries.softDelete(added.id);
    final all = await rawChanges();

    expect([for (final s in snapshots) s.length], [2, 4, 6]);
    expect(all, hasLength(7));
    // Each snapshot is a prefix of the final table: nothing was changed.
    for (final snapshot in snapshots) {
      expect(all.sublist(0, snapshot.length), snapshot);
    }
    expect(all.map((r) => r['id']).toSet(), hasLength(7));
    expect(all.every((r) => r['deleted_at'] == null), isTrue);
    expect(
      [
        for (final r in all)
          if (r['field'] == 'amount') r['new_value'],
      ],
      ['15.0', '20.0', '25.0'],
    );
  });

  test('QA S02-5 AC10: lib/ only inserts into and selects from changes (read)', () {
    final uses = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.endsWith('.g.dart') || file.path.endsWith('.steps.dart')) {
        continue;
      }
      final text = file.readAsStringSync();
      for (final match in RegExp(
        r'[^\n]*\bdb\.changes\b[^\n]*',
      ).allMatches(text)) {
        uses.add('${file.path}: ${match[0]!.trim()}');
      }
      for (final pattern in [
        RegExp(
          r'\b(UPDATE|DELETE\s+FROM|REPLACE\s+INTO|INSERT\s+OR\s+REPLACE\s+INTO)\s+"?changes\b',
          caseSensitive: false,
        ),
        // drift's table extensions, e.g. db.changes.deleteWhere(...).
        RegExp(
          r'\bdb\.changes\.(delete|update|replace|insertOnConflictUpdate|insertOne|insertAll)\w*\(',
        ),
      ]) {
        expect(pattern.hasMatch(text), isFalse, reason: file.path);
      }
    }
    expect(uses, [
      'lib/core/data/repositories/change_recorder.dart: .into(db.changes)',
      'lib/core/data/repositories/change_recorder.dart: (db.select(db.changes)',
    ]);
    // The insert uses the default mode (no replace on a clashing id).
    final recorder = File('lib/core/data/repositories/change_recorder.dart')
        .readAsStringSync();
    expect(recorder, isNot(contains('mode:')));
    expect(recorder, isNot(contains('InsertMode')));
  });

  test('QA S02-5 AC5: changeValue gives the documented JSON for each kind of value', () {
    expect(changeValue(null), isNull);
    expect(changeValue(12.5), '12.5');
    expect(changeValue(15.0), '15.0');
    expect(changeValue(-0.5), '-0.5');
    expect(changeValue(7), '7');
    expect(changeValue('2026-07-15'), '"2026-07-15"');
    expect(changeValue('say "hi"\n'), r'"say \"hi\"\n"');
    expect(changeValue(Activity.supplementalShelter), '"supplementalShelter"');
    expect(changeValue([2026, 2028]), '[2026,2028]');
    expect(
      changeValue(DateTime.utc(2026, 3, 14, 10, 30, 15, 123, 456)),
      '"2026-03-14T10:30:15.123Z"',
    );
    expect(changeValue(DateTime.utc(2026, 1, 1)), '"2026-01-01T00:00:00.000Z"');
  });
}
