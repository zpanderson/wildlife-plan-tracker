// S03-30: leaving an unchanged "Edit plan" (Q106) and the advice on a new
// version's date (Q107).
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

const discardTitle = 'Discard this edit?';
const discardText =
    "You haven't changed the plan. Property details you changed, such as "
    // S15-7 (2026-12-25, D103): what the map keeps is named too.
    'county and acres, are kept either way. So are places you chose or drew, '
    'and the boundary.';

const adviceJul1 =
    "Version 2's plan years start in 2027, so 2026 will have no plan from "
    'Jul 1. To keep version 1 for the rest of 2026, choose Jan 1, 2027.';

const adviceNov28 =
    "Version 2's plan years start in 2027, so 2026 will have no plan from "
    'Nov 28. To keep version 1 for the rest of 2026, choose Jan 1, 2027.';

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

Finder get adviceBox => find.byKey(const ValueKey('effective-date-advice'));

String takesEffect(WidgetTester tester) =>
    tester.widget<TextFormField>(field('Takes effect')).controller!.text;

Future<void> closeWizard(WidgetTester tester) =>
    tapVisible(tester, find.byTooltip('Close'));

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

/// Roboto Regular and Medium from the SDK's material fonts (as in
/// `plan_edit_qa_test.dart`), so text has real widths rather than the test
/// font's square glyphs; null when the SDK has none.
Directory? materialFonts() {
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    final fonts = Directory('${dir.path}/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
    if (dir.path.endsWith('/artifacts')) break;
    dir = dir.parent;
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
  }
  return null;
}

Future<void> loadRoboto(Directory fonts) async {
  final loader = FontLoader('Roboto');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final bytes = File('${fonts.path}/$name').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// A saved plan from 2026 with work logged under version 1, and an edit
/// draft on Review whose plan years start in 2027.
Future<SavedPlan> planWithDraftFrom2027() async {
  final plan = await appWithSavedPlan();
  await plan.app.logWork(
    propertyId: plan.property.id,
    practice: plan.practices.first,
    date: DateTime.utc(2026, 3, 10),
    amount: 20,
  );
  final draft = await plan.app.plans.startEdit(plan.property.id);
  await plan.app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(startYear: Value(2027), importStep: Value(5)),
  );
  return plan;
}

/// From Home, opens the draft on Review and taps "Save changes".
Future<void> openNewVersionDialog(WidgetTester tester) async {
  await openPlanScreen(tester);
  await tapVisible(tester, find.text('Continue editing'));
  expect(find.text('Step 5 of 5: Review'), findsOneWidget);
  await saveChanges(tester);
  expect(find.text('Save as version 2'), findsOneWidget);
}

void main() {
  group('Leaving an unchanged edit (AC2, AC3)', () {
    testWidgets(
      'S03-30 AC2: closing an unchanged edit asks "Discard this edit?"; a tap outside does nothing and system back leaves the wizard open',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await closeWizard(tester);

        expect(find.text(discardTitle), findsOneWidget);
        expect(find.text(discardText), findsOneWidget);
        expect(dialogButton('Keep draft'), findsOneWidget);
        expect(dialogButton('Discard'), findsOneWidget);

        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsNothing);
        expect(appBarText('Edit plan'), findsOneWidget);
        expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
      },
    );

    testWidgets(
      'S03-30 AC2: system back on step 1 of an unchanged edit asks too, after walking the steps',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toReview(tester);
        for (var i = 0; i < 4; i++) {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
        expect(find.text(discardTitle), findsNothing);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsOneWidget);
        expect(find.text(discardText), findsOneWidget);
      },
    );

    testWidgets(
      'S03-30 AC3: "Discard" discards the draft; the Plan screen shows the saved plan with no card',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await closeWizard(tester);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsNothing);
        expect(find.text('Version 1'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsOneWidget);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect(versions.single.id, plan.version.id);
        expect(await fileNamesOf(plan.app, plan.version.id), ['Plan 2024.PDF']);
      },
    );

    testWidgets(
      'S03-30 AC3: "Keep draft" closes as before, and the Plan screen shows "Unsaved plan changes"',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await closeWizard(tester);
        await tester.tap(dialogButton('Keep draft'));
        await tester.pumpAndSettle();

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsOneWidget);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
      },
    );
  });

  group('Leaving a changed edit (AC4)', () {
    testWidgets(
      'S03-30 AC4: with a change to the plan, closing shows no dialog and leaves the card',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await nextStep(tester);
        await tapVisible(
          tester,
          find.widgetWithText(
            CheckboxListTile,
            Activity.supplementalWater.label,
          ),
        );
        await nextStep(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        await closeWizard(tester);

        expect(find.text(discardTitle), findsNothing);
        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsOneWidget);
      },
    );

    testWidgets(
      'S03-30 AC4: with only property details changed, the dialog shows, and after "Discard" the property keeps its new values',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Total acres'), '1300');
        await tester.pumpAndSettle();
        await nextStep(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        await closeWizard(tester);

        expect(find.text(discardTitle), findsOneWidget);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(find.text('Unsaved plan changes'), findsNothing);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
        final property = await plan.app.properties.getById(plan.property.id);
        expect(property!.totalAcres, 1300);
      },
    );

    testWidgets(
      'S03-30 AC4: "Discard changes" in the overflow menu keeps S02-13 AC12\'s dialog, unchanged edit or not',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard changes'));
        await tester.pumpAndSettle();

        expect(find.text('Discard your plan changes?'), findsOneWidget);
        expect(find.text(discardTitle), findsNothing);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsNothing);
      },
    );

    testWidgets(
      'S03-30 AC4: "Discard changes" on the card keeps S02-13 AC12\'s dialog',
      (tester) async {
        final plan = await appWithSavedPlan();
        await plan.app.plans.startEdit(plan.property.id);
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        await tapVisible(
          tester,
          find.widgetWithText(OutlinedButton, 'Discard changes'),
        );
        expect(find.text('Discard your plan changes?'), findsOneWidget);
        expect(find.text(discardTitle), findsNothing);
      },
    );

    testWidgets(
      'S03-30 AC4: "Save changes" on an unchanged edit saves as before, with no dialog',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);

        expect(find.text(discardTitle), findsNothing);
        expect(find.text('Plan updated'), findsOneWidget);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
      },
    );
  });

  group('Advice on the new version\'s date (AC6, AC7)', () {
    testWidgets(
      'S03-30 AC6: for plan years from 2027, Jul 1, 2026 shows the advice and "Use Jan 1, 2027"; it follows the date and hides while the field has an error',
      (tester) async {
        final plan = await planWithDraftFrom2027();
        await pumpTall(plan.app, tester);
        await openNewVersionDialog(tester);

        // Today, Nov 28, 2026, is the default.
        expect(takesEffect(tester), 'Nov 28, 2026');
        expect(find.text(adviceNov28), findsOneWidget);

        await pickEffectiveDate(tester, '07/01/2026');
        expect(takesEffect(tester), 'Jul 1, 2026');
        expect(find.text(adviceJul1), findsOneWidget);
        expect(
          find.descendant(of: adviceBox, matching: find.text('Recommendation')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: adviceBox, matching: find.byIcon(Icons.info)),
          findsOneWidget,
        );
        expect(dialogButton('Use Jan 1, 2027'), findsOneWidget);
        // Under the field.
        expect(
          tester.getTopLeft(adviceBox).dy,
          greaterThan(tester.getBottomLeft(field('Takes effect')).dy - 1),
        );

        await pickEffectiveDate(tester, '01/01/2026');
        expect(
          find.text('The new version must take effect after Jan 1, 2026.'),
          findsOneWidget,
        );
        expect(adviceBox, findsNothing);
        expect(dialogButton('Use Jan 1, 2027'), findsNothing);

        await pickEffectiveDate(tester, '03/15/2027');
        expect(adviceBox, findsNothing);
        expect(dialogButton('Use Jan 1, 2027'), findsNothing);
      },
    );

    testWidgets(
      'S03-30 AC7: "Use Jan 1, 2027" sets "Takes effect" to Jan 1, 2027 and the advice goes',
      (tester) async {
        final plan = await planWithDraftFrom2027();
        await pumpTall(plan.app, tester);
        await openNewVersionDialog(tester);
        await pickEffectiveDate(tester, '07/01/2026');
        expect(find.text(adviceJul1), findsOneWidget);

        await tester.tap(dialogButton('Use Jan 1, 2027'));
        await tester.pumpAndSettle();
        expect(takesEffect(tester), 'Jan 1, 2027');
        expect(adviceBox, findsNothing);
        expect(dialogButton('Use Jan 1, 2027'), findsNothing);

        await tester.enterText(field('What changed'), 'Plan years from 2027');
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();
        final v2 = (await savedVersions(
          plan.app,
          plan.property.id,
        )).firstWhere((v) => v.versionNumber == 2);
        expect(v2.effectiveFrom, DateTime.utc(2027));
      },
    );

    testWidgets(
      'S03-30 AC7: "Save version" with Jul 1, 2026 saves version 2 from Jul 1, 2026; Home for 2026 says "No plan in effect for 2026."',
      (tester) async {
        final plan = await planWithDraftFrom2027();
        await pumpTall(plan.app, tester);
        await openNewVersionDialog(tester);
        await pickEffectiveDate(tester, '07/01/2026');
        expect(find.text(adviceJul1), findsOneWidget);
        await tester.enterText(field('What changed'), 'Plan years from 2027');
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Plan saved as version 2'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        final v2 = versions.firstWhere((v) => v.versionNumber == 2);
        expect(v2.status, PlanVersionStatus.active);
        expect(v2.effectiveFrom, DateTime.utc(2026, 7, 1));
        expect(v2.startYear, 2027);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('No plan in effect for 2026.'), findsOneWidget);
      },
    );
  });

  group('Accessibility (AC8)', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'S03-30 AC8: "Discard this edit?" and the new-version dialog with the advice meet the tap-target and contrast guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final plan = await planWithDraftFrom2027();
          await pumpTall(plan.app, tester);
          await openNewVersionDialog(tester);
          // The default date, Nov 28, 2026, already gets the advice.
          expect(find.text(adviceNov28), findsOneWidget);
          expect(dialogButton('Use Jan 1, 2027'), findsOneWidget);
          await expectGuidelines(tester, 'New version dialog with advice');
          await pickEffectiveDate(tester, '07/01/2026');
          expect(find.text(adviceJul1), findsOneWidget);
          await expectGuidelines(tester, 'New version dialog, Jul 1, 2026');

          await tester.tap(dialogButton('Cancel'));
          await tester.pumpAndSettle();
          // Back to an unchanged draft, so closing asks.
          await plan.app.plans.updateDraft(
            (await plan.app.plans.getEditDraft(plan.property.id))!.id,
            const PlanVersionsCompanion(startYear: Value(2026)),
          );
          await tester.pumpAndSettle();
          await closeWizard(tester);
          expect(find.text(discardTitle), findsOneWidget);
          await expectGuidelines(tester, 'Discard this edit?');
        },
      );
    }

    // After the guideline checks: loading Roboto lasts for the rest of this
    // file, and its thin anti-aliased glyphs would skew the contrast check.
    for (final brightness in Brightness.values) {
      testWidgets(
        'S03-30 AC8: the new-version dialog with the advice scrolls at 2.0x text on a 320 x 568 screen (${brightness.name})',
        (tester) async {
          final fonts = materialFonts();
          if (fonts == null) {
            fail('No material_fonts/Roboto-Regular.ttf in this Flutter SDK');
          }
          await tester.runAsync(() => loadRoboto(fonts));
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = const Size(640, 1136);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);

          final plan = await planWithDraftFrom2027();
          await plan.app.pump(tester);
          await openNewVersionDialog(tester);
          expect(tester.takeException(), isNull);
          expect(find.text(adviceNov28), findsOneWidget);

          final scrollable = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(Scrollable),
          );
          expect(scrollable, findsWidgets);
          final use = dialogButton('Use Jan 1, 2027');
          await tester.scrollUntilVisible(
            use,
            100,
            scrollable: scrollable.first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(use);
          await tester.pumpAndSettle();
          expect(takesEffect(tester), 'Jan 1, 2027');
          expect(adviceBox, findsNothing);
          expect(tester.takeException(), isNull);
          for (final label in ['Cancel', 'Save version']) {
            expect(
              tester.getSize(dialogButton(label)).height,
              greaterThanOrEqualTo(48),
              reason: label,
            );
          }
        },
      );
    }
  });
}
