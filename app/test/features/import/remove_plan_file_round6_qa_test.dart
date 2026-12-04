// QA round 6 (v0.4.0), S04-29 AC1: the Remove dialog names a deleted plan
// file as step 1's list does. Also: Remove confirmed removes it, a very
// long deleted name, and "Remove all" (counts files, unchanged).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'deleted_plan_files_widget_test.dart'
    show deleteDocument, planWithDeletedB, rowTitles;

Finder _dialogTitle(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> _tapInDialog(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('QA S04-29 AC1: "Remove B.pdf (deleted)?" confirmed removes '
      'the deleted file from step 1, and A.pdf stays', (tester) async {
    final plan = await planWithDeletedB();
    await pumpTall(plan.app, tester);
    await openEditWizard(tester);
    await fileOption(tester, 'B.pdf (deleted)', 'Remove');
    expect(_dialogTitle('Remove B.pdf (deleted)?'), findsOneWidget);
    await _tapInDialog(tester, 'Remove');
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
    expect(rowTitles(tester), ['A.pdf']);
  });

  testWidgets('QA S04-29 AC1: a very long deleted file name: the title is '
      'the whole name the list shows, with "(deleted)", and nothing '
      'overflows', (tester) async {
    final long = '${'North pasture brush management plan ' * 4}2026.pdf';
    final plan = await appWithSavedPlan(files: ['A.pdf', long]);
    await deleteDocument(plan.app, plan.version.id, long);
    await pumpTall(plan.app, tester);
    await openEditWizard(tester);
    expect(rowTitles(tester), ['A.pdf', '$long (deleted)']);
    await fileOption(tester, '$long (deleted)', 'Remove');
    expect(_dialogTitle('Remove $long (deleted)?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _tapInDialog(tester, 'Cancel');
    expect(rowTitles(tester), ['A.pdf', '$long (deleted)']);
  });

  testWidgets('QA S04-29 AC1: "Remove all" still counts the files, the '
      'deleted one included', (tester) async {
    final plan = await planWithDeletedB();
    await pumpTall(plan.app, tester);
    await openEditWizard(tester);
    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Remove all'));
    expect(_dialogTitle('Remove all 2 files?'), findsOneWidget);
    await _tapInDialog(tester, 'Cancel');
  });
}
