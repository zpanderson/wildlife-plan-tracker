import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/test_app.dart'
    show AttachDocument, FakeDocumentStore, pickedFile;
import 'data_test_helpers.dart';

PracticeFields practice(Activity activity, [String? description]) =>
    PracticeFields(
      activity: activity,
      description: description ?? activity.label,
      unit: PracticeUnit.acres,
    );

void main() {
  late TestData data;
  late FakeDocumentStore store;
  late PlanImportService service;
  late Property property;

  setUp(() async {
    data = TestData();
    store = FakeDocumentStore();
    service = PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: store,
    );
    property = await data.properties.create(
      const PropertyFields(
        name: 'Home Ranch',
        accountNumbers: ['A-1'],
        owners: ['Pat'],
      ),
    );
  });
  tearDown(() => data.close());

  group('openDraft', () {
    test('S01-8 AC2: opening twice reuses one draft', () async {
      final first = await service.openDraft(property.id);
      final second = await service.openDraft(property.id);
      expect(second!.id, first!.id);
      expect(await data.rawCount('plan_versions'), 1);
    });

    test('S01-9 AC17: a property with a saved plan gets no draft', () async {
      await data.activePlan(property.id);
      expect(await service.openDraft(property.id), isNull);
      expect(await data.rawCount('plan_versions', "status = 'draft'"), 0);
    });

    test('S01-9 AC17: canImport is false once the plan is saved', () async {
      expect(await service.canImport(property.id), isTrue);
      await data.activePlan(property.id);
      expect(await service.canImport(property.id), isFalse);
      expect(await service.canImport('no-such-property'), isFalse);
    });

    test('an unknown property gets no draft', () async {
      expect(await service.openDraft('no-such-property'), isNull);
      expect(await data.rawCount('plan_versions'), 0);
    });
  });

  group('attachDocument', () {
    test('S01-8 AC7: copies the file and stores a planSource row the draft points to', () async {
      final draft = (await service.openDraft(property.id))!;
      final document = await service.attachDocument(
        draft.id,
        pickedFile('Plan 2024.PDF'),
      );

      expect(document.kind, DocumentKind.planSource);
      expect(document.fileName, 'Plan 2024.PDF');
      expect(document.mimeType, 'application/pdf');
      expect(document.sizeBytes, 2400000);
      expect(document.propertyId, property.id);
      expect(document.localPath, 'documents/${property.id}/${document.id}.pdf');
      expect(store.files.keys, [document.localPath]);
      expect(await data.plans.getVersion(draft.id), isNotNull);
      expect(await data.planDocumentIdOf(draft.id), document.id);
    });

    // S02-10 AC4 replaces S01-8 AC9: DOC and JPG are now attached.
    test(
      'S02-10 AC4: a file type S02-10 AC1 doesn\'t know stores nothing',
      () async {
        final draft = (await service.openDraft(property.id))!;
        for (final name in ['Plan.pages', 'Photo.gif', 'plan']) {
          await expectLater(
            service.attachDocument(draft.id, pickedFile(name)),
            throwsA(isA<UnsupportedPlanDocument>()),
            reason: name,
          );
        }
        expect(store.files, isEmpty);
        expect(await data.rawCount('documents'), 0);
      },
    );

    // S02-10 AC6 moves S01-8 AC10's "Replace" into each file's menu.
    test(
      'S01-8 AC10: replacing soft-deletes the old row and deletes its copy',
      () async {
        final draft = (await service.openDraft(property.id))!;
        final old = await service.attachDocument(
          draft.id,
          pickedFile('Plan 2024.PDF'),
        );
        final replacement = await service.replaceFile(
          draft.id,
          old.id,
          pickedFile('Plan 2025.Docx', size: 50000),
        );

        expect(replacement.mimeType, contains('wordprocessingml'));
        expect(store.files.keys, [replacement.localPath]);
        expect(store.deleted, [old.localPath]);
        expect(await data.documents.getById(old.id), isNull);
        expect(await data.rawCount('documents'), 2);
        expect(await data.plans.getVersion(draft.id), isNotNull);
        expect(await data.planDocumentIdOf(draft.id), replacement.id);
      },
    );

    test('a failed save deletes the new copy', () async {
      final draft = (await service.openDraft(property.id))!;
      await data.plans.discardDraft(draft.id);
      await expectLater(
        service.attachDocument(draft.id, pickedFile('Plan.pdf')),
        throwsStateError,
      );
      expect(store.files, isEmpty);
      expect(await data.rawCount('documents'), 0);
    });
  });

  test('S01-8 AC11: continuing without a document saves step 2', () async {
    final draft = (await service.openDraft(property.id))!;
    await service.completeAttachStep(draft.id);
    final saved = (await data.plans.getVersion(draft.id))!;
    expect(saved.importStep, 2);
    expect(await data.planDocumentIdOf(draft.id), isNull);
  });

  test(
    'S01-8 AC16: the property step updates the property and the draft together',
    () async {
      final draft = (await service.openDraft(property.id))!;
      await service.savePropertyStep(
        draft.id,
        const PropertyStepValues(
          county: 'Llano',
          appraisalDistrict: 'Llano CAD',
          totalAcres: 1250,
          wildlifeAcres: 800,
          ecoregion: 'Edwards Plateau',
          startYear: 2026,
          targetSpecies: ['White-tailed deer', 'Bobwhite quail'],
          preparer: 'TPWD biologist',
        ),
      );

      final updated = (await data.properties.getById(property.id))!;
      expect(updated.name, 'Home Ranch');
      expect(updated.county, 'Llano');
      expect(updated.appraisalDistrict, 'Llano CAD');
      expect(updated.totalAcres, 1250);
      expect(updated.wildlifeAcres, 800);
      expect(updated.ecoregion, 'Edwards Plateau');
      expect(updated.accountNumbers, ['A-1']);
      expect(updated.owners, ['Pat']);
      final saved = (await data.plans.getVersion(draft.id))!;
      expect(saved.startYear, 2026);
      expect(saved.endYear, isNull);
      expect(saved.targetSpecies, ['White-tailed deer', 'Bobwhite quail']);
      expect(saved.preparer, 'TPWD biologist');
      expect(saved.importStep, 3);
    },
  );

  test('S01-8 AC20: activities are saved in enum order with step 4', () async {
    final draft = (await service.openDraft(property.id))!;
    await service.saveActivitiesStep(draft.id, {
      Activity.census,
      Activity.habitatControl,
    });
    final saved = (await data.plans.getVersion(draft.id))!;
    expect(saved.activities, [Activity.habitatControl, Activity.census]);
    expect(saved.importStep, 4);
  });

  test(
    'S01-9 AC12: removing an activity deletes its practices at once',
    () async {
      final draft = (await service.openDraft(property.id))!;
      await service.saveActivitiesStep(draft.id, {
        Activity.habitatControl,
        Activity.census,
      });
      await data.plans.addPractice(
        draft.id,
        practice(Activity.habitatControl, 'A'),
      );
      await data.plans.addPractice(
        draft.id,
        practice(Activity.habitatControl, 'B'),
      );
      final census = await data.plans.addPractice(
        draft.id,
        practice(Activity.census),
      );

      await service.removeActivity(draft.id, Activity.habitatControl);

      final saved = (await data.plans.getVersion(draft.id))!;
      expect(saved.activities, [Activity.census]);
      expect(saved.importStep, 4);
      final left = await data.plans.getPractices(draft.id);
      expect(left.map((p) => p.id), [census.id]);
    },
  );

  group('D01-4: removing the last ticked activity', () {
    for (final step in [4, 5]) {
      test(
        'D01-4: from saved step $step, the saved step goes back to 3',
        () async {
          final draft = (await service.openDraft(property.id))!;
          await service.saveActivitiesStep(draft.id, {Activity.habitatControl});
          await data.plans.addPractice(
            draft.id,
            practice(Activity.habitatControl),
          );
          if (step == 5) await service.completePracticesStep(draft.id);
          expect((await data.plans.getVersion(draft.id))!.importStep, step);

          await service.removeActivity(draft.id, Activity.habitatControl);

          final saved = (await data.plans.getVersion(draft.id))!;
          expect(saved.activities, isEmpty);
          expect(saved.importStep, 3);
          expect(await data.plans.getPractices(draft.id), isEmpty);
        },
      );
    }

    test('D01-4: removing an activity while others remain keeps the saved '
        'step', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.saveActivitiesStep(draft.id, {
        Activity.habitatControl,
        Activity.census,
      });
      await data.plans.addPractice(draft.id, practice(Activity.habitatControl));
      await data.plans.addPractice(draft.id, practice(Activity.census));
      await service.completePracticesStep(draft.id);

      await service.removeActivity(draft.id, Activity.habitatControl);

      final saved = (await data.plans.getVersion(draft.id))!;
      expect(saved.activities, [Activity.census]);
      expect(saved.importStep, 5);
    });
  });

  test('saving activities also drops practices of unticked ones', () async {
    final draft = (await service.openDraft(property.id))!;
    await data.plans.addPractice(draft.id, practice(Activity.erosionControl));
    await service.saveActivitiesStep(draft.id, {Activity.census});
    expect(await data.plans.getPractices(draft.id), isEmpty);
  });

  group('completePracticesStep', () {
    // S02-19 AC11 replaces S01-9 AC11's refusal (NFR-15).
    test(
      'S02-19 AC11: ticked activities without practices still save step 5',
      () async {
        final draft = (await service.openDraft(property.id))!;
        await service.saveActivitiesStep(draft.id, {
          Activity.habitatControl,
          Activity.supplementalWater,
          Activity.census,
        });
        await data.plans.addPractice(
          draft.id,
          practice(Activity.habitatControl),
        );

        await service.completePracticesStep(draft.id);
        expect((await data.plans.getVersion(draft.id))!.importStep, 5);
      },
    );

    test('S02-19 AC11: a draft with no activities saves step 5 too', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.saveActivitiesStep(draft.id, const {});
      await service.completePracticesStep(draft.id);
      final saved = (await data.plans.getVersion(draft.id))!;
      expect(saved.importStep, 5);
      expect(saved.activities, isEmpty);
    });

    test('saves step 5 when every activity has a practice', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.saveActivitiesStep(draft.id, {Activity.census});
      await data.plans.addPractice(draft.id, practice(Activity.census));
      await service.completePracticesStep(draft.id);
      expect((await data.plans.getVersion(draft.id))!.importStep, 5);
    });
  });

  test('S01-9 AC16: saving the plan activates version 1 from Jan 1', () async {
    final draft = (await service.openDraft(property.id))!;
    await data.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(startYear: Value(2026)),
    );
    await service.saveActivitiesStep(draft.id, {Activity.census});
    await data.plans.addPractice(draft.id, practice(Activity.census));

    final saved = await service.savePlan(draft.id);
    expect(saved.status, PlanVersionStatus.active);
    expect(saved.versionNumber, 1);
    expect(saved.effectiveFrom, DateTime.utc(2026));
    expect(saved.importStep, isNull);
  });

  test('S01-8 AC6: discard soft-deletes the draft, its practices and its document, and deletes the copy', () async {
    final draft = (await service.openDraft(property.id))!;
    final document = await service.attachDocument(
      draft.id,
      pickedFile('Plan 2024.PDF'),
    );
    await service.saveActivitiesStep(draft.id, {Activity.census});
    await data.plans.addPractice(draft.id, practice(Activity.census));

    await service.discardDraft(draft.id);

    expect(await data.plans.watchDraft(property.id).first, isNull);
    expect(await data.rawCount('plan_versions', 'deleted_at IS NULL'), 0);
    expect(await data.rawCount('planned_practices', 'deleted_at IS NULL'), 0);
    expect(await data.rawCount('documents', 'deleted_at IS NULL'), 0);
    expect(await data.rawCount('plan_versions'), 1);
    expect(await data.rawCount('planned_practices'), 1);
    expect(await data.rawCount('documents'), 1);
    expect(store.files, isEmpty);
    expect(store.deleted, [document.localPath]);
  });

  test('discarding a draft with no document deletes no file', () async {
    final draft = (await service.openDraft(property.id))!;
    await service.discardDraft(draft.id);
    expect(store.deleted, isEmpty);
    expect(await service.openDraft(property.id), isNotNull);
  });
}
