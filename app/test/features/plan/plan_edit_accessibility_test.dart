import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

/// Checks the AC14 guidelines on the screen as it is.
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

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-13 AC14: the Plan screen, each edit step, the new-version dialog and the unsaved-changes card meet the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final plan = await appWithSavedPlan(
          files: ['Plan 2024.PDF', 'IMG_1.jpg'],
        );
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: plan.practices.first,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
        await pumpTall(plan.app, tester);

        await openPlanScreen(tester);
        expect(find.text('Version 1'), findsOneWidget);
        await expectGuidelines(tester, 'Plan screen');

        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        for (final step in [
          'Step 1 of 5: Plan document',
          'Step 2 of 5: Property',
          'Step 3 of 5: Activities',
          'Step 4 of 5: Practices',
          'Step 5 of 5: Review',
        ]) {
          expect(find.text(step), findsOneWidget);
          await expectGuidelines(tester, step);
          if (!step.startsWith('Step 5')) await nextStep(tester);
        }

        await saveChanges(tester);
        expect(find.text('Save as version 2'), findsOneWidget);
        await expectGuidelines(tester, 'New version dialog');
        await tester.tap(find.widgetWithText(TextButton, 'Save version'));
        await tester.pumpAndSettle();
        expect(find.text('Describe what changed'), findsOneWidget);
        await expectGuidelines(tester, 'New version dialog with an error');
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();

        await tapVisible(tester, find.byTooltip('Close'));
        // Nothing in the plan changed, so S03-30 AC2 asks first; "Keep
        // draft" closes as before (S03-30 AC3).
        await tapVisible(tester, find.widgetWithText(TextButton, 'Keep draft'));
        expect(find.text('Unsaved plan changes'), findsOneWidget);
        await expectGuidelines(tester, 'Plan screen with unsaved changes');
      },
    );
  }
}
