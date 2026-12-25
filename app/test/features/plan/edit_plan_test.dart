// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/location_helpers.dart';
import '../../support/plan_edit_helpers.dart';
import '../../support/source_links.dart';
import '../../support/test_app.dart';

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

bool isTicked(WidgetTester tester, Activity activity) =>
    tester.widget<CheckboxListTile>(activityBox(activity)).value!;

/// The section of [activity] on the Practices step.
Finder practicesSection(Activity activity) =>
    find.byKey(ValueKey('practices-${activity.name}'));

Finder dropdown<T>(String label) =>
    find.widgetWithText(DropdownButtonFormField<T>, label);

Future<void> choose<T>(WidgetTester tester, String label, String item) async {
  await tapVisible(tester, dropdown<T>(label));
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Future<void> saveEditor(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

/// Goes from step 1 to [step].
Future<void> toStep(WidgetTester tester, int step) async {
  for (var i = 1; i < step; i++) {
    await nextStep(tester);
  }
}

/// The names of the "Plan files" sheet's rows, in order.
List<String> sheetNames(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: find.byType(BottomSheet), matching: find.byType(Text)),
  ))
    if (text.data != null &&
        text.data != 'Plan files' &&
        !text.data!.contains(' · '))
      text.data!,
];

/// The coverage banner whose text starts "This plan covers".
Finder coverageText() => find.textContaining('This plan covers');

const cautionThree =
    'This plan covers 3 of the 7 activities. If any one of them is missed '
    'in a year, the property drops below the minimum of 3.';

/// Logs 20 acres of [plan]'s first practice on Mar 10, 2026, under v1.
Future<void> logWorkUnderV1(SavedPlan plan) => plan.app
    .logWork(
      propertyId: plan.property.id,
      practice: plan.practices.first,
      date: DateTime.utc(2026, 3, 10),
      amount: 20,
    )
    .then((_) {});

/// Enters [date] (MM/DD/YYYY) in the "Takes effect" picker.
Future<void> pickEffectiveDate(WidgetTester tester, String date) async {
  // 2026-12-21 (S08-1): the box itself is tapped, not the field's
  // center, which the 14 sp error line moves onto the caret's handle.
  await tapVisible(
    tester,
    find.descendant(
      of: field('Takes effect'),
      matching: find.byType(EditableText),
    ),
  );
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  final input = find.descendant(
    of: find.byType(DatePickerDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(input, date);
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('OK'),
    ),
  );
  await tester.pumpAndSettle();
}

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

void main() {
  group('The wizard (AC3)', () {
    testWidgets(
      'S02-13 AC3: "Edit plan" opens a wizard "Edit plan" on "Step 1 of 5: Plan document", with the saved values on each step',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);

        expect(appBarText('Edit plan'), findsOneWidget);
        expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
        expect(find.text('Plan 2024.PDF'), findsOneWidget);
        final draft = (await plan.app.plans.getEditDraft(plan.property.id))!;
        expect(draft.basedOnVersionId, plan.version.id);

        await nextStep(tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect(fieldText(tester, 'Total acres'), '1,250');
        expect(fieldText(tester, 'Wildlife acres'), '800');
        expect(fieldText(tester, 'Plan start year'), '2026');
        expect(
          fieldText(tester, 'Target species'),
          'White-tailed deer, Bobwhite quail',
        );
        expect(
          fieldText(tester, 'Prepared by'),
          'Hill Country Wildlife Services',
        );

        await nextStep(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        for (final activity in Activity.values) {
          expect(
            isTicked(tester, activity),
            activity == Activity.habitatControl || activity == Activity.census,
            reason: activity.name,
          );
        }

        await nextStep(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsOneWidget);
        expect(find.text('Spotlight counts'), findsOneWidget);

        await nextStep(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(
          find.widgetWithText(FilledButton, 'Save changes'),
          findsOneWidget,
        );
        expect(find.text('Save plan'), findsNothing);
        expect(find.text('Plan 2024.PDF'), findsOneWidget);
      },
    );
  });

  group('Every field can be edited (AC4)', () {
    group('Plan document', () {
      testWidgets(
        'S02-13 AC4: replacing the PDF with a DOCX shows the DOCX on the Plan screen',
        (tester) async {
          final plan = await appWithSavedPlan();
          await pumpTall(plan.app, tester);
          await openEditWizard(tester);

          plan.app.picker.next = pickedFile('Plan 2025.docx');
          await fileOption(tester, 'Plan 2024.PDF', 'Replace');
          await reviewAndSave(tester);

          expect(appBarText('Plan'), findsOneWidget);
          expect(planDocumentValue('Plan 2025.docx'), findsOneWidget);
          expect(await fileNamesOf(plan.app, plan.version.id), [
            'Plan 2025.docx',
          ]);
        },
      );

      testWidgets(
        'S02-13 AC4: a document attached to a plan that had none shows on the Plan screen',
        (tester) async {
          final plan = await appWithSavedPlan(files: const []);
          await pumpTall(plan.app, tester);
          await openEditWizard(tester);

          plan.app.picker.nextFiles = [pickedFile('Plan 2024.PDF')];
          await tapVisible(tester, find.text('Choose documents'));
          expect(find.text('Plan 2024.PDF'), findsOneWidget);
          await reviewAndSave(tester);

          expect(planDocumentValue('Plan 2024.PDF'), findsOneWidget);
          expect(find.widgetWithText(TextButton, 'Open'), findsOneWidget);
        },
      );

      testWidgets(
        'S02-13 AC4 (S09-7): removing the only document removes its row, offers "Add plan details" and deletes its copy',
        (tester) async {
          final plan = await appWithSavedPlan();
          final old = (await plan.app.planDocuments.documentsFor(
            plan.version.id,
          )).single;
          await pumpTall(plan.app, tester);
          await openEditWizard(tester);

          await fileOption(tester, 'Plan 2024.PDF', 'Remove');
          await tester.tap(dialogButton('Remove'));
          await tester.pumpAndSettle();
          // The saved plan keeps its file until the edit is saved.
          expect(await fileNamesOf(plan.app, plan.version.id), [
            'Plan 2024.PDF',
          ]);
          await reviewAndSave(tester);

          // S09-7 (2026-12-21; P2): with none, the row goes and "Add plan
          // details" shows.
          expect(find.text('Plan document'), findsNothing);
          expect(
            find.byKey(const ValueKey('add-plan-details')),
            findsOneWidget,
          );
          expect(await fileNamesOf(plan.app, plan.version.id), isEmpty);
          expect(plan.app.store.deleted, [old.localPath]);
        },
      );

      testWidgets(
        'S02-13 AC4: 3 page photos added after a PDF, one moved above it, show in that order',
        (tester) async {
          final plan = await appWithSavedPlan();
          await pumpTall(plan.app, tester);
          await openEditWizard(tester);

          plan.app.picker.nextFiles = [
            pickedFile('IMG_1.jpg'),
            pickedFile('IMG_2.jpg'),
            pickedFile('IMG_3.jpg'),
          ];
          await tapVisible(tester, find.text('Add page photos'));
          await fileOption(tester, 'IMG_1.jpg', 'Move up');
          // The saved plan's list doesn't change before the save (S02-12
          // AC16).
          expect(await fileNamesOf(plan.app, plan.version.id), [
            'Plan 2024.PDF',
          ]);
          await reviewAndSave(tester);

          expect(
            planDocumentValue('1 document and 3 page photos'),
            findsOneWidget,
          );
          await tapVisible(
            tester,
            find.widgetWithText(TextButton, 'View files'),
          );
          expect(sheetNames(tester), [
            'IMG_1.jpg',
            'Plan 2024.PDF',
            'IMG_2.jpg',
            'IMG_3.jpg',
          ]);
          expect(await fileNamesOf(plan.app, plan.version.id), [
            'IMG_1.jpg',
            'Plan 2024.PDF',
            'IMG_2.jpg',
            'IMG_3.jpg',
          ]);
        },
      );

      testWidgets(
        'S02-13 AC4: removing one photo of several leaves the others in order',
        (tester) async {
          final plan = await appWithSavedPlan(
            files: ['Plan 2024.PDF', 'IMG_1.jpg', 'IMG_2.jpg', 'IMG_3.jpg'],
          );
          await pumpTall(plan.app, tester);
          await openEditWizard(tester);

          await fileOption(tester, 'IMG_2.jpg', 'Remove');
          await tester.tap(dialogButton('Remove'));
          await tester.pumpAndSettle();
          await reviewAndSave(tester);

          expect(
            planDocumentValue('1 document and 2 page photos'),
            findsOneWidget,
          );
          expect(await fileNamesOf(plan.app, plan.version.id), [
            'Plan 2024.PDF',
            'IMG_1.jpg',
            'IMG_3.jpg',
          ]);
        },
      );
    });

    testWidgets(
      'S14-8: photos the saved plan has leave "Next" as the main button; one '
      'added in the edit makes it "Read these 3 photos"',
      (tester) async {
        final plan = await appWithSavedPlan(files: ['IMG_1.jpg', 'IMG_2.jpg']);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);
        expect(
          find.widgetWithText(TextButton, 'Read these 2 photos'),
          findsOneWidget,
        );

        plan.app.picker.nextFiles = [pickedFile('IMG_3.jpg')];
        await tapVisible(tester, find.text('Add page photos'));
        expect(
          find.widgetWithText(FilledButton, 'Read these 3 photos'),
          findsOneWidget,
        );
        expect(find.widgetWithText(TextButton, 'Next'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-13 AC4: county with its district, total and wildlife acres, and ecoregion are saved to the property and show in Edit property',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);

        await pickCounty(tester, 'llano', 'Llano County');
        expect(find.text('Llano Appraisal District'), findsOneWidget);
        await tester.enterText(field('Total acres'), '1,500');
        await tester.enterText(field('Wildlife acres'), '900');
        await tester.pumpAndSettle();
        await chooseEcoregion(tester, 'Edwards Plateau');
        await reviewAndSave(tester);
        expect(appBarText('Plan'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit property'));
        await tester.pumpAndSettle();

        expect(appBarText('Edit property'), findsOneWidget);
        expect(countyFieldText(tester), 'Llano County');
        expect(find.text('Llano Appraisal District'), findsOneWidget);
        expect(fieldText(tester, 'Total acres'), '1,500');
        expect(fieldText(tester, 'Wildlife acres'), '900');
        expect(ecoregionValue(tester), 'edwards_plateau');
        final saved = (await plan.app.properties.getById(plan.property.id))!;
        expect(saved.county, 'Llano County');
        expect(saved.appraisalDistrict, 'Llano Appraisal District');
        expect(saved.totalAcres, 1500);
        expect(saved.wildlifeAcres, 900);
        expect(saved.ecoregionKey, 'edwards_plateau');
      },
    );

    testWidgets(
      'S02-13 AC4, S02-8 AC3: on the edit wizard\'s property step, wildlife acres over total acres shows its error and Next stays',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);

        await tester.enterText(field('Total acres'), '800');
        await tester.enterText(field('Wildlife acres'), '900');
        await tester.pumpAndSettle();
        expect(
          find.text("Wildlife acres can't be more than total acres"),
          findsOneWidget,
        );
        await nextStep(tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tester.enterText(field('Total acres'), '1,000');
        await tester.pumpAndSettle();
        expect(
          find.text("Wildlife acres can't be more than total acres"),
          findsNothing,
        );
      },
    );

    testWidgets(
      'S02-13 AC4: a new start year shows on the Plan screen, and version 1 takes effect from Jan 1 of it',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);

        await tester.enterText(field('Plan start year'), '2025');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);

        expect(find.text('2025 onward'), findsOneWidget);
        expect(find.text('Version 1'), findsOneWidget);
        expect(find.text('In effect from Jan 1, 2025'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-13 AC4: "Ongoing plan" off with an end year shows the range on the Plan screen',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);

        await tapVisible(tester, find.text('Ongoing plan'));
        await tester.enterText(field('Plan end year'), '2030');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);

        expect(find.text('2026–2030'), findsOneWidget);
        expect(find.text('2026 onward'), findsNothing);
      },
    );

    testWidgets(
      'S02-13 AC4: target species and "Prepared by", as text and then with "I prepared this plan myself"',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);

        await tester.enterText(field('Target species'), 'Mule deer, Quail');
        await tester.enterText(
          field('Prepared by'),
          'Texas Wildlife Consultants',
        );
        await tester.pumpAndSettle();
        await reviewAndSave(tester);
        expect(find.text('Mule deer, Quail'), findsOneWidget);
        expect(find.text('Texas Wildlife Consultants'), findsOneWidget);

        // Let "Plan updated" time out, so it doesn't cover the step's bar.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        await nextStep(tester);
        await tapVisible(tester, find.text('I prepared this plan myself'));
        await reviewAndSave(tester);
        expect(find.text('Jane Doe (landowner)'), findsOneWidget);
        expect(find.text('Texas Wildlife Consultants'), findsNothing);
      },
    );

    testWidgets(
      'S02-13 AC4: ticking an activity and adding a practice under it shows both on the Plan screen',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 3);

        await tapVisible(tester, activityBox(Activity.supplementalWater));
        await nextStep(tester);
        await tapVisible(
          tester,
          find.descendant(
            of: practicesSection(Activity.supplementalWater),
            matching: find.text('Add custom practice'),
          ),
        );
        await tester.enterText(field('Description'), 'Trough repair');
        await choose<PracticeUnit>(tester, 'Unit', 'each');
        await saveEditor(tester);
        await reviewAndSave(tester);

        expect(planActivity(Activity.supplementalWater), findsOneWidget);
        expect(
          find.descendant(
            of: planActivity(Activity.supplementalWater),
            matching: find.text('Trough repair'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-13 AC4: unticking an activity with practices through S01-9 AC12\'s dialog removes it from the Plan screen',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 3);

        await tapVisible(tester, activityBox(Activity.habitatControl));
        expect(
          find.text('Remove 1 practice under Habitat control?'),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Remove'));
        await tester.pumpAndSettle();
        expect(isTicked(tester, Activity.habitatControl), isFalse);
        await reviewAndSave(tester);

        expect(planActivity(Activity.habitatControl), findsNothing);
        expect(find.text('Prescribed burning'), findsNothing);
        expect(planActivity(Activity.census), findsOneWidget);
      },
    );

    testWidgets(
      'S02-13 AC4: a practice added from the catalog shows on the Plan screen',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 4);

        await tapVisible(
          tester,
          find.descendant(
            of: practicesSection(Activity.census),
            matching: find.text('Add from catalog'),
          ),
        );
        expect(appBarText('Add from catalog'), findsOneWidget);
        await tapVisible(tester, find.text('Stand counts'));
        expect(appBarText('Add practice'), findsOneWidget);
        await saveEditor(tester);
        await reviewAndSave(tester);

        expect(
          find.descendant(
            of: planActivity(Activity.census),
            matching: find.text('Stand counts'),
          ),
          findsOneWidget,
        );
        final saved = await plan.app.plans.getPractices(plan.version.id);
        expect(saved.last.catalogKey, 'stand_counts');
      },
    );

    testWidgets('S02-13 AC4: a custom practice shows on the Plan screen', (
      tester,
    ) async {
      final plan = await appWithSavedPlan();
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await toStep(tester, 4);

      await tapVisible(
        tester,
        find.descendant(
          of: practicesSection(Activity.habitatControl),
          matching: find.text('Add custom practice'),
        ),
      );
      await tester.enterText(field('Description'), 'Cedar clearing');
      await tester.enterText(field('Target amount'), '40');
      await choose<PracticeUnit>(tester, 'Unit', 'acres');
      await saveEditor(tester);
      await reviewAndSave(tester);

      expect(
        find.descendant(
          of: planActivity(Activity.habitatControl),
          matching: find.text('Cedar clearing'),
        ),
        findsOneWidget,
      );
      // S08-8 P1 (2026-12-21): "40 acres a year", no "Year-round · Once".
      expect(find.text('40 acres a year'), findsOneWidget);
      expect(find.text('Year-round'), findsNothing);
      expect(find.text('Once'), findsNothing);
    });

    testWidgets(
      'S02-13 AC4: a changed target, window and frequency show on the Plan screen, and the practice keeps its row and key',
      (tester) async {
        final plan = await appWithSavedPlan();
        final burn = plan.practices.first;
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 4);

        await tapVisible(tester, find.text('Prescribed burning'));
        expect(appBarText('Edit practice'), findsOneWidget);
        await tester.enterText(field('Target amount'), '250');
        await choose<int>(tester, 'Window starts', 'Jan');
        await choose<int>(tester, 'Window ends', 'Feb');
        await choose<FrequencyKind>(tester, 'Frequency', 'Weekly');
        await saveEditor(tester);
        await reviewAndSave(tester);

        final card = planActivity(Activity.habitatControl);
        // S08-8 P1 (2026-12-21): the target reads "a year".
        for (final text in ['250 acres a year', 'Jan–Feb', 'Weekly']) {
          expect(
            find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        final saved = (await plan.app.plans.getPractices(plan.version.id))
            .firstWhere((p) => p.description == 'Prescribed burning');
        expect(saved.id, burn.id);
        expect(saved.practiceKey, burn.practiceKey);
        expect(saved.targetAmount, 250);
      },
    );

    testWidgets(
      'S02-13 AC4: a practice limited to certain years (S02-15) shows "Only in 2025 and 2027" on the Plan screen, and keeps its row and key',
      (tester) async {
        final plan = await appWithSavedPlan(startYear: 2024, endYear: 2028);
        final burn = plan.practices.first;
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 4);

        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Every plan year'),
        );
        await tapVisible(tester, find.widgetWithText(FilterChip, '2025'));
        await tapVisible(tester, find.widgetWithText(FilterChip, '2027'));
        await saveEditor(tester);
        await reviewAndSave(tester);

        expect(
          find.descendant(
            of: planActivity(Activity.habitatControl),
            matching: find.text('Only in 2025 and 2027'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: planActivity(Activity.census),
            matching: find.textContaining('Only in'),
          ),
          findsNothing,
        );
        final saved = (await plan.app.plans.getPractices(plan.version.id))
            .firstWhere((p) => p.description == 'Prescribed burning');
        expect(saved.id, burn.id);
        expect(saved.practiceKey, burn.practiceKey);
        expect(saved.years, [2025, 2027]);
      },
    );

    testWidgets(
      'S02-13 AC4: a deleted practice no longer shows on the Plan screen',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 4);

        await tapVisible(tester, find.text('Spotlight counts'));
        await tapVisible(tester, find.text('Delete practice'));
        expect(find.text('Delete this practice?'), findsOneWidget);
        await tester.tap(dialogButton('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Spotlight counts'), findsNothing);
        await reviewAndSave(tester);

        expect(find.text('Spotlight counts'), findsNothing);
        expect(planActivity(Activity.census), findsOneWidget);
        expect(
          [
            for (final p in await plan.app.plans.getPractices(plan.version.id))
              p.description,
          ],
          ['Prescribed burning'],
        );
      },
    );
  });

  group('Coverage advice while editing (AC5)', () {
    testWidgets(
      'S02-13 AC5: the Activities step\'s banner follows the boxes as a Recommendation with its link, and Next works with none ticked',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [
            burning(),
            hogControl(),
            waterChecks(),
            spotlightCounts(),
          ],
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 3);
        expect(coverageText(), findsNothing);

        await tapVisible(tester, activityBox(Activity.census));
        await tester.tap(dialogButton('Remove'));
        await tester.pumpAndSettle();
        expect(find.text(cautionThree), findsOneWidget);
        expect(find.text('Recommendation'), findsOneWidget);
        expect(sourceLinkContaining('Based on: '), findsOneWidget);
        expect(find.byIcon(Icons.info), findsOneWidget);

        for (final activity in [
          Activity.habitatControl,
          Activity.predatorControl,
          Activity.supplementalWater,
        ]) {
          await tapVisible(tester, activityBox(activity));
          await tester.tap(dialogButton('Remove'));
          await tester.pumpAndSettle();
        }
        expect(
          find.text(
            "This plan covers 0 of the 7 activities. It doesn't meet the "
            'minimum of 3.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(sourceLinkContaining('Based on: '), findsOneWidget);

        await nextStep(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-13 AC5: Review shows the banner with "Save changes" enabled; once 3 activities are saved, the Plan screen and Home show the caution banner',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [
            burning(),
            hogControl(),
            waterChecks(),
            spotlightCounts(),
          ],
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 3);
        await tapVisible(tester, activityBox(Activity.census));
        await tester.tap(dialogButton('Remove'));
        await tester.pumpAndSettle();
        await toReview(tester);

        expect(find.text(cautionThree), findsOneWidget);
        final save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save changes'),
        );
        expect(save.onPressed, isNotNull);
        await saveChanges(tester);

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text(cautionThree), findsOneWidget);
        expect(find.byIcon(Icons.info), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text(cautionThree), findsOneWidget);
      },
    );
  });

  group('Saving (AC7 to AC11)', () {
    testWidgets(
      'S02-13 AC7: with no work logged, "Save changes" saves in place: still "Version 1" with the edits, and "Plan updated"',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Target species'), 'Mule deer');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Save as version 2'), findsNothing);
        expect(find.text('Version 1'), findsOneWidget);
        expect(find.text('Mule deer'), findsOneWidget);
        expect(find.text('Plan updated'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect([for (final v in versions) v.id], [plan.version.id]);
        expect(versions.single.targetSpecies, ['Mule deer']);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
      },
    );

    testWidgets(
      'S02-13 AC8: with work logged under version 1, "Save changes" asks "Save as version 2" with its text, fields and buttons; Cancel saves nothing',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Save as version 2'), findsOneWidget);
        expect(
          find.text(
            'Work is already logged under version 1, so your changes are '
            'saved as a new version.',
          ),
          findsOneWidget,
        );
        expect(field('Takes effect'), findsOneWidget);
        // Today (Nov 28, 2026) is after v1's Jan 1, 2026 (S02-12).
        expect(fieldText(tester, 'Takes effect'), 'Nov 28, 2026');
        expect(field('What changed'), findsOneWidget);
        final note = tester.widget<TextField>(
          find.descendant(
            of: field('What changed'),
            matching: find.byType(TextField),
          ),
        );
        expect(note.maxLines, greaterThan(1));
        expect(dialogButton('Cancel'), findsOneWidget);
        expect(dialogButton('Save version'), findsOneWidget);

        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
      },
    );

    testWidgets(
      'S02-13 AC8: the default date is the day after v1 began when today isn\'t after it',
      (tester) async {
        final plan = await appWithSavedPlan(
          startYear: 2027,
          now: DateTime.utc(2026, 11, 28, 15),
        );
        // A Done mark for 2027, whose targets v1 sets, is work logged (Q92).
        await plan.app.completions.markDone(
          plan.property.id,
          plan.practices.first.practiceKey,
          2027,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);

        expect(find.text('Save as version 2'), findsOneWidget);
        expect(fieldText(tester, 'Takes effect'), 'Jan 2, 2027');
      },
    );

    testWidgets(
      'S02-13 AC9: the S02-12 AC9 messages show under their fields and nothing is saved; valid values save v2 with "Plan saved as version 2"',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);

        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();
        expect(find.text('Describe what changed'), findsOneWidget);
        expect(find.text('Save as version 2'), findsOneWidget);

        await tester.enterText(field('What changed'), 'a' * 501);
        await tester.pumpAndSettle();
        expect(find.text('Use 500 characters or fewer'), findsOneWidget);

        await pickEffectiveDate(tester, '01/01/2026');
        expect(
          find.text('The new version must take effect after Jan 1, 2026.'),
          findsOneWidget,
        );
        await pickEffectiveDate(tester, '01/01/2028');
        expect(
          find.text('Choose a date no later than Dec 31, 2027.'),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();
        expect(find.text('Save as version 2'), findsOneWidget);
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));

        await pickEffectiveDate(tester, '07/01/2026');
        expect(find.textContaining('Choose a date'), findsNothing);
        expect(find.textContaining('must take effect'), findsNothing);
        await tester.enterText(field('What changed'), '  Dropped burning  ');
        await tester.pumpAndSettle();
        expect(find.text('Use 500 characters or fewer'), findsNothing);
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('In effect from Jul 1, 2026'), findsOneWidget);
        expect(find.text('What changed: Dropped burning'), findsOneWidget);
        expect(find.text('Plan saved as version 2'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect(
          [for (final v in versions) v.status],
          [PlanVersionStatus.superseded, PlanVersionStatus.active],
        );
        expect(versions.first.effectiveTo, DateTime.utc(2026, 6, 30));
        expect(versions.last.effectiveFrom, DateTime.utc(2026, 7, 1));
        expect(versions.last.changeNote, 'Dropped burning');
      },
    );

    testWidgets(
      'S02-13 AC10: with work logged, replacing only the document and saving v2 shows the new file, and v1\'s document still exists',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        final old = (await plan.app.planDocuments.documentsFor(plan.version.id))
            .single;
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);

        plan.app.picker.next = pickedFile('Plan 2025.docx');
        await fileOption(tester, 'Plan 2024.PDF', 'Replace');
        await reviewAndSave(tester);
        await tester.enterText(field('What changed'), 'New plan document');
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();

        expect(find.text('Version 2'), findsOneWidget);
        expect(planDocumentValue('Plan 2025.docx'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect(await fileNamesOf(plan.app, versions.first.id), [
          'Plan 2024.PDF',
        ]);
        expect(await fileNamesOf(plan.app, versions.last.id), [
          'Plan 2025.docx',
        ]);
        expect(await plan.app.documents.getById(old.id), isNotNull);
        expect(plan.app.store.files.keys, contains(old.localPath));
        expect(plan.app.store.deleted, isEmpty);
      },
    );

    testWidgets(
      'S02-13 AC11: v2 effective today adding "Food plots" under Supplemental food shows on Home at once',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await pumpTall(plan.app, tester);
        expect(find.text('Food plots'), findsNothing);
        await openEditWizard(tester);
        await toStep(tester, 3);

        await tapVisible(tester, activityBox(Activity.supplementalFood));
        await nextStep(tester);
        await tapVisible(
          tester,
          find.descendant(
            of: practicesSection(Activity.supplementalFood),
            matching: find.text('Add custom practice'),
          ),
        );
        await tester.enterText(field('Description'), 'Food plots');
        await tester.enterText(field('Target amount'), '5');
        await choose<PracticeUnit>(tester, 'Unit', 'acres');
        await saveEditor(tester);
        await reviewAndSave(tester);
        expect(fieldText(tester, 'Takes effect'), 'Nov 28, 2026');
        await tester.enterText(field('What changed'), 'Added food plots');
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();
        expect(find.text('Version 2'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Planned practices'), findsOneWidget);
        final group = find.byKey(const ValueKey('practices-supplementalFood'));
        expect(
          find.descendant(of: group, matching: find.text('Food plots')),
          findsOneWidget,
        );
      },
    );
  });

  group('Discarding (AC12)', () {
    testWidgets(
      'S02-13 AC12: "Discard changes" names the 3 files attached while editing; Discard returns to the saved plan, whose files keep their order and open',
      (tester) async {
        final plan = await appWithSavedPlan(
          files: ['Plan 2024.PDF', 'IMG_1.jpg'],
        );
        final saved = await plan.app.planDocuments.documentsFor(
          plan.version.id,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);

        await fileOption(tester, 'IMG_1.jpg', 'Move up');
        plan.app.picker.nextFiles = [
          pickedFile('IMG_2.jpg'),
          pickedFile('IMG_3.jpg'),
          pickedFile('IMG_4.jpg'),
        ];
        await tapVisible(tester, find.text('Add page photos'));
        final attached = [
          for (final path in plan.app.store.files.keys)
            if (!saved.any((d) => d.localPath == path)) path,
        ];
        expect(attached, hasLength(3));

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();
        expect(find.text('Discard your plan changes?'), findsOneWidget);
        expect(
          find.text(
            'The saved plan stays as it is. Property details you changed, '
            'such as county and acres, are kept. '
            // S15-7 (2026-12-25, D103): what the map keeps is named too.
            "Changes to places are kept for the saved plan's practices, and places "
            'you drew and the boundary stay on the map. The 3 files you attached '
            'while editing will be deleted.',
          ),
          findsOneWidget,
        );
        expect(dialogButton('Cancel'), findsOneWidget);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsNothing);
        expect(find.text('Version 1'), findsOneWidget);
        expect(
          planDocumentValue('1 document and 1 page photo'),
          findsOneWidget,
        );
        expect(plan.app.store.deleted.toSet(), attached.toSet());
        for (final document in saved) {
          expect(plan.app.store.files.keys, contains(document.localPath));
        }

        await tapVisible(tester, find.widgetWithText(TextButton, 'View files'));
        expect(sheetNames(tester), ['Plan 2024.PDF', 'IMG_1.jpg']);
        await tester.tap(find.text('Plan 2024.PDF'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(TextButton, 'View files'));
        await tester.tap(find.text('IMG_1.jpg'));
        await tester.pumpAndSettle();
        expect(
          [for (final c in plan.app.opener.calls) c.path],
          [
            '${FakeFileStore.root}/${saved[0].localPath}',
            '${FakeFileStore.root}/${saved[1].localPath}',
          ],
        );
      },
    );

    testWidgets(
      'S02-13 AC12: with one file attached it says "The file you attached while editing will be deleted."; Cancel keeps editing',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        plan.app.picker.nextFiles = [pickedFile('Amendment.docx')];
        await tapVisible(tester, find.text('Add documents'));

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'The saved plan stays as it is. Property details you changed, '
            'such as county and acres, are kept. '
            "Changes to places are kept for the saved plan's practices, and places "
            'you drew and the boundary stay on the map. The file you attached while '
            'editing will be deleted.',
          ),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(appBarText('Edit plan'), findsOneWidget);
        expect(find.text('Amendment.docx'), findsOneWidget);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
      },
    );

    testWidgets(
      'S02-13 AC12: with no file attached the dialog says only that the plan stays and what is kept',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'The saved plan stays as it is. Property details you changed, '
            'such as county and acres, are kept. '
            "Changes to places are kept for the saved plan's practices, and places "
            'you drew and the boundary stay on the map.',
          ),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(appBarText('Plan'), findsOneWidget);
        expect(planDocumentValue('Plan 2024.PDF'), findsOneWidget);
        expect(plan.app.store.deleted, isEmpty);
      },
    );
  });

  group('Deleting a practice with work (AC13)', () {
    testWidgets(
      'S02-13 AC13: deleting a practice with logged entries also says "Work already logged for it is kept."; one without entries doesn\'t',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toStep(tester, 4);

        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(tester, find.text('Delete practice'));
        expect(find.text('Delete this practice?'), findsOneWidget);
        expect(
          find.text('Work already logged for it is kept.'),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tapVisible(tester, find.text('Spotlight counts'));
        await tapVisible(tester, find.text('Delete practice'));
        expect(find.text('Delete this practice?'), findsOneWidget);
        expect(find.text('Work already logged for it is kept.'), findsNothing);
      },
    );
  });
}
