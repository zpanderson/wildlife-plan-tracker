import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/features/plan/plan_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

/// The texts under [finder], in tree order.
List<String?> textsIn(WidgetTester tester, Finder finder) => tester
    .widgetList<Text>(find.descendant(of: finder, matching: find.byType(Text)))
    .map((t) => t.data)
    .toList();

void main() {
  group('Plan screen (AC1)', () {
    testWidgets(
      'S02-13 AC1: "View plan" in Home\'s menu opens "Plan" at /properties/<id>/plan with the version, fields, document, banner and practices',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(appBarText('Plan'), findsOneWidget);
        final location = GoRouterState.of(
          tester.element(find.byType(PlanScreen)),
        ).uri.path;
        expect(location, '/properties/${plan.property.id}/plan');

        expect(find.text('Version 1'), findsOneWidget);
        expect(find.text('In effect from Jan 1, 2026'), findsOneWidget);
        expect(find.textContaining('What changed'), findsNothing);
        expect(find.text('Plan years'), findsOneWidget);
        expect(find.text('2026 onward'), findsOneWidget);
        expect(find.text('Target species'), findsOneWidget);
        expect(find.text('White-tailed deer, Bobwhite quail'), findsOneWidget);
        expect(find.text('Prepared by'), findsOneWidget);
        expect(find.text('Hill Country Wildlife Services'), findsOneWidget);
        expect(find.text('Plan document'), findsOneWidget);
        expect(planDocumentValue('Plan 2024.PDF'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Open'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'View files'), findsNothing);

        // Two activities: the error-level coverage Recommendation (PLN-12).
        expect(
          find.text(
            "This plan covers 2 of the 7 activities. It doesn't meet the "
            'minimum of 3.',
          ),
          findsOneWidget,
        );
        expect(find.text('Recommendation'), findsOneWidget);

        // S08-8 P1 (2026-12-21): plain words: "200 acres a year", the
        // window when there is one, the frequency only when it isn't once
        // (was "200 acres · Dec–Mar · Once").
        expect(textsIn(tester, planActivity(Activity.habitatControl)), [
          'Habitat control',
          'Prescribed burning',
          '200 acres a year',
          ' · ',
          'Dec–Mar',
          // S15-9 (2026-12-25): where it is done is a row that opens
          // "Choose places".
          'Places',
          'North pasture',
        ]);
        expect(textsIn(tester, planActivity(Activity.census)), [
          'Census counts',
          'Spotlight counts',
          'No target amount',
          ' · ',
          'Aug–Oct',
          ' · ',
          '3 times a year',
          'Places',
          'None on the map yet',
        ]);
        final habitatTop = tester.getTopLeft(
          planActivity(Activity.habitatControl),
        );
        final censusTop = tester.getTopLeft(planActivity(Activity.census));
        expect(habitatTop.dy, lessThan(censusTop.dy));
      },
    );

    testWidgets(
      'S02-13 AC1: with one file, "Open" opens it with DocumentOpener',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        await tapVisible(tester, find.widgetWithText(TextButton, 'Open'));

        expect(plan.app.opener.calls, hasLength(1));
        expect(plan.app.opener.calls.single.path, endsWith('.pdf'));
        expect(plan.app.opener.calls.single.mimeType, 'application/pdf');
      },
    );

    testWidgets(
      'S02-13 AC1: with a document and 3 page photos, "View files" opens "Plan files", where each file opens on its own',
      (tester) async {
        final plan = await appWithSavedPlan(
          files: ['Plan 2024.PDF', 'IMG_1.jpg', 'IMG_2.jpg', 'IMG_3.jpg'],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(
          planDocumentValue('1 document and 3 page photos'),
          findsOneWidget,
        );
        expect(find.widgetWithText(TextButton, 'Open'), findsNothing);
        await tapVisible(tester, find.widgetWithText(TextButton, 'View files'));

        expect(find.text('Plan files'), findsOneWidget);
        for (final name in [
          'Plan 2024.PDF',
          'IMG_1.jpg',
          'IMG_2.jpg',
          'IMG_3.jpg',
        ]) {
          expect(find.text(name), findsOneWidget);
        }
        await tester.tap(find.text('IMG_2.jpg'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsNothing);
        expect(plan.app.opener.calls, hasLength(1));
        expect(plan.app.opener.calls.single.mimeType, 'image/jpeg');
        final ids = [
          for (final d in await plan.app.planDocuments.documentsFor(
            plan.version.id,
          ))
            d.id,
        ];
        expect(plan.app.opener.calls.single.path, contains(ids[2]));
      },
    );

    testWidgets(
      'S02-13 AC1 (S09-7): with no file, no "Plan document" row and no button, but "Add plan details"',
      (tester) async {
        final plan = await appWithSavedPlan(files: const []);
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        // S09-7 (2026-12-21; P2): no file, no "Plan document" row; the
        // card offers "Add plan details" instead.
        expect(find.text('Plan document'), findsNothing);
        expect(find.text('No document attached'), findsNothing);
        expect(find.byKey(const ValueKey('add-plan-details')), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Open'), findsNothing);
        expect(find.widgetWithText(TextButton, 'View files'), findsNothing);
      },
    );

    testWidgets(
      'S02-13 AC1: a plan covering 4 activities shows no coverage banner',
      (tester) async {
        final four = await appWithSavedPlan(
          practices: [
            burning(),
            hogControl(),
            waterChecks(),
            spotlightCounts(),
          ],
        );
        await pumpTall(four.app, tester);
        await openPlanScreen(tester);
        expect(find.textContaining('This plan covers'), findsNothing);
        expect(find.text('Recommendation'), findsNothing);
      },
    );

    testWidgets(
      'S02-13 AC1, S02-9 AC6: "Prepared by" shows the owners when the box is ticked, and the new names after they change',
      (tester) async {
        final plan = await appWithSavedPlan(preparedByOwner: true);
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        expect(find.text('Jane Doe (landowner)'), findsOneWidget);

        // Owners are rows since S03-29.
        await plan.app.owners.setOwners(plan.property.id, [
          for (final row in await plan.app.owners.getForProperty(
            plan.property.id,
          ))
            OwnerFields.of(row),
          const OwnerFields(name: 'John Doe'),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('Jane Doe and John Doe (landowners)'), findsOneWidget);
      },
    );

    testWidgets('S02-13 AC1: without a saved plan, Home has no "View plan"', (
      tester,
    ) async {
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      await pumpTall(app, tester);

      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      expect(find.text('Edit property'), findsOneWidget);
      expect(find.text('View plan'), findsNothing);
    });
  });

  group('Version header (AC2)', () {
    testWidgets(
      'S02-13 AC2: v2 in effect from Jul 1, 2026 shows "Version 2", its date and "What changed: Dropped burning"',
      (tester) async {
        final plan = await appWithSavedPlan(
          now: DateTime.utc(2026, 11, 29, 18),
        );
        await saveSecondVersion(
          plan,
          effectiveFrom: DateTime.utc(2026, 7, 1),
          note: 'Dropped burning',
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('Version 1'), findsNothing);
        expect(find.text('In effect from Jul 1, 2026'), findsOneWidget);
        expect(find.text('What changed: Dropped burning'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-13 AC2: v2 taking effect on Jan 1, 2027, seen on Nov 29, 2026, reads "Takes effect Jan 1, 2027"',
      (tester) async {
        final plan = await appWithSavedPlan(
          now: DateTime.utc(2026, 11, 29, 18),
        );
        await saveSecondVersion(
          plan,
          effectiveFrom: DateTime.utc(2027, 1, 1),
          note: 'Added food plots',
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('Takes effect Jan 1, 2027'), findsOneWidget);
        expect(find.textContaining('In effect from'), findsNothing);
        expect(find.text('What changed: Added food plots'), findsOneWidget);
      },
    );
  });

  group('Unsaved changes (AC6)', () {
    testWidgets(
      'S02-13 AC6: after the wizard is closed, the Plan screen shows "Unsaved plan changes"; "Continue editing" reopens the saved step; Home has no import card',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await nextStep(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        await tapVisible(tester, find.byTooltip('Close'));
        // Nothing in the plan changed, so S03-30 AC2 asks first; "Keep
        // draft" closes as before (S03-30 AC3).
        await tapVisible(tester, find.widgetWithText(TextButton, 'Keep draft'));

        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsOneWidget);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect(
          find.widgetWithText(FilledButton, 'Continue editing'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(OutlinedButton, 'Discard changes'),
          findsOneWidget,
        );

        // Opened again from Home, the card is still there.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Plan import in progress'), findsNothing);
        expect(find.text('Continue'), findsNothing);
        await openPlanScreen(tester);
        expect(find.text('Unsaved plan changes'), findsOneWidget);

        await tapVisible(tester, find.text('Continue editing'));
        expect(appBarText('Edit plan'), findsOneWidget);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-13 AC6: "Discard changes" on the card asks, then removes the card and keeps the saved plan',
      (tester) async {
        final plan = await appWithSavedPlan();
        await plan.app.plans.startEdit(plan.property.id);
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        expect(find.text('Unsaved plan changes'), findsOneWidget);
        expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);

        await tapVisible(tester, find.text('Discard changes'));
        expect(find.text('Discard your plan changes?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Discard'));
        await tester.pumpAndSettle();

        expect(find.text('Unsaved plan changes'), findsNothing);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
        expect(find.text('Version 1'), findsOneWidget);
        expect(planDocumentValue('Plan 2024.PDF'), findsOneWidget);
      },
    );
  });

  group('S09-7: the plan\'s details card (P2)', () {
    testWidgets('S09-7 P2: with every detail set, the card lists them and '
        'offers no link', (tester) async {
      final plan = await appWithSavedPlan();
      await pumpTall(plan.app, tester);
      await openPlanScreen(tester);
      final card = find.byKey(const ValueKey('plan-details'));
      for (final label in [
        'Plan years',
        'Target species',
        'Prepared by',
        'Plan document',
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(find.byKey(const ValueKey('add-plan-details')), findsNothing);
    });

    testWidgets('S09-7 P2: an unset detail isn\'t shown as "Not set" or "No '
        'document attached"; one "Add plan details" opens Edit plan', (
      tester,
    ) async {
      final plan = await appWithSavedPlan(files: const []);
      await pumpTall(plan.app, tester);
      await openPlanScreen(tester);
      expect(find.text('Not set'), findsNothing);
      expect(find.text('No document attached'), findsNothing);
      final link = find.byKey(const ValueKey('add-plan-details'));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('plan-details')),
          matching: link,
        ),
        findsOneWidget,
      );
      expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(appBarText('Edit plan'), findsOneWidget);
    });
  });
}
