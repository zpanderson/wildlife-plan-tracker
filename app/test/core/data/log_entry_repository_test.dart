import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;

  setUp(() {
    data = TestData();
    // S03-21 AC4: an entry can't be dated after the clock's today, so the
    // clock starts after this file's dates (up to 2026-12-31).
    data.stamps.now = DateTime.utc(2027, 1, 15, 10, 30, 15, 123);
  });
  tearDown(() => data.close());

  Future<LogEntry> add(
    String propertyId,
    DateTime start, {
    String? notes,
    String? practiceKey,
  }) {
    // Each entry is saved a minute after the previous one.
    data.stamps.advance(const Duration(minutes: 1));
    return data.entries.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.habitatControl,
        startDate: start,
        practiceKey: practiceKey,
        notes: notes,
        // S03-21 AC4: unplanned work says what was done.
        description: practiceKey == null ? 'Unplanned work' : null,
      ),
    );
  }

  test('S01-6 AC12: watchForYear emits the year\'s entries for the property, '
      'newest first, and again when one is added', () async {
    final a = (await data.property('A')).id;
    final b = (await data.property('B')).id;
    await add(a, DateTime.utc(2025, 12, 31), notes: 'a-2025-12-31');
    final jan1 = await add(a, DateTime.utc(2026, 1, 1), notes: 'jan1');
    final jun15 = await add(a, DateTime.utc(2026, 6, 15), notes: 'jun15');
    final dec31 = await add(a, DateTime.utc(2026, 12, 31), notes: 'dec31');
    await add(b, DateTime.utc(2026, 5, 5), notes: 'b');
    final deleted = await add(a, DateTime.utc(2026, 7, 1), notes: 'deleted');
    await data.entries.softDelete(deleted.id);

    final stream = StreamIterator(data.entries.watchForYear(a, 2026));
    expect(await stream.moveNext(), isTrue);
    expect(stream.current.map((e) => e.id), [dec31.id, jun15.id, jan1.id]);

    // Same start date as jun15 but saved later, so it sorts before it.
    final jun15Later = await add(a, DateTime.utc(2026, 6, 15), notes: 'new');
    expect(await stream.moveNext(), isTrue);
    expect(stream.current.map((e) => e.id), [
      dec31.id,
      jun15Later.id,
      jun15.id,
      jan1.id,
    ]);
    await stream.cancel();

    expect((await data.entries.getForYear(a, 2026)).map((e) => e.notes), [
      'dec31',
      'new',
      'jun15',
      'jan1',
    ]);
    expect((await data.entries.getForYear(a, 2025)).map((e) => e.notes), [
      'a-2025-12-31',
    ]);
  });

  test(
    'an entry records the plan version in effect on its start date',
    () async {
      final property = (await data.property()).id;
      final before = await add(property, DateTime.utc(2025, 12, 31));
      expect(before.planVersionId, isNull);

      final plan = await data.activePlan(property, startYear: 2026);
      final draft = await data.plans.getOrCreateDraft(property);
      final after = await add(property, DateTime.utc(2026, 1, 1));
      final earlier = await add(property, DateTime.utc(2025, 12, 31));
      expect(after.planVersionId, plan.id);
      expect(after.planVersionId, isNot(draft.id));
      expect(earlier.planVersionId, isNull);
    },
  );

  test('saved fields read back, and toInfo maps them', () async {
    final property = (await data.property()).id;
    final saved = await data.entries.add(
      EntryFields(
        propertyId: property,
        practiceKey: 'key-1',
        activity: Activity.supplementalWater,
        startDate: DateTime.utc(2026, 3, 1),
        endDate: DateTime.utc(2026, 3, 3),
        amount: 12.5,
        unit: PracticeUnit.gallons,
        hours: 3.5,
        costCents: 125050,
        performedBy: 'Sam',
        notes: 'Filled troughs',
      ),
    );
    final read = (await data.entries.getForYear(property, 2026)).single;
    expect(read.id, saved.id);
    expect(read.endDate, DateTime.utc(2026, 3, 3));
    expect(read.amount, 12.5);
    expect(read.unit, PracticeUnit.gallons);
    expect(read.hours, 3.5);
    expect(read.costCents, 125050);
    expect(read.performedBy, 'Sam');
    final info = read.toInfo();
    expect(info.practiceKey, 'key-1');
    expect(info.year, 2026);
    expect(info.amount, 12.5);
    expect(info.unit, PracticeUnit.gallons);
    expect(info.isDeleted, isFalse);
  });

  test('a draft version is never recorded on an entry', () async {
    final property = (await data.property()).id;
    final draft = await data.plans.getOrCreateDraft(property);
    await data.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(startYear: Value(2026)),
    );
    final entry = await add(property, DateTime.utc(2026, 4, 1));
    expect(entry.planVersionId, isNull);
  });
}
