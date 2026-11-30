import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<LogEntry> log(
    DateTime start, {
    String? practiceKey,
    String? property,
    Activity activity = Activity.habitatControl,
  }) {
    data.stamps.advance(const Duration(minutes: 1));
    return data.entries.add(
      EntryFields(
        propertyId: property ?? propertyId,
        practiceKey: practiceKey,
        activity: activity,
        startDate: start,
        // S03-21 AC4: unplanned work says what was done.
        description: practiceKey == null ? 'Unplanned work' : null,
      ),
    );
  }

  test('S01-11 AC10: an entry records the version in effect on its start '
      'date, or none', () async {
    // S03-21 AC4: the clock is after the entries' dates (up to 2026-07-01).
    data.stamps.now = DateTime.utc(2026, 8, 1, 10, 30);
    final v1 = await data.activePlan(propertyId, startYear: 2024);
    final v2 = await data.plans.getOrCreateDraft(propertyId);
    await data.plans.updateDraft(
      v2.id,
      const PlanVersionsCompanion(
        startYear: Value(2024),
        activities: Value([Activity.habitatControl]),
      ),
    );
    // Sprint 1 has no versioned edit, so the hand-over is set in SQL, as
    // Sprint 2's edit will leave it.
    await data.db.customStatement(
      "UPDATE plan_versions SET status = 'superseded', "
      "effective_to = '2026-06-30' WHERE id = ?",
      [v1.id],
    );
    await data.db.customStatement(
      "UPDATE plan_versions SET status = 'active', "
      "effective_from = '2026-07-01', import_step = NULL WHERE id = ?",
      [v2.id],
    );

    expect((await log(DateTime.utc(2024, 1, 1))).planVersionId, v1.id);
    expect((await log(DateTime.utc(2026, 6, 30))).planVersionId, v1.id);
    expect((await log(DateTime.utc(2026, 7, 1))).planVersionId, v2.id);
    expect((await log(DateTime.utc(2023, 12, 31))).planVersionId, isNull);
  });

  test('S01-11 AC10: with no saved plan an entry has no version', () async {
    await data.plans.getOrCreateDraft(propertyId);
    expect((await log(DateTime.utc(2026, 3, 1))).planVersionId, isNull);
  });

  test('S01-11 AC2: recent practice keys are ordered by their newest '
      "entry's createdAt", () async {
    final other = (await data.property('Other')).id;
    await log(DateTime.utc(2026, 1, 1), practiceKey: 'a');
    await log(DateTime.utc(2026, 1, 2), practiceKey: 'b');
    // An older work date, saved later: createdAt decides.
    await log(DateTime.utc(2025, 6, 1), practiceKey: 'c');
    await log(DateTime.utc(2026, 1, 3), practiceKey: 'a');
    await log(DateTime.utc(2026, 1, 4)); // unplanned
    await log(DateTime.utc(2026, 1, 5), practiceKey: 'z', property: other);
    final deleted = await log(DateTime.utc(2026, 1, 6), practiceKey: 'd');
    await data.entries.softDelete(deleted.id);

    expect(await data.entries.getRecentPracticeKeys(propertyId), [
      'a',
      'c',
      'b',
    ]);

    final stream = StreamIterator(
      data.entries.watchRecentPracticeKeys(propertyId),
    );
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, ['a', 'c', 'b']);
    await log(DateTime.utc(2026, 2, 1), practiceKey: 'b');
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, ['b', 'a', 'c']);
    await stream.cancel();
  });

  test('S01-11 AC12: an entry maps its createdAt and "What was done" for the '
      'list', () async {
    final saved = await data.entries.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 3, 14),
        description: 'Counted turkeys',
        unit: PracticeUnit.head,
        amount: 12,
      ),
    );
    final info = saved.toInfo();
    expect(info.description, 'Counted turkeys');
    expect(info.createdAt, data.stamps.now.copyWith(microsecond: 0));
    expect(info.createdAt!.isUtc, isTrue);
  });

  test('S01-10: saved practices come from every saved version, not drafts '
      'or deleted rows, and follow activation', () async {
    final other = (await data.property('Other')).id;
    final draft = await data.plans.getOrCreateDraft(propertyId);
    await data.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(
        startYear: Value(2026),
        activities: Value([Activity.habitatControl, Activity.census]),
      ),
    );
    PracticeFields fields(String description, Activity activity) =>
        PracticeFields(
          activity: activity,
          description: description,
          unit: PracticeUnit.acres,
        );
    final brush = await data.plans.addPractice(
      draft.id,
      fields('Brush', Activity.habitatControl),
    );
    final count = await data.plans.addPractice(
      draft.id,
      fields('Count', Activity.census),
    );
    final removed = await data.plans.addPractice(
      draft.id,
      fields('Removed', Activity.census),
    );
    await data.plans.deletePractice(removed.id);
    await data.activePlan(other);

    final stream = StreamIterator(data.plans.watchSavedPractices(propertyId));
    expect(await stream.moveNext(), isTrue);
    expect(stream.current, isEmpty);

    await data.plans.activateDraft(draft.id);
    expect(await stream.moveNext(), isTrue);
    expect(stream.current.map((p) => p.id), [brush.id, count.id]);
    expect((await data.plans.getSavedPractices(propertyId)).map((p) => p.id), [
      brush.id,
      count.id,
    ]);
    await stream.cancel();
  });
}
