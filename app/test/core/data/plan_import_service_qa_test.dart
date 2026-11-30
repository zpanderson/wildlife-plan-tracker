// QA probes for S01-8 and S01-9 at the data layer: the guided import's
// writes with a real document store in a temporary folder, the steps'
// transactions, and the re-check of D01-2 (practices of a saved or
// discarded version can't change).
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import '../../support/test_app.dart' show AttachDocument;
import 'data_test_helpers.dart';

PracticeFields practice(Activity activity, [String? description]) =>
    PracticeFields(
      activity: activity,
      description: description ?? activity.label,
      unit: PracticeUnit.acres,
    );

PickedFile picked(String name, List<int> bytes) => PickedFile(
  name: name,
  sizeBytes: bytes.length,
  openRead: () => Stream.value(bytes),
);

void main() {
  late TestData data;
  late Directory root;
  late LocalFileStore store;
  late PlanImportService service;
  late Property property;

  setUp(() async {
    data = TestData();
    root = await Directory.systemTemp.createTemp('qa_import_service');
    store = LocalFileStore(() async => root);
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
  tearDown(() async {
    await data.close();
    await root.delete(recursive: true);
  });

  /// Every row of [table] as raw SQL sees it, deleted or not.
  Future<List<Map<String, Object?>>> rawRows(String table) async => [
    for (final row
        in await data.db.customSelect('SELECT * FROM $table ORDER BY id').get())
      row.data,
  ];

  Future<File> copyOf(Document document) async => store.open(document.fileKey!);

  /// Every file under the store's root, relative to it.
  List<String> filesOnDisk() => [
    for (final entity in root.listSync(recursive: true))
      if (entity is File) entity.path.substring(root.path.length + 1),
  ]..sort();

  group('real files on disk', () {
    test('QA S01-8 AC7: the copy is written under documents/<propertyId>/<documentId>.pdf with the picked bytes', () async {
      final draft = (await service.openDraft(property.id))!;
      final document = await service.attachDocument(
        draft.id,
        picked('Plan 2024.PDF', [37, 80, 68, 70, 45]),
      );

      expect(document.localPath, 'documents/${property.id}/${document.id}.pdf');
      expect((await copyOf(document)).readAsBytesSync(), [37, 80, 68, 70, 45]);
      expect(document.sizeBytes, 5);
      expect(filesOnDisk(), [
        'documents${Platform.pathSeparator}${property.id}'
            '${Platform.pathSeparator}${document.id}.pdf',
      ]);
    });

    test('QA S01-8 AC10: Replace deletes the old copy from disk and keeps the new one', () async {
      final draft = (await service.openDraft(property.id))!;
      final first = await service.attachDocument(
        draft.id,
        picked('Plan 2024.PDF', [1, 2, 3]),
      );
      // S02-10 AC6: "Replace" replaces one file of the list.
      final second = await service.replaceFile(
        draft.id,
        first.id,
        picked('Plan 2025.docx', [4, 5]),
      );

      expect((await copyOf(first)).existsSync(), isFalse);
      expect((await copyOf(second)).readAsBytesSync(), [4, 5]);
      expect(second.localPath, endsWith('.docx'));
      expect(filesOnDisk(), hasLength(1));
      final rows = await data.db.select(data.db.documents).get();
      expect(rows.singleWhere((d) => d.id == first.id).deletedAt, isNotNull);
      expect(rows.singleWhere((d) => d.id == second.id).deletedAt, isNull);
    });

    test('QA S01-8 AC6: Discard deletes the file copy from disk, also after a Replace, and leaves other properties\' files', () async {
      final other = await data.properties.create(
        const PropertyFields(name: 'Other Ranch'),
      );
      final otherDraft = (await service.openDraft(other.id))!;
      final otherDocument = await service.attachDocument(
        otherDraft.id,
        picked('Other.pdf', [9]),
      );

      final draft = (await service.openDraft(property.id))!;
      final replaced = await service.attachDocument(
        draft.id,
        picked('Plan 2024.PDF', [1]),
      );
      final current = await service.replaceFile(
        draft.id,
        replaced.id,
        picked('Plan 2025.pdf', [2]),
      );
      await service.saveActivitiesStep(draft.id, {Activity.census});
      await data.plans.addPractice(draft.id, practice(Activity.census));

      await service.discardDraft(draft.id);

      expect((await copyOf(current)).existsSync(), isFalse);
      expect((await copyOf(otherDocument)).existsSync(), isTrue);
      expect(filesOnDisk(), hasLength(1));
      expect(
        await data.rawCount(
          'documents',
          "property_id = '${property.id}' AND deleted_at IS NULL",
        ),
        0,
      );
      expect(await data.rawCount('documents', 'deleted_at IS NULL'), 1);
      expect(await data.plans.getDraft(other.id), isNotNull);
    });

    test(
      'QA S01-8 AC6: a copy that is already gone does not stop Discard',
      () async {
        final draft = (await service.openDraft(property.id))!;
        final document = await service.attachDocument(
          draft.id,
          picked('Plan 2024.PDF', [1, 2]),
        );
        await (await copyOf(document)).delete();

        await service.discardDraft(draft.id);

        expect(await data.plans.getDraft(property.id), isNull);
        expect(await data.rawCount('documents', 'deleted_at IS NULL'), 0);
      },
    );
  });

  group('resume and discard', () {
    test('QA S01-8 AC2 AC6: after Discard, a new import starts a fresh version 1 draft at step 1 with nothing carried over', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.attachDocument(draft.id, picked('Plan.pdf', [1]));
      await service.savePropertyStep(
        draft.id,
        const PropertyStepValues(
          startYear: 2026,
          targetSpecies: ['White-tailed deer'],
          preparer: 'Pat',
        ),
      );
      await service.saveActivitiesStep(draft.id, {Activity.census});
      await data.plans.addPractice(draft.id, practice(Activity.census));
      await service.discardDraft(draft.id);

      final fresh = (await service.openDraft(property.id))!;
      expect(fresh.id, isNot(draft.id));
      expect(fresh.versionNumber, 1);
      expect(fresh.importStep, 1);
      expect(fresh.startYear, isNull);
      expect(fresh.activities, isEmpty);
      expect(fresh.targetSpecies, isEmpty);
      expect(fresh.preparer, isNull);
      expect(await data.planDocumentIdOf(fresh.id), isNull);
      expect(await data.plans.getPractices(fresh.id), isEmpty);
    });

    test('QA S01-8 AC16: the property step keeps the name, account numbers and owners', () async {
      final draft = (await service.openDraft(property.id))!;
      data.stamps.advance(const Duration(minutes: 5));
      await service.savePropertyStep(
        draft.id,
        const PropertyStepValues(startYear: 2026, county: 'Llano'),
      );

      final updated = (await data.properties.getById(property.id))!;
      expect(updated.name, 'Home Ranch');
      expect(updated.accountNumbers, ['A-1']);
      expect(updated.owners, ['Pat']);
      expect(updated.county, 'Llano');
      expect(updated.updatedAt, isNot(property.updatedAt));
    });

    test('QA S01-9 AC12: removing an activity deletes only its practices and keeps the saved step', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.saveActivitiesStep(draft.id, {
        Activity.habitatControl,
        Activity.census,
      });
      await data.plans.addPractice(draft.id, practice(Activity.habitatControl));
      await data.plans.addPractice(draft.id, practice(Activity.habitatControl));
      final census = await data.plans.addPractice(
        draft.id,
        practice(Activity.census),
      );

      await service.removeActivity(draft.id, Activity.habitatControl);

      final after = (await data.plans.getDraft(property.id))!;
      expect(after.activities, [Activity.census]);
      expect(after.importStep, 4);
      expect((await data.plans.getPractices(draft.id)).map((p) => p.id), [
        census.id,
      ]);
      expect(
        await data.rawCount('planned_practices', 'deleted_at IS NOT NULL'),
        2,
      );
    });

    test('QA S01-9 AC10: two custom practices with the same description are both kept, each with its own key', () async {
      final draft = (await service.openDraft(property.id))!;
      final a = await data.plans.addPractice(
        draft.id,
        practice(Activity.census, 'Spotlight counts'),
      );
      final b = await data.plans.addPractice(
        draft.id,
        practice(Activity.census, 'Spotlight counts'),
      );

      final practices = await data.plans.getPractices(draft.id);
      expect(practices.map((p) => p.id), [a.id, b.id]);
      expect(a.practiceKey, isNot(b.practiceKey));
      expect(b.sortOrder, greaterThan(a.sortOrder));
    });
  });

  group('D01-2 re-check', () {
    test('QA S01-6 D01-2: practices of a superseded version cannot be added, changed or deleted', () async {
      final plan = await data.activePlan(property.id);
      final practice = (await data.plans.getPractices(plan.id)).single;
      await data.db.customStatement(
        "UPDATE plan_versions SET status = 'superseded', "
        "effective_to = '2026-06-30' WHERE id = ?",
        [plan.id],
      );

      await expectLater(
        data.plans.addPractice(plan.id, practiceFor(Activity.census)),
        throwsStateError,
      );
      await expectLater(
        data.plans.updatePractice(practice.id, practiceFor(Activity.census)),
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
      expect(after.activity, practice.activity);
      expect(after.updatedAt, practice.updatedAt);
      expect(await data.rawCount('planned_practices'), 1);
    });

    test('QA S01-6 D01-2: deletePracticesUnder refuses a discarded draft and changes nothing', () async {
      final draft = (await service.openDraft(property.id))!;
      await data.plans.addPractice(draft.id, practice(Activity.census));
      await service.discardDraft(draft.id);
      final before = await rawRows('planned_practices');

      await expectLater(
        data.plans.deletePracticesUnder(draft.id, Activity.census),
        throwsStateError,
      );
      expect(await rawRows('planned_practices'), before);
    });

    test('QA S01-6 D01-2: the wizard\'s step writes refuse a saved plan and change nothing', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.savePropertyStep(
        draft.id,
        const PropertyStepValues(startYear: 2026),
      );
      await service.saveActivitiesStep(draft.id, {
        Activity.habitatControl,
        Activity.census,
      });
      await data.plans.addPractice(draft.id, practice(Activity.habitatControl));
      await data.plans.addPractice(draft.id, practice(Activity.census));
      await service.completePracticesStep(draft.id);
      final saved = await service.savePlan(draft.id);
      final versionsBefore = await rawRows('plan_versions');
      final practicesBefore = await rawRows('planned_practices');
      final propertiesBefore = await rawRows('properties');
      data.stamps.advance(const Duration(minutes: 1));

      await expectLater(
        service.saveActivitiesStep(saved.id, {Activity.census}),
        throwsStateError,
      );
      await expectLater(
        service.removeActivity(saved.id, Activity.habitatControl),
        throwsStateError,
      );
      await expectLater(
        service.completePracticesStep(saved.id),
        throwsStateError,
      );
      await expectLater(
        service.attachDocument(saved.id, picked('Late.pdf', [1])),
        throwsStateError,
      );
      await expectLater(service.discardDraft(saved.id), throwsStateError);
      await expectLater(
        service.savePropertyStep(
          saved.id,
          const PropertyStepValues(startYear: 2020),
        ),
        throwsStateError,
      );

      expect(await rawRows('plan_versions'), versionsBefore);
      expect(await rawRows('planned_practices'), practicesBefore);
      expect(await rawRows('properties'), propertiesBefore);
      expect(await data.rawCount('documents'), 0);
      expect(filesOnDisk(), isEmpty);
      expect(await service.canImport(property.id), isFalse);
      expect(await service.openDraft(property.id), isNull);
    });
  });

  group('saving the plan', () {
    test('QA S01-9 AC16: a plan with exactly 3 activities saves as version 1 from Jan 1 of its start year', () async {
      final draft = (await service.openDraft(property.id))!;
      await service.savePropertyStep(
        draft.id,
        const PropertyStepValues(startYear: 2024, endYear: 2028),
      );
      final three = {
        Activity.habitatControl,
        Activity.supplementalWater,
        Activity.census,
      };
      await service.saveActivitiesStep(draft.id, three);
      for (final activity in three) {
        await data.plans.addPractice(draft.id, practice(activity));
      }
      await service.completePracticesStep(draft.id);

      final saved = await service.savePlan(draft.id);
      expect(saved.versionNumber, 1);
      expect(saved.status, PlanVersionStatus.active);
      expect(saved.effectiveFrom, DateTime.utc(2024));
      expect(saved.endYear, 2028);
      expect(saved.activities, [
        Activity.habitatControl,
        Activity.supplementalWater,
        Activity.census,
      ]);
    });

    // S02-19 AC12 changes this: a draft with 0 activities is saved now
    // (NFR-15); an end year before the start year still isn't.
    test('QA S01-9 AC16 (S02-19 AC12): an end year before its start year is not saved; a draft with 0 activities is', () async {
      final draft = (await service.openDraft(property.id))!;
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          endYear: Value(2025),
        ),
      );
      await expectLater(
        service.savePlan(draft.id),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.endYearBeforeStartYear,
            'endYearBeforeStartYear',
            isTrue,
          ),
        ),
      );
      expect(
        (await data.plans.getDraft(property.id))!.status,
        PlanVersionStatus.draft,
      );
      expect(await data.plans.getVersions(property.id), isEmpty);

      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(endYear: Value(null)),
      );
      final saved = await service.savePlan(draft.id);
      expect(saved.status, PlanVersionStatus.active);
      expect(saved.versionNumber, 1);
      expect(saved.activities, isEmpty);
    });
  });
}

PracticeFields practiceFor(Activity activity) => PracticeFields(
  activity: activity,
  description: 'Changed',
  unit: PracticeUnit.each,
  targetAmount: 999,
);
