// QA round 10a, S03-30 AC1 probes through the repository and the service
// (`PlanImportService.isEditUnchanged`): every field changed and changed
// back by hand, the practices' order, a practice's years as a set, a
// replaced file, and a draft whose base is gone.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart' show pickedFile;

/// "Prescribed burning" as the helpers make it, with [change] applied.
PracticeFields burningWith({
  Activity activity = Activity.habitatControl,
  String description = 'Prescribed burning',
  PracticeUnit unit = PracticeUnit.acres,
  double? targetAmount = 200,
  String? location = 'North pasture',
  String? catalogKey = 'prescribed_burning',
  List<int> years = const [],
  TimingWindow? window,
  Frequency frequency = Frequency.once,
}) => PracticeFields(
  activity: activity,
  description: description,
  unit: unit,
  targetAmount: targetAmount,
  location: location,
  catalogKey: catalogKey,
  years: years,
  window: window ?? TimingWindow(12, 3),
  frequency: frequency,
);

void main() {
  late SavedPlan plan;
  late PlanVersion draft;

  Future<bool> unchanged() => plan.app.importService.isEditUnchanged(draft.id);

  Future<PlannedPractice> draftPractice(String description) async =>
      (await plan.app.plans.getPractices(draft.id))
          .firstWhere((p) => p.description == description);

  Future<void> setSortOrder(String practiceId, int order) =>
      (plan.app.db.update(plan.app.db.plannedPractices)
            ..where((p) => p.id.equals(practiceId)))
          .write(PlannedPracticesCompanion(sortOrder: Value(order)));

  group('QA S03-30 AC1 (round 10a)', () {
    setUp(() async {
      plan = await appWithSavedPlan(
        files: ['Plan 2024.PDF', 'IMG_1.jpg'],
        endYear: 2030,
        extraActivities: [Activity.supplementalWater],
      );
      draft = await plan.app.plans.startEdit(plan.property.id);
    });
    tearDown(() => plan.app.db.close());

    test('QA S03-30 AC1: each plan field changed is a change, and changed '
        'back by hand is none; all of them at once and back too', () async {
      final base = plan.version;
      final changes = <String, (PlanVersionsCompanion, PlanVersionsCompanion)>{
        'start year': (
          const PlanVersionsCompanion(startYear: Value(2027)),
          PlanVersionsCompanion(startYear: Value(base.startYear)),
        ),
        'end year': (
          const PlanVersionsCompanion(endYear: Value(2031)),
          PlanVersionsCompanion(endYear: Value(base.endYear)),
        ),
        'Ongoing': (
          const PlanVersionsCompanion(endYear: Value(null)),
          PlanVersionsCompanion(endYear: Value(base.endYear)),
        ),
        'species name': (
          const PlanVersionsCompanion(
            targetSpecies: Value(['White-tailed deer', 'Northern bobwhite']),
          ),
          PlanVersionsCompanion(targetSpecies: Value(base.targetSpecies)),
        ),
        'species order': (
          PlanVersionsCompanion(
            targetSpecies: Value(base.targetSpecies.reversed.toList()),
          ),
          PlanVersionsCompanion(targetSpecies: Value(base.targetSpecies)),
        ),
        'species removed': (
          const PlanVersionsCompanion(targetSpecies: Value([])),
          PlanVersionsCompanion(targetSpecies: Value(base.targetSpecies)),
        ),
        'preparer': (
          const PlanVersionsCompanion(preparer: Value('Someone else')),
          PlanVersionsCompanion(preparer: Value(base.preparer)),
        ),
        'I prepared this plan myself': (
          const PlanVersionsCompanion(
            preparer: Value(null),
            preparedByOwner: Value(true),
          ),
          PlanVersionsCompanion(
            preparer: Value(base.preparer),
            preparedByOwner: Value(base.preparedByOwner),
          ),
        ),
        'activities': (
          const PlanVersionsCompanion(
            activities: Value([Activity.habitatControl, Activity.census]),
          ),
          PlanVersionsCompanion(activities: Value(base.activities)),
        ),
      };
      for (final MapEntry(key: name, value: (change, undo))
          in changes.entries) {
        await plan.app.plans.updateDraft(draft.id, change);
        expect(await unchanged(), isFalse, reason: name);
        await plan.app.plans.updateDraft(draft.id, undo);
        expect(await unchanged(), isTrue, reason: '$name, back');
      }
      // Everything at once, then back in the opposite order.
      for (final (change, _) in changes.values) {
        await plan.app.plans.updateDraft(draft.id, change);
      }
      expect(await unchanged(), isFalse);
      for (final (_, undo) in changes.values.toList().reversed) {
        await plan.app.plans.updateDraft(draft.id, undo);
      }
      expect(await unchanged(), isTrue);
    });

    test('QA S03-30 AC1: the activities in another stored order are no '
        'change (a set)', () async {
      await plan.app.plans.updateDraft(
        draft.id,
        PlanVersionsCompanion(
          activities: Value(plan.version.activities.reversed.toList()),
        ),
      );
      expect(await unchanged(), isTrue);
    });

    test('QA S03-30 AC1: each practice field changed is a change, and '
        'changed back by hand is none', () async {
      final practice = await draftPractice('Prescribed burning');
      final changes = <String, PracticeFields>{
        'activity': burningWith(activity: Activity.census),
        'catalog entry': burningWith(catalogKey: 'brush_management'),
        'custom (no catalog entry)': burningWith(catalogKey: null),
        'description': burningWith(description: 'Prescribed burn'),
        'target': burningWith(targetAmount: 210),
        'no target': burningWith(targetAmount: null),
        'target 200.5': burningWith(targetAmount: 200.5),
        'unit': burningWith(unit: PracticeUnit.each),
        'location': burningWith(location: 'South pasture'),
        'no location': burningWith(location: null),
        'years': burningWith(years: [2026]),
        'window start': burningWith(window: TimingWindow(11, 3)),
        'window end': burningWith(window: TimingWindow(12, 2)),
        'year-round': burningWith(window: TimingWindow.yearRound),
        'frequency kind': burningWith(frequency: Frequency.monthly),
        'frequency count': burningWith(frequency: Frequency.times(2)),
      };
      for (final MapEntry(key: name, value: fields) in changes.entries) {
        await plan.app.plans.updatePractice(practice.id, fields);
        expect(await unchanged(), isFalse, reason: name);
        await plan.app.plans.updatePractice(practice.id, burningWith());
        expect(await unchanged(), isTrue, reason: '$name, back');
      }
      // Times 2, then 3, then once again: the count goes with the kind.
      await plan.app.plans.updatePractice(
        practice.id,
        burningWith(frequency: Frequency.times(2)),
      );
      await plan.app.plans.updatePractice(
        practice.id,
        burningWith(frequency: Frequency.times(3)),
      );
      await plan.app.plans.updatePractice(practice.id, burningWith());
      expect(await unchanged(), isTrue);
    });

    test('QA S03-30 AC1: a practice\'s years compare as a set', () async {
      // A base whose practice has years [2027, 2026, 2028].
      await plan.app.db.close();
      plan = await appWithSavedPlan(
        practices: [
          burningWith(years: [2027, 2026, 2028]),
          spotlightCounts(),
        ],
        endYear: 2030,
      );
      draft = await plan.app.plans.startEdit(plan.property.id);
      final practice = await draftPractice('Prescribed burning');
      expect(await unchanged(), isTrue);
      await plan.app.plans.updatePractice(
        practice.id,
        burningWith(years: [2026, 2027, 2028]),
      );
      expect(await unchanged(), isTrue, reason: 'same set, other order');
      await plan.app.plans.updatePractice(
        practice.id,
        burningWith(years: [2026, 2027]),
      );
      expect(await unchanged(), isFalse, reason: 'one year fewer');
      await plan.app.plans.updatePractice(practice.id, burningWith());
      expect(await unchanged(), isFalse, reason: 'every plan year');
      await plan.app.plans.updatePractice(
        practice.id,
        burningWith(years: [2028, 2026, 2027]),
      );
      expect(await unchanged(), isTrue);
    });

    test(
      'QA S03-30 AC1: the practices\' order: swapping two is a change, '
      'swapping back is none; a practice added and deleted again is none',
      () async {
        final burning = await draftPractice('Prescribed burning');
        final counts = await draftPractice('Spotlight counts');
        final (a, b) = (burning.sortOrder, counts.sortOrder);
        expect(a, isNot(b));
        await setSortOrder(burning.id, b);
        await setSortOrder(counts.id, a);
        expect(await unchanged(), isFalse);
        await setSortOrder(burning.id, a);
        await setSortOrder(counts.id, b);
        expect(await unchanged(), isTrue);

        final added = await plan.app.plans.addPractice(draft.id, waterChecks());
        expect(await unchanged(), isFalse);
        await plan.app.plans.deletePractice(added.id);
        expect(await unchanged(), isTrue);
      },
    );

    test(
      'QA S03-30 AC1: a file replaced by the same file again (a new '
      'document) is a change; removed and attached again is a change',
      () async {
        final service = plan.app.importService;
        final links = await plan.app.planDocuments.linksFor(draft.id);
        await service.replaceFile(
          draft.id,
          links.first.documentId,
          pickedFile('Plan 2024.PDF'),
        );
        expect(await unchanged(), isFalse);

        await service.discardEdit(draft.id);
        draft = await plan.app.plans.startEdit(plan.property.id);
        expect(await unchanged(), isTrue);
        final second = (await plan.app.planDocuments.linksFor(draft.id)).last;
        await service.removeFile(draft.id, second.documentId);
        await service.attachFiles(draft.id, [pickedFile('IMG_1.jpg')]);
        expect(await unchanged(), isFalse);
      },
    );

    test('QA S03-30 AC1: a draft whose base was deleted is not "unchanged" '
        '(no dialog; it closes with the card)', () async {
      expect(await unchanged(), isTrue);
      await (plan.app.db.update(plan.app.db.planVersions)
            ..where((v) => v.id.equals(plan.version.id)))
          .write(PlanVersionsCompanion(deletedAt: Value(DateTime.utc(2026))));
      expect(await unchanged(), isFalse);
    });

    test('QA S03-30 AC1: a first-import draft (no base) and an unknown id '
        'are not "unchanged"', () async {
      final other = await plan.app.addProperty('Other Ranch');
      final first = await plan.app.plans.getOrCreateDraft(other.id);
      expect(first.basedOnVersionId, isNull);
      expect(await plan.app.importService.isEditUnchanged(first.id), isFalse);
      expect(await plan.app.importService.isEditUnchanged('nope'), isFalse);
    });
  });
}
