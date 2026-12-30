// S02-22 AC8: a Warm-season food plots added from the version 2 catalog
// (Mar-May) keeps its window under version 3 (S02-3 AC7). Its window no
// longer equals the catalog's default, so S02-19 AC9's catalog window
// advice doesn't show for it; one added from version 3 gets Apr-May and the
// advice.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

Finder catalogAdvice() => find.byKey(const ValueKey('catalog-window-advice'));

int? monthValue(WidgetTester tester, String label) => tester
    .state<FormFieldState<int>>(
      find.widgetWithText(DropdownButtonFormField<int>, label),
    )
    .value;

void main() {
  testWidgets(
    'S02-22 AC8: a version 2 Warm-season food plots keeps Mar–May with no catalog window advice; one added from version 3 gets Apr–May and the advice',
    (tester) async {
      useTallScreen(tester);
      final catalog = diskCatalog();
      // Version 3's window, kept by version 4 (S03-32 AC3), version 5
      // (S06-16 AC1) and version 6 (S08-9, 2026-12-21).
      // S11-4 (2026-12-23): version 7, with the same window.
      // S12-1 (2026-12-23): version 8, and S13-2: version 9, with the same window.
      expect(catalog.version, 10);
      expect(
        catalog.byKey('food_plots_warm_season')!.defaultWindow,
        TimingWindow(4, 5),
      );

      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      final draft = await app.plans.getOrCreateDraft(property.id);
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.supplementalFood]),
          importStep: Value(4),
        ),
      );
      // Added while version 2 was bundled: its default then was Mar-May.
      final saved = await app.plans.addPractice(
        draft.id,
        PracticeFields(
          activity: Activity.supplementalFood,
          description: 'Warm-season food plots',
          unit: PracticeUnit.acres,
          catalogKey: 'food_plots_warm_season',
          window: TimingWindow(3, 5),
        ),
      );

      await app.pump(tester);
      await tapVisible(tester, find.text('Continue'));
      await tapVisible(tester, find.text('Warm-season food plots'));
      expect(appBarText('Edit practice'), findsOneWidget);
      expect(monthValue(tester, 'Window starts'), 3);
      expect(monthValue(tester, 'Window ends'), 5);
      expect(catalogAdvice(), findsNothing);

      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
      final stored = (await app.plans.getPractices(draft.id)).single;
      expect(stored.id, saved.id);
      expect(stored.windowStartMonth, 3);
      expect(stored.windowEndMonth, 5);

      // Added now, from version 3.
      await tapVisible(tester, find.text('Add from catalog'));
      await tapVisible(tester, find.text('Warm-season food plots'));
      expect(appBarText('Add practice'), findsOneWidget);
      expect(monthValue(tester, 'Window starts'), 4);
      expect(monthValue(tester, 'Window ends'), 5);
      expect(catalogAdvice(), findsOneWidget);
    },
  );
}
