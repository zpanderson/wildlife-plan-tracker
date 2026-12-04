/// What S03-5 hands the phone: the planned notifications (S03-2, S03-3) as
/// requests with ids and payloads, capped, and diffed against the ones the
/// phone already holds (AC3, AC4).
library;

import 'dart:convert' show jsonDecode, jsonEncode;

import 'notification_ids.dart';
import 'planned_notification.dart';

/// The most notifications the app keeps scheduled at once (S03-5 AC4).
/// Android allows an app about 500 alarms; this leaves room.
const maxScheduledNotifications = 400;

/// The Android notification channel a notification goes to (S03-5 notes):
/// the user can mute each in Android's settings.
enum NotificationChannel {
  /// Window, report and chore reminders, and the last notification
  /// (S04-20 AC3).
  reminders,

  /// The monthly plan notification.
  monthlyPlan,
}

/// The channel of a notification of [kind].
NotificationChannel channelOf(ReminderKind kind) => switch (kind) {
  ReminderKind.monthlyPlan => NotificationChannel.monthlyPlan,
  ReminderKind.windowOpens ||
  ReminderKind.windowMidpoint ||
  ReminderKind.windowClosing ||
  ReminderKind.reportDue30 ||
  ReminderKind.reportDue7 ||
  ReminderKind.chore ||
  // The window reminders' channel, so muting it mutes this too (S04-20).
  ReminderKind.scheduleEnds => NotificationChannel.reminders,
};

/// The payload a notification carries (S03-5 AC3): JSON
/// `{"route": "...", "fireAt": "2026-12-01T08:00"}`. The time is in it so
/// that a change of the time of day alone changes the payload.
String notificationPayload({required String route, required DateTime fireAt}) =>
    jsonEncode({'route': route, 'fireAt': wallClockText(fireAt)});

/// The app route in [payload], or null when it has none: an empty or
/// unreadable payload, or a route that isn't an app path. Read tolerantly,
/// so a payload from another version never throws.
String? routeOfPayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    if (decoded case {'route': final String route}
        when route.startsWith('/') && !route.startsWith('//')) {
      return route;
    }
  } on FormatException {
    // Not JSON.
  }
  return null;
}

/// A notification to schedule on the phone.
final class NotificationRequest {
  const NotificationRequest({
    required this.id,
    required this.key,
    required this.channel,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.payload,
  });

  /// [planned] with its id ([notificationId] of its key), channel and
  /// payload.
  factory NotificationRequest.of(PlannedNotification planned) =>
      NotificationRequest(
        id: notificationId(planned.key),
        key: planned.key,
        channel: channelOf(planned.kind),
        fireAt: planned.fireAt,
        title: planned.title,
        body: planned.body,
        payload: notificationPayload(
          route: planned.route,
          fireAt: planned.fireAt,
        ),
      );

  final int id;
  final String key;
  final NotificationChannel channel;

  /// When it fires, as a wall-clock value (`planned_notification.dart`).
  /// The scheduler turns it into an instant on the phone.
  final DateTime fireAt;
  final String title;
  final String body;
  final String payload;

  @override
  bool operator ==(Object other) =>
      other is NotificationRequest &&
      other.id == id &&
      other.key == key &&
      other.channel == channel &&
      other.fireAt == fireAt &&
      other.title == title &&
      other.body == body &&
      other.payload == payload;

  @override
  int get hashCode =>
      Object.hash(id, key, channel, fireAt, title, body, payload);

  @override
  String toString() =>
      'NotificationRequest($id, $key, ${wallClockText(fireAt)}, "$title")';
}

/// A notification the phone holds, scheduled and not yet shown, as
/// `pendingNotificationRequests()` reports it.
final class PendingNotification {
  const PendingNotification({
    required this.id,
    this.title,
    this.body,
    this.payload,
  });

  final int id;
  final String? title;
  final String? body;
  final String? payload;

  @override
  String toString() => 'PendingNotification($id, "$title")';
}

/// The requests for [planned]: the earliest [limit] by `fireAt`, then key
/// (S03-5 AC4), in that order. A key whose id another earlier key already
/// has is left out, so no request replaces another.
///
/// The last notification ([ReminderKind.scheduleEnds], S04-20 AC1) always
/// takes one of the [limit] places: with it, the others are capped at
/// `limit - 1`, and one whose id is its id is left out. `withScheduleEnds`
/// places it on the day of the last one this keeps.
List<NotificationRequest> notificationRequests(
  Iterable<PlannedNotification> planned, {
  int limit = maxScheduledNotifications,
}) {
  if (limit < 1) return [];
  final sorted = sortNotifications([...planned]);
  final last = sorted
      .where((n) => n.kind == ReminderKind.scheduleEnds)
      .firstOrNull;
  final kept = last == null
      ? keptNotifications(sorted, limit: limit)
      : sortNotifications([
          ...keptNotifications(
            [
              for (final n in sorted)
                if (n.kind != ReminderKind.scheduleEnds) n,
            ],
            limit: limit - 1,
            reserved: {notificationId(last.key)},
          ),
          last,
        ]);
  return [for (final n in kept) NotificationRequest.of(n)];
}

/// The notifications of [planned] that the cap keeps (S03-5 AC4): the
/// earliest [limit] by `fireAt`, then key, in that order. One whose id an
/// earlier one already has, or whose id is in [reserved], is left out, so
/// no request replaces another.
List<PlannedNotification> keptNotifications(
  Iterable<PlannedNotification> planned, {
  int limit = maxScheduledNotifications,
  Set<int> reserved = const {},
}) {
  final sorted = sortNotifications([...planned]);
  final ids = {...reserved};
  final kept = <PlannedNotification>[];
  for (final notification in sorted) {
    if (kept.length >= limit) break;
    if (ids.add(notificationId(notification.key))) kept.add(notification);
  }
  return kept;
}

/// What to change on the phone to go from [NotificationDiff]'s pending
/// notifications to the planned ones.
final class NotificationDiff {
  const NotificationDiff({required this.cancel, required this.schedule});

  /// Ids to cancel, in the order of the pending list.
  final List<int> cancel;

  /// Requests to schedule after the cancels, in the planned order.
  final List<NotificationRequest> schedule;

  bool get isEmpty => cancel.isEmpty && schedule.isEmpty;
}

/// The changes from [pending] to [planned] (S03-5 AC3):
/// - a pending id that isn't planned is canceled;
/// - a planned id that isn't pending is scheduled;
/// - one whose title, body or payload changed is canceled and scheduled
///   again;
/// - an identical one is left alone.
///
/// Only these ids are touched: nothing is canceled wholesale, so
/// notifications already shown stay (S03-5 notes).
NotificationDiff diffNotifications({
  required Iterable<PendingNotification> pending,
  required Iterable<NotificationRequest> planned,
}) {
  final plannedById = {for (final request in planned) request.id: request};
  final cancel = <int>[];
  final unchanged = <int>{};
  for (final held in pending) {
    final wanted = plannedById[held.id];
    if (wanted == null) {
      cancel.add(held.id);
    } else if (wanted.title == held.title &&
        wanted.body == held.body &&
        wanted.payload == held.payload) {
      unchanged.add(held.id);
    } else {
      cancel.add(held.id);
    }
  }
  return NotificationDiff(
    cancel: cancel,
    schedule: [
      for (final request in plannedById.values)
        if (!unchanged.contains(request.id)) request,
    ],
  );
}
