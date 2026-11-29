import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

import 'data_test_helpers.dart';

PracticeFields fieldsFor(
  Activity activity, {
  double? target,
  String? description,
  PracticeUnit unit = PracticeUnit.acres,
}) => PracticeFields(
  activity: activity,
  description: description ?? activity.label,
  unit: unit,
  targetAmount: target,
);

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<List<Map<String, Object?>>> rows(String sql, [String? arg]) async => [
    for (final r
        in await data.db
            .customSelect(
              sql,
              variables: [if (arg != null) Variable.withString(arg)],
            )
            .get())
      Map.of(r.data),
  ];

  /// Every plan version and practice row of the property, as raw SQL sees it.
  Future<Object> snapshot() async => [
    await rows(
      'SELECT * FROM plan_versions WHERE property_id = ? ORDER BY id',
      propertyId,
    ),
    await rows(
      'SELECT pp.* FROM planned_practices pp JOIN plan_versions v '
      'ON v.id = pp.plan_version_id WHERE v.property_id = ? ORDER BY pp.id',
      propertyId,
    ),
  ];

  Future<PlanVersion> draftWith({
    int? startYear,
    int? endYear,
    List<Activity> activities = const [],
    List<Activity> practiceActivities = const [],
  }) async {
    final draft = await data.plans.getOrCreateDraft(propertyId);
    await data.plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        startYear: Value(startYear),
        endYear: Value(endYear),
        activities: Value(activities),
        importStep: const Value(5),
      ),
    );
    for (final activity in practiceActivities) {
      await data.plans.addPractice(draft.id, fieldsFor(activity));
    }
    return draft;
  }

  group('getOrCreateDraft (AC9)', () {
    test('QA S01-6 AC9: the second call returns the draft untouched', () async {
      final first = await data.plans.getOrCreateDraft(propertyId);
      expect(first.createdAt, data.stamps.now);
      expect(first.createdBy, 'user-1');
      expect(first.updatedBy, 'user-1');
      data.stamps
        ..advance(const Duration(days: 3))
        ..user = 'user-2';
      final second = await data.plans.getOrCreateDraft(propertyId);
      expect(second.id, first.id);
      expect(second.updatedAt, first.updatedAt);
      expect(second.updatedBy, 'user-1');
      expect(second.importStep, 1);
      expect(await data.rawCount('plan_versions'), 1);
    });
  });

  group('practice keys (AC10)', () {
    test('QA S01-6 AC10: 25 practices get 25 different UUID v4 keys, none '
        'equal to any row id', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      final added = [
        for (var i = 0; i < 25; i++)
          await data.plans.addPractice(
            draft.id,
            fieldsFor(Activity.values[i % 7], description: 'P$i'),
          ),
      ];
      final keys = {for (final p in added) p.practiceKey};
      final ids = {for (final p in added) p.id};
      expect(keys, hasLength(25));
      expect(keys.every(uuidV4.hasMatch), isTrue);
      expect(keys.intersection(ids), isEmpty);
      expect([for (final p in added) p.sortOrder], List.generate(25, (i) => i));
    });

    test('QA S01-6 AC10: changing the activity and unit keeps the key; a '
        'deleted and re-added practice gets a new one', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      final original = await data.plans.addPractice(
        draft.id,
        fieldsFor(Activity.habitatControl, target: 60),
      );
      final changed = await data.plans.updatePractice(
        original.id,
        fieldsFor(Activity.census, unit: PracticeUnit.each),
      );
      expect(changed.practiceKey, original.practiceKey);
      expect(changed.activity, Activity.census);
      expect(changed.unit, PracticeUnit.each);
      expect(changed.targetAmount, isNull);

      await data.plans.deletePractice(original.id);
      final readded = await data.plans.addPractice(
        draft.id,
        fieldsFor(Activity.census, unit: PracticeUnit.each),
      );
      expect(readded.practiceKey, isNot(original.practiceKey));
      expect(readded.id, isNot(original.id));
    });
  });

  group('activateDraft (AC11)', () {
    test('QA S01-6 AC11: activation sets only the version columns and leaves '
        'every practice row untouched', () async {
      final draft = await draftWith(
        startYear: 2024,
        endYear: 2028,
        activities: [Activity.habitatControl, Activity.census],
        practiceActivities: [
          Activity.habitatControl,
          Activity.census,
          Activity.census,
        ],
      );
      final practicesBefore = await rows(
        'SELECT * FROM planned_practices WHERE plan_version_id = ? ORDER BY id',
        draft.id,
      );
      final versionBefore = (await rows(
        'SELECT * FROM plan_versions WHERE id = ?',
        draft.id,
      )).single;

      data.stamps
        ..advance(const Duration(hours: 2))
        ..user = 'user-2';
      await data.plans.activateDraft(draft.id);

      expect(
        await rows(
          'SELECT * FROM planned_practices WHERE plan_version_id = ? '
          'ORDER BY id',
          draft.id,
        ),
        practicesBefore,
      );
      final after = (await rows(
        'SELECT * FROM plan_versions WHERE id = ?',
        draft.id,
      )).single;
      expect(after['status'], 'active');
      expect(after['effective_from'], '2024-01-01');
      expect(after['effective_to'], isNull);
      expect(after['import_step'], isNull);
      expect(after['updated_by'], 'user-2');
      expect(after['updated_at'], isNot(versionBefore['updated_at']));
      const changed = {
        'status',
        'effective_from',
        'effective_to',
        'import_step',
        'updated_at',
        'updated_by',
      };
      for (final column in versionBefore.keys.where(
        (c) => !changed.contains(c),
      )) {
        expect(after[column], versionBefore[column], reason: column);
      }
      expect(after['start_year'], 2024);
      expect(after['end_year'], 2028);
      expect(after['created_by'], 'user-1');
    });

    test('QA S01-6 AC11: every refused activation changes no row', () async {
      Future<void> expectNoChange(
        String label,
        Future<String> Function() arrange,
        Matcher matcher,
      ) async {
        final versionId = await arrange();
        final before = await snapshot();
        data.stamps.advance(const Duration(minutes: 1));
        await expectLater(
          data.plans.activateDraft(versionId),
          matcher,
          reason: label,
        );
        expect(await snapshot(), before, reason: label);
      }

      Matcher invalid(String name, bool Function(PlanValidationException) f) =>
          throwsA(isA<PlanValidationException>().having(f, name, isTrue));

      await expectNoChange(
        'no start year',
        () async => (await draftWith(
          activities: [Activity.census],
          practiceActivities: [Activity.census],
        )).id,
        invalid('missingStartYear', (e) => e.missingStartYear),
      );
      await expectNoChange(
        'activity without practice',
        () async => (await draftWith(
          startYear: 2026,
          activities: [Activity.census, Activity.erosionControl],
          practiceActivities: [Activity.census],
        )).id,
        invalid(
          'activitiesWithoutPractices',
          (e) => e.activitiesWithoutPractices.single == Activity.erosionControl,
        ),
      );
      await expectNoChange(
        'no activities (accepted extra rule)',
        () async => (await draftWith(
          startYear: 2026,
          activities: const [],
          practiceActivities: [Activity.census],
        )).id,
        invalid('noActivities', (e) => e.noActivities),
      );
      await expectNoChange(
        'end year before start year (accepted extra rule)',
        () async => (await draftWith(
          startYear: 2026,
          endYear: 2025,
          activities: [Activity.census],
          practiceActivities: [Activity.census],
        )).id,
        invalid('endYearBeforeStartYear', (e) => e.endYearBeforeStartYear),
      );
      await expectNoChange(
        'unknown id',
        () async => 'no-such-version',
        throwsStateError,
      );

      // Make the draft complete and activate it, then try the cases that
      // need an active plan.
      final first = await draftWith(
        startYear: 2026,
        activities: [Activity.census],
        practiceActivities: [Activity.census],
      );
      await data.plans.activateDraft(first.id);
      await expectNoChange(
        'already active',
        () async => first.id,
        throwsStateError,
      );
      await expectNoChange(
        'a second plan for the property (accepted extra rule)',
        () async => (await draftWith(
          startYear: 2027,
          activities: [Activity.habitatControl],
          practiceActivities: [Activity.habitatControl],
        )).id,
        throwsStateError,
      );
    });

    test('QA S01-6 AC11: a soft-deleted draft cannot be activated', () async {
      final draft = await draftWith(
        startYear: 2026,
        activities: [Activity.census],
        practiceActivities: [Activity.census],
      );
      await data.db.customStatement(
        "UPDATE plan_versions SET deleted_at = '2026-03-15T00:00:00.000Z' "
        'WHERE id = ?',
        [draft.id],
      );
      final before = await snapshot();
      await expectLater(data.plans.activateDraft(draft.id), throwsStateError);
      expect(await snapshot(), before);
    });
  });

  test(
    'QA S01-6 D01-2: practices of a saved version cannot be added, changed '
    'or deleted in place',
    () async {
      final active = await data.activePlan(propertyId);
      final practice = (await data.plans.getPractices(active.id)).single;
      final before = await snapshot();
      data.stamps.advance(const Duration(minutes: 1));
      await expectLater(
        data.plans.addPractice(active.id, fieldsFor(Activity.census)),
        throwsStateError,
      );
      await expectLater(
        data.plans.updatePractice(
          practice.id,
          fieldsFor(Activity.habitatControl, target: 999),
        ),
        throwsStateError,
      );
      await expectLater(
        data.plans.deletePractice(practice.id),
        throwsStateError,
      );
      expect(await snapshot(), before);
    },
    skip:
        'D01-2: PlanRepository.addPractice, updatePractice and '
        'deletePractice change an active version in place',
  );

  group('versions and entries (PLN-8, PLN-9)', () {
    test(
      'QA S01-6 (PLN-8, PLN-9): with v1 and v2, entries record the version '
      'of their date and v1 work carries over to v2 by practiceKey',
      () async {
        // v1, saved through the repository: brush (60 → later 100) and
        // spotlight counts.
        final v1 = await data.plans.getOrCreateDraft(propertyId);
        await data.plans.updateDraft(
          v1.id,
          const PlanVersionsCompanion(
            startYear: Value(2024),
            activities: Value([Activity.habitatControl, Activity.census]),
          ),
        );
        final brushV1 = await data.plans.addPractice(
          v1.id,
          fieldsFor(Activity.habitatControl, target: 100),
        );
        final spotlight = await data.plans.addPractice(
          v1.id,
          fieldsFor(Activity.census, unit: PracticeUnit.each),
        );
        await data.plans.activateDraft(v1.id);

        // v2 keeps brush (same key, new target 60) and drops spotlight. Sprint
        // 1 has no versioned edit yet, so the hand-over is done in SQL, as
        // Sprint 2's edit would leave it.
        final v2 = await data.plans.getOrCreateDraft(propertyId);
        expect(v2.versionNumber, 2);
        await data.plans.updateDraft(
          v2.id,
          const PlanVersionsCompanion(
            startYear: Value(2024),
            activities: Value([Activity.habitatControl]),
          ),
        );
        final brushV2 = await data.plans.addPractice(
          v2.id,
          fieldsFor(Activity.habitatControl, target: 60),
        );
        await data.db.customStatement(
          'UPDATE planned_practices SET practice_key = ? WHERE id = ?',
          [brushV1.practiceKey, brushV2.id],
        );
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

        Future<LogEntry> log(
          DateTime day,
          String key,
          Activity activity, {
          double? amount,
          PracticeUnit unit = PracticeUnit.acres,
        }) {
          data.stamps.advance(const Duration(minutes: 1));
          return data.entries.add(
            EntryFields(
              propertyId: propertyId,
              practiceKey: key,
              activity: activity,
              startDate: day,
              amount: amount,
              unit: unit,
            ),
          );
        }

        final k = brushV1.practiceKey;
        final march = await log(
          DateTime.utc(2026, 3, 1),
          k,
          Activity.habitatControl,
          amount: 40,
        );
        final june30 = await log(
          DateTime.utc(2026, 6, 30),
          spotlight.practiceKey,
          Activity.census,
          unit: PracticeUnit.each,
        );
        final july1 = await log(
          DateTime.utc(2026, 7, 1),
          k,
          Activity.habitatControl,
          amount: 30,
        );
        final last = await log(
          DateTime.utc(2025, 6, 1),
          k,
          Activity.habitatControl,
          amount: 100,
        );
        expect(march.planVersionId, v1.id);
        expect(june30.planVersionId, v1.id);
        expect(july1.planVersionId, v2.id);
        expect(last.planVersionId, v1.id);

        final versions = [
          for (final v in await data.plans.getVersions(propertyId)) v.toInfo(),
        ];
        expect(versions.map((v) => v.versionNumber), [1, 2]);

        Future<ThreeOfSeven> yearView(int year, DateTime today) async {
          final version = versionForYear(versions, year, today)!;
          final practices = practicesForYear(version, [
            for (final p in await data.plans.getPractices(version.id))
              p.toInfo(),
          ], year);
          final entries = [
            for (final e in await data.entries.getForYear(propertyId, year))
              e.toInfo(),
          ];
          final progress = evaluatePractices(
            practices: practices,
            year: year,
            entries: entries,
          );
          final classified = classifyEntries(
            year: year,
            practices: practices,
            entries: entries,
          );
          if (year == 2026) {
            expect(version.id, v2.id);
            expect(progress.single.loggedTotal, 70);
            expect(progress.single.progressLabel, '70 of 60 acres');
            expect(progress.single.status, PracticeStatus.done);
            expect(classified.unplannedEntries.map((e) => e.id), [june30.id]);
          } else {
            expect(version.id, v1.id);
            expect(progress.first.progressLabel, '100 of 100 acres');
            expect(classified.unplanned, isEmpty);
          }
          return evaluateThreeOfSeven(
            year: year,
            today: today,
            statuses: [for (final p in progress) p.activityStatus],
          );
        }

        final today = DateTime(2026, 9, 1);
        final y2026 = await yearView(2026, today);
        expect(y2026.states[Activity.habitatControl], ActivityState.met);
        expect(y2026.states[Activity.census], ActivityState.notInPlan);
        final y2025 = await yearView(2025, today);
        expect(y2025.states[Activity.habitatControl], ActivityState.met);
        expect(y2025.states[Activity.census], ActivityState.notStarted);
      },
    );

    test('QA S01-6 (PLN-9): a soft-deleted version is never recorded on a new '
        'entry', () async {
      final plan = await data.activePlan(propertyId, startYear: 2026);
      await data.db.customStatement(
        "UPDATE plan_versions SET deleted_at = '2026-03-15T00:00:00.000Z' "
        'WHERE id = ?',
        [plan.id],
      );
      final entry = await data.entries.add(
        EntryFields(
          propertyId: propertyId,
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 4, 1),
        ),
      );
      expect(entry.planVersionId, isNull);
    });
  });
}
