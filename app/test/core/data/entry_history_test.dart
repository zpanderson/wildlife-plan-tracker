// S02-5 AC5–AC8 and AC10: editing and deleting entries records who changed
// what, and when, in the append-only `changes` table.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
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
    // clock starts after this file's dates (2026-06-15 to 2026-07-15).
    data.stamps.now = DateTime.utc(2026, 8, 1, 10, 30, 15, 123);
    property = await data.property();
  });
  tearDown(() => data.close());

  EntryFields entry({
    double? amount = 12.5,
    String? notes,
    DateTime? start,
    DateTime? end,
  }) => EntryFields(
    propertyId: property.id,
    practiceKey: 'practice-key-1',
    activity: Activity.habitatControl,
    startDate: start ?? DateTime.utc(2026, 6, 15),
    endDate: end,
    amount: amount,
    unit: PracticeUnit.acres,
    notes: notes,
  );

  Future<List<ChangeRecord>> changesOf(String rowId) async {
    final rows = await (data.db.select(
      data.db.changes,
    )..where((c) => c.changedRowId.equals(rowId))).get();
    return rows..sort((a, b) => a.field.compareTo(b.field));
  }

  test('S02-5 AC5: an update stamps the row and writes one change per changed field', () async {
    final added = await data.entries.add(entry());
    final createdAt = data.stamps.now;
    data.stamps.advance(const Duration(hours: 1));
    data.stamps.user = 'user-2';

    final updated = await data.entries.update(
      added.id,
      entry(amount: 15, notes: 'Second pass'),
    );

    expect(updated.amount, 15);
    expect(updated.notes, 'Second pass');
    final read = (await data.entries.getEntry(added.id))!;
    expect(read.amount, 15);
    expect(read.notes, 'Second pass');
    expect(read.updatedAt, stampTimeOf(data.stamps.now));
    expect(read.updatedBy, 'user-2');
    expect(read.createdAt, stampTimeOf(createdAt));
    expect(read.createdBy, 'user-1');

    final changes = await changesOf(added.id);
    expect(changes, hasLength(2));
    for (final change in changes) {
      expect(change.changedTable, 'log_entries');
      expect(change.changedRowId, added.id);
      expect(change.createdAt, stampTimeOf(data.stamps.now));
      expect(change.createdBy, 'user-2');
      expect(change.deletedAt, isNull);
    }
    expect(changes[0].field, 'amount');
    expect(changes[0].oldValue, '12.5');
    expect(changes[0].newValue, '15.0');
    expect(changes[1].field, 'notes');
    expect(changes[1].oldValue, isNull);
    expect(changes[1].newValue, '"Second pass"');

    // The raw SQL values: old_value is SQL NULL, not the text "null".
    final raw = await data.db
        .customSelect(
          'SELECT old_value IS NULL AS old_null, new_value FROM changes '
          "WHERE field = 'notes'",
        )
        .getSingle();
    expect(raw.read<int>('old_null'), 1);
    expect(raw.read<String>('new_value'), '"Second pass"');
  });

  test(
    'S02-5 AC5: the row update and its changes are one transaction',
    () async {
      final added = await data.entries.add(entry());
      data.stamps.advance(const Duration(hours: 1));
      // A change row that can't be written (a CHECK on its NOT NULL id is
      // simulated by failing the outer transaction) undoes the update too.
      await expectLater(
        data.db.transaction(() async {
          await data.entries.update(added.id, entry(amount: 15));
          throw StateError('fail after the update');
        }),
        throwsStateError,
      );
      expect((await data.entries.getEntry(added.id))!.amount, 12.5);
      expect(await data.rawCount('changes'), 0);
    },
  );

  // Changed by S02-12 AC17 (F4, D7): plan_version_id is derived, so its
  // change is no longer recorded; the dates are.
  test('S02-5 AC6 (changed by S02-12 AC17): moving the dates into the next version changes plan_version_id and records only the dates', () async {
    final v1 = await data.activePlan(property.id, startYear: 2026);
    final v2draft = await data.plans.getOrCreateDraft(property.id);
    await data.plans.updateDraft(
      v2draft.id,
      const PlanVersionsCompanion(
        startYear: Value(2026),
        activities: Value([Activity.habitatControl]),
      ),
    );
    await data.db.customStatement(
      "UPDATE plan_versions SET status = 'superseded', "
      "effective_to = '2026-06-30' WHERE id = ?",
      [v1.id],
    );
    await data.db.customStatement(
      "UPDATE plan_versions SET status = 'active', "
      "effective_from = '2026-07-01', import_step = NULL WHERE id = ?",
      [v2draft.id],
    );
    final added = await data.entries.add(entry());
    expect(added.planVersionId, v1.id);
    data.stamps.advance(const Duration(hours: 1));

    final updated = await data.entries.update(
      added.id,
      entry(start: DateTime.utc(2026, 7, 15), end: DateTime.utc(2026, 7, 15)),
    );

    expect(updated.planVersionId, v2draft.id);
    expect(updated.updatedAt, stampTimeOf(data.stamps.now));
    expect(updated.updatedBy, data.stamps.user);
    final changes = {
      for (final c in await changesOf(added.id))
        c.field: (c.oldValue, c.newValue),
    };
    expect(changes, {
      'start_date': ('"2026-06-15"', '"2026-07-15"'),
      'end_date': ('"2026-06-15"', '"2026-07-15"'),
    });
  });

  test('S02-12 AC17: an update equal to the stored fields corrects plan_version_id without stamping or recording it', () async {
    final v1 = await data.activePlan(property.id, startYear: 2026);
    final added = await data.entries.add(entry());
    expect(added.planVersionId, v1.id);
    // The entry's version is out of date, as after a merge (F4).
    await data.db.customStatement(
      'UPDATE log_entries SET plan_version_id = NULL WHERE id = ?',
      [added.id],
    );
    data.stamps.advance(const Duration(hours: 1));

    final result = await data.entries.update(added.id, entry());

    expect(result.planVersionId, v1.id);
    expect(result.updatedAt, added.updatedAt);
    expect(result.updatedBy, added.updatedBy);
    final read = (await data.entries.getEntry(added.id))!;
    expect(read.planVersionId, v1.id);
    expect(read.updatedAt, added.updatedAt);
    expect(await data.rawCount('changes'), 0);
  });

  test(
    'S02-5 AC7: an update equal to the stored fields writes nothing',
    () async {
      final added = await data.entries.add(entry(notes: 'Same'));
      data.stamps.advance(const Duration(hours: 1));

      final result = await data.entries.update(added.id, entry(notes: 'Same'));

      expect(result.updatedAt, added.updatedAt);
      expect(
        (await data.entries.getEntry(added.id))!.updatedAt,
        added.updatedAt,
      );
      expect(await data.rawCount('changes'), 0);
    },
  );

  test(
    'S02-5: update refuses another property, and a missing or deleted entry',
    () async {
      final added = await data.entries.add(entry());
      final other = await data.property('Other');
      await expectLater(
        data.entries.update(
          added.id,
          EntryFields(
            propertyId: other.id,
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 6, 15),
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        data.entries.update('missing', entry()),
        throwsStateError,
      );
      await data.entries.softDelete(added.id);
      await expectLater(
        data.entries.update(added.id, entry(amount: 3)),
        throwsStateError,
      );
      expect(await data.rawCount('changes', "field <> 'deleted_at'"), 0);
    },
  );

  test('S02-5 AC8: softDelete sets deletedAt and records it once; a deleted entry reads as null', () async {
    // S03-21 AC4: this test's timestamps are on 2026-03-14, so its entry is
    // dated before then.
    data.stamps.now = DateTime.utc(2026, 3, 14, 10, 30, 15, 123);
    final added = await data.entries.add(
      entry(start: DateTime.utc(2026, 3, 1)),
    );
    final watched = <LogEntry?>[];
    final subscription = data.entries.watchEntry(added.id).listen(watched.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    expect(watched.last?.id, added.id);

    data.stamps.advance(const Duration(hours: 2));
    await data.entries.softDelete(added.id);
    await pumpEventQueue();

    final raw = await (data.db.select(
      data.db.logEntries,
    )..where((e) => e.id.equals(added.id))).getSingle();
    expect(raw.deletedAt, stampTimeOf(data.stamps.now));
    final changes = await changesOf(added.id);
    expect(changes, hasLength(1));
    expect(changes.single.field, 'deleted_at');
    expect(changes.single.oldValue, isNull);
    expect(changes.single.newValue, '"2026-03-14T12:30:15.123Z"');
    expect(await data.entries.getEntry(added.id), isNull);
    expect(watched.last, isNull);

    data.stamps.advance(const Duration(hours: 1));
    await data.entries.softDelete(added.id);
    expect(await changesOf(added.id), hasLength(1));
    expect(
      (await (data.db.select(
        data.db.logEntries,
      )..where((e) => e.id.equals(added.id))).getSingle()).deletedAt,
      raw.deletedAt,
    );
  });

  test('S02-5 AC10: two updates give two rows per changed field; changes rows are never updated or deleted', () async {
    final added = await data.entries.add(entry());
    data.stamps.advance(const Duration(minutes: 1));
    await data.entries.update(added.id, entry(amount: 15, notes: 'One'));
    data.stamps.advance(const Duration(minutes: 1));
    await data.entries.update(added.id, entry(amount: 20, notes: 'Two'));

    final changes = await changesOf(added.id);
    expect(changes.where((c) => c.field == 'amount'), hasLength(2));
    expect(changes.where((c) => c.field == 'notes'), hasLength(2));
    expect(changes, hasLength(4));
    expect([
      for (final c in changes.where((c) => c.field == 'amount'))
        (c.oldValue, c.newValue),
    ], unorderedEquals([('12.5', '15.0'), ('15.0', '20.0')]));

    // Read the code: nothing in lib/ updates or deletes `changes`.
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.endsWith('.g.dart') || file.path.endsWith('.steps.dart')) {
        continue;
      }
      final text = file.readAsStringSync();
      if (RegExp(r'(update|delete)\(\s*(db\.|this\.)?changes\b')
              .hasMatch(text) ||
          RegExp(
            r'(UPDATE|DELETE FROM)\s+changes\b',
            caseSensitive: false,
          ).hasMatch(text)) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty);
  });
}

/// [time] as the repositories stamp it (whole milliseconds, UTC).
DateTime stampTimeOf(DateTime time) => DateTime.fromMillisecondsSinceEpoch(
  time.millisecondsSinceEpoch,
  isUtc: true,
);
