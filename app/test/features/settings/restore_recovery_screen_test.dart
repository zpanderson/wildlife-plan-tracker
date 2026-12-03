// S03-26 AC7, observation 54: a restore that can't finish never leaves the
// app on a mix. On the Backup and restore screen, the message stays and
// Back is blocked; at the start, the restore recovery screen shows instead
// of the app.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/domain/backup.dart'
    show databaseEntryName;
import 'package:wildlife_plan_tracker/features/settings/backup_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/restore_recovery_screen.dart';

import '../../support/test_app.dart';

Finder _button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

Future<void> _replace(WidgetTester tester, TestApp app) async {
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Backup and restore'));
  await tester.pumpAndSettle();
  await tester.tap(_button('Restore from a backup'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, 'Replace'));
  await tester.pumpAndSettle();
}

void main() {
  group('S03-26 AC7 observation 54: on the Backup and restore screen', () {
    testWidgets('S03-26 AC7: a restore that can\'t finish says "finish '
        'restoring", keeps the message on the screen, and blocks Back, so '
        'the app\'s closed data is never shown', (tester) async {
      final app = TestApp();
      app.backup.restoreFails = BackupProblem.restoreIncomplete;
      await _replace(tester, app);
      expect(
        find.text(
          "The restore couldn't finish. Close the app and open it again to "
          'finish restoring.',
        ),
        findsOneWidget,
      );
      expect(restoreIncompleteMessage, contains('finish restoring'));
      expect(
        backupProblemMessage(BackupProblem.restoreIncomplete),
        restoreIncompleteMessage,
      );
      // Not a snackbar that goes away: the screen holds only the message.
      expect(find.byType(SnackBar), findsNothing);
      expect(_button('Restore from a backup'), findsNothing);
      expect(_button('Export a backup'), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
    });

    testWidgets('S03-26 AC6 D03-52: an error from the restore that isn\'t a '
        'BackupException is never shown as "Nothing on this phone was '
        'changed."', (tester) async {
      final app = TestApp();
      app.backup.restoreThrows = StateError('after the swap');
      await _replace(tester, app);
      expect(
        find.text(
          "The backup couldn't be restored. Nothing on this phone was "
          'changed.',
        ),
        findsNothing,
      );
      expect(find.text(restoreIncompleteMessage), findsOneWidget);
    });
  });

  group('S03-26 AC7 observation 54: the restore recovery screen', () {
    late Directory folder;
    late FakeShareSheet share;
    late List<String> calls;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('s03_26_recovery_screen_');
      share = FakeShareSheet();
      calls = [];
    });

    tearDown(() => folder.deleteSync(recursive: true));

    Future<void> pump(WidgetTester tester, RestoreRecovery recovery) =>
        tester.pumpWidget(
          RestoreRecoveryApp(
            recovery: recovery,
            onTryAgain: () async => calls.add('try again'),
            onContinue: () => calls.add('continue'),
            shareSheet: share,
            appFolder: () async => folder,
            title: 'Wildlife Plan Tracker',
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
          ),
        );

    testWidgets('S03-26 AC7: stuck, it says the data won\'t open until the '
        'restore finishes or is undone, shows the error, and offers Try '
        'again and Share database file', (tester) async {
      await pump(
        tester,
        const RestoreRecovery(RecoveryResult.stuck, 'disk error'),
      );
      expect(
        find.widgetWithText(AppBar, "The restore couldn't finish"),
        findsOneWidget,
      );
      expect(find.text(restoreStuckText), findsOneWidget);
      expect(find.text('disk error'), findsOneWidget);
      expect(_button('Continue'), findsNothing);
      await tester.tap(_button('Try again'));
      await tester.pumpAndSettle();
      expect(calls, ['try again']);
    });

    testWidgets('S03-26 AC7: Share database file shares the copy of the '
        'phone\'s data from before the restore, or the database without '
        'one; with neither, it says it couldn\'t', (tester) async {
      await pump(tester, const RestoreRecovery(RecoveryResult.stuck));
      // The file is looked for on the disk, outside the test's fake time.
      // The tap disables the buttons at once (the screen is busy) until the
      // share has finished or failed, so this waits for that, however long
      // the disk takes, rather than for a fixed time (observation 90).
      bool busy() => !tester
          .widget<ButtonStyleButton>(_button('Share database file'))
          .enabled;
      Future<void> tapShare() async {
        await tester.runAsync(
          () async => tester.tap(_button('Share database file')),
        );
        await tester.pump();
        final deadline = DateTime.now().add(const Duration(seconds: 30));
        while (busy()) {
          expect(DateTime.now().isBefore(deadline), isTrue, reason: 'share');
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 500));
      }

      await tapShare();
      expect(share.shared, isEmpty);
      expect(
        find.text("The database file couldn't be shared."),
        findsOneWidget,
      );

      final database = File(p.join(folder.path, databaseEntryName))
        ..writeAsStringSync('db');
      await tapShare();
      expect(share.shared.last, (
        path: database.path,
        mimeType: 'application/vnd.sqlite3',
      ));

      final copy = File(p.join(folder.path, beforeRestoreName))
        ..writeAsStringSync('copy');
      await tapShare();
      expect(share.shared.last.path, copy.path);
    });

    testWidgets('S03-26 AC7: undone, it says the phone\'s data was put back, '
        'and Continue opens the app', (tester) async {
      await pump(
        tester,
        const RestoreRecovery(RecoveryResult.rolledBack, 'open failed'),
      );
      expect(
        find.widgetWithText(AppBar, "The backup wasn't restored"),
        findsOneWidget,
      );
      expect(find.text(restoreUndoneText), findsOneWidget);
      expect(_button('Share database file'), findsNothing);
      expect(_button('Try again'), findsNothing);
      await tester.tap(_button('Continue'));
      await tester.pumpAndSettle();
      expect(calls, ['continue']);
    });
  });
}
