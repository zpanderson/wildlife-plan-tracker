/// Window reminders (S03-2, SCH-4): when a practice's window opens, halfway
/// through it if the practice isn't started, and 2 weeks before it closes
/// if it isn't done.
library;

import '../formatting.dart';
import '../plan_rules.dart';
import '../practice_progress.dart';
import '../timing_window.dart';
import 'planned_notification.dart';
import 'reminder_settings.dart';
import 'schedule_input.dart';
import 'seasons.dart';

/// The window reminders of [properties] from [now] (a wall-clock value)
/// through today + [horizonDays] (S03-2 AC3 to AC12).
///
/// For each day D, the version in effect on D decides which practices count
/// (S03-2 AC9), and only those that apply in D's year (PLN-6). A practice
/// gets a reminder on D when D is the opens, midpoint or closing day
/// ([keyDates]) of its season starting in D's year − 1 or D's year, judged
/// by its status in D's year (Q16): Done gets none, In progress gets no
/// midpoint (Q18). The practices of one property, kind and day become one
/// notification (S03-2 AC7). Only notifications after [now] are kept.
///
/// Throws a [RangeError] when [horizonDays] is negative.
List<PlannedNotification> planWindowReminders({
  required DateTime now,
  required ReminderSettings settings,
  required Iterable<PropertyScheduleInput> properties,
  int horizonDays = defaultHorizonDays,
}) {
  final days = horizonDates(now, horizonDays);
  final enabled = {
    if (settings.windowOpensOn) ReminderKind.windowOpens,
    if (settings.windowMidpointOn) ReminderKind.windowMidpoint,
    if (settings.windowClosingOn) ReminderKind.windowClosing,
  };
  if (enabled.isEmpty) return [];
  final after = wallClock(now);
  final result = <PlannedNotification>[];
  for (final property in properties) {
    for (final day in days) {
      final fireAt = atTimeOfDay(day, settings.time);
      if (!fireAt.isAfter(after)) continue;
      final plan = property.planOn(day);
      if (plan == null) continue;
      final due = _dueOn(day, plan.practices, property, enabled);
      for (final kind in ReminderKind.values) {
        final items = due[kind];
        if (items == null || items.isEmpty) continue;
        result.add(
          PlannedNotification(
            key: '${property.id}|${kind.name}|${isoDate(day)}',
            kind: kind,
            propertyId: property.id,
            fireAt: fireAt,
            title: _title(kind, items),
            body: '${property.name} · ${_body(kind, items)}',
            route: agendaRoute(property.id, day),
          ),
        );
      }
    }
  }
  return sortNotifications(result);
}

/// A practice due a window reminder on a day: its season, and its progress
/// in the day's year.
typedef _Due = ({
  int planIndex,
  PlannedPracticeInfo practice,
  Season season,
  PracticeProgress progress,
});

/// The practices due each [enabled] kind of reminder on [day], in activity
/// enum order and then plan order.
Map<ReminderKind, List<_Due>> _dueOn(
  DateTime day,
  List<PlannedPracticeInfo> practices,
  PropertyScheduleInput property,
  Set<ReminderKind> enabled,
) {
  final due = <ReminderKind, List<_Due>>{};
  for (final (index, practice) in practices.indexed) {
    final progress = property.progressOf(practice, day.year);
    if (progress.status == PracticeStatus.done) continue;
    final added = <ReminderKind>{};
    for (final startYear in [day.year - 1, day.year]) {
      final season = seasonOf(practice.window, startYear);
      final dates = keyDates(season);
      final kinds = [
        if (dates.opens == day) ReminderKind.windowOpens,
        if (dates.midpoint == day &&
            progress.status == PracticeStatus.notStarted)
          ReminderKind.windowMidpoint,
        if (dates.closing == day) ReminderKind.windowClosing,
      ];
      for (final kind in kinds) {
        // A practice is listed once per kind and day.
        if (!enabled.contains(kind) || !added.add(kind)) continue;
        due.putIfAbsent(kind, () => []).add((
          planIndex: index,
          practice: practice,
          season: season,
          progress: progress,
        ));
      }
    }
  }
  for (final items in due.values) {
    items.sort((a, b) {
      final byActivity = a.practice.activity.index.compareTo(
        b.practice.activity.index,
      );
      return byActivity != 0 ? byActivity : a.planIndex.compareTo(b.planIndex);
    });
  }
  return due;
}

String _title(ReminderKind kind, List<_Due> items) {
  final subject = items.length == 1
      ? items.single.practice.description
      : '${items.length} practices';
  return switch (kind) {
    ReminderKind.windowOpens => 'Now in season: $subject',
    ReminderKind.windowMidpoint => 'Not started yet: $subject',
    _ => '2 weeks left: $subject',
  };
}

String _body(ReminderKind kind, List<_Due> items) {
  if (items.length > 1) {
    final names = cappedList([
      for (final item in items) item.practice.description,
    ]);
    return switch (kind) {
      ReminderKind.windowOpens => names,
      ReminderKind.windowMidpoint => 'Halfway through their windows: $names',
      _ => 'Windows end soon: $names',
    };
  }
  final item = items.single;
  final window = _windowLabel(item.practice.window);
  final until = formatMonthDay(item.season.end);
  switch (kind) {
    case ReminderKind.windowOpens:
      return '$window, until $until';
    case ReminderKind.windowMidpoint:
      return 'Halfway through $window, until $until';
    default:
      final progress = item.progress;
      final status = [
        progress.status.label,
        ?progress.progressLabel,
      ].join(', ');
      return '$status · Window ends $until';
  }
}

/// The window's label, with "Year-round" for any window covering all 12
/// months, which runs from Jan 1 to Dec 31 (Q18).
String _windowLabel(TimingWindow window) =>
    window.coversWholeYear ? TimingWindow.yearRound.label : window.label;
