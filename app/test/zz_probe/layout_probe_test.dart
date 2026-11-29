import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../support/home_helpers.dart';
import '../support/test_app.dart';

void main() {
  for (final width in [320.0, 412.0]) {
    testWidgets('probe $width', (tester) async {
      tester.view.physicalSize = Size(width * 2, 1800 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final long = 'Controlling exotic or invasive species along the river bottom and creek';
      final (app, property, practices) = await appWithPlan([
        practiceFields(long, Activity.habitatControl, target: 1250.75, location: 'North pasture by the old windmill and the county road'),
        practiceFields('Fence-line management', Activity.supplementalShelter, unit: PracticeUnit.miles),
        practiceFields('Spotlight counts', Activity.census, unit: PracticeUnit.each),
      ], startYear: 2024, now: DateTime.utc(2026, 10, 3, 12));
      await app.logWork(propertyId: property.id, practice: practices[0], date: DateTime.utc(2026, 3, 1), amount: 1000.25);
      await app.logWork(propertyId: property.id, activity: Activity.supplementalWater, date: DateTime.utc(2026, 4, 1), description: long, amount: 123456.78, unit: PracticeUnit.gallons);
      await app.logWork(propertyId: property.id, practice: practices[2], date: DateTime.utc(2025, 12, 31));
      await app.pump(tester);
      await expectLater(find.byType(WildlifePlanTrackerApp), matchesGoldenFile('home_$width.png'));
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(WildlifePlanTrackerApp), matchesGoldenFile('entries_$width.png'));
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(WildlifePlanTrackerApp), matchesGoldenFile('pick_$width.png'));
      await tester.tap(find.text(long).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(SwitchListTile, 'Date range'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(WildlifePlanTrackerApp), matchesGoldenFile('form_$width.png'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unplanned work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supplemental shelter'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(WildlifePlanTrackerApp), matchesGoldenFile('unplanned_$width.png'));
    });
  }
}
