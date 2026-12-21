// QA widget tests for S01-9 (guided import part 2): duplicate and very long
// practices, removing activities that have practices, exactly 3 or 0
// activities at Review, one-year and broken plans, system back from the
// editor, a saved plan blocking a second import (AC17), and the D01-1
// re-check with a broken bundled catalog.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/test_app.dart';

/// A 540 x 1200 screen, so dropdown menus and the catalog list are built
/// in full.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// "Home Ranch" with a draft saved at [step], with [activities] ticked.
Future<(TestApp, Property, PlanVersion)> appWithDraft({
  int step = 4,
  List<Activity> activities = const [Activity.habitatControl, Activity.census],
  PlanVersionsCompanion changes = const PlanVersionsCompanion(),
}) async {
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  final saved = await app.plans.updateDraft(
    draft.id,
    changes.copyWith(
      startYear: changes.startYear.present
          ? changes.startYear
          : const Value(2026),
      activities: Value(activities),
      importStep: Value(step),
    ),
  );
  return (app, property, saved);
}

/// A practice under [activity] named [description].
PracticeFields practice(
  Activity activity, {
  String? description,
  String? location,
  double? target,
}) => PracticeFields(
  activity: activity,
  description: description ?? activity.label,
  unit: PracticeUnit.each,
  location: location,
  targetAmount: target,
);

/// A draft at [step] with one practice under each of [activities].
Future<(TestApp, Property, PlanVersion)> appWithPractices({
  int step = 5,
  required List<Activity> activities,
  PlanVersionsCompanion changes = const PlanVersionsCompanion(),
}) async {
  final (app, property, draft) = await appWithDraft(
    step: step,
    activities: activities,
    changes: changes,
  );
  for (final activity in activities) {
    await app.plans.addPractice(draft.id, practice(activity));
  }
  return (app, property, draft);
}

Future<void> openWizard(TestApp app, WidgetTester tester) async {
  useTallScreen(tester);
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
}

Finder section(Activity activity) =>
    find.byKey(ValueKey('practices-${activity.name}'));

Finder inSection(Activity activity, Finder finder) =>
    find.descendant(of: section(activity), matching: finder);

Finder review(String key) => find.byKey(ValueKey('review-$key'));

Finder inReview(String key, Finder finder) =>
    find.descendant(of: review(key), matching: finder);

Finder dropdown<T>(String label) =>
    find.widgetWithText(DropdownButtonFormField<T>, label);

Future<void> choose<T>(WidgetTester tester, String label, String item) async {
  await tapVisible(tester, dropdown<T>(label));
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> saveEditor(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Future<void> savePlan(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save plan'));

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> editSection(WidgetTester tester, String key) =>
    tapVisible(tester, inReview(key, find.text('Edit')));

Finder checkbox(Activity activity) =>
    find.widgetWithText(CheckboxListTile, activity.label);

void main() {
  group('step 4 practices', () {
    testWidgets(
      'QA S01-9 AC1 AC2: with all 7 ticked there are 7 sections in enum order, each catalog listing only its activity',
      (tester) async {
        final (app, _, _) = await appWithDraft(activities: Activity.values);
        await openWizard(app, tester);

        final tops = [
          for (final activity in Activity.values)
            tester.getTopLeft(section(activity)).dy,
        ];
        expect(tops, [...tops]..sort());

        final catalog = diskCatalog();
        for (final activity in Activity.values) {
          await tapVisible(
            tester,
            inSection(activity, find.text('Add from catalog')),
          );
          final titles = tester
              .widgetList<ListTile>(find.byType(ListTile))
              .map((tile) => (tile.title! as Text).data)
              .toList();
          expect(titles, [
            for (final entry in catalog.forActivity(activity)) entry.name,
          ], reason: activity.name);
          await systemBack(tester);
          expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'QA S01-9 AC10: two custom practices with the same description are both listed and reviewed, each with its own key',
      (tester) async {
        final (app, _, draft) = await appWithDraft(
          activities: [Activity.census],
        );
        await openWizard(app, tester);

        for (var i = 0; i < 2; i++) {
          await tapVisible(
            tester,
            inSection(Activity.census, find.text('Add custom practice')),
          );
          await tester.enterText(field('Description'), 'Spotlight counts');
          await choose<PracticeUnit>(tester, 'Unit', 'each');
          await saveEditor(tester);
        }

        expect(
          inSection(Activity.census, find.text('Spotlight counts')),
          findsNWidgets(2),
        );
        final saved = await app.plans.getPractices(draft.id);
        expect(saved, hasLength(2));
        expect(saved.first.practiceKey, isNot(saved.last.practiceKey));

        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(
          inReview('practices', find.text('Spotlight counts')),
          findsNWidgets(2),
        );
      },
    );

    testWidgets(
      'QA S01-9 AC6: a 200-character description, a target of 0.01 and of "1,250.5", and 2 or 99 times a year save',
      (tester) async {
        final (app, _, draft) = await appWithDraft(
          activities: [Activity.census],
        );
        await openWizard(app, tester);

        Future<PlannedPractice> addCustom({
          required String description,
          String target = '',
          String? times,
        }) async {
          await tapVisible(
            tester,
            inSection(Activity.census, find.text('Add custom practice')),
          );
          await tester.enterText(field('Description'), description);
          await tester.enterText(field('Target amount'), target);
          await choose<PracticeUnit>(tester, 'Unit', 'head');
          if (times != null) {
            await choose<FrequencyKind>(
              tester,
              'Frequency',
              'Set number of times',
            );
            await tester.enterText(field('Times a year'), times);
          }
          await saveEditor(tester);
          expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
          return (await app.plans.getPractices(draft.id)).last;
        }

        final long = 'd' * 200;
        expect((await addCustom(description: '  $long  ')).description, long);
        expect(
          (await addCustom(description: 'Small', target: '0.01')).targetAmount,
          0.01,
        );
        expect(
          (await addCustom(
            description: 'Commas',
            target: '1,250.5',
          )).targetAmount,
          1250.5,
        );
        expect(find.textContaining('1,250.5 head'), findsOneWidget);
        expect(
          (await addCustom(description: 'Twice', times: '2')).frequency,
          Frequency.times(2),
        );
        expect(
          (await addCustom(description: 'Often', times: '99')).frequency,
          Frequency.times(99),
        );
        expect(find.textContaining('99 times a year'), findsOneWidget);

        await tapVisible(
          tester,
          inSection(Activity.census, find.text('Add custom practice')),
        );
        await tester.enterText(field('Description'), 'Too precise');
        await choose<PracticeUnit>(tester, 'Unit', 'head');
        await tester.enterText(field('Target amount'), '12.345');
        await saveEditor(tester);
        expect(find.text('Use at most 2 decimal places'), findsOneWidget);
        expect(await app.plans.getPractices(draft.id), hasLength(5));
      },
    );

    testWidgets(
      'QA S01-9 AC8 AC13: a 200-character description and a long location wrap in step 4 and Review without overflow',
      (tester) async {
        final (app, _, draft) = await appWithDraft(
          activities: [Activity.census],
        );
        final description = 'Spotlight counts along the ${'creek road ' * 17}'
            .substring(0, 200);
        final location = 'From the north gate ${'past the windmill ' * 12}';
        // S03-21 AC4: a location over 200 characters is refused by the
        // repository, so it is stored below its checks, as older data may be.
        await app.seedPractice(
          draft.id,
          practice(
            Activity.census,
            description: description,
            location: location.trim(),
          ),
        );
        await openWizard(app, tester);

        expect(
          inSection(Activity.census, find.text(description)),
          findsOneWidget,
        );
        expect(find.textContaining(location.trim()), findsOneWidget);
        await next(tester);
        expect(inReview('practices', find.text(description)), findsOneWidget);
        expect(
          inReview('practices', find.text(location.trim())),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S01-9 AC9: editing a catalog practice keeps its key and catalog key and saves the new unit, window and frequency',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openWizard(app, tester);
        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );
        await tapVisible(tester, find.text('Prescribed burning'));
        await saveEditor(tester);
        final added = (await app.plans.getPractices(draft.id)).single;

        await tapVisible(tester, find.text('Prescribed burning'));
        await choose<PracticeUnit>(tester, 'Unit', 'miles');
        await choose<int>(tester, 'Window starts', 'Nov');
        await choose<int>(tester, 'Window ends', 'Jan');
        await choose<FrequencyKind>(tester, 'Frequency', 'Monthly');
        await tester.enterText(field('Target amount'), '3.5');
        await saveEditor(tester);

        final updated = (await app.plans.getPractices(draft.id)).single;
        expect(updated.id, added.id);
        expect(updated.practiceKey, added.practiceKey);
        expect(updated.catalogKey, 'prescribed_burning');
        expect(updated.sortOrder, added.sortOrder);
        expect(updated.unit, PracticeUnit.miles);
        expect(updated.window, TimingWindow(11, 1));
        expect(updated.frequency, Frequency.monthly);
        expect(updated.targetAmount, 3.5);
        expect(
          inSection(
            Activity.habitatControl,
            // S08-8 P1 (2026-12-21): the target reads "a year".
            find.text('3.5 miles a year · Nov–Jan · Monthly'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA S01-9 AC3 AC4: system back from the editor saves nothing; after a catalog pick it returns to step 4, not the catalog',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openWizard(app, tester);

        await tapVisible(
          tester,
          inSection(Activity.census, find.text('Add custom practice')),
        );
        await tester.enterText(field('Description'), 'Unsaved');
        await systemBack(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);

        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );
        await tapVisible(tester, find.text('Brush management'));
        expect(appBarText('Add practice'), findsOneWidget);
        await systemBack(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(appBarText('Add from catalog'), findsNothing);

        expect(await app.plans.getPractices(draft.id), isEmpty);
        // System back on step 4 itself goes to step 3, still in the wizard.
        await systemBack(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-9 AC11: three activities without practices are joined with ", " and " and "',
      (tester) async {
        final (app, _, draft) = await appWithDraft(
          activities: [
            Activity.habitatControl,
            Activity.erosionControl,
            Activity.supplementalFood,
            Activity.census,
          ],
        );
        await app.plans.addPractice(
          draft.id,
          practice(Activity.erosionControl),
        );
        await openWizard(app, tester);

        // S02-19 AC11: the names join the same way in the advice, which
        // shows at once; Next goes on to Review.
        const text =
            'Habitat control, Supplemental food and Census counts have no '
            "practices yet, so they can't count toward 3-of-7. Add practices, "
            'or go back and untick them.';
        expect(find.text(text), findsOneWidget);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.text(text), findsOneWidget);
      },
    );
  });

  group('removing activities that have practices', () {
    testWidgets(
      'QA S01-9 AC12 AC15: removing an activity from Review\'s Edit leaves it out of step 4, Review and the saved plan',
      (tester) async {
        final (app, property, draft) = await appWithPractices(
          activities: [
            Activity.habitatControl,
            Activity.supplementalWater,
            Activity.census,
          ],
        );
        await app.plans.addPractice(
          draft.id,
          practice(Activity.supplementalWater, description: 'Second trough'),
        );
        await openWizard(app, tester);

        await editSection(tester, 'activities');
        await tapVisible(tester, checkbox(Activity.supplementalWater));
        expect(
          find.text('Remove 2 practices under Supplemental water?'),
          findsOneWidget,
        );
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        await next(tester);
        expect(section(Activity.supplementalWater), findsNothing);
        await next(tester);

        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(
          inReview('activities', find.text('Supplemental water')),
          findsNothing,
        );
        expect(inReview('practices', find.text('Second trough')), findsNothing);
        // Two activities left: the error banner.
        expect(find.textContaining('covers 2 of the 7'), findsOneWidget);

        await savePlan(tester);
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final saved = (await app.plans.getVersions(property.id)).single;
        expect(saved.activities, [Activity.habitatControl, Activity.census]);
        final practices = await app.plans.getPractices(saved.id);
        expect(practices.map((p) => p.activity), [
          Activity.habitatControl,
          Activity.census,
        ]);
      },
    );

    testWidgets(
      'QA S01-9 AC12: Remove is saved at once, so closing step 3 without Next keeps the practices deleted',
      (tester) async {
        final (app, property, draft) = await appWithPractices(
          step: 4,
          activities: [Activity.habitatControl, Activity.census],
        );
        await openWizard(app, tester);
        await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));

        await tapVisible(tester, checkbox(Activity.habitatControl));
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byTooltip('Close'));

        final after = (await app.draftOf(property.id))!;
        expect(after.activities, [Activity.census]);
        expect(after.importStep, 4);
        expect(
          (await app.plans.getPractices(draft.id)).map((p) => p.activity),
          [Activity.census],
        );
        await tapVisible(tester, find.text('Continue'));
        expect(section(Activity.habitatControl), findsNothing);
        expect(section(Activity.census), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-9 D01-4: after removing the last activity, the wizard resumes at step 3 with nothing ticked, and Next then goes on (S02-19 AC10)',
      (tester) async {
        final (app, property, _) = await appWithPractices(
          step: 4,
          activities: [Activity.census],
        );
        await openWizard(app, tester);
        await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
        await tapVisible(tester, checkbox(Activity.census));
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byTooltip('Close'));

        // Resume. Before the fix the saved step stayed 4 and Next went on
        // to Review; now it is 3, with nothing ticked.
        expect(find.text('Step 3 of 5'), findsOneWidget);
        await tapVisible(tester, find.text('Continue'));
        if (find.text('Step 4 of 5: Practices').evaluate().isNotEmpty) {
          await next(tester);
        }
        expect(find.text('Step 5 of 5: Review'), findsNothing);
        expect((await app.draftOf(property.id))!.importStep, lessThan(5));

        // Round 4 re-check: step 3 opens with nothing ticked. Since S02-19
        // AC10 (NFR-15) its Next no longer refuses: it saves step 4.
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        for (final activity in Activity.values) {
          expect(
            tester.widget<CheckboxListTile>(checkbox(activity)).value,
            isFalse,
            reason: activity.name,
          );
        }
        await next(tester);
        expect(
          find.text('Tick at least one activity to continue.'),
          findsNothing,
        );
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final saved = (await app.draftOf(property.id))!;
        expect(saved.importStep, 4);
        expect(saved.activities, isEmpty);
      },
    );

    testWidgets(
      'QA S01-9 D01-4: removing the only activity from Review\'s Edit also resumes at step 3, and ticking one again leads back through step 4',
      (tester) async {
        final (app, property, draft) = await appWithPractices(
          activities: [Activity.census],
        );
        await openWizard(app, tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        await editSection(tester, 'activities');
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        await tapVisible(tester, checkbox(Activity.census));
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect((await app.draftOf(property.id))!.importStep, 3);
        await tapVisible(tester, find.byTooltip('Close'));

        expect(find.text('Plan import in progress'), findsOneWidget);
        expect(find.text('Step 3 of 5'), findsOneWidget);
        await tapVisible(tester, find.text('Continue'));
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect(await app.plans.getPractices(draft.id), isEmpty);

        // Tick another activity: Next goes to step 4, which advises adding
        // a practice (S02-19 AC11) and lets Next go on to Review.
        await tapVisible(tester, checkbox(Activity.habitatControl));
        await next(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        const advice =
            "Habitat control has no practice yet, so it can't count toward "
            '3-of-7. Add one, or go back and untick it.';
        expect(find.text(advice), findsOneWidget);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.text(advice), findsOneWidget);
        expect((await app.draftOf(property.id))!.importStep, 5);
      },
    );

    test('QA S01-9 D01-4: removing the last activity at saved step 2 or 3 leaves the saved step as it was', () async {
      final (app, property, draft) = await appWithPractices(
        step: 3,
        activities: [Activity.census],
      );
      await app.importService.removeActivity(draft.id, Activity.census);
      var saved = (await app.draftOf(property.id))!;
      expect(saved.importStep, 3);
      expect(saved.activities, isEmpty);

      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          importStep: Value(2),
          activities: Value([Activity.habitatControl]),
        ),
      );
      await app.importService.removeActivity(draft.id, Activity.habitatControl);
      saved = (await app.draftOf(property.id))!;
      expect(saved.importStep, 2);
      expect(saved.activities, isEmpty);
    });
  });

  group('review and save', () {
    testWidgets(
      'QA S01-9 AC14 AC16: exactly 3 activities show the caution banner at Review and save as version 1',
      (tester) async {
        final (app, property, _) = await appWithPractices(
          activities: [
            Activity.predatorControl,
            Activity.supplementalShelter,
            Activity.census,
          ],
        );
        await openWizard(app, tester);

        expect(find.byIcon(Icons.info), findsOneWidget);
        expect(
          find.text(
            'This plan covers 3 of the 7 activities. If any one of them is '
            'missed in a year, the property drops below the minimum of 3.',
          ),
          findsOneWidget,
        );
        await savePlan(tester);

        expect(find.text('Plan saved as version 1'), findsOneWidget);
        // S01-10's dashboard replaced the interim "Wildlife management plan"
        // card that this test first checked for.
        expect(find.textContaining('Activities met in'), findsOneWidget);
        // QA round 4: the interim card also showed "Version 1 · 2026
        // onward"; check the saved version and the year directly, and that
        // Home repeats the 3-activity caution (S01-10 AC4).
        expect(find.text('Activities met in 2026'), findsOneWidget);
        expect(
          find.textContaining('This plan covers 3 of the 7'),
          findsOneWidget,
        );
        final saved = (await app.plans.getVersions(property.id)).single;
        expect(saved.activities, hasLength(3));
        expect(saved.versionNumber, 1);
        expect(saved.status, PlanVersionStatus.active);
        expect(saved.startYear, 2026);
        expect(saved.endYear, isNull);
      },
    );

    testWidgets(
      'QA S01-9 AC13 AC16: a one-year plan shows "2026" and is saved in effect from Jan 1, 2026',
      (tester) async {
        final (app, property, _) = await appWithPractices(
          activities: [Activity.census],
          changes: const PlanVersionsCompanion(
            startYear: Value(2026),
            endYear: Value(2026),
          ),
        );
        await openWizard(app, tester);

        expect(inReview('property', find.text('2026')), findsOneWidget);
        expect(find.textContaining('covers 1 of the 7'), findsOneWidget);
        await savePlan(tester);

        final saved = (await app.plans.getVersions(property.id)).single;
        expect(saved.effectiveFrom, DateTime.utc(2026));
        expect(saved.toInfo().appliesInYear(2026), isTrue);
        expect(saved.toInfo().appliesInYear(2027), isFalse);
        // Home now shows S01-10's dashboard for the saved plan (it replaced
        // the interim "Version 1 · 2026" card).
        expect(find.textContaining('Activities met in'), findsOneWidget);
        // QA round 4: the one-year plan is in effect for 2026 on Home.
        expect(find.text('Activities met in 2026'), findsOneWidget);
        expect(saved.versionNumber, 1);
        expect(saved.endYear, 2026);
      },
    );

    testWidgets(
      'QA S01-9 AC16 (S02-19 AC12): Save plan explains an end year before its start year and saves nothing',
      (tester) async {
        // S02-19 AC12: a draft with no activities is saved now, so only the
        // end year case is left here (the save is in
        // test/features/plan/rules_advise_test.dart and QA's
        // rules_advise_qa_test.dart).
        final (app, property, draft) = await appWithDraft(step: 5);
        await app.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            endYear: Value(2025),
            activities: Value([Activity.census]),
          ),
        );
        await app.plans.addPractice(draft.id, practice(Activity.census));
        await openWizard(app, tester);
        await savePlan(tester);
        expect(
          find.text("The plan's end year can't be before its start year."),
          findsOneWidget,
        );
        expect(await app.plans.getVersions(property.id), isEmpty);
        expect(await app.draftOf(property.id), isNotNull);
      },
    );

    testWidgets('QA S01-9 AC16: tapping Save plan twice saves one version', (
      tester,
    ) async {
      final (app, property, _) = await appWithPractices(
        activities: [Activity.census],
      );
      await openWizard(app, tester);

      final button = find.widgetWithText(FilledButton, 'Save plan');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Plan saved as version 1'), findsOneWidget);
      expect(await app.plans.getVersions(property.id), hasLength(1));
      expect(tester.takeException(), isNull);
    });
  });

  group('AC17: a saved plan blocks a second import', () {
    testWidgets(
      'QA S01-9 AC17: deep links to the catalog and the practice editor of a saved plan also go Home',
      (tester) async {
        final (app, property, draft) = await appWithPractices(
          activities: [Activity.census],
        );
        final practiceId = (await app.plans.getPractices(draft.id)).single.id;
        await app.importService.savePlan(draft.id);
        useTallScreen(tester);
        await app.pump(tester);
        // Home shows S01-10's dashboard for the saved plan.
        expect(find.textContaining('Activities met in'), findsOneWidget);
        expect(find.text('Activities met in 2026'), findsOneWidget);
        expect(find.text('No plan yet'), findsNothing);
        expect(find.text('Continue'), findsNothing);

        final router = GoRouter.of(tester.element(find.byType(NavigationBar)));
        for (final location in [
          AppRoutes.importPlan(property.id),
          AppRoutes.importCatalog(property.id, Activity.census),
          AppRoutes.newPractice(property.id, Activity.census),
          AppRoutes.editPractice(property.id, practiceId),
        ]) {
          router.go(location);
          await tester.pumpAndSettle();
          expect(appBarText('Home Ranch'), findsOneWidget, reason: location);
          expect(appBarText('Add from catalog'), findsNothing);
          expect(appBarText('Add practice'), findsNothing);
          expect(appBarText('Edit practice'), findsNothing);
          expect(appBarText('Import plan'), findsNothing);
        }
        expect(await app.draftOf(property.id), isNull);
        expect(await app.plans.getPractices(draft.id), hasLength(1));
      },
    );

    testWidgets(
      'QA S01-9 AC17: another property without a plan can still import while the first has a saved plan',
      (tester) async {
        final (app, property, draft) = await appWithPractices(
          activities: [Activity.census],
        );
        await app.importService.savePlan(draft.id);
        final other = await app.addProperty('Other Ranch');
        await app.setLastProperty(other.id);
        useTallScreen(tester);
        await app.pump(tester);

        expect(appBarText('Other Ranch'), findsOneWidget);
        expect(find.text('No plan yet'), findsOneWidget);
        await tapVisible(tester, find.text('Import your plan'));
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
        expect(await app.draftOf(other.id), isNotNull);
        expect(await app.draftOf(property.id), isNull);
      },
    );
  });

  group('D01-1 re-check', () {
    const brokenCatalog =
        '{"format": 1, "version": 1, "updated": "2026-11-28", "source": "QA", '
        '"practices": [{"key": "bad_practice", "name": "Bad practice", '
        '"activity": "water"}]}';

    testWidgets(
      'QA S01-3 D01-1 (S01-9): a broken bundled catalog shows an error in Add from catalog instead of loading forever',
      (tester) async {
        final binding = tester.binding;
        rootBundle.clear();
        binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (
          message,
        ) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          return key == catalogAssetPath
              ? ByteData.sublistView(utf8.encode(brokenCatalog))
              : null;
        });
        addTearDown(() {
          binding.defaultBinaryMessenger.setMockMessageHandler(
            'flutter/assets',
            null,
          );
          rootBundle.clear();
        });

        final (app, _, _) = await appWithDraft();
        useTallScreen(tester);
        // The real catalogProvider: every override except the catalog's.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(app.db),
              clockProvider.overrideWithValue(app.clock),
              planFilePickerProvider.overrideWithValue(app.picker),
              fileStoreProvider.overrideWithValue(app.store),
              documentOpenerProvider.overrideWithValue(app.opener),
            ],
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Continue'));
        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );

        expect(
          find.textContaining("The practice catalog couldn't be loaded."),
          findsOneWidget,
        );
        expect(find.textContaining('bad_practice'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );
  });
}
