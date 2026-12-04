import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/app/app_licenses.dart';
import 'core/data/providers.dart' show openAppDatabase;
import 'core/data/restore_swap.dart';
import 'core/platform/share_sheet.dart';
import 'features/settings/restore_recovery_screen.dart';
import 'start_up.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppLicenses();
  await startApp();
}

/// The app, once its data is whole.
const _app = ProviderScope(child: AppStartUp(child: WildlifePlanTrackerApp()));

/// Before the database opens, finishes or undoes a restore that stopped part
/// way (S03-26 AC7, observation 54), then runs the app. When the restore
/// was undone, or could neither finish nor be undone, the restore recovery
/// screen shows first; in the second case the app never opens its data,
/// which would be a mix of the old and the restored.
Future<void> startApp() async {
  final recovery = await finishPendingRestore(
    getApplicationDocumentsDirectory,
    opens: _opens,
  );
  switch (recovery.result) {
    case RecoveryResult.nothingPending || RecoveryResult.finished:
      runApp(_app);
    case RecoveryResult.rolledBack || RecoveryResult.stuck:
      runApp(
        RestoreRecoveryApp(
          recovery: recovery,
          onTryAgain: startApp,
          onContinue: () => runApp(_app),
          shareSheet: const SystemShareSheet(),
          appFolder: getApplicationDocumentsDirectory,
          title: appTitle,
          theme: lightTheme,
          darkTheme: darkTheme,
        ),
      );
  }
}

/// Opens the restored database through the app's own open path, uses it
/// once and closes it.
Future<void> _opens(String path) async {
  final db = openAppDatabase(path: path);
  try {
    await db.customSelect('SELECT 1').get();
  } finally {
    await db.close();
  }
}
