import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/backup.dart';
import '../../core/app/today.dart';
import '../../core/domain/formatting.dart';
import '../../core/widgets/system_bar.dart';
import '../../core/widgets/destructive.dart';

/// The screen's title and the menu item that opens it, on Home and the
/// Properties tab.
const backupScreenTitle = backupAndRestoreLabel;

const exportButtonLabel = 'Export a backup';
const exportBusyLabel = 'Preparing the backup…';
const exportDescription =
    'Saves everything in the app on this phone, every property with its '
    'plans, entries, photos and files, in one zip file, and opens the share '
    'sheet so you can keep it somewhere safe, such as your computer or '
    'cloud storage.';

const restoreButtonLabel = 'Restore from a backup';
const restoreCheckingLabel = 'Checking the backup…';
const restoreBusyLabel = 'Restoring the backup…';
const restoreDescription =
    'Replaces everything in the app on this phone with a backup you '
    'exported before.';

const replaceDialogTitle = 'Replace everything on this phone?';
const backupRestoredMessage = 'Backup restored';

/// The dialog's text for a backup made at [createdAt], shown in local time
/// (S03-26 AC6).
String replaceDialogText(DateTime createdAt) =>
    'The backup from ${formatDateTime(createdAt.toLocal())} replaces all '
    'properties, plans, entries, photos and files now in the app. This '
    "can't be undone. Export a backup first if you might need what's here "
    'now.';

/// What the screen says for each [BackupProblem] (S03-26 AC3, AC5).
String backupProblemMessage(BackupProblem problem) => switch (problem) {
  BackupProblem.exportTooLarge =>
    "Your data is larger than 4 GB, so it can't be saved in one backup yet.",
  BackupProblem.exportFailed =>
    "The backup couldn't be made. Check that the phone has free space, then "
        'try again.',
  BackupProblem.notBackup => "This file isn't a Wildlife Plan Tracker backup.",
  BackupProblem.damaged =>
    "This backup is damaged or unsafe, so it can't be restored.",
  BackupProblem.newerVersion =>
    'This backup was made by a newer version of the app. Update the app, '
        'then restore it.',
  BackupProblem.tooLarge =>
    "This backup is larger than 4 GB, so it can't be restored.",
  BackupProblem.noSpace =>
    "There isn't enough free space on this phone to restore this backup.",
  BackupProblem.restoreFailed =>
    "The backup couldn't be restored. Nothing on this phone was changed.",
  BackupProblem.restoreIncomplete => restoreIncompleteMessage,
};

/// Shown when a restore could neither finish nor be undone (S03-26 AC7,
/// observation 54). It stays on the screen: the app's data is closed until
/// the next start finishes the restore or undoes it.
const restoreIncompleteMessage =
    "The restore couldn't finish. Close the app and open it again to "
    'finish restoring.';

enum _Busy { none, exporting, checking, restoring, stuck }

/// "Backup and restore" (S03-26 AC2): export everything to a zip for the
/// share sheet, or replace everything with a backup. Outside the shell; it
/// works with no property.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  var _busy = _Busy.none;

  void _setBusy(_Busy busy) {
    if (mounted) setState(() => _busy = busy);
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _export() async {
    _setBusy(_Busy.exporting);
    try {
      final zip = await ref
          .read(backupServiceProvider)
          .export(localDate: ref.read(todayProvider));
      await ref
          .read(shareSheetProvider)
          .shareFile(zip, mimeType: 'application/zip');
    } on BackupException catch (error) {
      _show(backupProblemMessage(error.problem));
    } on Object {
      _show(backupProblemMessage(BackupProblem.exportFailed));
    } finally {
      _setBusy(_Busy.none);
    }
  }

  Future<void> _restore() async {
    final service = ref.read(backupServiceProvider);
    final zip = await ref.read(backupFilePickerProvider).pickBackup();
    if (zip == null || !mounted) return;
    _setBusy(_Busy.checking);
    final PreparedRestore prepared;
    try {
      prepared = await service.prepareRestore(zip);
    } on BackupException catch (error) {
      _setBusy(_Busy.none);
      _show(backupProblemMessage(error.problem));
      return;
    } on Object {
      _setBusy(_Busy.none);
      _show(backupProblemMessage(BackupProblem.restoreFailed));
      return;
    }
    _setBusy(_Busy.none);
    final replace = mounted && await _confirm(prepared.createdAt);
    if (!replace) {
      await service.discard(prepared);
      return;
    }
    _setBusy(_Busy.restoring);
    try {
      await service.restore(prepared);
    } on BackupException catch (error) {
      if (error.problem == BackupProblem.restoreIncomplete) {
        _setBusy(_Busy.stuck);
        return;
      }
      _setBusy(_Busy.none);
      _show(backupProblemMessage(error.problem));
      return;
    } on Object {
      // The service throws only BackupExceptions; anything else may have
      // come after the swap began, so it is never "nothing changed".
      _setBusy(_Busy.stuck);
      return;
    }
    if (!mounted) return;
    // The app's messenger, so the message stays as this screen closes.
    final messenger = ScaffoldMessenger.of(context);
    context.go(AppRoutes.properties);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(backupRestoredMessage)));
  }

  Future<bool> _confirm(DateTime createdAt) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(replaceDialogTitle),
        content: Text(replaceDialogText(createdAt)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Replace'),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy != _Busy.none;
    final theme = Theme.of(context);
    return PopScope(
      // Leaving mid-restore would lose its result; the work carries on.
      // After a restore that couldn't finish, the app's data is closed
      // until the next start, so there is nowhere to go back to.
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(backupScreenTitle),
          automaticallyImplyLeading: _busy != _Busy.stuck,
        ),
        body: _busy == _Busy.stuck
            ? ListView(
                padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
                children: [
                  Text(
                    restoreIncompleteMessage,
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              )
            : ListView(
                padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
                children: [
                  Text(exportDescription, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: busy ? null : _export,
                    icon: const Icon(Icons.ios_share),
                    label: Text(
                      _busy == _Busy.exporting
                          ? exportBusyLabel
                          : exportButtonLabel,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(restoreDescription, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: destructiveOutlinedStyle(context),
                    onPressed: busy ? null : _restore,
                    icon: const Icon(Icons.settings_backup_restore),
                    label: Text(switch (_busy) {
                      _Busy.checking => restoreCheckingLabel,
                      _Busy.restoring => restoreBusyLabel,
                      _ => restoreButtonLabel,
                    }),
                  ),
                  if (busy) ...[
                    const SizedBox(height: 24),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
      ),
    );
  }
}
