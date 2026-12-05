// S04-19: "Discard changes?" (D31), for tests that leave a changed form.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';

/// "Discard changes?" showing.
Finder get discardChangesDialog =>
    find.widgetWithText(AlertDialog, DiscardTexts.title);

/// [label] ("Keep editing", "Discard") in the open dialog.
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

/// Expects "Discard changes?" and taps "Discard": a test that leaves a
/// changed form on purpose, after S04-19 made it ask.
Future<void> discardChanges(WidgetTester tester) async {
  expect(discardChangesDialog, findsOneWidget);
  await tester.tap(dialogButton(DiscardTexts.discard));
  await tester.pumpAndSettle();
}

/// Presses the app bar's back on a changed form and discards its changes.
Future<void> pageBackDiscarding(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
  await discardChanges(tester);
}

/// "Discard changes to this shape?" showing (S04-33 AC3).
Finder get discardShapeDialog =>
    find.widgetWithText(AlertDialog, DrawingTexts.discardShapeTitle);

/// Expects "Discard changes to this shape?" and taps "Discard": a test
/// that cancels a changed shape edit on purpose, after S04-33 made it ask.
Future<void> discardShapeChanges(WidgetTester tester) async {
  expect(discardShapeDialog, findsOneWidget);
  await tester.tap(dialogButton(DiscardTexts.discard));
  await tester.pumpAndSettle();
}
