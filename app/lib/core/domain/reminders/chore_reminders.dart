/// Repeating chores and their reminders (S03-3 AC1 to AC6, SCH-6).
///
/// Chores are shared per person (O5): the data layer passes only the
/// current person's chores (SCH-8, D4), and whether this phone shows them
/// is its own setting (Q33).
library;

import '../formatting.dart';
import '../reminder_rule.dart';
import 'planned_notification.dart';
import 'reminder_settings.dart';
import 'schedule_input.dart';

/// The ISO weekday names, index 0 = Monday.
const _weekdayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', //
  'Friday', 'Saturday', 'Sunday',
];

/// When a chore repeats: weekly on some days, or monthly on one day, at a
/// time of day.
final class ChoreRule {
  /// Weekly on [weekdays] (ISO, 1 = Monday … 7 = Sunday), kept sorted and
  /// without repeats.
  ///
  /// Throws an [ArgumentError] when [weekdays] is empty or has a day outside
  /// 1–7, or [timeOfDay] is outside 0 to [lastMinuteOfDay].
  ChoreRule.weekly(Iterable<int> weekdays, {required int timeOfDay})
    : this._(
        ReminderRuleKind.weekly,
        (weekdays.toSet().toList()..sort()),
        null,
        timeOfDay,
      );

  /// Monthly on [dayOfMonth] (1–31); in a shorter month, on its last day.
  ///
  /// Throws a [RangeError] when [dayOfMonth] is outside 1–31 or [timeOfDay]
  /// is outside 0 to [lastMinuteOfDay].
  ChoreRule.monthly(int dayOfMonth, {required int timeOfDay})
    : this._(ReminderRuleKind.monthly, const [], dayOfMonth, timeOfDay);

  ChoreRule._(this.kind, List<int> weekdays, this.dayOfMonth, this.timeOfDay)
    : weekdays = List.unmodifiable(weekdays) {
    RangeError.checkValueInInterval(timeOfDay, 0, lastMinuteOfDay, 'timeOfDay');
    if (kind == ReminderRuleKind.weekly) {
      if (weekdays.isEmpty) {
        throw ArgumentError.value(weekdays, 'weekdays', 'needs a day');
      }
      for (final day in weekdays) {
        RangeError.checkValueInInterval(day, 1, 7, 'weekday');
      }
    } else {
      RangeError.checkValueInInterval(dayOfMonth!, 1, 31, 'dayOfMonth');
    }
  }

  final ReminderRuleKind kind;

  /// ISO weekdays, ascending; empty for a monthly rule.
  final List<int> weekdays;

  /// 1–31 for a monthly rule; null for a weekly one.
  final int? dayOfMonth;

  /// Minutes after midnight (D2).
  final int timeOfDay;

  /// Whether the chore comes on the calendar date [day]: on one of its
  /// weekdays, or on its day of the month, which is the month's last day
  /// when the month is shorter (S03-3 AC3).
  bool firesOn(DateTime day) {
    if (kind == ReminderRuleKind.weekly) return weekdays.contains(day.weekday);
    final lastDay = DateTime.utc(day.year, day.month + 1, 0).day;
    final wanted = dayOfMonth! > lastDay ? lastDay : dayOfMonth!;
    return day.day == wanted;
  }

  @override
  bool operator ==(Object other) =>
      other is ChoreRule &&
      other.kind == kind &&
      other.dayOfMonth == dayOfMonth &&
      other.timeOfDay == timeOfDay &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.indexed.every((e) => weekdays[e.$1] == e.$2);

  @override
  int get hashCode =>
      Object.hash(kind, Object.hashAll(weekdays), dayOfMonth, timeOfDay);

  @override
  String toString() => 'ChoreRule(${choreRuleLabel(this)})';
}

/// [rule] as shown to the user (S03-3 AC1): "Every Monday at 7:00 AM",
/// "Every Monday and Thursday at 7:00 AM" (Monday first), "Every day at
/// 7:00 AM" for all seven days, and "Monthly on day 15 at 6:30 PM".
String choreRuleLabel(ChoreRule rule) {
  final time = formatTimeOfDay(rule.timeOfDay);
  if (rule.kind == ReminderRuleKind.monthly) {
    return 'Monthly on day ${rule.dayOfMonth} at $time';
  }
  final days = rule.weekdays.length == 7
      ? 'day'
      : cappedList([
          for (final day in rule.weekdays) _weekdayNames[day - 1],
        ], max: 7);
  return 'Every $days at $time';
}

/// A repeating chore: the fields of a `reminders` row (S02-5) that the
/// rules need.
final class ChoreInfo {
  /// Throws an [ArgumentError] when both [practiceKey] and [title] are
  /// null, as the table's check does.
  ChoreInfo({
    required this.id,
    required this.rule,
    this.practiceKey,
    this.title,
    this.enabled = true,
  }) {
    if (practiceKey == null && title == null) {
      throw ArgumentError('A chore needs a practice key or a title');
    }
  }

  final String id;
  final ChoreRule rule;

  /// The planned practice it is for; null for a custom chore.
  final String? practiceKey;

  /// A custom chore's name, such as "Fill feeders".
  final String? title;

  /// The chore's own switch (S03-4 AC9).
  final bool enabled;

  /// Whether it is a custom chore, with no practice.
  bool get isCustom => practiceKey == null;

  @override
  String toString() => 'ChoreInfo($id, ${practiceKey ?? title})';
}

/// The chore reminders of [properties] from [now] (a wall-clock value)
/// through today + [horizonDays] (S03-3 AC2 to AC6): one on each day its
/// rule fires, at its time, after [now].
///
/// A custom chore is titled with its name and opens Home for its property.
/// A practice chore comes only on days when the version in effect has the
/// practice, the practice applies in that year and its window contains the
/// month. It is titled with the practice's description and opens the log
/// form for it with today's date. Disabled chores, `chores` off and
/// `onlyMonthly` on give none.
///
/// Throws a [RangeError] when [horizonDays] is negative.
List<PlannedNotification> planChoreReminders({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
  int horizonDays = defaultHorizonDays,
}) {
  final days = horizonDates(now, horizonDays);
  if (!settings.choresOn) return [];
  final after = wallClock(now);
  final result = <PlannedNotification>[];
  for (final property in properties) {
    for (final chore in property.chores) {
      if (!chore.enabled) continue;
      final body = '${property.name} · ${choreRuleLabel(chore.rule)}';
      for (final day in days) {
        if (!chore.rule.firesOn(day)) continue;
        final fireAt = atTimeOfDay(day, chore.rule.timeOfDay);
        if (!fireAt.isAfter(after)) continue;
        final String title;
        final String route;
        if (chore.practiceKey case final key?) {
          final description = _practiceInSeason(property, key, day);
          if (description == null) continue;
          title = description;
          route = Uri(
            path: '/log/new',
            queryParameters: {
              'propertyId': property.id,
              'practiceKey': key,
              'date': 'today',
            },
          ).toString();
        } else {
          title = chore.title!;
          route = Uri(
            path: '/home',
            queryParameters: {'propertyId': property.id},
          ).toString();
        }
        result.add(
          PlannedNotification(
            key: '${chore.id}|${isoDate(day)}',
            kind: ReminderKind.chore,
            propertyId: property.id,
            fireAt: fireAt,
            title: title,
            body: body,
            route: route,
          ),
        );
      }
    }
  }
  return sortNotifications(result);
}

/// The description of the practice [practiceKey] when the version in
/// effect on [day] has it, it applies in [day]'s year and its window
/// contains [day]'s month; otherwise null.
String? _practiceInSeason(
  PropertyScheduleInput property,
  String practiceKey,
  DateTime day,
) {
  final plan = property.planOn(day);
  if (plan == null) return null;
  for (final practice in plan.practices) {
    if (practice.practiceKey == practiceKey &&
        practice.window.containsMonth(day.month)) {
      return practice.description;
    }
  }
  return null;
}
