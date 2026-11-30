// QA round 10: S02-23 AC3 and AC4 (D02-60), Undo's plan version in the
// cases beyond the criteria's: a version that dropped the practice, a new
// version taking effect after the entry's date, and an in-place edit that
// leaves the entry's date with no version in effect.
import 'package:drift/drift.dart' show Value;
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
    // clock starts after this file's dates (up to 2026-08-15).
    data.stamps.now = DateTime.utc(2026, 9, 15, 10, 30, 15, 123);
    property = await data.property();
  });
  tearDown(() => data.close());

  Future<LogEntry> rawEntry(String id) => (data.db.select(
    data.db.logEntries,
  )..where((e) => e.id.equals(id))).getSingle();

  Future<List<String>> changedFields(String id) async => [
    for (final c in await ChangeRecorder(
      data.db,
    ).changesFor(logEntriesTable, id))
      c.field,
  ];

  Future<LogEntry> entryOn(String key, DateTime date) => data.entries.add(
    EntryFields(
      propertyId: property.id,
      practiceKey: key,
      activity: Activity.habitatControl,
      startDate: date,
      amount: 5,
      unit: PracticeUnit.acres,
    ),
  );

  Future<(PlanVersion, String)> v1WithBrush() async {
    final v1 = await data.activePlan(property.id);
    final brush = (await data.plans.getPractices(v1.id)).single;
    return (v1, brush.practiceKey);
  }

  test('QA S02-23 AC3: v2 from Jul 1 that drops the practice still takes '
      'the restored Aug 15 entry (the version in effect, whatever its '
      'practices)', () async {
    final (v1, key) = await v1WithBrush();
    await entryOn(key, DateTime.utc(2026, 3, 1));
    final entry = await entryOn(key, DateTime.utc(2026, 8, 15));
    final deletion = (await data.entries.softDelete(entry.id))!;
    final draft = await data.plans.startEdit(property.id);
    final copy = (await data.plans.getPractices(draft.id)).single;
    await data.plans.deletePractice(copy.id);
    final v2 = (await data.plans.saveEdit(
      draft.id,
      effectiveFrom: DateTime.utc(2026, 7, 1),
      changeNote: 'Dropped brush',
    )).version;
    expect(v2.id, isNot(v1.id));
    data.stamps.advance(const Duration(seconds: 3));

    expect(await data.entries.restore(deletion), isTrue);
    expect((await rawEntry(entry.id)).planVersionId, v2.id);
    expect(await changedFields(entry.id), ['deleted_at', 'deleted_at']);
  });

  test('QA S02-23 AC4: v2 taking effect after the entry\'s date (Sep 1 vs '
      'Aug 15) leaves the restored entry on v1, written as before', () async {
    final (v1, key) = await v1WithBrush();
    await entryOn(key, DateTime.utc(2026, 3, 1));
    final entry = await entryOn(key, DateTime.utc(2026, 8, 15));
    final before = await rawEntry(entry.id);
    final deletion = (await data.entries.softDelete(entry.id))!;
    final draft = await data.plans.startEdit(property.id);
    await data.plans.saveEdit(
      draft.id,
      effectiveFrom: DateTime.utc(2026, 9, 1),
      changeNote: 'Later change',
    );
    data.stamps.advance(const Duration(seconds: 3));

    expect(await data.entries.restore(deletion), isTrue);
    expect(
      await rawEntry(entry.id),
      before.copyWith(
        planVersionId: Value(v1.id),
        updatedAt: data.stamps.now,
        updatedBy: before.updatedBy,
      ),
    );
  });

  test('QA S02-23 AC3 AC4: v1 edited in place to start in 2027 while the '
      '2026 entry is deleted: the restored entry has no version (null), '
      'with no change row for it', () async {
    final (v1, key) = await v1WithBrush();
    final entry = await entryOn(key, DateTime.utc(2026, 8, 15));
    expect(entry.planVersionId, v1.id);
    final deletion = (await data.entries.softDelete(entry.id))!;
    // The deleted entry isn't work logged (S02-12 AC4), so in place.
    final draft = await data.plans.startEdit(property.id);
    await data.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(startYear: Value(2027)),
    );
    final saved = await data.plans.saveEdit(draft.id);
    expect(saved.inPlace, isTrue);
    expect(
      (await data.plans.getVersion(v1.id))!.effectiveFrom,
      DateTime.utc(2027),
    );
    data.stamps.advance(const Duration(seconds: 3));

    expect(await data.entries.restore(deletion), isTrue);
    final restored = await rawEntry(entry.id);
    expect(restored.planVersionId, isNull);
    expect(restored.deletedAt, isNull);
    expect(restored.updatedAt, data.stamps.now);
    expect(await changedFields(entry.id), ['deleted_at', 'deleted_at']);
  });

  test('QA S02-23 AC3: a second restore of the same delete changes nothing '
      'and returns false', () async {
    final (_, key) = await v1WithBrush();
    final entry = await entryOn(key, DateTime.utc(2026, 8, 15));
    final deletion = (await data.entries.softDelete(entry.id))!;
    expect(await data.entries.restore(deletion), isTrue);
    final once = await rawEntry(entry.id);
    data.stamps.advance(const Duration(seconds: 3));
    expect(await data.entries.restore(deletion), isFalse);
    expect(await rawEntry(entry.id), once);
  });
}
