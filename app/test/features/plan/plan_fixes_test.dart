// S02-23 batch 1 on the Plan screen and the "Edit plan" wizard: "Plan
// updated" and "Plan saved as version 2" stay on the Plan screen (D02-50),
// and the new-version dialog doesn't close on a tap outside it
// (observation 87). The 320 dp tests load Roboto for this file's isolate,
// so the AC6 contrast checks are in plan_screen_advice_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/features/plan/plan_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'plan_edit_qa_test.dart' show loadRoboto, materialFonts;

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

/// Sets the screen to [width] x [height] dp, with Roboto, so text has real
/// widths rather than the test font's square glyphs.
Future<void> useScreen(WidgetTester tester, double width, double height) async {
  final fonts = materialFonts();
  if (fonts == null) {
    fail('No material_fonts/Roboto-Regular.ttf in this Flutter SDK');
  }
  await tester.runAsync(() => loadRoboto(fonts));
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Logs 20 acres of [plan]'s first practice on Mar 10, 2026, under v1, so
/// "Save changes" saves a new version.
Future<void> logWorkUnderV1(SavedPlan plan) async {
  await plan.app.logWork(
    propertyId: plan.property.id,
    practice: plan.practices.first,
    date: DateTime.utc(2026, 3, 10),
    amount: 20,
  );
}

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
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    date,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('OK'),
    ),
  );
  await tester.pumpAndSettle();
}

/// With [message] just shown on the Plan screen, taps "Edit plan" and
/// checks the wizard's "Next" takes the tap at once: the snackbar stays in
/// the Plan screen, under the wizard.
Future<void> expectNextTappableAfter(
  WidgetTester tester,
  String message,
) async {
  final notice = find.descendant(
    of: find.byType(PlanScreen),
    matching: find.text(message),
  );
  expect(notice, findsOneWidget);
  await tester.tap(find.widgetWithText(TextButton, 'Edit plan'));
  await tester.pumpAndSettle();
  expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
  expect(find.text(message).hitTestable(), findsNothing);
  final next = find.widgetWithText(FilledButton, 'Next');
  expect(next.hitTestable(), findsOneWidget);
  await tester.tap(next);
  await tester.pumpAndSettle();
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
}

void main() {
  group('S02-23 AC1 AC2 (D02-50): the save notices stay on the Plan screen', () {
    for (final (width, height) in [(360.0, 640.0), (320.0, 568.0)]) {
      final size = '${width.toInt()} x ${height.toInt()} dp';

      testWidgets(
        'S02-23 AC1: right after "Plan updated", "Edit plan" then "Next" can be tapped at $size',
        (tester) async {
          await useScreen(tester, width, height);
          final plan = await appWithSavedPlan();
          await plan.app.pump(tester);
          await openEditWizard(tester);
          await nextStep(tester);
          await tester.enterText(field('Target species'), 'Mule deer');
          await tester.pumpAndSettle();
          await reviewAndSave(tester);
          expect(appBarText('Plan'), findsOneWidget);

          await expectNextTappableAfter(tester, 'Plan updated');
        },
      );

      testWidgets(
        'S02-23 AC2: right after "Plan saved as version 2", "Edit plan" then "Next" can be tapped at $size',
        (tester) async {
          await useScreen(tester, width, height);
          final plan = await appWithSavedPlan();
          await logWorkUnderV1(plan);
          await plan.app.pump(tester);
          await openEditWizard(tester);
          await reviewAndSave(tester);
          await tester.enterText(field('What changed'), 'New targets');
          await tester.pumpAndSettle();
          await tester.tap(dialogButton('Save version'));
          await tester.pumpAndSettle();
          expect(appBarText('Plan'), findsOneWidget);
          expect(find.text('Version 2'), findsOneWidget);

          await expectNextTappableAfter(tester, 'Plan saved as version 2');
        },
      );
    }

    testWidgets(
      'S02-23 AC2: the wizard opened on its own at /properties/<id>/plan/edit lands on the Plan screen, which shows "Plan updated"',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        GoRouter.of(tester.element(find.byType(Scaffold).first))
            .go('/properties/${plan.property.id}/plan/edit');
        await tester.pumpAndSettle();
        expect(appBarText('Edit plan'), findsOneWidget);
        await reviewAndSave(tester);

        expect(find.byType(PlanScreen), findsOneWidget);
        expect(appBarText('Plan'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(PlanScreen),
            matching: find.text('Plan updated'),
          ),
          findsOneWidget,
        );
        // Shown once: after it times out, it doesn't come back.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Plan updated'), findsNothing);
      },
    );
  });

  group('S02-23 AC5 (observation 87): the new-version dialog', () {
    testWidgets(
      'S02-23 AC5: a tap outside the dialog keeps it open with the date and note; Back and Cancel close it and save nothing',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);
        expect(find.text('Save as version 2'), findsOneWidget);
        await pickEffectiveDate(tester, '07/01/2026');
        await tester.enterText(field('What changed'), 'New targets');
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(fieldText(tester, 'Takes effect'), 'Jul 1, 2026');
        expect(fieldText(tester, 'What changed'), 'New targets');

        // The system Back button still closes it, as "Cancel" does.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);

        await saveChanges(tester);
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
      },
    );

    testWidgets(
      'S02-23 AC5: with work logged, "Save changes" tapped twice opens one dialog that stays open',
      (tester) async {
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toReview(tester);
        final save = find.widgetWithText(FilledButton, 'Save changes');
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        final where = tester.getCenter(save);

        await tester.tapAt(where);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(where);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        // Once the dialog is up, a second tap there lands outside it.
        await tester.tapAt(where);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Save as version 2'), findsOneWidget);
      },
    );
  });
}
