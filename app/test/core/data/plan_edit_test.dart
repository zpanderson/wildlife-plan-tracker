// S02-12: saving plan edits in place or as a new version, at the data
// layer (PlanRepository, PlanImportService, PlanDocumentRepository and
// LogEntryRepository).
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_edit_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/test_app.dart' show FakeDocumentStore, pickedFile;
import 'data_test_helpers.dart';

PracticeFields brush({double target = 60, String? description}) =>
    PracticeFields(
      activity: Activity.habitatControl,
      description: description ?? 'Brush management',
      unit: PracticeUnit.acres,
      targetAmount: target,
      catalogKey: 'brush_management',
      window: TimingWindow(8, 2),
    );

PracticeFields burning() => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Prescribed burning',
  unit: PracticeUnit.acres,
  targetAmount: 200,
  window: TimingWindow(12, 3),
);

PracticeFields spotlight() => PracticeFields(
  activity: Activity.census,
  description: 'Spotlight counts',
  unit: PracticeUnit.each,
  window: TimingWindow(8, 10),
  frequency: Frequency.times(3),
);

PracticeFields foodPlots() => PracticeFields(
  activity: Activity.supplementalFood,
  description: 'Food plots',
  unit: PracticeUnit.acres,
  targetAmount: 5,
  location: 'North field',
  years: const [2026, 2027],
  window: TimingWindow(3, 5),
);

const _tables = [
  'plan_versions',
  'planned_practices',
  'plan_documents',
  'documents',
  'log_entries',
  'changes',
  'practice_completions',
];

void main() {
  late TestData data;
  late FakeDocumentStore store;
  late PlanImportService service;
  late Property property;

  /// The day of the S02-12 examples: 2026-11-29.
  final saveDay = DateTime.utc(2026, 11, 29, 15);

  setUp(() async {
    data = TestData();
    data.stamps.now = saveDay;
    store = FakeDocumentStore();
    service = PlanImportService(
      db: data.db,
      plans: data.plans,
      properties: data.properties,
      documents: data.documents,
      planDocuments: data.planDocuments,
      store: store,
    );
    property = await data.property();
  });
  tearDown(() => data.close());

  /// Saves version 1 through the import: [practices] (Brush management and
  /// Spotlight counts by default), their activities, plan fields, and
  /// [files] attached one pick at a time.
  Future<PlanVersion> saveV1({
    List<PracticeFields>? practices,
    List<String> files = const ['Plan 2024.PDF', 'IMG_0001.HEIC'],
    int startYear = 2026,
  }) async {
    final fields = practices ?? [brush(), spotlight()];
    final draft = (await service.openDraft(property.id))!;
    await data.plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        startYear: Value(startYear),
        targetSpecies: const Value(['White-tailed deer', 'Bobwhite quail']),
        preparer: const Value('Jane Biologist'),
        activities: Value([
          for (final a in Activity.values)
            if (fields.any((f) => f.activity == a)) a,
        ]),
      ),
    );
    for (final f in fields) {
      await data.plans.addPractice(draft.id, f);
    }
    for (final name in files) {
      await service.attachFiles(draft.id, [pickedFile(name)]);
    }
    return data.plans.activateDraft(draft.id);
  }

  Future<List<PlannedPractice>> practicesOf(String versionId) =>
      data.plans.getPractices(versionId);

  Future<List<String>> fileNames(String versionId) async => [
    for (final d in await data.planDocuments.documentsFor(versionId))
      d.fileName,
  ];

  Future<List<String>> fileIds(String versionId) async => [
    for (final l in await data.planDocuments.linksFor(versionId)) l.documentId,
  ];

  Future<Document> fileNamed(String versionId, String name) async =>
      (await data.planDocuments.documentsFor(versionId))
          .singleWhere((d) => d.fileName == name);

  /// Row [id] of [table] as raw SQL sees it, deleted or not.
  Future<Map<String, Object?>> rawRow(String table, String id) async => Map.of(
    (await data.db
            .customSelect(
              'SELECT * FROM $table WHERE id = ?',
              variables: [Variable.withString(id)],
            )
            .getSingle())
        .data,
  );

  Future<List<Map<String, Object?>>> rawRows(
    String table,
    String where,
  ) async => [
    for (final row
        in await data.db
            .customSelect('SELECT * FROM $table WHERE $where ORDER BY id')
            .get())
      Map.of(row.data),
  ];

  /// Every row of the tables an edit touches, to compare before and after
  /// a call that fails.
  Future<Map<String, List<Map<String, Object?>>>> snapshot() async => {
    for (final table in _tables) table: await rawRows(table, '1'),
  };

  ChangeRecorder recorder() => ChangeRecorder(data.db);

  Future<LogEntry> logOn(
    DateTime date, {
    String? key,
    Activity activity = Activity.habitatControl,
    double? amount,
  }) => data.entries.add(
    EntryFields(
      propertyId: property.id,
      activity: activity,
      startDate: date,
      practiceKey: key,
      amount: amount,
      unit: amount == null ? null : PracticeUnit.acres,
      description: key == null ? 'Unplanned work' : null,
    ),
  );

  group('edit drafts', () {
    test(
      'S02-12 AC1: startEdit makes draft version 2 from v1: its fields, '
      'the same files in order, and practice copies with the same keys',
      () async {
        final v1 = await saveV1();
        final v1Row = await rawRow('plan_versions', v1.id);
        final v1Practices = await practicesOf(v1.id);
        final v1PracticeRows = [
          for (final p in v1Practices) await rawRow('planned_practices', p.id),
        ];
        final v1Links = await data.planDocuments.linksFor(v1.id);
        final documentRows = await data.rawCount('documents');
        final copies = Map.of(store.files);

        data.stamps.advance(const Duration(minutes: 5));
        final draft = await data.plans.startEdit(property.id);

        expect(draft.status, PlanVersionStatus.draft);
        expect(draft.versionNumber, 2);
        expect(draft.basedOnVersionId, v1.id);
        expect(draft.importStep, 1);
        expect(draft.id, isUuidV4);
        expect(draft.effectiveFrom, isNull);
        expect(draft.effectiveTo, isNull);
        expect(draft.changeNote, isNull);
        expect(draft.startYear, 2026);
        expect(draft.endYear, isNull);
        expect(draft.targetSpecies, ['White-tailed deer', 'Bobwhite quail']);
        expect(draft.preparer, 'Jane Biologist');
        expect(draft.preparedByOwner, isFalse);
        expect(draft.activities, [Activity.habitatControl, Activity.census]);

        // The same two documents, in the same order; no document or copy is
        // made.
        expect(await fileIds(draft.id), [
          for (final l in v1Links) l.documentId,
        ]);
        expect(await fileNames(draft.id), ['Plan 2024.PDF', 'IMG_0001.HEIC']);
        expect(
          [
            for (final l in await data.planDocuments.linksFor(draft.id))
              l.position,
          ],
          [1, 2],
        );
        expect(await data.rawCount('documents'), documentRows);
        expect(store.files, copies);

        final copied = await practicesOf(draft.id);
        expect(copied, hasLength(2));
        for (final (i, copy) in copied.indexed) {
          final original = v1Practices[i];
          expect(copy.id, isNot(original.id));
          expect(copy.id, isUuidV4);
          expect(copy.practiceKey, original.practiceKey);
          expect(copy.sortOrder, original.sortOrder);
          expect(copy.planVersionId, draft.id);
          expect(copy.description, original.description);
          expect(copy.targetAmount, original.targetAmount);
          expect(copy.unit, original.unit);
          expect(copy.catalogKey, original.catalogKey);
          expect(copy.windowStartMonth, original.windowStartMonth);
          expect(copy.windowEndMonth, original.windowEndMonth);
          expect(copy.frequencyKind, original.frequencyKind);
          expect(copy.frequencyCount, original.frequencyCount);
        }

        // v1, its practices and its links are unchanged.
        expect(await rawRow('plan_versions', v1.id), v1Row);
        expect([
          for (final p in v1Practices) await rawRow('planned_practices', p.id),
        ], v1PracticeRows);
        expect(await data.planDocuments.linksFor(v1.id), v1Links);

        // A second call returns the same draft.
        data.stamps.advance(const Duration(minutes: 5));
        final again = await data.plans.startEdit(property.id);
        expect(again.id, draft.id);
        expect(await data.rawCount('plan_versions'), 2);
        expect(await practicesOf(draft.id), hasLength(2));
        expect(await fileIds(draft.id), hasLength(2));
      },
    );

    test('S02-12 AC1: a plan "I prepared myself", with no files and an end '
        'year, is copied as it is', () async {
      final v1 = await saveV1(files: const []);
      await data.db.customStatement(
        'UPDATE plan_versions SET prepared_by_owner = 1, preparer = NULL, '
        'end_year = 2030 WHERE id = ?',
        [v1.id],
      );
      final draft = await data.plans.startEdit(property.id);
      expect(draft.preparedByOwner, isTrue);
      expect(draft.preparer, isNull);
      expect(draft.endYear, 2030);
      expect(await fileIds(draft.id), isEmpty);
    });

    test(
      'S02-12 AC2: a property with no active version can\'t be edited',
      () async {
        await expectLater(
          data.plans.startEdit(property.id),
          throwsA(isA<StateError>()),
        );
        // Not with only an import draft either.
        await service.openDraft(property.id);
        await expectLater(
          data.plans.startEdit(property.id),
          throwsA(isA<StateError>()),
        );
        expect(await data.rawCount('plan_versions'), 1);
      },
    );

    test('S02-12 AC3: getOrCreateDraft and watchDraft ignore an edit draft; '
        'watchEditDraft returns it', () async {
      await saveV1();
      expect(await data.plans.watchEditDraft(property.id).first, isNull);
      final draft = await data.plans.startEdit(property.id);

      expect(await data.plans.watchDraft(property.id).first, isNull);
      expect(await data.plans.getDraft(property.id), isNull);
      expect(
        (await data.plans.watchEditDraft(property.id).first)!.id,
        draft.id,
      );
      expect((await data.plans.getEditDraft(property.id))!.id, draft.id);
      // The import can't open while a plan is active, and Home's import
      // card has nothing to show.
      expect(await service.openDraft(property.id), isNull);

      // getOrCreateDraft never returns the edit draft.
      final import = await data.plans.getOrCreateDraft(property.id);
      expect(import.id, isNot(draft.id));
      expect(import.basedOnVersionId, isNull);
      expect((await data.plans.getEditDraft(property.id))!.id, draft.id);
    });
  });

  group('work logged (PLN-7, Q25)', () {
    test('S02-12 AC4: entries under v1, deleted or not, planned or '
        'unplanned, and Done marks for its keys', () async {
      final v1 = await saveV1();
      final [brushPractice, spotlightPractice] = await practicesOf(v1.id);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);

      final planned = await logOn(
        DateTime.utc(2026, 3, 1),
        key: brushPractice.practiceKey,
        amount: 10,
      );
      expect(planned.planVersionId, v1.id);
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      await data.entries.softDelete(planned.id);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);

      final unplanned = await logOn(
        DateTime.utc(2026, 4, 1),
        activity: Activity.supplementalWater,
      );
      expect(unplanned.planVersionId, v1.id);
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      await data.entries.softDelete(unplanned.id);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);

      await data.completions.markDone(
        property.id,
        spotlightPractice.practiceKey,
        2026,
      );
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      await data.completions.undoDone(
        property.id,
        spotlightPractice.practiceKey,
        2026,
      );
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);
      // A mark for a key that isn't one of v1's doesn't count.
      await data.completions.markDone(property.id, 'another-key', 2026);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);
    });

    test(
      'S02-12 AC4: entries that point to another version don\'t count',
      () async {
        final v1 = await saveV1();
        // An entry dated before v1 takes effect has no version.
        final early = await logOn(DateTime.utc(2025, 6, 1));
        expect(early.planVersionId, isNull);
        // Another property's plan and its entry.
        final other = await data.property('Other Ranch');
        final otherPlan = await data.activePlan(other.id);
        await data.entries.add(
          EntryFields(
            propertyId: other.id,
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 5, 1),
            // S03-21 AC4: unplanned work says what was done.
            description: 'Unplanned work',
          ),
        );
        expect(await data.plans.hasWorkLogged(otherPlan.id), isTrue);
        expect(await data.plans.hasWorkLogged(v1.id), isFalse);
        await expectLater(
          data.plans.hasWorkLogged('no-such-version'),
          throwsA(isA<StateError>()),
        );
      },
    );

    test('S02-12 AC4 (Q92): a Done mark for year Y counts only under the '
        'version that sets Y\'s targets', () async {
      // v1 from 2025; v2 from 2026-07-01 carries Spotlight counts over.
      final v1 = await saveV1(startYear: 2025);
      final spotlightKey = (await practicesOf(v1.id)).last.practiceKey;
      final march = await logOn(DateTime.utc(2025, 3, 1));
      final draft = await data.plans.startEdit(property.id);
      final v2 = (await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'New targets',
      )).version;
      await data.entries.softDelete(march.id);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);

      // A 2025 mark: v1 sets 2025's targets, so it counts for v1 only.
      await data.completions.markDone(property.id, spotlightKey, 2025);
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);
      await data.completions.undoDone(property.id, spotlightKey, 2025);

      // A 2026 mark on 2026-11-29: v2 sets 2026's targets (today's version).
      await data.completions.markDone(property.id, spotlightKey, 2026);
      expect(await data.plans.hasWorkLogged(v2.id), isTrue);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);

      // Earlier in 2026, before v2 takes effect, v1 sets 2026's targets.
      data.stamps.now = DateTime.utc(2026, 5, 1, 15);
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);
    });
  });

  group('saving in place', () {
    test('S02-12 AC5: with no work logged, the edit is saved in place on v1, '
        'in one transaction', () async {
      final v1 = await saveV1(files: const ['Plan 2024.PDF']);
      final [p1, p2] = await practicesOf(v1.id);
      final pdf = await fileNamed(v1.id, 'Plan 2024.PDF');
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);

      final draft = await data.plans.startEdit(property.id);
      final [d1, d2] = await practicesOf(draft.id);
      await data.plans.updatePractice(
        d1.id,
        brush(description: 'Brush management, north pasture'),
      );
      await data.plans.deletePractice(d2.id);
      final d3 = await data.plans.addPractice(draft.id, foodPlots());
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          endYear: Value(2030),
          activities: Value([
            Activity.habitatControl,
            Activity.supplementalFood,
          ]),
        ),
      );
      await service.replaceFile(draft.id, pdf.id, pickedFile('Amendment.docx'));
      await service.attachFiles(draft.id, [pickedFile('IMG_0002.jpg')]);
      // Replacing a file v1 links keeps it for v1 until the save.
      expect(store.deleted, isEmpty);
      final draftOrder = {
        for (final p in await practicesOf(draft.id)) p.practiceKey: p.sortOrder,
      };

      data.stamps.advance(const Duration(hours: 1));
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'Ignored',
      );

      expect(result.inPlace, isTrue);
      final saved = result.version;
      expect(saved.id, v1.id);
      expect(saved.versionNumber, 1);
      expect(saved.status, PlanVersionStatus.active);
      expect(saved.endYear, 2030);
      expect(saved.effectiveFrom, DateTime.utc(2026));
      expect(saved.effectiveTo, isNull);
      expect(saved.changeNote, isNull);
      expect(saved.activities, [
        Activity.habitatControl,
        Activity.supplementalFood,
      ]);
      expect(saved.updatedAt, stampTime(data.stamps.now));
      expect((await data.plans.getVersion(v1.id))!.endYear, 2030);

      final practices = await practicesOf(v1.id);
      expect(practices.map((p) => p.practiceKey), [
        p1.practiceKey,
        d3.practiceKey,
      ]);
      // P1 keeps its row and key, with the new description.
      expect(practices.first.id, p1.id);
      expect(practices.first.description, 'Brush management, north pasture');
      // P3 is a new row of v1 with the draft's key.
      expect(practices.last.id, isNot(d3.id));
      expect(practices.last.planVersionId, v1.id);
      expect(practices.last.description, 'Food plots');
      expect(practices.last.years, [2026, 2027]);
      expect(practices.last.location, 'North field');
      // Sort orders follow the draft.
      for (final p in practices) {
        expect(p.sortOrder, draftOrder[p.practiceKey]);
      }
      // P2's row is soft-deleted.
      expect(
        (await rawRow('planned_practices', p2.id))['deleted_at'],
        isNotNull,
      );

      // v1 links the draft's files in the draft's order.
      expect(await fileNames(v1.id), ['Amendment.docx', 'IMG_0002.jpg']);
      expect(
        [for (final l in await data.planDocuments.linksFor(v1.id)) l.position],
        [1, 2],
      );
      // The PDF no version links any more is soft-deleted, and its copy is
      // deleted after the commit.
      expect(await data.documents.getById(pdf.id), isNull);
      expect((await rawRow('documents', pdf.id))['deleted_at'], isNotNull);
      expect(result.releasedPaths, [pdf.localPath]);
      expect(store.deleted, [pdf.localPath]);
      expect(store.files.containsKey(pdf.localPath), isFalse);
      expect(store.files, hasLength(2));

      // The draft, its practice copies and its links are soft-deleted.
      expect(await data.plans.getVersion(draft.id), isNull);
      expect(await data.plans.getEditDraft(property.id), isNull);
      expect(
        await rawRows(
          'planned_practices',
          "plan_version_id = '${draft.id}' AND deleted_at IS NULL",
        ),
        isEmpty,
      );
      expect(
        await rawRows(
          'plan_documents',
          "plan_version_id = '${draft.id}' AND deleted_at IS NULL",
        ),
        isEmpty,
      );
    });

    test('S02-12 AC5: if any write fails, nothing changes and no copy is '
        'deleted', () async {
      final v1 = await saveV1(files: const ['Plan 2024.PDF']);
      final pdf = await fileNamed(v1.id, 'Plan 2024.PDF');
      final draft = await data.plans.startEdit(property.id);
      await service.replaceFile(draft.id, pdf.id, pickedFile('Plan.docx'));
      final before = await snapshot();
      // Releasing the PDF, one of the last writes, fails.
      await data.db.customStatement(
        'CREATE TRIGGER fail_release BEFORE UPDATE ON documents '
        'WHEN NEW.deleted_at IS NOT NULL '
        "BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );
      await expectLater(service.saveEdit(draft.id), throwsA(anything));
      expect(await snapshot(), before);
      expect(store.deleted, isEmpty);
    });

    test('S02-12 AC5: files moved and kept are relinked in the draft\'s '
        'order, keeping their link rows', () async {
      final v1 = await saveV1();
      final oldLinks = await data.planDocuments.linksFor(v1.id);
      final draft = await data.plans.startEdit(property.id);
      final photo = await fileNamed(draft.id, 'IMG_0001.HEIC');
      await service.moveFile(draft.id, photo.id, 1);
      final result = await service.saveEdit(draft.id);
      expect(result.inPlace, isTrue);
      expect(await fileNames(v1.id), ['IMG_0001.HEIC', 'Plan 2024.PDF']);
      final newLinks = await data.planDocuments.linksFor(v1.id);
      expect(
        {for (final l in newLinks) l.id},
        {for (final l in oldLinks) l.id},
      );
      expect(result.releasedPaths, isEmpty);
      expect(store.deleted, isEmpty);
    });

    test('S02-12 AC6: in place, version 1 whose start year moves to 2025 is '
        'in effect from 2025-01-01, and a 2025 entry moves onto it', () async {
      final v1 = await saveV1();
      final early = await logOn(DateTime.utc(2025, 6, 1));
      expect(early.planVersionId, isNull);
      expect(await data.plans.hasWorkLogged(v1.id), isFalse);

      final draft = await data.plans.startEdit(property.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(startYear: Value(2025)),
      );
      final result = await service.saveEdit(draft.id);
      expect(result.inPlace, isTrue);
      expect(result.version.startYear, 2025);
      expect(result.version.effectiveFrom, DateTime.utc(2025));
      // PLN-9: the entry is now dated inside v1.
      expect((await data.entries.getEntry(early.id))!.planVersionId, v1.id);
    });

    test('S02-12 AC6: in place, a version 2 keeps its effective date when '
        'its start year changes', () async {
      final v1 = await saveV1();
      await logOn(DateTime.utc(2026, 3, 1));
      final first = await data.plans.startEdit(property.id);
      final v2 = (await service.saveEdit(
        first.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'New targets',
      )).version;
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);

      final draft = await data.plans.startEdit(property.id);
      expect(draft.basedOnVersionId, v2.id);
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(startYear: Value(2024)),
      );
      final result = await service.saveEdit(draft.id);
      expect(result.inPlace, isTrue);
      expect(result.version.id, v2.id);
      expect(result.version.versionNumber, 2);
      expect(result.version.startYear, 2024);
      expect(result.version.effectiveFrom, DateTime.utc(2026, 7, 1));
      expect(
        (await data.plans.getVersion(v1.id))!.effectiveTo,
        DateTime.utc(2026, 6, 30),
      );
    });
  });

  group('saving as a new version', () {
    test('S02-12 AC7: with work logged, the draft becomes v2 from 2026-07-01 '
        'and v1 is superseded the day before', () async {
      final v1 = await saveV1(practices: [burning(), brush(target: 40)]);
      final [burn, brushV1] = await practicesOf(v1.id);
      final v1PracticeRows = [
        for (final p in [burn, brushV1])
          await rawRow('planned_practices', p.id),
      ];
      final v1Links = await data.planDocuments.linksFor(v1.id);
      await logOn(
        DateTime.utc(2026, 3, 10),
        key: brushV1.practiceKey,
        amount: 20,
      );
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);

      final draft = await data.plans.startEdit(property.id);
      final [burnCopy, brushCopy] = await practicesOf(draft.id);
      await data.plans.deletePractice(burnCopy.id);
      await data.plans.updatePractice(brushCopy.id, brush());
      final plots = await data.plans.addPractice(draft.id, foodPlots());

      data.stamps.advance(const Duration(minutes: 10));
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'Dropped burning, added food plots',
      );

      expect(result.inPlace, isFalse);
      expect(result.version.versionNumber, 2);
      final old = (await data.plans.getVersion(v1.id))!;
      expect(old.status, PlanVersionStatus.superseded);
      expect(old.effectiveFrom, DateTime.utc(2026));
      expect(old.effectiveTo, DateTime.utc(2026, 6, 30));

      final v2 = (await data.plans.getVersion(draft.id))!;
      expect(result.version.id, v2.id);
      expect(v2.status, PlanVersionStatus.active);
      expect(v2.effectiveFrom, DateTime.utc(2026, 7, 1));
      expect(v2.effectiveTo, isNull);
      expect(v2.changeNote, 'Dropped burning, added food plots');
      expect(v2.importStep, isNull);
      expect(v2.basedOnVersionId, v1.id);

      // Carried-over practices keep their keys; v1's practices are as they
      // were.
      final v2Practices = await practicesOf(v2.id);
      expect(v2Practices.map((p) => p.practiceKey), [
        brushV1.practiceKey,
        plots.practiceKey,
      ]);
      expect(v2Practices.first.targetAmount, 60);
      expect([
        for (final p in [burn, brushV1])
          await rawRow('planned_practices', p.id),
      ], v1PracticeRows);

      // Each version keeps its own links.
      expect(await data.planDocuments.linksFor(v1.id), v1Links);
      expect(await fileIds(v2.id), [for (final l in v1Links) l.documentId]);
      expect(result.releasedPaths, isEmpty);
      expect(store.deleted, isEmpty);

      final versions = await data.plans.getVersions(property.id);
      expect(versions.map((v) => (v.versionNumber, v.status)), [
        (1, PlanVersionStatus.superseded),
        (2, PlanVersionStatus.active),
      ]);
      expect(await data.plans.getEditDraft(property.id), isNull);
    });

    test('S02-12 AC7: superseding v1 leaves its updatedAt and updatedBy as '
        'they were (planTimeline, D7)', () async {
      final v1 = await saveV1();
      await logOn(DateTime.utc(2026, 3, 1));
      final before = (await data.plans.getVersion(v1.id))!;
      final draft = await data.plans.startEdit(property.id);
      data.stamps.advance(const Duration(hours: 3));
      data.stamps.user = 'user-2';
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'New targets',
      );
      final after = (await data.plans.getVersion(v1.id))!;
      expect(after.status, PlanVersionStatus.superseded);
      expect(after.effectiveTo, DateTime.utc(2026, 6, 30));
      expect(after.updatedAt, before.updatedAt);
      expect(after.updatedBy, before.updatedBy);
      expect(await recorder().changesFor('plan_versions', v1.id), isEmpty);
      // The new version is the user's save, so it is stamped.
      expect(result.version.updatedAt, stampTime(data.stamps.now));
      expect(result.version.updatedBy, 'user-2');
    });

    test('S02-12 AC7: saveEdit takes the version numbers and statuses from '
        'planTimeline, not from the draft or by hand', () async {
      final v1 = await saveV1();
      await logOn(DateTime.utc(2026, 3, 1));
      final draft = await data.plans.startEdit(property.id);
      // A draft number that isn't "highest plus one", as another phone's
      // could be.
      await data.db.customStatement(
        'UPDATE plan_versions SET version_number = 7 WHERE id = ?',
        [draft.id],
      );
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'New targets',
      );
      expect(result.version.versionNumber, 2);
      final versions = await data.plans.getVersions(property.id);
      expect(versions.map((v) => (v.id, v.versionNumber, v.status)), [
        (v1.id, 1, PlanVersionStatus.superseded),
        (draft.id, 2, PlanVersionStatus.active),
      ]);
    });

    test('S02-12 AC7: activateDraft takes version 1, active and no end from '
        'planTimeline', () async {
      final draft = (await service.openDraft(property.id))!;
      await data.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl]),
        ),
      );
      await data.plans.addPractice(draft.id, brush());
      await data.db.customStatement(
        'UPDATE plan_versions SET version_number = 4, '
        "effective_to = '2026-03-01' WHERE id = ?",
        [draft.id],
      );
      final saved = await data.plans.activateDraft(draft.id);
      expect(saved.versionNumber, 1);
      expect(saved.status, PlanVersionStatus.active);
      expect(saved.effectiveFrom, DateTime.utc(2026));
      expect(saved.effectiveTo, isNull);
    });

    test('S02-12 AC7: the change note is saved trimmed', () async {
      await saveV1();
      await logOn(DateTime.utc(2026, 3, 1));
      final draft = await data.plans.startEdit(property.id);
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: '  New targets \n',
      );
      expect(result.version.changeNote, 'New targets');
    });

    // Changed by S02-12 AC8 (foundations review, F4, D7, O7): the moved
    // entries used to be stamped and get a `changes` row.
    test(
      'S02-12 AC8: entries from the effective date move to v2 without '
      'being stamped or recorded; earlier and deleted entries stay',
      () async {
        final v1 = await saveV1();
        final june30 = await logOn(DateTime.utc(2026, 6, 30));
        final july1 = await logOn(DateTime.utc(2026, 7, 1));
        final august15 = await logOn(DateTime.utc(2026, 8, 15));
        final deleted = await logOn(DateTime.utc(2026, 9, 1));
        await data.entries.softDelete(deleted.id);
        for (final e in [june30, july1, august15, deleted]) {
          expect(e.planVersionId, v1.id);
        }
        final deletedRow = await rawRow('log_entries', deleted.id);
        final june30Row = await rawRow('log_entries', june30.id);
        final recorder = ChangeRecorder(data.db);
        final deletedChanges = await recorder.changesFor(
          logEntriesTable,
          deleted.id,
        );

        final draft = await data.plans.startEdit(property.id);
        data.stamps.advance(const Duration(hours: 2));
        data.stamps.user = 'user-2';
        final v2 = (await service.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2026, 7, 1),
          changeNote: 'Dropped burning, added food plots',
        )).version;

        expect(await rawRow('log_entries', june30.id), june30Row);
        expect(await recorder.changesFor(logEntriesTable, june30.id), isEmpty);
        for (final moved in [july1, august15]) {
          final row = (await data.entries.getEntry(moved.id))!;
          expect(row.planVersionId, v2.id);
          // Nobody edited them (O7): the stamps are the ones they were added
          // with, and no change is recorded.
          expect(row.updatedAt, moved.updatedAt);
          expect(row.updatedBy, moved.updatedBy);
          expect(row.updatedAt, row.createdAt);
          expect(row.createdAt, moved.createdAt);
          expect(await recorder.changesFor(logEntriesTable, moved.id), isEmpty);
        }
        expect(await rawRow('log_entries', deleted.id), deletedRow);
        expect(
          await recorder.changesFor(logEntriesTable, deleted.id),
          hasLength(deletedChanges.length),
        );

        // Running it again changes nothing.
        final entriesBefore = await rawRows('log_entries', '1');
        final changesBefore = await data.rawCount('changes');
        data.stamps.advance(const Duration(hours: 1));
        expect(await data.entries.reassignEntryVersions(property.id), 0);
        expect(await rawRows('log_entries', '1'), entriesBefore);
        expect(await data.rawCount('changes'), changesBefore);
      },
    );

    test(
      'S02-12 AC7 AC8: if moving the entries fails, nothing is saved',
      () async {
        await saveV1();
        await logOn(DateTime.utc(2026, 8, 15));
        final draft = await data.plans.startEdit(property.id);
        final before = await snapshot();
        await data.db.customStatement(
          'CREATE TRIGGER fail_move BEFORE UPDATE ON log_entries '
          "BEGIN SELECT RAISE(ABORT, 'refused'); END",
        );
        await expectLater(
          service.saveEdit(
            draft.id,
            effectiveFrom: DateTime.utc(2026, 7, 1),
            changeNote: 'New targets',
          ),
          throwsA(anything),
        );
        expect(await snapshot(), before);
      },
    );

    test('S02-12 AC9: saveEdit runs validateNewVersion\'s checks, throws '
        'PlanEditException with the messages, and changes nothing', () async {
      await saveV1();
      await logOn(DateTime.utc(2026, 3, 1));
      final draft = await data.plans.startEdit(property.id);
      final before = await snapshot();

      final cases = <(DateTime?, String?), List<String>>{
        (null, 'Note'): ['Choose the date the new version takes effect'],
        (DateTime.utc(2026), 'Note'): [
          'The new version must take effect after Jan 1, 2026.',
        ],
        (DateTime.utc(2025, 12, 1), 'Note'): [
          'The new version must take effect after Jan 1, 2026.',
        ],
        (DateTime.utc(2028), 'Note'): [
          'Choose a date no later than Dec 31, 2027.',
        ],
        (DateTime.utc(2026, 7, 1), null): ['Describe what changed'],
        (DateTime.utc(2026, 7, 1), '   '): ['Describe what changed'],
        (DateTime.utc(2026, 7, 1), 'a' * 501): ['Use 500 characters or fewer'],
        (null, ''): [
          'Choose the date the new version takes effect',
          'Describe what changed',
        ],
      };
      for (final MapEntry(key: (date, note), value: messages)
          in cases.entries) {
        await expectLater(
          service.saveEdit(draft.id, effectiveFrom: date, changeNote: note),
          throwsA(
            isA<PlanEditException>().having(
              (e) => e.messages,
              'messages',
              messages,
            ),
          ),
          reason: '$date, "$note"',
        );
        expect(await snapshot(), before, reason: '$date, "$note"');
      }

      // The valid edges save.
      final saved = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2027, 12, 31),
        changeNote: 'a' * 500,
      );
      expect(saved.inPlace, isFalse);
      expect(saved.version.effectiveFrom, DateTime.utc(2027, 12, 31));
    });

    test('S02-12 AC9: 2026-01-02 is valid for a version after one from '
        '2026-01-01', () async {
      await saveV1();
      await logOn(DateTime.utc(2026, 1, 1));
      final draft = await data.plans.startEdit(property.id);
      final saved = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 1, 2),
        changeNote: 'Corrected targets',
      );
      expect(saved.version.effectiveFrom, DateTime.utc(2026, 1, 2));
    });

    test('S02-12 AC10: a draft with no activities, or an activity with no '
        'practice, is saved; one with no start year or an end year before '
        'it is refused and nothing changes', () async {
      final v1 = await saveV1();

      // An activity with no practice, saved as a new version.
      await logOn(DateTime.utc(2026, 3, 1));
      final first = await data.plans.startEdit(property.id);
      await data.plans.updateDraft(
        first.id,
        const PlanVersionsCompanion(
          activities: Value([
            Activity.habitatControl,
            Activity.supplementalWater,
            Activity.census,
          ]),
        ),
      );
      final v2 = (await service.saveEdit(
        first.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'Added water',
      )).version;
      expect(v2.activities, contains(Activity.supplementalWater));
      expect(
        (await practicesOf(v2.id)).map((p) => p.activity),
        isNot(contains(Activity.supplementalWater)),
      );

      // No activities at all, saved in place on v2 (no work under it).
      final second = await data.plans.startEdit(property.id);
      await service.saveActivitiesStep(second.id, const {});
      final emptied = await service.saveEdit(second.id);
      expect(emptied.inPlace, isTrue);
      expect(emptied.version.activities, isEmpty);
      expect(await practicesOf(v2.id), isEmpty);

      // No start year, or an end year before it: refused.
      final third = await data.plans.startEdit(property.id);
      await data.db.customStatement(
        'UPDATE plan_versions SET start_year = NULL WHERE id = ?',
        [third.id],
      );
      final withoutStart = await snapshot();
      await expectLater(
        service.saveEdit(third.id),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.missingStartYear,
            'missingStartYear',
            isTrue,
          ),
        ),
      );
      expect(await snapshot(), withoutStart);
      await data.db.customStatement(
        'UPDATE plan_versions SET start_year = 2026, end_year = 2025 '
        'WHERE id = ?',
        [third.id],
      );
      final endBefore = await snapshot();
      await expectLater(
        service.saveEdit(third.id),
        throwsA(
          isA<PlanValidationException>().having(
            (e) => e.endYearBeforeStartYear,
            'endYearBeforeStartYear',
            isTrue,
          ),
        ),
      );
      expect(await snapshot(), endBefore);
      expect(
        (await data.plans.getVersion(v1.id))!.status,
        PlanVersionStatus.superseded,
      );
    });

    test('S02-12 AC11: an edit of v2 with no work under it is saved in '
        'place, though v1 has entries', () async {
      final v1 = await saveV1();
      final march = await logOn(DateTime.utc(2026, 3, 1));
      final first = await data.plans.startEdit(property.id);
      final v2 = (await service.saveEdit(
        first.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'New targets',
      )).version;
      expect(await data.plans.hasWorkLogged(v1.id), isTrue);
      expect(await data.plans.hasWorkLogged(v2.id), isFalse);

      final draft = await data.plans.startEdit(property.id);
      final [brushCopy, _] = await practicesOf(draft.id);
      await data.plans.updatePractice(brushCopy.id, brush(target: 80));
      final result = await service.saveEdit(draft.id);
      expect(result.inPlace, isTrue);
      expect(result.version.id, v2.id);
      expect(result.version.versionNumber, 2);
      expect((await practicesOf(v2.id)).first.targetAmount, 80);
      expect((await data.plans.getVersions(property.id)).map((v) => v.id), [
        v1.id,
        v2.id,
      ]);
      expect((await data.entries.getEntry(march.id))!.planVersionId, v1.id);
    });
  });

  group('effects', () {
    /// v1 from 2026-01-01 and v2 from 2026-07-01 (AC7), with work under v1.
    Future<(PlanVersion, PlanVersion)> twoVersions({
      DateTime? effectiveFrom,
    }) async {
      final v1 = await saveV1(practices: [burning(), brush(target: 40)]);
      final brushKey = (await practicesOf(v1.id)).last.practiceKey;
      await logOn(DateTime.utc(2026, 3, 10), key: brushKey, amount: 20);
      final draft = await data.plans.startEdit(property.id);
      final [burnCopy, brushCopy] = await practicesOf(draft.id);
      await data.plans.deletePractice(burnCopy.id);
      await data.plans.updatePractice(brushCopy.id, brush());
      await data.plans.addPractice(draft.id, foodPlots());
      final v2 = (await service.saveEdit(
        draft.id,
        effectiveFrom: effectiveFrom ?? DateTime.utc(2026, 7, 1),
        changeNote: 'Dropped burning, added food plots',
      )).version;
      return ((await data.plans.getVersion(v1.id))!, v2);
    }

    test('S02-12 AC12: new entries get the version in effect on their date, '
        'and versionForYear follows today', () async {
      final (v1, v2) = await twoVersions();
      final march = await logOn(DateTime.utc(2026, 3, 1));
      final september = await logOn(DateTime.utc(2026, 9, 1));
      expect(march.planVersionId, v1.id);
      expect(september.planVersionId, v2.id);

      final infos = [
        for (final v in await data.plans.getVersions(property.id)) v.toInfo(),
      ];
      expect(versionForYear(infos, 2026, DateTime(2026, 5, 1))!.id, v1.id);
      expect(versionForYear(infos, 2026, DateTime(2026, 11, 29))!.id, v2.id);
    });

    test('S02-12 AC13: work under v1 and v2 counts toward the carried-over '
        'practice: "50 of 60 acres" (PLN-8)', () async {
      final (_, v2) = await twoVersions();
      final brushKey = (await practicesOf(v2.id)).first.practiceKey;
      final august = await logOn(
        DateTime.utc(2026, 8, 12),
        key: brushKey,
        amount: 30,
      );
      expect(august.planVersionId, v2.id);

      final versions = await data.plans.getVersions(property.id);
      final saved = await data.plans.getSavedPractices(property.id);
      final plans = PropertyPlans(
        versions: [for (final v in versions) v.toInfo()],
        practicesByVersion: {
          for (final v in versions)
            v.id: [
              for (final p in saved)
                if (p.planVersionId == v.id) p.toInfo(),
            ],
        },
      );
      final today = DateTime(2026, 11, 29);
      final dashboard = buildYearDashboard(
        year: 2026,
        today: today,
        plan: plans.forYear(2026, today),
        entries: [
          for (final e in await data.entries.getForYear(property.id, 2026))
            e.toInfo(),
        ],
      );
      final progress = dashboard.progressOf(brushKey)!;
      expect(progress.progressLabel, '50 of 60 acres');
      expect(progress.status, PracticeStatus.inProgress);
      expect(progress.entryCount, 2);
    });

    test('S02-12 AC14: discardEdit soft-deletes the draft, its copies and '
        'links, and the files attached during the edit; the base keeps its '
        'files', () async {
      final v1 = await saveV1();
      final v1Links = await data.planDocuments.linksFor(v1.id);
      final v1Files = await data.planDocuments.documentsFor(v1.id);
      final draft = await data.plans.startEdit(property.id);
      final [pdf, photo] = v1Files;
      await data.plans.addPractice(draft.id, foodPlots());
      // Attached during the edit: a DOCX, and a JPEG replacing the photo.
      final [docx] = await service.attachFiles(draft.id, [
        pickedFile('Amendment.docx'),
      ]);
      final jpeg = await service.replaceFile(
        draft.id,
        photo.id,
        pickedFile('IMG_0002.jpg'),
      );
      await service.removeFile(draft.id, pdf.id);
      expect(store.deleted, isEmpty);

      data.stamps.advance(const Duration(minutes: 3));
      await service.discardEdit(draft.id);

      expect(await data.plans.getVersion(draft.id), isNull);
      expect(
        (await rawRow('plan_versions', draft.id))['deleted_at'],
        isNotNull,
      );
      expect(await data.plans.getEditDraft(property.id), isNull);
      expect(
        await rawRows(
          'planned_practices',
          "plan_version_id = '${draft.id}' AND deleted_at IS NULL",
        ),
        isEmpty,
      );
      expect(
        await rawRows(
          'plan_documents',
          "plan_version_id = '${draft.id}' AND deleted_at IS NULL",
        ),
        isEmpty,
      );
      for (final added in [docx, jpeg]) {
        expect(await data.documents.getById(added.id), isNull);
        expect(store.files.containsKey(added.localPath), isFalse);
      }
      expect(store.deleted.toSet(), {docx.localPath, jpeg.localPath});
      // The base version's documents and files aren't touched.
      expect(await data.planDocuments.linksFor(v1.id), v1Links);
      for (final kept in v1Files) {
        expect(await data.documents.getById(kept.id), isNotNull);
        expect(store.files.containsKey(kept.localPath), isTrue);
      }
      expect(
        (await data.plans.getVersion(v1.id))!.status,
        PlanVersionStatus.active,
      );

      // A new edit starts again from v1, as version 2.
      final again = await data.plans.startEdit(property.id);
      expect(again.id, isNot(draft.id));
      expect(again.versionNumber, 2);
      expect(await fileNames(again.id), ['Plan 2024.PDF', 'IMG_0001.HEIC']);
    });

    test('S02-12 AC14: discardEdit refuses an import draft and a saved '
        'version', () async {
      final importDraft = (await service.openDraft(property.id))!;
      await expectLater(
        service.discardEdit(importDraft.id),
        throwsA(isA<StateError>()),
      );
      await service.discardDraft(importDraft.id);
      final v1 = await saveV1();
      await expectLater(service.discardEdit(v1.id), throwsA(isA<StateError>()));
      expect(
        (await data.plans.getVersion(v1.id))!.status,
        PlanVersionStatus.active,
      );
    });

    test('S02-12 AC15: a v2 from 2027-01-01 saved on 2026-11-29 leaves v1 in '
        'effect through 2026; startEdit copies from v2', () async {
      final (v1, v2) = await twoVersions(effectiveFrom: DateTime.utc(2027));
      expect(v1.effectiveTo, DateTime.utc(2026, 12, 31));
      final infos = [
        for (final v in await data.plans.getVersions(property.id)) v.toInfo(),
      ];
      expect(versionForYear(infos, 2026, DateTime(2026, 11, 29))!.id, v1.id);
      expect(versionInEffectOn(infos, DateTime.utc(2026, 12, 31))!.id, v1.id);
      expect(versionInEffectOn(infos, DateTime.utc(2027))!.id, v2.id);
      // Entries logged today still go to v1.
      expect((await logOn(DateTime.utc(2026, 11, 29))).planVersionId, v1.id);

      final draft = await data.plans.startEdit(property.id);
      expect(draft.basedOnVersionId, v2.id);
      expect(draft.versionNumber, 3);
      expect(
        (await practicesOf(draft.id)).map((p) => p.practiceKey),
        (await practicesOf(v2.id)).map((p) => p.practiceKey),
      );
    });

    test('S02-12 AC16: with work logged, a replaced document needs a date '
        'and a note; v2 links the new file and v1 keeps the old one', () async {
      final v1 = await saveV1();
      final [pdf, photo] = await data.planDocuments.documentsFor(v1.id);
      await logOn(DateTime.utc(2026, 3, 1));
      final draft = await data.plans.startEdit(property.id);
      final docx = await service.replaceFile(
        draft.id,
        pdf.id,
        pickedFile('Plan 2024 revised.docx'),
      );

      await expectLater(
        service.saveEdit(draft.id),
        throwsA(
          isA<PlanEditException>().having((e) => e.messages, 'messages', [
            'Choose the date the new version takes effect',
            'Describe what changed',
          ]),
        ),
      );
      final result = await service.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 7, 1),
        changeNote: 'Revised plan document',
      );
      expect(result.inPlace, isFalse);
      expect(await fileIds(result.version.id), [docx.id, photo.id]);
      expect(await fileIds(v1.id), [pdf.id, photo.id]);
      expect(await data.documents.getById(pdf.id), isNotNull);
      expect(store.files.containsKey(pdf.localPath), isTrue);
      expect(store.deleted, isEmpty);
    });

    test(
      'S02-12 AC16: attaching, replacing, reordering and removing files '
      'in a draft never changes the base version\'s links or their order',
      () async {
        final v1 = await saveV1();
        final v1Links = await data.planDocuments.linksFor(v1.id);
        final [pdf, photo] = await data.planDocuments.documentsFor(v1.id);
        final draft = await data.plans.startEdit(property.id);

        Future<void> expectBaseUnchanged(String step) async {
          expect(
            await data.planDocuments.linksFor(v1.id),
            v1Links,
            reason: step,
          );
          for (final d in [pdf, photo]) {
            expect(await data.documents.getById(d.id), isNotNull, reason: step);
            expect(store.files.containsKey(d.localPath), isTrue, reason: step);
          }
        }

        await service.attachFiles(draft.id, [
          pickedFile('IMG_0002.jpg'),
          pickedFile('Notes.txt'),
        ]);
        await expectBaseUnchanged('attach');
        await service.moveFile(draft.id, photo.id, 1);
        await service.moveFile(draft.id, pdf.id, 4);
        await expectBaseUnchanged('move');
        await service.replaceFile(draft.id, pdf.id, pickedFile('Plan.docx'));
        await expectBaseUnchanged('replace');
        await service.removeFile(draft.id, photo.id);
        await expectBaseUnchanged('remove');
        await service.removeAllFiles(draft.id);
        await expectBaseUnchanged('remove all');
        expect(await fileIds(draft.id), isEmpty);
      },
    );
  });

  group('replaceLinks and reassignEntryVersions', () {
    test('S02-12 AC5: replaceLinks keeps the links of kept files, adds and '
        'removes the others, and refuses a file listed twice', () async {
      final v1 = await saveV1(files: const ['A.pdf', 'B.jpg', 'C.png']);
      final [a, b, c] = await data.planDocuments.linksFor(v1.id);
      final draft = await data.plans.startEdit(property.id);
      final [d] = await service.attachFiles(draft.id, [pickedFile('D.docx')]);

      final removed = await data.planDocuments.replaceLinks(v1.id, [
        c.documentId,
        d.id,
        a.documentId,
      ]);
      expect(removed, [b.documentId]);
      final links = await data.planDocuments.linksFor(v1.id);
      expect(links.map((l) => l.documentId), [
        c.documentId,
        d.id,
        a.documentId,
      ]);
      expect(links.map((l) => l.position), [1, 2, 3]);
      expect(links.first.id, c.id);
      expect(links.last.id, a.id);

      final before = await snapshot();
      await expectLater(
        data.planDocuments.replaceLinks(v1.id, [a.documentId, a.documentId]),
        throwsArgumentError,
      );
      await expectLater(
        data.planDocuments.replaceLinks(v1.id, ['no-such-document']),
        throwsArgumentError,
      );
      expect(await snapshot(), before);
    });

    test('S02-12 AC8: reassignEntryVersions moves only entries whose version '
        'changed, and a second run moves none', () async {
      await saveV1();
      await logOn(DateTime.utc(2025, 12, 31));
      await logOn(DateTime.utc(2026, 1, 1));
      expect(await data.entries.reassignEntryVersions(property.id), 0);
      await data.db.customStatement(
        "UPDATE plan_versions SET effective_from = '2025-01-01'",
      );
      final changes = await data.rawCount('changes');
      data.stamps.advance(const Duration(hours: 1));
      expect(await data.entries.reassignEntryVersions(property.id), 1);
      expect(await data.entries.reassignEntryVersions(property.id), 0);
      // Not stamped and not recorded (AC8, O7).
      for (final e in await data.entries.getForYear(property.id, 2025)) {
        expect(e.updatedAt, e.createdAt);
      }
      expect(await data.rawCount('changes'), changes);
    });
  });
}
