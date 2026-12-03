// QA, Sprint 3 round 4: S03-26 on the Backup and restore screen, with the
// fake service: Back while it works, and what a failure that isn't a
// BackupException shows.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/backup.dart';

import '../../support/test_app.dart';

Finder _button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

Future<void> _open(WidgetTester tester, TestApp app) async {
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Backup and restore'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('QA S03-26 AC6: Back (the system button and the AppBar\'s) '
      'does nothing while a restore runs, and works again after a failure', (
    tester,
  ) async {
    final app = TestApp();
    app.backup
      ..restoreGate = Completer()
      ..restoreFails = BackupProblem.restoreFailed;
    await _open(tester, app);
    await tester.tap(_button('Restore from a backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Replace'));
    await tester.pump();
    expect(find.text('Restoring the backup…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
    app.backup.restoreGate!.complete();
    await tester.pumpAndSettle();
    expect(
      find.text(
        "The backup couldn't be restored. Nothing on this phone was changed.",
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Backup and restore'), findsNothing);
  });

  testWidgets('QA S03-26 AC7: a restore that can\'t finish says to open the '
      'app again, and stays on the screen', (tester) async {
    final app = TestApp();
    app.backup.restoreFails = BackupProblem.restoreIncomplete;
    await _open(tester, app);
    await tester.tap(_button('Restore from a backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Replace'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        // The wording QA suggested in round 4: "finish restoring".
        "The restore couldn't finish. Close the app and open it again to "
        'finish restoring.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
  });
}
