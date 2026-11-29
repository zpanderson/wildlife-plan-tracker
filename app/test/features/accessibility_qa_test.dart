// QA probes for NFR-5 (CLAUDE.md: touch targets of at least 48 dp, light
// and dark themes) on the S01-7 to S01-9 screens. Not acceptance criteria.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../support/test_app.dart';

Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('labeled tap target', labeledTapTargetGuideline),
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

Future<(TestApp, PlanVersion)> appAtStep(int step) async {
  final app = TestApp();
  final property = await app.addProperty('Home Ranch', county: 'Llano');
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      startYear: const Value(2026),
      activities: const Value([Activity.habitatControl, Activity.census]),
      importStep: Value(step),
    ),
  );
  for (final activity in [Activity.habitatControl, Activity.census]) {
    await app.plans.addPractice(
      draft.id,
      PracticeFields(
        activity: activity,
        description: activity.label,
        unit: PracticeUnit.acres,
        location: 'North pasture',
      ),
    );
  }
  return (app, draft);
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S01-7 to S01-9 NFR-5: Home, the property form, every wizard step and the editor meet the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (app, _) = await appAtStep(1);
        await app.pump(tester);
        await expectGuidelines(tester, 'Home with a draft');

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit property'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Add account number'));
        expect(appBarText('Edit property'), findsOneWidget);
        await expectGuidelines(tester, 'Edit property');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        await tapVisible(tester, find.text('Continue'));
        await expectGuidelines(tester, 'Step 1');
        await tapVisible(tester, find.text('Continue without a document'));
        await expectGuidelines(tester, 'Step 2');
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        await expectGuidelines(tester, 'Step 3');
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        await expectGuidelines(tester, 'Step 4');
        await tapVisible(tester, find.text('Habitat control').last);
        expect(appBarText('Edit practice'), findsOneWidget);
        await expectGuidelines(tester, 'Practice editor');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        await expectGuidelines(tester, 'Step 5');
      },
    );
  }
}
