import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/data/restore_swap.dart';
import '../../core/domain/backup.dart' show databaseEntryName;
import '../../core/platform/share_sheet.dart';
import '../../core/widgets/system_bar.dart';

/// The title when a restore could neither finish nor be undone.
const restoreStuckTitle = "The restore couldn't finish";

/// What the screen says then (observation 54).
const restoreStuckText =
    'The app was replacing the data on this phone with a backup, and it '
    "couldn't finish or undo that. So that you never see part of one and "
    "part of the other, the app won't open your data until it can.\n\n"
    'Tap Try again. If this keeps happening, share the database file with '
    'whoever helps you with the app, and keep a copy. It holds the data '
    'that was on this phone before the restore.';

const restoreTryAgainLabel = 'Try again';
const shareDatabaseLabel = 'Share database file';

/// When the database file can't be shared.
const shareDatabaseFailedMessage = "The database file couldn't be shared.";

/// The title when a restore that couldn't finish was undone.
const restoreUndoneTitle = "The backup wasn't restored";

/// What the screen says then.
const restoreUndoneText =
    "The restore couldn't finish, so the data on this phone was put back as "
    'it was before the restore. Nothing from the backup was kept. You can '
    'restore it again from Backup and restore.';

const restoreContinueLabel = 'Continue';

/// The file "Share database file" hands to the share sheet: the copy of
/// the phone's data from just before the restore, or, without one, the
/// database file itself.
Future<File?> databaseFileToShare(Directory appFolder) async {
  for (final name in [beforeRestoreName, databaseEntryName]) {
    final file = File(p.join(appFolder.path, name));
    if (await file.exists()) return file;
  }
  return null;
}

/// Shown by `main` instead of the app when the start found a restore that
/// stopped part way and couldn't finish it (S03-26 AC7, observation 54):
/// - undone ([RecoveryResult.rolledBack]): it says so, and Continue opens
///   the app on the data from before the restore;
/// - neither finished nor undone ([RecoveryResult.stuck]): the app doesn't
///   open its data, which would be a mix. Try again runs the start's
///   recovery once more, and "Share database file" shares the data from
///   before the restore.
///
/// It needs no database and no property.
class RestoreRecoveryApp extends StatelessWidget {
  const RestoreRecoveryApp({
    super.key,
    required this.recovery,
    required this.onTryAgain,
    required this.onContinue,
    required this.shareSheet,
    required this.appFolder,
    required this.title,
    required this.theme,
    required this.darkTheme,
  });

  final RestoreRecovery recovery;

  /// Runs the start's recovery again, and the app if it works.
  final Future<void> Function() onTryAgain;

  /// Opens the app, after an undone restore.
  final VoidCallback onContinue;

  final ShareSheet shareSheet;
  final Future<Directory> Function() appFolder;

  /// The app's title and themes, from `app.dart` (a feature doesn't import
  /// it, D10).
  final String title;
  final ThemeData theme;
  final ThemeData darkTheme;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: title,
    theme: theme,
    darkTheme: darkTheme,
    themeMode: ThemeMode.system,
    home: RestoreRecoveryScreen(
      recovery: recovery,
      onTryAgain: onTryAgain,
      onContinue: onContinue,
      shareSheet: shareSheet,
      appFolder: appFolder,
    ),
  );
}

/// The screen of [RestoreRecoveryApp].
class RestoreRecoveryScreen extends StatefulWidget {
  const RestoreRecoveryScreen({
    super.key,
    required this.recovery,
    required this.onTryAgain,
    required this.onContinue,
    required this.shareSheet,
    required this.appFolder,
  });

  final RestoreRecovery recovery;
  final Future<void> Function() onTryAgain;
  final VoidCallback onContinue;
  final ShareSheet shareSheet;
  final Future<Directory> Function() appFolder;

  @override
  State<RestoreRecoveryScreen> createState() => _RestoreRecoveryScreenState();
}

class _RestoreRecoveryScreenState extends State<RestoreRecoveryScreen> {
  var _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    try {
      final file = await databaseFileToShare(await widget.appFolder());
      if (file == null) throw const FileSystemException('No database file');
      await widget.shareSheet.shareFile(
        file,
        mimeType: 'application/vnd.sqlite3',
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(shareDatabaseFailedMessage)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final undone = widget.recovery.result == RecoveryResult.rolledBack;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(undone ? restoreUndoneTitle : restoreStuckTitle),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
        children: [
          Text(
            undone ? restoreUndoneText : restoreStuckText,
            style: theme.textTheme.bodyLarge,
          ),
          if (!undone && widget.recovery.error != null) ...[
            const SizedBox(height: 16),
            SelectableText(
              '${widget.recovery.error}',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 24),
          if (undone)
            FilledButton(
              onPressed: widget.onContinue,
              child: const Text(restoreContinueLabel),
            )
          else ...[
            FilledButton(
              onPressed: _busy ? null : () => _run(widget.onTryAgain),
              child: const Text(restoreTryAgainLabel),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(_share),
              icon: const Icon(Icons.ios_share),
              label: const Text(shareDatabaseLabel),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
