import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/catalog_provider.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../data/reminder_sync.dart';
import '../data/repositories/local_settings_repository.dart';
import '../domain/reminders/notification_requests.dart';
import '../platform/notification_scheduler.dart';
import '../widgets/schedule_widgets.dart' show entrySavedMessage;
import 'app_routes.dart';
import 'current_property.dart' show currentPropertySelectorProvider;
import 'form_guards.dart';
import 'property_route.dart' show propertyIdParam;
import 'screen_notice.dart';

/// The phone's notifications (S03-5). Widget tests override it with a
/// fake.
final notificationSchedulerProvider = Provider<NotificationScheduler>(
  (ref) => LocalNotificationScheduler(),
);

/// Schedules the reminders from the database (S03-5). A new one, which
/// reads the phone's pending notifications afresh, comes with each
/// database (after a restore, for example).
final reminderSyncProvider = Provider<ReminderSync>((ref) {
  final clock = ref.watch(clockProvider);
  return ReminderSync(
    scheduler: ref.watch(notificationSchedulerProvider),
    properties: ref.watch(propertyRepositoryProvider),
    plans: ref.watch(planRepositoryProvider),
    entries: ref.watch(logEntryRepositoryProvider),
    completions: ref.watch(completionRepositoryProvider),
    reminders: ref.watch(reminderRepositoryProvider),
    settings: ref.watch(localSettingsRepositoryProvider),
    currentUserId: ref.watch(currentUserIdProvider),
    // The phone's local time now (D2: the clock is UTC; the wall clock is
    // its local reading).
    now: () => clock().toLocal(),
    catalog: () => ref.read(catalogProvider.future),
    places: (propertyId) async {
      final uses = ref.read(featurePracticeRepositoryProvider);
      final features = ref.read(mapFeatureRepositoryProvider);
      return (
        uses: await uses.getForProperty(propertyId),
        live: [
          for (final place in await features.watchForProperty(propertyId).first)
            place.info,
        ],
      );
    },
  );
});

/// The writes that can change a reminder (S03-5 AC6): entries, done marks,
/// plans and their practices, properties, chores and this phone's
/// settings; and since S13-1 the places an entry's amount is worked out
/// from: its mark, its links and the map's features, and (S16-1) which are
/// chosen for a practice.
Stream<Object?> reminderWrites(AppDatabase db) => db.tableUpdates(
  TableUpdateQuery.onAllTables([
    db.logEntries,
    db.entryDetails,
    db.entryFeatures,
    db.mapFeatures,
    db.mapFeaturePlacements,
    db.featurePractices,
    db.practiceCompletions,
    db.planVersions,
    db.plannedPractices,
    db.properties,
    db.reminders,
    db.localSettings,
  ]),
);

/// How long the writes must be quiet before the reminders are scheduled
/// again (S03-5 AC6: within 2 seconds of a burst's end).
const reminderSyncQuiet = Duration(seconds: 1);

/// When the reminders are scheduled (S03-5 AC6): at [start], at [resume],
/// and once after each burst of [writes], when they have been quiet for
/// [quiet]. One run at a time: a request during a run makes one more run
/// after it. A failed run is left for the next request.
class ReminderSyncTrigger {
  ReminderSyncTrigger({
    required this._writes,
    required this._run,
    this.quiet = reminderSyncQuiet,
  });

  final Stream<Object?> _writes;
  final Future<void> Function() _run;
  final Duration quiet;

  StreamSubscription<Object?>? _subscription;
  Timer? _timer;
  var _running = false;
  var _again = false;
  var _disposed = false;

  /// Starts listening to the writes, and runs now (start-up).
  void start() {
    if (_disposed) return;
    _subscription ??= _writes.listen((_) => _debounce());
    unawaited(_request());
  }

  /// Runs now (the app came back to the foreground).
  void resume() => unawaited(_request());

  void _debounce() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(quiet, () => unawaited(_request()));
  }

  Future<void> _request() async {
    if (_disposed) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        try {
          await _run();
        } on Object {
          // Tried again on the next start, resume or write.
        }
      } while (_again && !_disposed);
    } finally {
      _running = false;
    }
  }

  /// Stops listening; a run under way finishes.
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_subscription?.cancel());
  }
}

/// The reminder trigger for the open database. `AppStartUp` starts it; it
/// is made again, and started again, when the database is replaced.
final reminderSyncTriggerProvider = Provider<ReminderSyncTrigger>((ref) {
  final trigger = ReminderSyncTrigger(
    writes: reminderWrites(ref.watch(databaseProvider)),
    run: () => ref.read(reminderSyncProvider).run(),
  );
  ref.onDispose(trigger.dispose);
  return trigger;
});

/// Asks for the notification permission once per phone (S03-5 AC9): the
/// first time Home shows an active plan. `reminders.permissionAsked` is set
/// once asked, whatever the answer; it describes the phone, so a restore
/// clears it (Q97).
class NotificationPermission {
  NotificationPermission(this._scheduler, this._settings);

  final NotificationScheduler _scheduler;
  final LocalSettingsRepository _settings;
  var _asking = false;

  Future<void> askOnce() async {
    if (_asking) return;
    _asking = true;
    try {
      final asked = await _settings.getValue(
        SettingKeys.remindersPermissionAsked,
      );
      if (asked == 'true') return;
      await _scheduler.requestPermission();
      await _settings.setValue(SettingKeys.remindersPermissionAsked, 'true');
    } on Object {
      // Asked again the next time Home shows a plan.
    } finally {
      _asking = false;
    }
  }
}

final notificationPermissionProvider = Provider<NotificationPermission>(
  (ref) => NotificationPermission(
    ref.watch(notificationSchedulerProvider),
    ref.watch(localSettingsRepositoryProvider),
  ),
);

/// Whether Android lets the app show notifications; null when it can't
/// tell (S03-5 AC9).
final notificationsEnabledProvider = FutureProvider.autoDispose<bool?>((
  ref,
) async {
  try {
    return await ref.watch(notificationSchedulerProvider).areEnabled();
  } on Object {
    return null;
  }
});

/// Opens [route], a notification's (S03-5 AC8). Home's route replaces the
/// stack, as a tab does. Any other is pushed over the screen that is open,
/// so the screen has a back button, Back leads to what was open, and
/// whatever was being typed underneath is kept (observation 61). When a
/// form it opened saves and closes to Home (a notification that started
/// the app opens over Home), Home shows "Entry saved" (observation 60), as
/// after "Log work". Completes when the pushed screen closes.
///
/// Before Home's route replaces the stack, the open forms with a change
/// ([guards]) are asked first (D31, S04-19 AC5): "Keep editing" drops the
/// tap, and nothing moves. Then every dialog and sheet on the root
/// navigator closes (triage R3.2, AC6), so none is left over Home.
///
/// Before any other route is pushed, nothing asks, but while a form's Save
/// runs, or a form closes itself after "Discard" ([FormGuards.mayPush]),
/// the tap is dropped and a form whose Save runs says "Saving…"
/// ([FormGuards.tellSaving]; S04-47): the form closes by popping the top
/// route when its save ends, which would otherwise close the pushed screen
/// instead.
///
/// A route that names another property than the one the map's tools run
/// on ([askBeforeProperty], `CurrentPropertySelector.askBefore`) asks the
/// tools that hold unsaved work before it opens (D43, S05-20): Home's
/// after the forms have answered "Discard" and before any is dropped, so
/// "Keep editing" on either leaves both as they were (AC7); any other
/// before it is pushed. "Keep editing" drops the tap. A route for the
/// property the tools run on asks them nothing (AC4).
Future<void> openNotificationRoute(
  GoRouter router,
  String route, {
  void Function()? onSavedOnHome,
  FormGuards? guards,
  Future<bool>? Function(String propertyId)? askBeforeProperty,
}) async {
  final uri = Uri.parse(route);
  final propertyId = uri.queryParameters[propertyIdParam];
  Future<bool>? askTools() =>
      propertyId == null ? null : askBeforeProperty?.call(propertyId);
  if (uri.path == AppRoutes.home) {
    if (guards != null) {
      if (!await guards.mayReplaceStack(then: askTools)) return;
    } else if (askTools() case final asking? when !await asking) {
      return;
    }
    closeRootPopups(router);
    router.go(route);
    return;
  }
  if (guards != null && !guards.mayPush) {
    guards.tellSaving();
    return;
  }
  if (askTools() case final asking? when !await asking) return;
  final result = await router.push<Object?>(route);
  if (result == true && _showsHome(router)) onSavedOnHome?.call();
}

/// Closes every dialog and modal sheet on [router]'s root navigator (its
/// popup routes, from the top), as navigation that replaces the stack
/// leaves the screen under them (D31, triage R3.2). Each closes with no
/// answer, as a tap outside it would, so nothing it asked about is saved.
void closeRootPopups(GoRouter router) {
  router.routerDelegate.navigatorKey.currentState?.popUntil(
    (route) => route is! PopupRoute,
  );
}

/// Whether [router]'s top screen is Home.
bool _showsHome(GoRouter router) {
  final configuration = router.routerDelegate.currentConfiguration;
  if (configuration.isEmpty) return false;
  return configuration.last is! ImperativeRouteMatch &&
      configuration.uri.path == AppRoutes.home;
}

/// Opens the route of a tapped notification (S03-5 AC8): the one that
/// started the app, once its first frame is built, and each one tapped
/// while it runs.
class NotificationTaps extends ConsumerStatefulWidget {
  const NotificationTaps({
    super.key,
    required this.router,
    required this.child,
  });

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<NotificationTaps> createState() => _NotificationTapsState();
}

class _NotificationTapsState extends ConsumerState<NotificationTaps> {
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    final scheduler = ref.read(notificationSchedulerProvider);
    _taps = scheduler.taps.listen(_open, onError: (Object _) {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _openLaunch(scheduler));
  }

  Future<void> _openLaunch(NotificationScheduler scheduler) async {
    try {
      final payload = await scheduler.launchPayload();
      if (payload != null) _open(payload);
    } on Object {
      // No plugin, or no launch details: the app opens Home as usual.
    }
  }

  void _open(String payload) {
    final route = routeOfPayload(payload);
    if (route == null || !mounted) return;
    unawaited(
      openNotificationRoute(
        widget.router,
        route,
        guards: ref.read(formGuardsProvider),
        // D25's one function asks the map's tools (D43, S05-20 AC7).
        askBeforeProperty: ref.read(currentPropertySelectorProvider).askBefore,
        onSavedOnHome: () {
          if (mounted) {
            ref.read(homeNoticeProvider.notifier).post(entrySavedMessage);
          }
        },
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
