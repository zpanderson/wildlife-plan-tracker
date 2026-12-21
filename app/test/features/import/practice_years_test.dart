// S02-15: limiting a practice to certain plan years (PLN-6), in the
// practice editor of the import and edit wizards, the practice lists,
// Review, the Plan screen, Home, the 3-of-7 card and the log picker.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

/// "Home Ranch" with an import draft for [startYear] to [endYear] at
/// [step], with Habitat control and Census ticked and [practices] added.
Future<(TestApp, Property, PlanVersion)> appWithDraft({
  int step = 4,
  int startYear = 2024,
  int? endYear = 2028,
  List<PracticeFields> practices = const [],
  DateTime? now,
}) async {
  final app = TestApp(now: now);
  final property = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  final saved = await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      startYear: Value(startYear),
      endYear: Value(endYear),
      activities: const Value([Activity.habitatControl, Activity.census]),
      importStep: Value(step),
    ),
  );
  for (final practice in practices) {
    await app.plans.addPractice(draft.id, practice);
  }
  return (app, property, saved);
}

/// Opens the import wizard from Home's "Plan import in progress" card.
Future<void> openImport(TestApp app, WidgetTester tester) async {
  await pumpTall(app, tester);
  await tapVisible(tester, find.text('Continue'));
}

/// Opens the editor for "Prescribed burning" from the catalog, under
/// Habitat control on step 4.
Future<void> addBurningFromCatalog(WidgetTester tester) async {
  await tapVisible(
    tester,
    find.descendant(
      of: find.byKey(ValueKey('practices-${Activity.habitatControl.name}')),
      matching: find.text('Add from catalog'),
    ),
  );
  await tapVisible(tester, find.text('Prescribed burning'));
}

Finder everyYearSwitch() =>
    find.widgetWithText(SwitchListTile, 'Every plan year');

Finder chip(int year) => find.widgetWithText(FilterChip, '$year');

/// The years of the chips on screen, in order.
List<String?> chipYears(WidgetTester tester) => [
  for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip)))
    (chip.label as Text).data,
];

List<int> chipSelectedYears(WidgetTester tester) => [
  for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip)))
    if (chip.selected) int.parse((chip.label as Text).data!),
];

Future<void> saveEditor(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

/// The Plan screen's or Home's 3-of-7 row for [activity].
Finder activityState(Activity activity) =>
    find.byKey(ValueKey('activity-state-${activity.name}'));

Future<void> chooseYear(WidgetTester tester, int year) async {
  await tester.tap(find.byTooltip('Year'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(PopupMenuItem<int>, '$year'));
  await tester.pumpAndSettle();
}

/// Checks the tap-target and contrast guidelines on the screen as it is.
Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}

const outsideAdvice =
    'Brush management is limited to 2030, outside the plan years, so it '
    "won't apply in any year. Edit the practice or change the plan years.";

void main() {
  group('The editor\'s "Plan years" (AC1–AC3)', () {
    testWidgets(
      'S02-15 AC1: in the import wizard on a 2024–2028 plan, "Plan years" has "Every plan year" on; off shows one FilterChip per year, 2024 to 2028',
      (tester) async {
        final (app, _, _) = await appWithDraft();
        await openImport(app, tester);
        await addBurningFromCatalog(tester);

        expect(find.text('Plan years'), findsOneWidget);
        expect(tester.widget<SwitchListTile>(everyYearSwitch()).value, isTrue);
        expect(find.byType(FilterChip), findsNothing);

        await tapVisible(tester, everyYearSwitch());
        expect(tester.widget<SwitchListTile>(everyYearSwitch()).value, isFalse);
        expect(chipYears(tester), ['2024', '2025', '2026', '2027', '2028']);
        expect(chipSelectedYears(tester), isEmpty);
      },
    );

    testWidgets(
      'S02-15 AC1: in the edit wizard, an existing practice of a 2024–2028 plan shows the same section and chips',
      (tester) async {
        final plan = await appWithSavedPlan(startYear: 2024, endYear: 2028);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        for (var i = 1; i < 4; i++) {
          await nextStep(tester);
        }
        await tapVisible(tester, find.text('Prescribed burning'));

        expect(appBarText('Edit practice'), findsOneWidget);
        expect(find.text('Plan years'), findsOneWidget);
        expect(tester.widget<SwitchListTile>(everyYearSwitch()).value, isTrue);
        await tapVisible(tester, everyYearSwitch());
        expect(chipYears(tester), ['2024', '2025', '2026', '2027', '2028']);
      },
    );

    testWidgets(
      'S02-15 AC2: an ongoing plan starting in 2026, today in 2026, offers 2026 to 2031',
      (tester) async {
        final (app, _, _) = await appWithDraft(startYear: 2026, endYear: null);
        await openImport(app, tester);
        await addBurningFromCatalog(tester);
        await tapVisible(tester, everyYearSwitch());

        expect(chipYears(tester), [
          '2026',
          '2027',
          '2028',
          '2029',
          '2030',
          '2031',
        ]);
      },
    );

    testWidgets(
      'S02-15 AC2: a later year already saved on the practice is offered too, selected, with the switch off',
      (tester) async {
        final (app, _, _) = await appWithDraft(
          startYear: 2026,
          endYear: null,
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              years: const [2027, 2035],
            ),
          ],
        );
        await openImport(app, tester);
        await tapVisible(tester, find.text('Brush management'));

        expect(tester.widget<SwitchListTile>(everyYearSwitch()).value, isFalse);
        expect(chipYears(tester), [
          '2026',
          '2027',
          '2028',
          '2029',
          '2030',
          '2031',
          '2035',
        ]);
        expect(chipSelectedYears(tester), [2027, 2035]);
      },
    );

    testWidgets(
      'S02-15 AC3: "Every plan year" off with no chip selected, Save shows "Choose at least one year" and doesn\'t save',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openImport(app, tester);
        await addBurningFromCatalog(tester);
        await tapVisible(tester, everyYearSwitch());
        // Untouched, the chips stay quiet until Save (S02-7 AC5).
        expect(find.text('Choose at least one year'), findsNothing);

        await saveEditor(tester);

        expect(find.text('Choose at least one year'), findsOneWidget);
        expect(appBarText('Add practice'), findsOneWidget);
        expect(await app.plans.getPractices(draft.id), isEmpty);

        // Choosing a year clears it, and unchoosing it shows it again.
        await tapVisible(tester, chip(2026));
        expect(find.text('Choose at least one year'), findsNothing);
        await tapVisible(tester, chip(2026));
        expect(find.text('Choose at least one year'), findsOneWidget);

        // With the switch back on, the practice saves for every year.
        await tapVisible(tester, everyYearSwitch());
        await saveEditor(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final [saved] = await app.plans.getPractices(draft.id);
        expect(saved.years, isEmpty);
      },
    );
  });

  group('Saved years and the "Only in" line (AC4)', () {
    testWidgets(
      'S02-15 AC4: chips 2025 and 2027 save years [2025, 2027]; the list row, Review and the Plan screen show "Only in 2025 and 2027"',
      (tester) async {
        final (app, property, draft) = await appWithDraft();
        await openImport(app, tester);
        await addBurningFromCatalog(tester);
        await tapVisible(tester, everyYearSwitch());
        // Chosen out of order; saved ascending.
        await tapVisible(tester, chip(2027));
        await tapVisible(tester, chip(2025));
        await saveEditor(tester);

        final [saved] = await app.plans.getPractices(draft.id);
        expect(saved.years, [2025, 2027]);
        final row = find.byKey(ValueKey('practice-${saved.id}'));
        expect(
          find.descendant(
            of: row,
            matching: find.textContaining('Only in 2025 and 2027'),
          ),
          findsOneWidget,
        );

        // Census needs nothing: a ticked activity with no practice is saved.
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('review-practices')),
            matching: find.text('Only in 2025 and 2027'),
          ),
          findsOneWidget,
        );

        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        await openPlanScreen(tester);
        expect(
          find.descendant(
            of: planActivity(Activity.habitatControl),
            matching: find.text('Only in 2025 and 2027'),
          ),
          findsOneWidget,
        );
        final versions = await app.plans.getVersions(property.id);
        final [practice] = await app.plans.getPractices(versions.single.id);
        expect(practice.years, [2025, 2027]);
      },
    );

    testWidgets(
      'S02-15 AC4: with "Every plan year" on, years is empty and no line shows; turning it on clears saved years',
      (tester) async {
        final (app, _, draft) = await appWithDraft(
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              years: const [2026],
            ),
            practiceFields('Spotlight counts', Activity.census),
          ],
        );
        await openImport(app, tester);
        expect(find.textContaining('Only in 2026'), findsOneWidget);

        await tapVisible(tester, find.text('Brush management'));
        await tapVisible(tester, everyYearSwitch());
        expect(find.byType(FilterChip), findsNothing);
        await saveEditor(tester);

        expect(find.textContaining('Only in'), findsNothing);
        for (final practice in await app.plans.getPractices(draft.id)) {
          expect(practice.years, isEmpty, reason: practice.description);
        }
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.textContaining('Only in'), findsNothing);
      },
    );
  });

  group('Where a limited practice counts (AC6)', () {
    testWidgets(
      'S02-15 AC6: a practice limited to [2027], the only one under Erosion control: in 2026 Home, the 3-of-7 card and the picker leave it out; in 2027 all three include it',
      (tester) async {
        final app = TestApp(now: DateTime.utc(2027, 3, 1, 15));
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final (_, [_, terraces]) = await app.addPlan(
          property.id,
          startYear: 2026,
          practices: [
            practiceFields('Brush management', Activity.habitatControl),
            practiceFields(
              'Terrace repair',
              Activity.erosionControl,
              unit: PracticeUnit.each,
              years: const [2027],
            ),
          ],
        );
        await pumpTall(app, tester);

        Finder homeRow() =>
            find.byKey(ValueKey('practice-${terraces.practiceKey}'));
        String erosionState() => tester
            .widgetList<Text>(
              find.descendant(
                of: activityState(Activity.erosionControl),
                matching: find.byType(Text),
              ),
            )
            .last
            .data!;
        Future<bool> pickerOffersIt() async {
          await tapVisible(
            tester,
            find.widgetWithText(FloatingActionButton, 'Log work'),
          );
          expect(appBarText('Pick a practice'), findsOneWidget);
          final offered = find.text('Terrace repair').evaluate().isNotEmpty;
          await tester.pageBack();
          await tester.pumpAndSettle();
          return offered;
        }

        // 2027, the current year.
        expect(homeRow(), findsOneWidget);
        expect(erosionState(), isNot('Not in plan'));
        expect(await pickerOffersIt(), isTrue);

        await chooseYear(tester, 2026);
        expect(homeRow(), findsNothing);
        expect(find.text('Terrace repair'), findsNothing);
        expect(erosionState(), 'Not in plan');
        expect(await pickerOffersIt(), isFalse);

        await chooseYear(tester, 2027);
        expect(homeRow(), findsOneWidget);
        expect(erosionState(), isNot('Not in plan'));
        expect(await pickerOffersIt(), isTrue);
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-15: the editor\'s "Plan years" with chips, the error and the advice, and Review with the advice, meet the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (app, _, _) = await appWithDraft(
          endYear: 2028,
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              years: const [2030],
            ),
          ],
        );
        await openImport(app, tester);
        await tapVisible(tester, find.text('Brush management'));
        // The advice, then the error with no year chosen.
        expect(find.text(outsideAdvice), findsOneWidget);
        await tapVisible(tester, chip(2025));
        await tapVisible(tester, chip(2030));
        await tapVisible(tester, chip(2025));
        expect(find.text('Choose at least one year'), findsOneWidget);
        expect(chipYears(tester), hasLength(6));
        for (final year in [2024, 2025, 2026, 2027, 2028, 2030]) {
          final size = tester.getSize(chip(year));
          expect(size.height, greaterThanOrEqualTo(48), reason: '$year');
        }
        await expectGuidelines(tester, 'Practice editor');

        await tapVisible(tester, chip(2030));
        await saveEditor(tester);
        await next(tester);
        expect(find.text(outsideAdvice), findsOneWidget);
        await expectGuidelines(tester, 'Review');
      },
    );
  }

  group('Years outside the plan years (AC7)', () {
    testWidgets(
      'S02-15 AC7: import: a practice limited to [2030], plan years changed to 2024–2028, Review shows the caution Recommendation and "Save plan" saves it',
      (tester) async {
        final (app, property, _) = await appWithDraft(
          step: 2,
          endYear: 2030,
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              years: const [2030],
            ),
          ],
        );
        await openImport(app, tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tester.enterText(field('Plan end year'), '2028');
        await tester.pumpAndSettle();
        await next(tester);
        await next(tester);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);

        final advice = find.ancestor(
          of: find.text(outsideAdvice),
          matching: find.byType(AdviceView),
        );
        expect(advice, findsOneWidget);
        expect(
          tester.widget<AdviceView>(advice).advice,
          const Advice.recommendation(outsideAdvice),
        );
        for (final finder in [
          find.byIcon(Icons.info),
          find.text('Recommendation'),
        ]) {
          expect(find.descendant(of: advice, matching: finder), findsOneWidget);
        }
        // No link: the advice names no underlying rule's source.
        expect(
          find.descendant(of: advice, matching: find.byType(TextButton)),
          findsNothing,
        );

        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final [version] = await app.plans.getVersions(property.id);
        expect(version.endYear, 2028);
        final [practice] = await app.plans.getPractices(version.id);
        expect(practice.years, [2030]);
        for (var year = 2024; year <= 2030; year++) {
          expect(
            practice.toInfo().appliesInYear(year, plan: version.toInfo()),
            isFalse,
            reason: '$year',
          );
        }
      },
    );

    testWidgets(
      'S02-15 AC7: edit: the same change shows the advice on Review, "Save changes" saves, and the editor shows it under the chips',
      (tester) async {
        final plan = await appWithSavedPlan(
          startYear: 2024,
          endYear: 2030,
          practices: [
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              years: const [2030],
            ),
          ],
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Plan end year'), '2028');
        await tester.pumpAndSettle();
        await nextStep(tester);
        await nextStep(tester);

        // The editor gives the same advice, and still saves.
        await tapVisible(tester, find.text('Brush management'));
        expect(chipYears(tester), [
          '2024',
          '2025',
          '2026',
          '2027',
          '2028',
          '2030',
        ]);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('practice-years-advice')),
            matching: find.text(outsideAdvice),
          ),
          findsOneWidget,
        );
        await saveEditor(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);

        await nextStep(tester);
        expect(find.text(outsideAdvice), findsOneWidget);
        await saveChanges(tester);

        expect(find.text('Plan updated'), findsOneWidget);
        final [version] = await savedVersions(plan.app, plan.property.id);
        expect(version.endYear, 2028);
        final [practice] = await plan.app.plans.getPractices(version.id);
        expect(practice.years, [2030]);
      },
    );
  });
}
