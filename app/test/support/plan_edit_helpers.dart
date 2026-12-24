// Shared setup for widget tests of the Plan screen and the "Edit plan"
// wizard (S02-13): a property with a saved plan and attached files, and
// helpers to open the screen, walk the wizard and save.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import 'test_app.dart';

/// "Prescribed burning": 200 acres, Dec–Mar, once, in the North pasture.
PracticeFields burning() => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Prescribed burning',
  unit: PracticeUnit.acres,
  targetAmount: 200,
  location: 'North pasture',
  catalogKey: 'prescribed_burning',
  window: TimingWindow(12, 3),
);

/// "Spotlight counts": no target, Aug–Oct, 3 times a year.
PracticeFields spotlightCounts() => PracticeFields(
  activity: Activity.census,
  description: 'Spotlight counts',
  unit: PracticeUnit.each,
  catalogKey: 'spotlight_counts',
  window: TimingWindow(8, 10),
  frequency: Frequency.times(3),
);

/// "Feral hog control": 10 head, year-round, ongoing.
PracticeFields hogControl() => PracticeFields(
  activity: Activity.predatorControl,
  description: 'Feral hog control',
  unit: PracticeUnit.head,
  targetAmount: 10,
  frequency: Frequency.ongoing,
);

/// "Water source checks": no target, May–Sep, monthly.
PracticeFields waterChecks() => PracticeFields(
  activity: Activity.supplementalWater,
  description: 'Water source checks',
  unit: PracticeUnit.each,
  window: TimingWindow(5, 9),
  frequency: Frequency.monthly,
);

/// A saved plan and what it was made from.
typedef SavedPlan = ({
  TestApp app,
  Property property,
  PlanVersion version,
  List<PlannedPractice> practices,
});

/// "Home Ranch" (current; owner Jane Doe; 1,250 total and 800 wildlife
/// acres) with version 1 saved from [startYear] to [endYear]: target
/// species "White-tailed deer, Bobwhite quail", prepared by "Hill Country
/// Wildlife Services", [files] attached in order (names ending in an image
/// extension are page photos), and [practices] (default: burning and
/// spotlight counts). The chosen activities are the practices' activities
/// plus [extraActivities].
Future<SavedPlan> appWithSavedPlan({
  List<String> files = const ['Plan 2024.PDF'],
  List<PracticeFields>? practices,
  List<Activity> extraActivities = const [],
  int startYear = 2026,
  int? endYear,
  bool preparedByOwner = false,
  DateTime? now,
}) async {
  final app = TestApp(now: now);
  // The owner is a row of its own since S03-29.
  final property = await app.propertyService.save(
    fields: const PropertyFields(
      name: 'Home Ranch',
      totalAcres: 1250,
      wildlifeAcres: 800,
    ),
    owners: const [OwnerFields(name: 'Jane Doe')],
  );
  await app.setLastProperty(property.id);
  final fields = practices ?? [burning(), spotlightCounts()];
  final draft = await app.plans.getOrCreateDraft(property.id);
  final chosen = {for (final p in fields) p.activity, ...extraActivities};
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      startYear: Value(startYear),
      endYear: Value(endYear),
      targetSpecies: const Value(['White-tailed deer', 'Bobwhite quail']),
      preparer: Value(
        preparedByOwner ? null : 'Hill Country Wildlife Services',
      ),
      preparedByOwner: Value(preparedByOwner),
      activities: Value([
        for (final activity in Activity.values)
          if (chosen.contains(activity)) activity,
      ]),
    ),
  );
  if (files.isNotEmpty) {
    await app.importService.attachFiles(draft.id, [
      for (final name in files) pickedFile(name),
    ]);
  }
  final added = <PlannedPractice>[];
  for (final practice in fields) {
    added.add(await app.plans.addPractice(draft.id, practice));
  }
  final version = await app.plans.activateDraft(draft.id);
  return (
    app: app,
    property: property,
    version: version,
    practices: await app.plans.getPractices(version.id),
  );
}

/// Saves v2 of [plan] from [effectiveFrom] with [note], through the
/// repository: an entry is logged under v1 first, so the edit is saved as
/// a new version.
Future<PlanVersion> saveSecondVersion(
  SavedPlan plan, {
  required DateTime effectiveFrom,
  String note = 'Dropped burning',
}) async {
  final app = plan.app;
  await app.logWork(
    propertyId: plan.property.id,
    practice: plan.practices.first,
    date: DateTime.utc(2026, 3, 10),
    amount: 20,
  );
  final draft = await app.plans.startEdit(plan.property.id);
  final result = await app.plans.saveEdit(
    draft.id,
    effectiveFrom: effectiveFrom,
    changeNote: note,
  );
  return result.version;
}

/// A 540 x 2400 screen, so whole screens and lists are built.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Pumps the app on a tall screen, at Home.
Future<void> pumpTall(TestApp app, WidgetTester tester) async {
  useTallScreen(tester);
  await app.pump(tester);
}

/// Opens "Plan" from Home's overflow menu (S02-13 AC1).
Future<void> openPlanScreen(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('View plan'));
  await tester.pumpAndSettle();
}

/// Opens the "Edit plan" wizard from Home, through the Plan screen.
Future<void> openEditWizard(WidgetTester tester) async {
  await openPlanScreen(tester);
  await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
}

/// The step heading on screen, e.g. "Step 1 of 5: Plan document".
Finder stepTitle(String heading) => find.text(heading);

/// Taps the step's way forward: "Next", which isn't the main button while an
/// added scan or photo is unread, or "Continue without a document" on an
/// empty step 1.
Future<void> nextStep(WidgetTester tester) async {
  final next = find.text('Next');
  if (next.evaluate().isNotEmpty) {
    await tapVisible(tester, next);
  } else {
    await tapVisible(tester, find.text('Continue without a document'));
  }
}

/// Goes forward from the current step to Review.
Future<void> toReview(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    if (find.text('Step 5 of 5: Review').evaluate().isNotEmpty) return;
    await nextStep(tester);
  }
  expect(find.text('Step 5 of 5: Review'), findsOneWidget);
}

/// Taps "Save changes" on Review.
Future<void> saveChanges(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save changes'));

/// Goes to Review and taps "Save changes".
Future<void> reviewAndSave(WidgetTester tester) async {
  await toReview(tester);
  await saveChanges(tester);
}

/// The check box of [activity] on the Activities step.
Finder activityBox(Activity activity) =>
    find.widgetWithText(CheckboxListTile, activity.label);

/// The Plan screen's card for [activity].
Finder planActivity(Activity activity) =>
    find.byKey(ValueKey('plan-activity-${activity.name}'));

/// The text of the Plan screen's "Plan document" row.
Finder planDocumentValue(String label) => find.descendant(
  of: find.ancestor(of: find.text('Plan document'), matching: find.byType(Row)),
  matching: find.text(label),
);

/// The saved, not deleted, versions of [propertyId].
Future<List<PlanVersion>> savedVersions(TestApp app, String propertyId) =>
    app.plans.getVersions(propertyId);

/// The names of the files [versionId] links, in order.
Future<List<String>> fileNamesOf(TestApp app, String versionId) async => [
  for (final document in await app.planDocuments.documentsFor(versionId))
    document.fileName,
];
