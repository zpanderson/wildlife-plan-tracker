import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'data_test_helpers.dart';

PracticeFields burn({String description = 'Prescribed burning'}) =>
    PracticeFields(
      activity: Activity.habitatControl,
      description: description,
      unit: PracticeUnit.acres,
      targetAmount: 200,
      catalogKey: 'prescribed_burning',
      window: TimingWindow(12, 3),
    );

PracticeFields spotlight() => PracticeFields(
  activity: Activity.census,
  description: 'Spotlight counts',
  unit: PracticeUnit.each,
  window: TimingWindow(8, 10),
  frequency: Frequency.times(3),
);

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  group('getOrCreateDraft', () {
    test('S01-6 AC9: two calls give one draft, version 1, step 1', () async {
      final first = await data.plans.getOrCreateDraft(propertyId);
      data.stamps.advance(const Duration(minutes: 5));
      final second = await data.plans.getOrCreateDraft(propertyId);
      expect(second.id, first.id);
      expect(await data.rawCount('plan_versions'), 1);
      for (final draft in [first, second]) {
        expect(draft.status, PlanVersionStatus.draft);
        expect(draft.versionNumber, 1);
        expect(draft.importStep, 1);
        expect(draft.propertyId, propertyId);
        expect(draft.id, isUuidV4);
        expect(draft.effectiveFrom, isNull);
        expect(draft.activities, isEmpty);
      }
    });

    test('S01-6 AC9: concurrent calls still give one draft', () async {
      final drafts = await Future.wait([
        data.plans.getOrCreateDraft(propertyId),
        data.plans.getOrCreateDraft(propertyId),
      ]);
      expect(drafts[0].id, drafts[1].id);
      expect(await data.rawCount('plan_versions'), 1);
    });

    test('each property gets its own draft', () async {
      final other = (await data.property('Other Ranch')).id;
      final a = await data.plans.getOrCreateDraft(propertyId);
      final b = await data.plans.getOrCreateDraft(other);
      expect(a.id, isNot(b.id));
      expect(b.versionNumber, 1);
      expect((await data.plans.watchDraft(other).first)!.id, b.id);
    });
  });

  group('practices', () {
    test(
      'S01-6 AC10: a new practice gets a practiceKey UUID v4 unlike its id',
      () async {
        final draft = await data.plans.getOrCreateDraft(propertyId);
        final practice = await data.plans.addPractice(draft.id, burn());
        expect(practice.practiceKey, isUuidV4);
        expect(practice.id, isUuidV4);
        expect(practice.practiceKey, isNot(practice.id));
        expect(practice.planVersionId, draft.id);
        expect(practice.window, TimingWindow(12, 3));
        expect(practice.frequency, Frequency.once);
        expect(practice.targetAmount, 200);
        expect(practice.catalogKey, 'prescribed_burning');
      },
    );

    test('S01-6 AC10: updating a practice keeps its practiceKey', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      final practice = await data.plans.addPractice(draft.id, burn());
      data.stamps.advance(const Duration(minutes: 1));
      final updated = await data.plans.updatePractice(
        practice.id,
        PracticeFields(
          activity: Activity.habitatControl,
          description: 'Burn the north pasture',
          unit: PracticeUnit.acres,
          targetAmount: 150,
          location: 'North pasture',
          window: TimingWindow(1, 2),
          frequency: Frequency.times(2),
        ),
      );
      final read = (await data.plans.getPractices(draft.id)).single;
      for (final p in [updated, read]) {
        expect(p.practiceKey, practice.practiceKey);
        expect(p.id, practice.id);
        expect(p.description, 'Burn the north pasture');
        expect(p.targetAmount, 150);
        expect(p.location, 'North pasture');
        expect(p.catalogKey, isNull);
        expect(p.window, TimingWindow(1, 2));
        expect(p.frequency, Frequency.times(2));
        expect(p.sortOrder, practice.sortOrder);
        expect(p.updatedAt, isNot(practice.updatedAt));
        expect(p.createdAt, practice.createdAt);
      }
    });

    test('new practices go last; deleted ones leave the list', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      final a = await data.plans.addPractice(draft.id, burn(description: 'A'));
      final b = await data.plans.addPractice(draft.id, spotlight());
      final c = await data.plans.addPractice(draft.id, burn(description: 'C'));
      expect([a.sortOrder, b.sortOrder, c.sortOrder], [0, 1, 2]);
      await data.plans.deletePractice(b.id);
      final listed = await data.plans.watchPractices(draft.id).first;
      expect(listed.map((p) => p.id), [a.id, c.id]);
      expect(await data.rawCount('planned_practices'), 3);
    });

    test('toInfo maps a practice row to the domain model', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      final row = await data.plans.addPractice(draft.id, spotlight());
      final info = row.toInfo();
      expect(info.practiceKey, row.practiceKey);
      expect(info.activity, Activity.census);
      expect(info.unit, PracticeUnit.each);
      expect(info.window, TimingWindow(8, 10));
      expect(info.frequency, Frequency.times(3));
      expect(info.years, isEmpty);
    });
  });

  group('D01-2 practice writes need a draft', () {
    test('D01-2: practices of a saved plan cannot be added, changed or deleted in place', () async {
      final plan = await data.activePlan(propertyId);
      final practice = (await data.plans.getPractices(plan.id)).single;
      data.stamps.advance(const Duration(minutes: 1));

      await expectLater(
        data.plans.addPractice(plan.id, burn()),
        throwsStateError,
      );
      await expectLater(
        data.plans.updatePractice(practice.id, burn(description: 'Changed')),
        throwsStateError,
      );
      await expectLater(
        data.plans.deletePractice(practice.id),
        throwsStateError,
      );
      await expectLater(
        data.plans.deletePracticesUnder(plan.id, practice.activity),
        throwsStateError,
      );

      final after = (await data.plans.getPractices(plan.id)).single;
      expect(after.description, practice.description);
      expect(after.updatedAt, practice.updatedAt);
      expect(after.deletedAt, isNull);
      expect(await data.rawCount('planned_practices'), 1);
    });

    test('D01-2: practices of a discarded draft cannot be added, changed or deleted', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      final practice = await data.plans.addPractice(draft.id, burn());
      await data.plans.discardDraft(draft.id);

      await expectLater(
        data.plans.addPractice(draft.id, spotlight()),
        throwsStateError,
      );
      await expectLater(
        data.plans.updatePractice(practice.id, burn(description: 'Changed')),
        throwsStateError,
      );
      await expectLater(
        data.plans.deletePractice(practice.id),
        throwsStateError,
      );
      expect(await data.rawCount('planned_practices'), 1);
      expect(
        await data.rawCount(
          'planned_practices',
          "description = 'Prescribed burning'",
        ),
        1,
      );
    });

    test('D01-2: deleting an unknown practice throws', () async {
      await expectLater(
        data.plans.deletePractice('no-such-practice'),
        throwsStateError,
      );
    });
  });

  group('discardDraft', () {
    test('soft-deletes the draft and its practices in one go', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await data.plans.addPractice(draft.id, burn());
      await data.plans.addPractice(draft.id, spotlight());
      data.stamps.advance(const Duration(minutes: 1));

      final discarded = await data.plans.discardDraft(draft.id);

      expect(discarded.id, draft.id);
      expect(await data.plans.watchDraft(propertyId).first, isNull);
      expect(await data.plans.getVersion(draft.id), isNull);
      expect(await data.plans.getPractices(draft.id), isEmpty);
      expect(await data.rawCount('plan_versions', 'deleted_at IS NULL'), 0);
      expect(await data.rawCount('planned_practices', 'deleted_at IS NULL'), 0);
      expect(await data.rawCount('planned_practices'), 2);
      // A new import starts a fresh draft, still version 1.
      final next = await data.plans.getOrCreateDraft(propertyId);
      expect(next.id, isNot(draft.id));
      expect(next.versionNumber, 1);
    });

    test('refuses a saved plan', () async {
      final plan = await data.activePlan(propertyId);
      await expectLater(data.plans.discardDraft(plan.id), throwsStateError);
      expect((await data.plans.getVersion(plan.id))!.deletedAt, isNull);
    });
  });

  group('deletePracticesUnder', () {
    test('deletes only that activity\'s practices in the draft', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await data.plans.addPractice(draft.id, burn());
      await data.plans.addPractice(draft.id, burn(description: 'Second'));
      final census = await data.plans.addPractice(draft.id, spotlight());

      final count = await data.plans.deletePracticesUnder(
        draft.id,
        Activity.habitatControl,
      );

      expect(count, 2);
      final left = await data.plans.getPractices(draft.id);
      expect(left.map((p) => p.id), [census.id]);
    });
  });

  group('updateDraft', () {
    test('saves plan fields and the step, stamping updatedAt', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      data.stamps
        ..advance(const Duration(hours: 1))
        ..user = 'user-2';
      final updated = await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          endYear: Value(2030),
          preparer: Value('A. Biologist'),
          importStep: Value(3),
        ),
      );
      expect(updated.startYear, 2026);
      expect(updated.endYear, 2030);
      expect(updated.preparer, 'A. Biologist');
      expect(updated.importStep, 3);
      expect(updated.updatedBy, 'user-2');
      expect(updated.updatedAt, draft.updatedAt.add(const Duration(hours: 1)));
      expect(updated.createdBy, 'user-1');
    });

    test('refuses managed columns and non-drafts', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await expectLater(
        data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(status: Value(PlanVersionStatus.active)),
        ),
        throwsArgumentError,
      );
      final active = await data.activePlan((await data.property('Other')).id);
      await expectLater(
        data.plans.updateDraft(
          active.id,
          const PlanVersionsCompanion(preparer: Value('x')),
        ),
        throwsStateError,
      );
    });
  });

  test('writes from several repositories can share one transaction and roll '
      'back together', () async {
    final draft = await data.plans.getOrCreateDraft(propertyId);
    await expectLater(
      data.db.transaction(() async {
        await data.properties.update(
          propertyId,
          const PropertyFields(name: 'Renamed', county: 'Llano'),
        );
        await data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            startYear: Value(2026),
            importStep: Value(3),
          ),
        );
        throw StateError('interrupted');
      }),
      throwsStateError,
    );
    expect((await data.properties.getById(propertyId))!.name, 'Home Ranch');
    final read = (await data.plans.getVersion(draft.id))!;
    expect(read.startYear, isNull);
    expect(read.importStep, 1);
  });

  group('activateDraft', () {
    Future<PlanVersion> completeDraft() async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl, Activity.census]),
          importStep: Value(5),
        ),
      );
      await data.plans.addPractice(draft.id, burn());
      await data.plans.addPractice(draft.id, burn(description: 'Second burn'));
      await data.plans.addPractice(draft.id, spotlight());
      return draft;
    }

    test('S01-6 AC11: a complete draft becomes active from Jan 1 of its start '
        'year, keeping practice keys', () async {
      final draft = await completeDraft();
      final keysBefore = [
        for (final p in await data.plans.getPractices(draft.id)) p.practiceKey,
      ];
      data.stamps.advance(const Duration(minutes: 10));
      final active = await data.plans.activateDraft(draft.id);
      final read = (await data.plans.getVersion(draft.id))!;
      for (final version in [active, read]) {
        expect(version.id, draft.id);
        expect(version.status, PlanVersionStatus.active);
        expect(version.versionNumber, 1);
        expect(version.effectiveFrom, DateTime.utc(2026, 1, 1));
        expect(version.effectiveTo, isNull);
        expect(version.importStep, isNull);
        expect(
          version.updatedAt,
          draft.updatedAt.add(const Duration(minutes: 10)),
        );
      }
      final keysAfter = [
        for (final p in await data.plans.getPractices(draft.id)) p.practiceKey,
      ];
      expect(keysAfter, keysBefore);
      expect(await data.plans.watchDraft(propertyId).first, isNull);
      expect((await data.plans.getVersions(propertyId)).map((v) => v.id), [
        draft.id,
      ]);
      final info = read.toInfo();
      expect(info.appliesInYear(2026), isTrue);
      expect(versionInEffectOn([info], DateTime.utc(2026, 1, 1)), isNotNull);
    });

    test(
      'S01-6 AC11: a draft with no start year throws and stays a draft',
      () async {
        final draft = await data.plans.getOrCreateDraft(propertyId);
        await data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            activities: Value([Activity.habitatControl]),
            importStep: Value(5),
          ),
        );
        await data.plans.addPractice(draft.id, burn());
        await expectLater(
          data.plans.activateDraft(draft.id),
          throwsA(
            isA<PlanValidationException>().having(
              (e) => e.missingStartYear,
              'missingStartYear',
              isTrue,
            ),
          ),
        );
        final read = (await data.plans.getVersion(draft.id))!;
        expect(read.status, PlanVersionStatus.draft);
        expect(read.importStep, 5);
        expect(read.effectiveFrom, isNull);
      },
    );

    // S02-19 AC12 changes S01-6 AC11: a chosen activity with no practice,
    // or no activity at all, no longer stops activation (NFR-15).
    test(
      'S02-19 AC12: a chosen activity with no practice is saved as version 1',
      () async {
        final draft = await data.plans.getOrCreateDraft(propertyId);
        await data.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            startYear: Value(2026),
            activities: Value([
              Activity.habitatControl,
              Activity.supplementalWater,
            ]),
          ),
        );
        await data.plans.addPractice(draft.id, burn());
        final saved = await data.plans.activateDraft(draft.id);
        expect(saved.status, PlanVersionStatus.active);
        expect(saved.versionNumber, 1);
        expect(saved.effectiveFrom, DateTime.utc(2026));
        expect(saved.activities, [
          Activity.habitatControl,
          Activity.supplementalWater,
        ]);
      },
    );

    test('S02-19 AC12: a draft with no activities and no practices is saved as version 1', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(startYear: Value(2026)),
      );
      final saved = await data.plans.activateDraft(draft.id);
      expect(saved.status, PlanVersionStatus.active);
      expect(saved.activities, isEmpty);
      expect(await data.plans.getPractices(saved.id), isEmpty);
    });

    test('S02-19 AC12: a draft with no start year still throws, and nothing changes', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(activities: Value([Activity.census])),
      );
      await expectLater(
        data.plans.activateDraft(draft.id),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.missingStartYear,
            'missingStartYear',
            isTrue,
          ),
        ),
      );
      final read = (await data.plans.getVersion(draft.id))!;
      expect(read.status, PlanVersionStatus.draft);
      expect(await data.plans.getVersions(propertyId), isEmpty);
    });

    // S02-19 AC12: an activity left with no practice no longer stops
    // activation; the deleted practice still isn't part of the plan.
    test('a deleted practice does not count toward its activity', () async {
      final draft = await data.plans.getOrCreateDraft(propertyId);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl]),
        ),
      );
      final practice = await data.plans.addPractice(draft.id, burn());
      await data.plans.deletePractice(practice.id);
      final saved = await data.plans.activateDraft(draft.id);
      expect(saved.status, PlanVersionStatus.active);
      expect(await data.plans.getPractices(saved.id), isEmpty);
    });

    test('a second active plan for the property is refused', () async {
      await completeDraft().then((d) => data.plans.activateDraft(d.id));
      final next = await data.plans.getOrCreateDraft(propertyId);
      expect(next.versionNumber, 2);
      await data.plans.updateDraft(
        next.id,
        const PlanVersionsCompanion(
          startYear: Value(2027),
          activities: Value([Activity.census]),
        ),
      );
      await data.plans.addPractice(next.id, spotlight());
      await expectLater(data.plans.activateDraft(next.id), throwsStateError);
      expect(
        (await data.plans.getVersion(next.id))!.status,
        PlanVersionStatus.draft,
      );
    });
  });
}
