// QA round 10: S02-23 AC1, AC2 (D02-50), AC5 and AC6 on the Plan screen,
// beyond the developer's cases: both notices followed at once by "Edit
// plan" again, a second save in a row, Back to Home, the new-version
// dialog's barrier at every corner, and the missing-practices advice
// while the Plan screen loads. Roboto is loaded in this file's isolate for
// the 320 dp cases, so no contrast check runs here.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/plan/plan_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'plan_fixes_test.dart'
    show
        dialogButton,
        expectNextTappableAfter,
        fieldText,
        logWorkUnderV1,
        pickEffectiveDate,
        useScreen;

/// Changes the target species on step 2 and saves from Review.
Future<void> changeAndSave(WidgetTester tester, String species) async {
  await nextStep(tester);
  await tester.enterText(field('Target species'), species);
  await tester.pumpAndSettle();
  await reviewAndSave(tester);
}

Finder logWork() => find.widgetWithText(FloatingActionButton, 'Log work');

void main() {
  group('QA S02-23 AC1 AC2 (D02-50)', () {
    testWidgets(
      'QA S02-23 AC2 AC1: at 320 x 568 dp, "Plan saved as version 2", then at once "Edit plan", a change and "Save changes" (now in place) shows "Plan updated" once, and "Edit plan" then "Next" can be tapped again',
      (tester) async {
        await useScreen(tester, 320, 568);
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await plan.app.pump(tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);
        await tester.enterText(field('What changed'), 'New targets');
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();
        expect(find.text('Plan saved as version 2'), findsOneWidget);

        // Within the first snackbar's 4 seconds: the wizard again, its bar
        // free, then a second save (v2 has no work, so in place).
        await expectNextTappableAfter(tester, 'Plan saved as version 2');
        await tester.enterText(field('Target species'), 'Mule deer');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);
        expect(find.byType(PlanScreen), findsOneWidget);
        expect(appBarText('Plan'), findsOneWidget);
        // The messenger queues the second notice behind the first; neither
        // is on the wizard.
        final notices = find.descendant(
          of: find.byType(PlanScreen),
          matching: find.byType(SnackBar),
        );
        expect(notices, findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Plan updated'), findsOneWidget);
        await expectNextTappableAfter(tester, 'Plan updated');
        expect(await savedVersions(plan.app, plan.property.id), hasLength(2));
      },
    );

    testWidgets(
      'QA S02-23 AC1: at 360 x 640 dp, "Plan updated" then Back from the wizard and Back to Home: Home doesn\'t show it, "Log work" can be tapped, and the Plan screen opened again doesn\'t show it again',
      (tester) async {
        await useScreen(tester, 360, 640);
        final plan = await appWithSavedPlan();
        await plan.app.pump(tester);
        await openEditWizard(tester);
        await changeAndSave(tester, 'Mule deer');
        expect(
          find.descendant(
            of: find.byType(PlanScreen),
            matching: find.text('Plan updated'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(TextButton, 'Edit plan'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        // Leaving the unchanged draft may ask first; either way, back on
        // the Plan screen.
        if (find.byType(AlertDialog).evaluate().isNotEmpty) {
          await tester.tap(
            find
                .descendant(
                  of: find.byType(AlertDialog),
                  matching: find.byType(TextButton),
                )
                .last,
          );
          await tester.pumpAndSettle();
        }
        expect(find.byType(PlanScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(PlanScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.text('Plan updated'), findsNothing);
        expect(logWork().hitTestable(), findsOneWidget);

        await openPlanScreen(tester);
        expect(find.byType(PlanScreen), findsOneWidget);
        expect(find.text('Plan updated'), findsNothing);
      },
    );

    testWidgets(
      'QA S02-23 AC1 (D01-5 still): with "Plan updated" waiting, Home\'s own notice and the Plan screen\'s stay apart',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await changeAndSave(tester, 'Mule deer');
        expect(
          find.descendant(
            of: find.byType(PlanScreen),
            matching: find.text('Plan updated'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(SnackBar),
          ),
          findsNothing,
        );
      },
    );
  });

  group('QA S02-23 AC5: the new-version dialog', () {
    testWidgets(
      'QA S02-23 AC5: at 320 x 568 dp, taps at each corner and each side of the barrier keep the dialog open with its date and note; Cancel saves nothing',
      (tester) async {
        await useScreen(tester, 320, 568);
        final plan = await appWithSavedPlan();
        await logWorkUnderV1(plan);
        await plan.app.pump(tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);
        await pickEffectiveDate(tester, '07/01/2026');
        final note = 'A note ${'x' * 480}';
        await tester.enterText(field('What changed'), note);
        await tester.pumpAndSettle();

        final dialog = tester.getRect(find.byType(AlertDialog));
        for (final point in [
          const Offset(2, 2),
          const Offset(318, 2),
          const Offset(2, 566),
          const Offset(318, 566),
          Offset(160, (dialog.top / 2).clamp(1, 567)),
          Offset(160, ((dialog.bottom + 568) / 2).clamp(1, 567)),
        ]) {
          if (dialog.contains(point)) continue;
          await tester.tapAt(point);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget, reason: '$point');
        }
        expect(fieldText(tester, 'Takes effect'), 'Jul 1, 2026');
        expect(fieldText(tester, 'What changed'), note);

        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
      },
    );
  });

  group('QA S02-23 AC6: the Plan screen while it loads', () {
    final advice = find.byKey(const ValueKey('missing-practices'));

    testWidgets(
      'QA S02-23 AC6: with a practice under every ticked activity, no frame shows the missing-practices advice while the Plan screen loads',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [
            burning(),
            spotlightCounts(),
            hogControl(),
            waterChecks(),
          ],
        );
        await pumpTall(plan.app, tester);
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View plan'));
        var sawScreen = false;
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          sawScreen |= find.byType(PlanScreen).evaluate().isNotEmpty;
          expect(advice, findsNothing, reason: 'frame $frame');
        }
        await tester.pumpAndSettle();
        expect(sawScreen, isTrue);
        expect(find.text('Water source checks'), findsOneWidget);
        expect(advice, findsNothing);
      },
    );

    testWidgets(
      'QA S02-23 AC6: with Supplemental water missing, the advice shows only once the practices have loaded, never with an empty list',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [burning(), spotlightCounts(), hogControl()],
          extraActivities: [Activity.supplementalWater],
        );
        await pumpTall(plan.app, tester);
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View plan'));
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (advice.evaluate().isNotEmpty) {
            // Only the right text, and the practices are there with it.
            expect(
              find.descendant(
                of: advice,
                matching: find.textContaining('Supplemental water has no'),
              ),
              findsOneWidget,
              reason: 'frame $frame',
            );
            expect(
              find.descendant(
                of: planActivity(Activity.habitatControl),
                matching: find.text('Prescribed burning'),
              ),
              findsOneWidget,
              reason: 'frame $frame',
            );
          }
        }
        await tester.pumpAndSettle();
        expect(advice, findsOneWidget);
      },
    );

    testWidgets(
      'QA S02-23 AC6: 3 ticked activities with one missing show the coverage banner (counting 3) and the advice, banner first',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [burning(), hogControl()],
          extraActivities: [Activity.census],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        final banner = find.textContaining('This plan covers');
        expect(banner, findsOneWidget);
        expect(find.textContaining('This plan covers 3 '), findsOneWidget);
        expect(
          find.descendant(
            of: advice,
            matching: find.text(
              "Census counts has no practice yet, so it can't count toward "
              '3-of-7. Edit the plan to add one, or untick it.',
            ),
          ),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(banner).dy,
          lessThan(tester.getTopLeft(advice).dy),
        );
      },
    );

    testWidgets(
      'QA S02-23 AC6: a plan whose every ticked activity lacks a practice (none saved) lists all of them in one advice',
      (tester) async {
        final plan = await appWithSavedPlan(
          practices: [],
          extraActivities: [
            Activity.habitatControl,
            Activity.predatorControl,
            Activity.supplementalWater,
            Activity.census,
          ],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        expect(
          find.descendant(
            of: advice,
            matching: find.text(
              'Habitat control, Predator control, Supplemental water and '
              "Census counts have no practices yet, so they can't count "
              'toward 3-of-7. Edit the plan to add practices, or untick them.',
            ),
          ),
          findsOneWidget,
        );
      },
    );
  });
}
