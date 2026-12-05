// S04-29 AC1 (carried-over item 8, observation 82; S03-31, PLN-3): the
// Remove dialog names a plan file as step 1's list does, "B.pdf (deleted)"
// once its document row is deleted.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'deleted_plan_files_widget_test.dart' show planWithDeletedB, rowTitles;

Finder _dialogTitle(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> _cancel(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, 'Cancel'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'S04-29 AC1: Remove on "B.pdf (deleted)" asks "Remove B.pdf (deleted)?", '
    'the name the list shows; A.pdf, not deleted, keeps "Remove A.pdf?"',
    (tester) async {
      final plan = await planWithDeletedB();
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);

      await fileOption(tester, 'B.pdf (deleted)', 'Remove');
      expect(_dialogTitle('Remove B.pdf (deleted)?'), findsOneWidget);
      expect(_dialogTitle('Remove B.pdf?'), findsNothing);
      await _cancel(tester);
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);

      await fileOption(tester, 'A.pdf', 'Remove');
      expect(_dialogTitle('Remove A.pdf?'), findsOneWidget);
      await _cancel(tester);
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);
    },
  );

  testWidgets('S04-29 AC1: a B.pdf that isn\'t deleted keeps "Remove B.pdf?"', (
    tester,
  ) async {
    final plan = await appWithSavedPlan(files: const ['A.pdf', 'B.pdf']);
    await pumpTall(plan.app, tester);
    await openEditWizard(tester);
    expect(rowTitles(tester), ['A.pdf', 'B.pdf']);

    await fileOption(tester, 'B.pdf', 'Remove');
    expect(_dialogTitle('Remove B.pdf?'), findsOneWidget);
    await _cancel(tester);
  });
}
