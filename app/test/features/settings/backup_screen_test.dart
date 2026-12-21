import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/domain/backup.dart';
import 'package:wildlife_plan_tracker/features/settings/backup_screen.dart';

import '../../support/test_app.dart';

class _Harness {
  _Harness() : app = TestApp();

  final TestApp app;
  FakeBackupService get service => app.backup;
  FakeShareSheet get share => app.shareSheet;
  FakeBackupFilePicker get picker => app.backupPicker;

  Future<void> pump(WidgetTester tester) => app.pump(tester);

  /// Opens the screen from the Properties tab's menu.
  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Properties'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Backup and restore'));
    await tester.pumpAndSettle();
  }
}

Finder _button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(_button(label)).enabled;

void main() {
  group('S03-26 AC2: the Backup and restore screen', () {
    testWidgets('S03-26 AC2: the Properties tab\'s menu opens it at '
        '/settings/backup, with no property, and it has both buttons and '
        'their texts', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester);
      expect(AppRoutes.backup, '/settings/backup');
      expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
      // Outside the shell: no navigation bar.
      expect(find.byType(NavigationBar), findsNothing);
      expect(_button('Export a backup'), findsOneWidget);
      expect(
        find.text(
          'Saves everything in the app on this phone, every property with '
          'its plans, entries, photos and files, in one zip file, and opens '
          'the share sheet so you can keep it somewhere safe, such as your '
          'computer or cloud storage.',
        ),
        findsOneWidget,
      );
      expect(_button('Restore from a backup'), findsOneWidget);
      expect(
        find.text(
          'Replaces everything in the app on this phone with a backup you '
          'exported before.',
        ),
        findsOneWidget,
      );
      expect(_enabled(tester, 'Export a backup'), isTrue);
      expect(_enabled(tester, 'Restore from a backup'), isTrue);
    });

    testWidgets("S03-26 AC2: Home's menu opens it, with a property and "
        'without one', (tester) async {
      final h = _Harness();
      await h.pump(tester);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Backup and restore'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await h.app.addProperty('Home Ranch');
      await tester.pumpAndSettle();
      expect(find.text('Home Ranch'), findsOneWidget);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      expect(find.text('Edit property'), findsOneWidget);
      await tester.tap(find.text('Backup and restore'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
    });
  });

  group('S03-26 AC3: Export a backup', () {
    testWidgets('S03-26 AC3: while it runs the button says "Preparing the '
        'backup…" and both are disabled; then the zip, named for the local '
        'date, goes to the share sheet', (tester) async {
      final h = _Harness();
      h.service.exportGate = Completer();
      await h.pump(tester);
      await h.open(tester);
      await tester.tap(_button('Export a backup'));
      await tester.pump();
      expect(find.text('Preparing the backup…'), findsOneWidget);
      expect(_enabled(tester, 'Preparing the backup…'), isFalse);
      expect(_enabled(tester, 'Restore from a backup'), isFalse);
      expect(h.share.shared, isEmpty);
      h.service.exportGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Export a backup'), findsOneWidget);
      expect(_enabled(tester, 'Export a backup'), isTrue);
      // TestApp's clock: 2026-11-28 15:00 UTC, the same date in Texas.
      expect(h.service.exportedFor, DateTime.utc(2026, 11, 28));
      expect(h.share.shared, [
        (
          path: '/cache/wildlife-plan-tracker-backup-2026-11-28.zip',
          mimeType: 'application/zip',
        ),
      ]);
    });

    testWidgets('S03-26 AC3: a failed export shows the free-space message, '
        'and data over the limit shows the size message; nothing is shared', (
      tester,
    ) async {
      final h = _Harness();
      await h.pump(tester);
      await h.open(tester);
      for (final (problem, message) in [
        (
          BackupProblem.exportFailed,
          "The backup couldn't be made. Check that the phone has free space, "
              'then try again.',
        ),
        (
          BackupProblem.exportTooLarge,
          "Your data is larger than 4 GB, so it can't be saved in one backup "
              'yet.',
        ),
      ]) {
        h.service.exportFails = problem;
        await tester.tap(_button('Export a backup'));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        expect(h.share.shared, isEmpty);
        expect(_enabled(tester, 'Export a backup'), isTrue);
      }
    });
  });

  group('S03-26 AC5: a refused backup', () {
    testWidgets('S03-26 AC5: a damaged backup shows its message, with no '
        'dialog, and nothing is restored', (tester) async {
      final h = _Harness();
      h.service.prepareFails = BackupProblem.damaged;
      await h.pump(tester);
      await h.open(tester);
      await tester.tap(_button('Restore from a backup'));
      await tester.pumpAndSettle();
      expect(
        find.text("This backup is damaged or unsafe, so it can't be restored."),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(h.service.calls, ['prepare /picked/backup.zip']);
    });

    test('S03-26 AC5: every refusal has its message', () {
      expect(
        backupProblemMessage(BackupProblem.notBackup),
        "This file isn't a Wildlife Plan Tracker backup.",
      );
      expect(
        backupProblemMessage(BackupProblem.damaged),
        "This backup is damaged or unsafe, so it can't be restored.",
      );
      expect(
        backupProblemMessage(BackupProblem.newerVersion),
        'This backup was made by a newer version of the app. Update the '
        'app, then restore it.',
      );
      expect(
        backupProblemMessage(BackupProblem.tooLarge),
        "This backup is larger than 4 GB, so it can't be restored.",
      );
      expect(
        backupProblemMessage(BackupProblem.noSpace),
        "There isn't enough free space on this phone to restore this backup.",
      );
    });

    testWidgets('S03-26 AC5: canceling the picker does nothing', (
      tester,
    ) async {
      final h = _Harness();
      h.picker.next = null;
      await h.pump(tester);
      await h.open(tester);
      await tester.tap(_button('Restore from a backup'));
      await tester.pumpAndSettle();
      expect(h.picker.calls, 1);
      expect(h.service.calls, isEmpty);
    });
  });

  group('S03-26 AC6: Replace everything on this phone?', () {
    // 3:42 PM local, in any time zone.
    final createdAt = DateTime(2026, 3, 14, 15, 42).toUtc();
    const text =
        'The backup from Mar 14, 2026 at 3:42 PM replaces all properties, '
        'plans, entries, photos and files now in the app. This can\'t be '
        'undone. Export a backup first if you might need what\'s here now.';

    testWidgets('S03-26 AC6: the dialog names the backup\'s local date and '
        'time; Cancel changes nothing', (tester) async {
      final h = _Harness()..service.createdAt = createdAt;
      await h.pump(tester);
      await h.open(tester);
      await tester.tap(_button('Restore from a backup'));
      await tester.pumpAndSettle();
      expect(find.text('Replace everything on this phone?'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Replace'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(h.service.calls, ['prepare /picked/backup.zip', 'discard']);
      expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
    });

    testWidgets('S03-26 AC6: Replace restores, then the Properties tab '
        'shows "Backup restored"', (tester) async {
      final h = _Harness()..service.createdAt = createdAt;
      h.service.restoreGate = Completer();
      await h.pump(tester);
      // Opened from Home, so the restore returns to another tab.
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Backup and restore'));
      await tester.pumpAndSettle();
      await tester.tap(_button('Restore from a backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Replace'));
      await tester.pump();
      expect(find.text('Restoring the backup…'), findsOneWidget);
      expect(_enabled(tester, 'Export a backup'), isFalse);
      h.service.restoreGate!.complete();
      await tester.pumpAndSettle();
      expect(h.service.calls, ['prepare /picked/backup.zip', 'restore']);
      expect(find.widgetWithText(AppBar, 'Properties'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Backup restored'), findsOneWidget);
    });

    testWidgets('S03-26 AC6: a restore that fails stays on the screen with '
        'its message', (tester) async {
      final h = _Harness()
        ..service.createdAt = createdAt
        ..service.restoreFails = BackupProblem.restoreFailed;
      await h.pump(tester);
      await h.open(tester);
      await tester.tap(_button('Restore from a backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Replace'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          "The backup couldn't be restored. Nothing on this phone was "
          'changed.',
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(AppBar, 'Backup and restore'), findsOneWidget);
      expect(_enabled(tester, 'Restore from a backup'), isTrue);
    });
  });

  testWidgets('S08-7 I3: "Restore from a backup" is in the error color, since '
      'it replaces everything; the explanations are body size, not larger', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(tester);
    await h.open(tester);
    final restore = _button(restoreButtonLabel);
    final theme = Theme.of(tester.element(restore));
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(restoreButtonLabel),
    );
    expect(paragraph.text.style?.color, theme.colorScheme.error);
    final export = _button(exportButtonLabel);
    expect(
      tester
          .renderObject<RenderParagraph>(
            find.descendant(of: export, matching: find.text(exportButtonLabel)),
          )
          .text
          .style
          ?.color,
      isNot(theme.colorScheme.error),
    );
    for (final text in [exportDescription, restoreDescription]) {
      expect(
        tester.widget<Text>(find.text(text)).style?.fontSize,
        theme.textTheme.bodyMedium?.fontSize,
      );
    }
  });
}
