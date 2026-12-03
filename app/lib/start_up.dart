import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app/backup.dart';
import 'core/app/notifications.dart';
import 'core/data/providers.dart';
import 'core/map/map_providers.dart';

/// Runs the start-up work that no screen waits for, once, right after the
/// first frame, so it never delays start-up (NFR-3):
/// 1. this phone's device id is read, or made when the database came from
///    another phone or an older backup (S03-22);
/// 2. the stored files are swept (S03-23 AC3);
/// 3. earlier backup exports and a restore's leftover staging folder are
///    deleted (S03-26);
/// 4. documents saved before schema 3 get their content hash (S03-7 AC13);
/// 5. the map's tile store is trimmed to its cap, least recently used
///    tiles first (S03-8 AC12); this last step isn't waited for.
///
/// A restore stopped part way was already finished or undone before the
/// app started (`startApp` in `main.dart`, S03-26 AC7, observation 54).
///
/// It also starts the reminder schedule (S03-5 AC6): right after the first
/// frame, whenever the app comes back to the foreground, and after writes
/// that change a reminder (`ReminderSyncTrigger`). When the database is
/// replaced (a restore), the new database's trigger starts.
///
/// A failure in any step is caught: it is tried again on the next start.
/// `main.dart` wraps the app in it; widget tests pump the app without it.
class AppStartUp extends StatefulWidget {
  const AppStartUp({super.key, required this.child});

  final Widget child;

  @override
  State<AppStartUp> createState() => _AppStartUpState();
}

class _AppStartUpState extends State<AppStartUp> {
  late final AppLifecycleListener _lifecycle;
  ProviderContainer? _container;
  ProviderSubscription<ReminderSyncTrigger>? _reminders;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final container = _container = ProviderScope.containerOf(
        context,
        listen: false,
      );
      unawaited(runStartUpTasks(container));
      _reminders = container.listen<ReminderSyncTrigger>(
        reminderSyncTriggerProvider,
        (_, trigger) => trigger.start(),
        fireImmediately: true,
      );
    });
  }

  void _resume() {
    if (_reminders == null) return;
    _container?.read(reminderSyncTriggerProvider).resume();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _reminders?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// How long start-up waits for the device id before it sweeps anyway
/// (D03-2). The id is a small file read and a settings row; this is far
/// beyond a working phone's time.
const deviceIdWait = Duration(seconds: 10);

/// The work [AppStartUp] runs, in order; each step's failure is caught so
/// the next still runs, and the sweep waits at most [deviceIdWait] for the
/// device id ([deviceIdTimeout] in tests).
Future<void> runStartUpTasks(
  ProviderContainer container, {
  Duration deviceIdTimeout = deviceIdWait,
}) async {
  try {
    await container.read(deviceIdProvider.future).timeout(deviceIdTimeout);
  } on Object {
    // Made on the next start; a change recorded meanwhile makes its own
    // (ChangeRecorder), which that start renews.
  }
  try {
    await container.read(fileSweepProvider).run();
  } on Object {
    // Swept on the next start.
  }
  try {
    await container.read(backupServiceProvider).cleanUp();
  } on Object {
    // Cleaned up on the next start.
  }
  try {
    await container.read(contentHashBackfillProvider).run();
  } on Object {
    // Filled on the next start.
  }
  // Not awaited: walking a full store can take a while, and nothing waits
  // for it.
  try {
    unawaited(
      container
          .read(tileStoreProvider)
          .trimToCap()
          .catchError((Object _) {
            // Trimmed on the next start.
          }),
    );
  } on Object {
    // Trimmed on the next start.
  }
}
