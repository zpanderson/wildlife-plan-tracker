import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminders/notification_requests.dart';
import '../domain/reminders/wall_clock_instant.dart';

/// The phone's scheduled notifications (S03-5, D10). The app schedules,
/// cancels and reads only its own; widget tests use a fake.
abstract interface class NotificationScheduler {
  /// The notifications scheduled and not yet shown.
  Future<List<PendingNotification>> pending();

  /// The UTC instant at which [schedule] would schedule the wall-clock
  /// time [wallClock] now, in the phone's current time zone (S03-5 AC7,
  /// observation 89). Reads only the zone, not the phone's notifications:
  /// `ReminderSync` compares it with the instant each id was scheduled for,
  /// to notice a change of zone (D03-100).
  DateTime instantOf(DateTime wallClock);

  /// Schedules [request] at its wall-clock time on this phone
  /// ([instantOf]), replacing any with the same id. One occurrence, never
  /// a repeating one.
  Future<void> schedule(NotificationRequest request);

  /// Cancels the notification with [id], if it is scheduled.
  Future<void> cancel(int id);

  /// The payload of the notification whose tap started the app, or null
  /// when the app was started another way. Given once: later calls give
  /// null.
  Future<String?> launchPayload();

  /// The payloads of notifications tapped while the app runs.
  Stream<String> get taps;

  /// Whether Android lets the app show notifications; null when it can't
  /// tell.
  Future<bool?> areEnabled();

  /// Asks for the permission to show notifications (Android 13 and later;
  /// earlier versions answer at once). Whether they are allowed now; null
  /// when it can't tell.
  Future<bool?> requestPermission();
}

/// The channels' ids, names and descriptions, shown in Android's settings.
/// The ids and names never change (D6); a description may (S04-35 AC7).
const notificationChannels = {
  NotificationChannel.reminders: (
    id: 'reminders',
    name: 'Reminders',
    description:
        'Practice windows, the annual report, repeating chores and when '
        'reminders stop',
  ),
  NotificationChannel.monthlyPlan: (
    id: 'monthly_plan',
    name: 'Monthly plan',
    description: "The month's plan: what is in season, overdue and due",
  ),
};

/// The small icon of every notification: a white drawable in
/// `android/app/src/main/res/drawable`, kept from resource shrinking by
/// `res/raw/keep.xml`.
const _smallIcon = 'ic_stat_notification';

/// The phone's UTC offset at the instant [utc]: what `toLocal()` gives.
Duration localOffsetAt(DateTime utc) => utc.toLocal().timeZoneOffset;

/// The instant [wallClock] (a wall-clock value, `planned_notification.dart`)
/// has on this phone, in UTC (S03-5 AC7): the local
/// `DateTime(y, m, d, h, min)` as UTC, with daylight saving's skipped hour
/// moved forward and its repeated hour taken once ([instantOfWallClock]).
DateTime wallClockToUtc(DateTime wallClock) =>
    instantOfWallClock(wallClock, localOffsetAt);

/// [wallClockToUtc] as the `TZDateTime` in UTC that `zonedSchedule` takes.
tz.TZDateTime scheduledDateOf(DateTime wallClock) =>
    tz.TZDateTime.from(wallClockToUtc(wallClock), tz.UTC);

/// [NotificationScheduler] on `flutter_local_notifications`.
///
/// Each notification is scheduled once, at the UTC instant its wall-clock
/// time has on this phone today ([instantOfWallClock] with the phone's
/// offsets), as a `TZDateTime` in UTC. So the phone's IANA zone is never
/// looked up. A change of zone is caught by the next run, at a start or a
/// resume: `ReminderSync` remembers each id's instant and schedules again
/// those whose [instantOf] moved (S03-5 notes, D03-100). Inexact alarms
/// that may fire while the phone idles: no exact-alarm permission is
/// needed, and a reminder may come a few minutes late (Q30).
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<String>.broadcast();
  Future<void>? _ready;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Initializes the plugin once; a failure is tried again on the next
  /// call.
  Future<void> _init() => _ready ??= _initialize().catchError((Object e) {
    _ready = null;
    throw e;
  });

  Future<void> _initialize() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_smallIcon),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) _taps.add(payload);
      },
    );
    // The channels are created again at each start, so a phone that has
    // them already shows their descriptions as this version words them
    // (S04-35 AC7): Android updates an existing channel's name and
    // description only, and keeps the user's settings for it. A channel
    // that can't be created now is created with its first notification.
    final android = _android;
    if (android == null) return;
    for (final channel in notificationChannels.values) {
      try {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            channel.id,
            channel.name,
            description: channel.description,
          ),
        );
      } on PlatformException {
        // Not this time.
      }
    }
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<List<PendingNotification>> pending() async {
    await _init();
    return [
      for (final request in await _plugin.pendingNotificationRequests())
        PendingNotification(
          id: request.id,
          title: request.title,
          body: request.body,
          payload: request.payload,
        ),
    ];
  }

  @override
  DateTime instantOf(DateTime wallClock) => wallClockToUtc(wallClock);

  @override
  Future<void> schedule(NotificationRequest request) async {
    await _init();
    final channel = notificationChannels[request.channel]!;
    await _plugin.zonedSchedule(
      id: request.id,
      title: request.title,
      body: request.body,
      scheduledDate: tz.TZDateTime.from(instantOf(request.fireAt), tz.UTC),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          icon: _smallIcon,
          // The monthly plan's body has several lines.
          styleInformation: BigTextStyleInformation(request.body),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: request.payload,
    );
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  /// Whether [launchPayload] has given the launch's payload: the app opens
  /// it once, even if the app's widgets are built again.
  var _launchTaken = false;

  @override
  Future<String?> launchPayload() async {
    if (_launchTaken) return null;
    _launchTaken = true;
    await _init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  @override
  Future<bool?> areEnabled() async {
    await _init();
    return _android?.areNotificationsEnabled();
  }

  @override
  Future<bool?> requestPermission() async {
    await _init();
    try {
      return await _android?.requestNotificationsPermission();
    } on PlatformException {
      // A request already showing: the answer comes with that one.
      return null;
    }
  }
}
