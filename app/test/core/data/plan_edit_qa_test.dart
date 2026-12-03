// QA, Sprint 2 round 7: S02-12 after its rework (F4, D7, O7, Q92), probed
// at the data layer: the timeline written by saveEdit, reassignEntryVersions,
// entries moved by an in-place save, and Done marks at the year end.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_edit_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Property property;

  /// Noon local time on [day], as the clock's UTC instant, so the local
  /// date is [day] in UTC and in Central time.
  DateTime localNoon(int year, int month, int day) =>
      DateTime(year, month, day, 12).toUtc();

  setUp(() async {
    data = TestData();
    data.stamps.now = localNoon(2026, 11, 29);
    property = await data.property();
  });
  tearDown(() => data.close());

  Future<LogEntry> logOn(DateTime date, {String? propertyId}) =>
      data.entries.add(
        EntryFields(
          propertyId: propertyId ?? property.id,
          activity: Activity.habitatControl,
          startDate: date,
          description: 'Unplanned work',
        ),
      );

  Future<Map<String, Object?>> rawRow(String table, String id) async => Map.of(
    (await data.db
            .customSelect(
              'SELECT * FROM $table WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .data,
  );

  /// v1 from [startYear] with one practice; a planned entry dated
  /// [workOn] (deleted afterwards when [deleteWork]); then v2 from
  /// [effectiveFrom], carrying the practice over.
  Future<(PlanVersion, PlanVersion, String)> twoVersions({
    int startYear = 2026,
    required DateTime workOn,
    required DateTime effectiveFrom,
    bool deleteWork = true,
  }) async {
    final v1 = await data.activePlan(property.id, startYear: startYear);
    final key = (await data.plans.getPractices(v1.id)).single.practiceKey;
    final work = await logOn(workOn);
    final draft = await data.plans.startEdit(property.id);
    final result = await data.plans.saveEdit(
      draft.id,
      effectiveFrom: effectiveFrom,
      changeNote: 'New targets',
    );
    expect(result.inPlace, isFalse);
    if (deleteWork) await data.entries.softDelete(work.id);
    return ((await data.plans.getVersion(v1.id))!, result.version, key);
  }

  group('QA S02-12 AC7: saveEdit writes the timeline', () {
    test('QA S02-12 AC7: two versions marked active and a stale number are '
        'put right by the next save, without stamping v1; a stale entry '
        'moves unstamped', () async {
      final (v1, v2, _) = await twoVersions(
        workOn: DateTime.utc(2026, 3, 1),
        effectiveFrom: DateTime.utc(2026, 7, 1),
      );
      final august = await logOn(DateTime.utc(2026, 8, 15));
      expect(august.planVersionId, v2.id);
      // As after a merge (F4): v1 active again with no end, and the August
      // entry pointing at v1.
      await data.db.customStatement(
        "UPDATE plan_versions SET status = 'active', effective_to = NULL "
        'WHERE id = ?',
        [v1.id],
      );
      await data.db.customStatement(
        'UPDATE log_entries SET plan_version_id = ? WHERE id = ?',
        [v1.id, august.id],
      );
      // And v2 with another phone's number.
      await data.db.customStatement(
        'UPDATE plan_versions SET version_number = 5 WHERE id = ?',
        [v2.id],
      );
      final v1Before = await rawRow('plan_versions', v1.id);
      final augustBefore = await rawRow('log_entries', august.id);
      final changesBefore = await data.rawCount('changes');

      data.stamps.advance(const Duration(hours: 2));
      data.stamps.user = 'user-2';
      final draft = await data.plans.startEdit(property.id);
      expect(draft.basedOnVersionId, v2.id);
      final result = await data.plans.saveEdit(draft.id);
      expect(result.inPlace, isTrue);

      final versions = await data.plans.getVersions(property.id);
      expect(
        versions.map((v) => (v.id, v.versionNumber, v.status, v.effectiveTo)),
        [
          (v1.id, 1, PlanVersionStatus.superseded, DateTime.utc(2026, 6, 30)),
          (v2.id, 2, PlanVersionStatus.active, null),
        ],
      );
      final v1After = await rawRow('plan_versions', v1.id);
      expect(v1After['updated_at'], v1Before['updated_at']);
      expect(v1After['updated_by'], v1Before['updated_by']);

      final augustAfter = await rawRow('log_entries', august.id);
      expect(augustAfter['plan_version_id'], v2.id);
      expect(
        {...augustAfter}..remove('plan_version_id'),
        {...augustBefore}..remove('plan_version_id'),
      );
      expect(await data.rawCount('changes'), changesBefore);
    });

    test('QA S02-12 AC7: a third version renumbers and ends each earlier '
        'one; earlier versions keep their stamps', () async {
      final (v1, v2, _) = await twoVersions(
        workOn: DateTime.utc(2026, 3, 1),
        effectiveFrom: DateTime.utc(2026, 7, 1),
        deleteWork: false,
      );
      await logOn(DateTime.utc(2026, 9, 1));
      final v1Row = await rawRow('plan_versions', v1.id);
      final v2Row = await rawRow('plan_versions', v2.id);
      data.stamps.advance(const Duration(days: 1));
      final draft = await data.plans.startEdit(property.id);
      expect(draft.versionNumber, 3);
      final v3 = (await data.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2027, 1, 1),
        changeNote: 'Next year',
      )).version;
      final versions = await data.plans.getVersions(property.id);
      expect(
        versions.map((v) => (v.id, v.versionNumber, v.status, v.effectiveTo)),
        [
          (v1.id, 1, PlanVersionStatus.superseded, DateTime.utc(2026, 6, 30)),
          (v2.id, 2, PlanVersionStatus.superseded, DateTime.utc(2026, 12, 31)),
          (v3.id, 3, PlanVersionStatus.active, null),
        ],
      );
      // v1 isn't written at all; v2 only gets its derived columns.
      expect(await rawRow('plan_versions', v1.id), v1Row);
      final v2After = await rawRow('plan_versions', v2.id);
      expect(v2After['updated_at'], v2Row['updated_at']);
      expect(v2After['updated_by'], v2Row['updated_by']);
    });
  });

  group('QA S02-12 AC8: reassignEntryVersions', () {
    test(
      'QA S02-12 AC8: the effective date and the day before, deleted '
      'entries, another property and entries before any plan; twice',
      () async {
        // S03-21 AC4: an entry can't be dated after the clock's today, and
        // this test logs on 2026-12-31.
        data.stamps.now = localNoon(2027, 1, 5);
        final v1 = await data.activePlan(property.id, startYear: 2026);
        final dayBefore = await logOn(DateTime.utc(2026, 6, 30));
        final onDate = await logOn(DateTime.utc(2026, 7, 1));
        final yearEnd = await logOn(DateTime.utc(2026, 12, 31));
        final beforePlan = await logOn(DateTime.utc(2025, 12, 31));
        final deleted = await logOn(DateTime.utc(2026, 8, 1));
        await data.entries.softDelete(deleted.id);
        final other = await data.property('Other Ranch');
        final otherPlan = await data.activePlan(other.id, startYear: 2026);
        final otherEntry = await logOn(
          DateTime.utc(2026, 8, 1),
          propertyId: other.id,
        );
        expect(beforePlan.planVersionId, isNull);

        // v2 from 2026-07-01, written by hand so that only
        // reassignEntryVersions moves the entries.
        final draft = await data.plans.startEdit(property.id);
        await data.db.customStatement(
          "UPDATE plan_versions SET status = 'superseded', "
          "effective_to = '2026-06-30' WHERE id = ?",
          [v1.id],
        );
        await data.db.customStatement(
          "UPDATE plan_versions SET status = 'active', "
          "effective_from = '2026-07-01', import_step = NULL WHERE id = ?",
          [draft.id],
        );
        final ids = [
          dayBefore.id,
          onDate.id,
          yearEnd.id,
          beforePlan.id,
          deleted.id,
          otherEntry.id,
        ];
        final before = {
          for (final id in ids) id: await rawRow('log_entries', id),
        };
        final changes = await data.rawCount('changes');

        data.stamps.advance(const Duration(hours: 1));
        data.stamps.user = 'user-2';
        expect(await data.entries.reassignEntryVersions(property.id), 2);

        final after = {
          for (final id in ids) id: await rawRow('log_entries', id),
        };
        expect(after[dayBefore.id], before[dayBefore.id]);
        expect(after[beforePlan.id], before[beforePlan.id]);
        expect(after[deleted.id], before[deleted.id]);
        expect(after[deleted.id]!['plan_version_id'], v1.id);
        expect(after[otherEntry.id], before[otherEntry.id]);
        expect(after[otherEntry.id]!['plan_version_id'], otherPlan.id);
        for (final moved in [onDate.id, yearEnd.id]) {
          expect(after[moved]!['plan_version_id'], draft.id);
          // Only plan_version_id differs: no stamp (O7).
          expect(
            {...after[moved]!}..remove('plan_version_id'),
            {...before[moved]!}..remove('plan_version_id'),
          );
        }
        expect(await data.rawCount('changes'), changes);

        // A second run changes nothing.
        data.stamps.advance(const Duration(hours: 1));
        expect(await data.entries.reassignEntryVersions(property.id), 0);
        for (final id in ids) {
          expect(await rawRow('log_entries', id), after[id]);
        }
        expect(await data.rawCount('changes'), changes);
      },
    );

    test('QA S02-12 AC8: with no saved version, entries lose a version '
        'that no longer exists, unstamped', () async {
      final v1 = await data.activePlan(property.id, startYear: 2026);
      final entry = await logOn(DateTime.utc(2026, 5, 1));
      expect(entry.planVersionId, v1.id);
      await data.db.customStatement(
        "UPDATE plan_versions SET deleted_at = '2026-11-29T00:00:00.000Z' "
        'WHERE id = ?',
        [v1.id],
      );
      final before = await rawRow('log_entries', entry.id);
      expect(await data.entries.reassignEntryVersions(property.id), 1);
      final after = await rawRow('log_entries', entry.id);
      expect(after['plan_version_id'], isNull);
      expect(after['updated_at'], before['updated_at']);
      expect(await data.rawCount('changes'), 0);
    });
  });

  group('QA S02-12 AC6 AC8: entries moved by an in-place save', () {
    test('QA S02-12 AC6: moving v1\'s start year back takes in an earlier '
        'entry without stamping it; moving it forward again is a new '
        'version, so the entry never leaves', () async {
      final v1 = await data.activePlan(property.id, startYear: 2026);
      final early = await logOn(DateTime.utc(2025, 6, 1));
      final earlyBefore = await rawRow('log_entries', early.id);
      expect(early.planVersionId, isNull);

      data.stamps.advance(const Duration(hours: 1));
      data.stamps.user = 'user-2';
      final first = await data.plans.startEdit(property.id);
      await data.plans.updateDraft(
        first.id,
        const PlanVersionsCompanion(startYear: Value(2025)),
      );
      final saved = await data.plans.saveEdit(first.id);
      expect(saved.inPlace, isTrue);
      expect(saved.version.effectiveFrom, DateTime.utc(2025));

      final earlyAfter = await rawRow('log_entries', early.id);
      expect(earlyAfter['plan_version_id'], v1.id);
      expect(
        {...earlyAfter}..remove('plan_version_id'),
        {...earlyBefore}..remove('plan_version_id'),
      );
      expect(await data.rawCount('changes', "table_name = 'log_entries'"), 0);

      // Now v1 has work, so moving the start year back to 2026 needs a new
      // version (AC4, AC7); in place, the 2025 entry would have left v1.
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      final second = await data.plans.startEdit(property.id);
      await data.plans.updateDraft(
        second.id,
        const PlanVersionsCompanion(startYear: Value(2026)),
      );
      await expectLater(
        data.plans.saveEdit(second.id),
        throwsA(isA<PlanEditException>()),
      );
      expect((await data.entries.getEntry(early.id))!.planVersionId, v1.id);
      expect(
        (await data.plans.getVersion(v1.id))!.effectiveFrom,
        DateTime.utc(2025),
      );
    });

    test('QA S02-12 AC6: an in-place save that moves v1\'s start year '
        'forward leaves an entry with no version where it is', () async {
      await data.activePlan(property.id, startYear: 2026);
      final early = await logOn(DateTime.utc(2025, 6, 1));
      final before = await rawRow('log_entries', early.id);
      final draft = await data.plans.startEdit(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(startYear: Value(2027)),
      );
      final saved = await data.plans.saveEdit(draft.id);
      expect(saved.inPlace, isTrue);
      expect(saved.version.effectiveFrom, DateTime.utc(2027));
      expect(await rawRow('log_entries', early.id), before);
    });
  });

  group('QA S02-12 AC4 (Q92): Done marks at the year end', () {
    test('QA S02-12 AC4: v2 from Jan 1, 2027; marks for 2026 and 2027 on '
        'Dec 31, 2026 and on Jan 1, 2027', () async {
      final (v1, v2, key) = await twoVersions(
        workOn: DateTime.utc(2026, 3, 1),
        effectiveFrom: DateTime.utc(2027),
      );
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);

      for (final today in [localNoon(2026, 12, 31), localNoon(2027, 1, 1)]) {
        data.stamps.now = today;
        await data.completions.markDone(property.id, key, 2026);
        expect(await data.plans.hasWorkLogged(v1.id), isTrue, reason: '$today');
        expect(
          await data.plans.hasWorkLogged(v2.id),
          isFalse,
          reason: '$today',
        );
        await data.completions.undoDone(property.id, key, 2026);

        await data.completions.markDone(property.id, key, 2027);
        expect(
          await data.plans.hasWorkLogged(v1.id),
          isFalse,
          reason: '$today',
        );
        expect(await data.plans.hasWorkLogged(v2.id), isTrue, reason: '$today');
        await data.completions.undoDone(property.id, key, 2027);
      }
    });

    test('QA S02-12 AC4: v2 from Dec 31, 2026: a 2026 mark is v1\'s on '
        'Dec 30 and v2\'s from Dec 31 on', () async {
      final (v1, v2, key) = await twoVersions(
        workOn: DateTime.utc(2026, 3, 1),
        effectiveFrom: DateTime.utc(2026, 12, 31),
      );
      await data.completions.markDone(property.id, key, 2026);
      data.stamps.now = localNoon(2026, 12, 30);
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);
      for (final today in [localNoon(2026, 12, 31), localNoon(2027, 1, 1)]) {
        data.stamps.now = today;
        expect(
          await data.plans.hasWorkLogged(v1.id),
          isFalse,
          reason: '$today',
        );
        expect(await data.plans.hasWorkLogged(v2.id), isTrue, reason: '$today');
      }
    });

    test('QA S02-12 AC4: a mark for a year before any version counts for '
        'none', () async {
      final v1 = await data.activePlan(property.id, startYear: 2026);
      final key = (await data.plans.getPractices(v1.id)).single.practiceKey;
      await data.completions.markDone(property.id, key, 2025);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);
    });

    test('QA S02-12 AC4: a 2025 mark for a key v2 carries over doesn\'t stop '
        'an edit of v2 being saved in place', () async {
      final (v1, v2, key) = await twoVersions(
        startYear: 2025,
        workOn: DateTime.utc(2025, 3, 1),
        effectiveFrom: DateTime.utc(2026, 7, 1),
      );
      await data.completions.markDone(property.id, key, 2025);
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);
      final draft = await data.plans.startEdit(property.id);
      final result = await data.plans.saveEdit(draft.id);
      expect(result.inPlace, isTrue);
      expect(result.version.id, v2.id);
    });

    test('QA S02-12 AC4: "today" is the local date: at 2027-01-01 00:30 UTC '
        'a 2027 mark counts under the version in effect on that local day '
        'or on Dec 31, 2027', () async {
      // v2 from 2027-06-01. In UTC the local date is Jan 1, 2027, so 2027 is
      // this year and v1 (in effect today) sets its targets. In Central it
      // is still Dec 31, 2026, so 2027 is next year and v2 (in effect on
      // Dec 31, 2027) sets them.
      final (v1, v2, key) = await twoVersions(
        workOn: DateTime.utc(2026, 3, 1),
        effectiveFrom: DateTime.utc(2027, 6, 1),
      );
      await data.completions.markDone(property.id, key, 2027);
      data.stamps.now = DateTime.utc(2027, 1, 1, 0, 30);
      final localYear = data.stamps.now.toLocal().year;
      expect(await data.plans.hasWorkLogged(v1.id), localYear == 2027);
      expect(await data.plans.hasWorkLogged(v2.id), localYear == 2026);
    });
  });
}
