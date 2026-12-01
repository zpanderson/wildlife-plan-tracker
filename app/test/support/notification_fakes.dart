// A fake of the phone's notifications (S03-5), for unit and widget tests.
import 'dart:async';

import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/wall_clock_instant.dart';
import 'package:wildlife_plan_tracker/core/platform/notification_scheduler.dart';

/// A [NotificationScheduler] in memory: [held] is what the phone holds
/// (scheduled, not yet shown), and [calls] records every call, in order,
/// as `pending`, `schedule <id>` or `cancel <id>`.
class FakeNotificationScheduler implements NotificationScheduler {
  /// The scheduled requests by id.
  final held = <int, NotificationRequest>{};

  /// Every call to [pending], [schedule] and [cancel], in order.
  final calls = <String>[];

  /// Every request scheduled, in order.
  final scheduled = <NotificationRequest>[];

  /// Every id cancelled, in order.
  final cancelled = <int>[];

  /// The UTC instant each id in [held] was scheduled for ([instantOf] at
  /// the time), as the phone's alarms hold it.
  final instants = <int, DateTime>{};

  /// The phone's time zone, as its offset from UTC at an instant; null for
  /// the host's zone, as [LocalNotificationScheduler] reads it. A test sets
  /// it from a `timezone` location to move the phone to another zone.
  UtcOffsetAt? offsetAt;

  /// What [launchPayload] gives, once.
  String? launch;

  /// What [areEnabled] answers.
  bool? enabled = true;

  /// What [requestPermission] answers; it also sets [enabled] when not
  /// null.
  bool? grant = true;

  /// How many times the permission was asked for.
  var permissionRequests = 0;

  final _taps = StreamController<String>.broadcast();

  /// Taps the notification with [payload], as the plugin reports it.
  void tap(String payload) => _taps.add(payload);

  /// Forgets the calls recorded so far.
  void clearCalls() {
    calls.clear();
    scheduled.clear();
    cancelled.clear();
  }

  @override
  Future<List<PendingNotification>> pending() async {
    calls.add('pending');
    return [
      for (final request in held.values)
        PendingNotification(
          id: request.id,
          title: request.title,
          body: request.body,
          payload: request.payload,
        ),
    ];
  }

  /// Not recorded in [calls]: it reads only the zone.
  @override
  DateTime instantOf(DateTime wallClock) =>
      instantOfWallClock(wallClock, offsetAt ?? localOffsetAt);

  @override
  Future<void> schedule(NotificationRequest request) async {
    calls.add('schedule ${request.id}');
    scheduled.add(request);
    held[request.id] = request;
    instants[request.id] = instantOf(request.fireAt);
  }

  @override
  Future<void> cancel(int id) async {
    calls.add('cancel $id');
    cancelled.add(id);
    held.remove(id);
    instants.remove(id);
  }

  @override
  Future<String?> launchPayload() async {
    final payload = launch;
    launch = null;
    return payload;
  }

  @override
  Stream<String> get taps => _taps.stream;

  @override
  Future<bool?> areEnabled() async => enabled;

  @override
  Future<bool?> requestPermission() async {
    permissionRequests++;
    if (grant != null) enabled = grant;
    return grant;
  }
}
