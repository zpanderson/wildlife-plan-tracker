/// Which reminders this phone shows, and when (SCH-4 to SCH-8). The
/// settings are device-local, never synced (Q33, O5); S03-4 loads and saves
/// them in `local_settings` and shows them on the Reminders screen.
library;

import '../reminder_rule.dart';

/// 8:00 AM, in minutes after midnight: the default reminder time.
const defaultReminderTime = 8 * 60;

/// The phone's reminder settings, with S03-4's defaults.
final class ReminderSettings {
  /// Throws a [RangeError] when [monthlyDay] is outside 1 to
  /// [maxMonthlyDay], or a time is outside 0 to [lastMinuteOfDay].
  ReminderSettings({
    this.onlyMonthly = false,
    this.monthly = true,
    this.monthlyDay = 1,
    this.monthlyTime = defaultReminderTime,
    this.windowOpens = true,
    this.windowMidpoint = true,
    this.windowClosing = true,
    this.time = defaultReminderTime,
    this.reportDue = true,
    this.chores = true,
  }) {
    RangeError.checkValueInInterval(monthlyDay, 1, maxMonthlyDay, 'monthlyDay');
    RangeError.checkValueInInterval(
      monthlyTime,
      0,
      lastMinuteOfDay,
      'monthlyTime',
    );
    RangeError.checkValueInInterval(time, 0, lastMinuteOfDay, 'time');
  }

  /// The latest day the monthly notification can be set to, so it comes
  /// every month (Q19).
  static const maxMonthlyDay = 28;

  /// "Only the monthly plan notification": every other kind is off, and the
  /// monthly one is on whatever [monthly] says (S03-4 AC2).
  final bool onlyMonthly;

  /// "Monthly plan notification".
  final bool monthly;

  /// The monthly notification's day of the month, 1 to [maxMonthlyDay].
  final int monthlyDay;

  /// The monthly notification's time, in minutes after midnight (D2).
  final int monthlyTime;

  /// "When a window opens".
  final bool windowOpens;

  /// "Halfway through, if not started".
  final bool windowMidpoint;

  /// "2 weeks before it closes, if not done".
  final bool windowClosing;

  /// "Reminder time" for window and report reminders, in minutes after
  /// midnight (D2).
  final int time;

  /// "Annual report: 30 and 7 days before it's due".
  final bool reportDue;

  /// "Chore reminders".
  final bool chores;

  /// Whether monthly plan notifications are planned: [monthly], or
  /// [onlyMonthly], which turns it on.
  bool get monthlyOn => monthly || onlyMonthly;

  /// Whether window reminders of the given kinds are planned.
  bool get windowOpensOn => windowOpens && !onlyMonthly;
  bool get windowMidpointOn => windowMidpoint && !onlyMonthly;
  bool get windowClosingOn => windowClosing && !onlyMonthly;

  /// Whether annual report reminders are planned.
  bool get reportDueOn => reportDue && !onlyMonthly;

  /// Whether chore reminders are planned.
  bool get choresOn => chores && !onlyMonthly;

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.onlyMonthly == onlyMonthly &&
      other.monthly == monthly &&
      other.monthlyDay == monthlyDay &&
      other.monthlyTime == monthlyTime &&
      other.windowOpens == windowOpens &&
      other.windowMidpoint == windowMidpoint &&
      other.windowClosing == windowClosing &&
      other.time == time &&
      other.reportDue == reportDue &&
      other.chores == chores;

  @override
  int get hashCode => Object.hash(
    onlyMonthly,
    monthly,
    monthlyDay,
    monthlyTime,
    windowOpens,
    windowMidpoint,
    windowClosing,
    time,
    reportDue,
    chores,
  );
}
