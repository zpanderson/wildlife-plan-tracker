// S03-30 AC1 and AC5 at the data layer: `PlanImportService.isEditUnchanged`
// reads an edit draft and the version it is based on, and `saveEdit` saves a
// new version whose date S03-30's advice warns about.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/places_helpers.dart' show squareArea;
import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart' show pickedFile;

/// The helpers' "Prescribed burning" with [target] acres.
PracticeFields burningWith(double target) => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Prescribed burning',
  unit: PracticeUnit.acres,
  targetAmount: target,
  location: 'North pasture',
  catalogKey: 'prescribed_burning',
  window: TimingWindow(12, 3),
);

void main() {
  late SavedPlan plan;
  late PlanVersion draft;

  Future<bool> unchanged() => plan.app.importService.isEditUnchanged(draft.id);

  /// The draft's copy of "Prescribed burning".
  Future<PlannedPractice> draftBurning() async =>
      (await plan.app.plans.getPractices(draft.id))
          .firstWhere((p) => p.description == 'Prescribed burning');

  setUp(() async {
    plan = await appWithSavedPlan(files: ['Plan 2024.PDF', 'IMG_1.jpg']);
    draft = await plan.app.plans.startEdit(plan.property.id);
  });

  test('S03-30 AC1: a draft just made by startEdit is unchanged', () async {
    expect(await unchanged(), isTrue);
  });

  test('S03-30 AC1: the wizard step and saved Property step values that match are no change', () async {
    await plan.app.importService.completeAttachStep(draft.id);
    await plan.app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(importStep: Value(4)),
    );
    expect(await unchanged(), isTrue);
  });

  test('S03-30 AC1: a target changed from 200 to 210 is a change, and back to 200 is none', () async {
    final practice = await draftBurning();
    await plan.app.plans.updatePractice(practice.id, burningWith(210));
    expect(await unchanged(), isFalse);
    await plan.app.plans.updatePractice(practice.id, burningWith(200));
    expect(await unchanged(), isTrue);
  });

  test('S15-7 (D102): places chosen, and a practice saved with other places, '
      'are no change', () async {
    final app = plan.app;
    final plot =
        await MapFeatureRepository(
          app.db,
          clock: app.clock,
          currentUserId: () async => 'local:test-user',
        ).add(
          plan.property.id,
          MapFeatureFields(
            type: MapFeatureType.burnUnit,
            name: 'Unit 1',
            geometry: toGeoJson(squareArea(0.001)),
          ),
        );
    final practice = await draftBurning();
    await app.plans.updatePractice(
      practice.id,
      burningWith(200),
      placeIds: [plot.id],
    );
    expect(await unchanged(), isTrue);
    await app.plans.updatePractice(
      practice.id,
      burningWith(200),
      placeIds: const [],
    );
    expect(await unchanged(), isTrue);
  });

  test('S03-30 AC1: the start year changed is a change', () async {
    await plan.app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(startYear: Value(2027)),
    );
    expect(await unchanged(), isFalse);
  });

  test(
    'S03-30 AC1: an activity ticked, then unticked again, is no change',
    () async {
      final service = plan.app.importService;
      await service.saveActivitiesStep(draft.id, {
        Activity.habitatControl,
        Activity.census,
        Activity.supplementalWater,
      });
      expect(await unchanged(), isFalse);
      await service.removeActivity(draft.id, Activity.supplementalWater);
      expect(await unchanged(), isTrue);
    },
  );

  test('S03-30 AC1: deleting a practice and adding the same catalog practice again is a change', () async {
    final practice = await draftBurning();
    await plan.app.plans.deletePractice(practice.id);
    expect(await unchanged(), isFalse);
    await plan.app.plans.addPractice(draft.id, burning());
    expect(await unchanged(), isFalse);
  });

  test('S03-30 AC1: a file added, moved or removed is a change', () async {
    final service = plan.app.importService;
    final links = await plan.app.planDocuments.linksFor(draft.id);

    await service.moveFile(draft.id, links.last.documentId, 1);
    expect(await unchanged(), isFalse);
    await service.moveFile(draft.id, links.last.documentId, 2);
    expect(await unchanged(), isTrue);

    final added = await service.attachFiles(draft.id, [
      pickedFile('Notes.pdf'),
    ]);
    expect(await unchanged(), isFalse);
    await service.removeFile(draft.id, added.single.id);
    expect(await unchanged(), isTrue);

    await service.removeFile(draft.id, links.first.documentId);
    expect(await unchanged(), isFalse);
  });

  test('S03-30 AC1: a file replaced is a change', () async {
    final links = await plan.app.planDocuments.linksFor(draft.id);
    await plan.app.importService.replaceFile(
      draft.id,
      links.first.documentId,
      pickedFile('Plan 2025.pdf'),
    );
    expect(await unchanged(), isFalse);
  });

  test('S03-30 AC1: false once the draft is discarded', () async {
    await plan.app.importService.discardEdit(draft.id);
    expect(await unchanged(), isFalse);
  });

  test('S03-30 AC5: saveEdit saves version 2 effective Jul 1, 2026 with plan years from 2027 (advice never blocks)', () async {
    await plan.app.logWork(
      propertyId: plan.property.id,
      practice: plan.practices.first,
      date: DateTime.utc(2026, 3, 10),
      amount: 20,
    );
    await plan.app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(startYear: Value(2027)),
    );
    final result = await plan.app.importService.saveEdit(
      draft.id,
      effectiveFrom: DateTime.utc(2026, 7, 1),
      changeNote: 'Plan years from 2027',
    );
    expect(result.inPlace, isFalse);
    expect(result.version.versionNumber, 2);
    expect(result.version.effectiveFrom, DateTime.utc(2026, 7, 1));
    expect(result.version.startYear, 2027);
    expect(result.version.status, PlanVersionStatus.active);
  });
}
