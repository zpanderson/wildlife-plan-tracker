/// Which reminders this phone shows, and when (SCH-4 to SCH-8). The
/// settings are device-local, never synced (Q33, O5): S03-4 loads and saves
/// them in `local_settings`, through [SettingsStore], and shows them on the
/// Reminders screen.
library;

import '../reminder_rule.dart';
import '../settings_store.dart';

/// 8:00 AM, in minutes after midnight: the default reminder time.
const defaultReminderTime = 8 * 60;

/// The `local_settings` keys of [ReminderSettings] (S03-4's notes). They
/// are device-local and never synced, so each person's phone has its own
/// (SCH-8, Q33).
abstract final class ReminderSettingKeys {
  static const onlyMonthly = 'reminders.onlyMonthly';
  static const monthly = 'reminders.monthly';
  static const monthlyDay = 'reminders.monthlyDay';

  /// `HH:mm`.
  static const monthlyTime = 'reminders.monthlyTime';
  static const windowOpens = 'reminders.windowOpens';
  static const windowMidpoint = 'reminders.windowMidpoint';
  static const windowClosing = 'reminders.windowClosing';

  /// `HH:mm`.
  static const time = 'reminders.time';
  static const reportDue = 'reminders.reportDue';
  static const chores = 'reminders.chores';

  /// Every key, in the screen's order.
  static const all = [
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
  ];
}

/// A time of day as stored: `HH:mm`, e.g. "08:00" or "18:30".
String storedTimeOfDay(int minutes) {
  RangeError.checkValueInInterval(minutes, 0, lastMinuteOfDay, 'minutes');
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(minutes ~/ 60)}:${two(minutes % 60)}';
}

final _storedTime = RegExp(r'^(\d{1,2}):(\d{2})$');

/// The minutes after midnight of a stored `HH:mm` time, or null when
/// [text] isn't one (e.g. "25:00", "8.00" or null).
int? parseStoredTimeOfDay(String? text) {
  final match = _storedTime.firstMatch(text?.trim() ?? '');
  if (match == null) return null;
  final hour = int.parse(match[1]!);
  final minute = int.parse(match[2]!);
  if (hour > 23 || minute > 59) return null;
  return hour * 60 + minute;
}

/// A stored switch: "true" or "false", else null.
bool? _parseBool(String? text) => switch (text?.trim()) {
  'true' => true,
  'false' => false,
  _ => null,
};

/// A stored monthly day from 1 to [ReminderSettings.maxMonthlyDay], else
/// null.
int? _parseMonthlyDay(String? text) {
  final day = int.tryParse(text?.trim() ?? '');
  if (day == null || day < 1 || day > ReminderSettings.maxMonthlyDay) {
    return null;
  }
  return day;
}

/// "1st", "2nd", "3rd", "4th" … "11th", "12th", "13th" … "21st" … "28th":
/// the monthly notification's day as the Reminders screen shows it
/// (S03-4 AC1, AC3).
String ordinalDay(int day) {
  final suffix = (day % 100 >= 11 && day % 100 <= 13)
      ? 'th'
      : switch (day % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$day$suffix';
}

/// The Reminders screen's one choice of three (S09-9, P5), mapped onto the
/// keys stored today (D6): no value of its own is stored.
enum ReminderChoice {
  /// `onlyMonthly` off and at least one kind on.
  all('All reminders'),

  /// `onlyMonthly` on.
  monthlyOnly('Monthly summary only'),

  /// `onlyMonthly` off and every kind off.
  none('None');

  const ReminderChoice(this.label);

  final String label;
}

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

  /// The settings stored in [read]'s keys ([ReminderSettingKeys]): a
  /// missing key gives its default, and so does a value that isn't valid
  /// (S03-4 AC5): a monthly day outside 1 to [maxMonthlyDay], a time that
  /// isn't `HH:mm` from 00:00 to 23:59, or a switch other than "true" or
  /// "false". Never throws.
  factory ReminderSettings.fromStored(String? Function(String key) read) {
    final defaults = ReminderSettings();
    bool flag(String key, bool fallback) => _parseBool(read(key)) ?? fallback;
    return ReminderSettings(
      onlyMonthly: flag(ReminderSettingKeys.onlyMonthly, defaults.onlyMonthly),
      monthly: flag(ReminderSettingKeys.monthly, defaults.monthly),
      monthlyDay:
          _parseMonthlyDay(read(ReminderSettingKeys.monthlyDay)) ??
          defaults.monthlyDay,
      monthlyTime:
          parseStoredTimeOfDay(read(ReminderSettingKeys.monthlyTime)) ??
          defaults.monthlyTime,
      windowOpens: flag(ReminderSettingKeys.windowOpens, defaults.windowOpens),
      windowMidpoint: flag(
        ReminderSettingKeys.windowMidpoint,
        defaults.windowMidpoint,
      ),
      windowClosing: flag(
        ReminderSettingKeys.windowClosing,
        defaults.windowClosing,
      ),
      time:
          parseStoredTimeOfDay(read(ReminderSettingKeys.time)) ?? defaults.time,
      reportDue: flag(ReminderSettingKeys.reportDue, defaults.reportDue),
      chores: flag(ReminderSettingKeys.chores, defaults.chores),
    );
  }

  /// The settings saved in [store] ([ReminderSettings.fromStored]; S03-4
  /// AC5).
  static Future<ReminderSettings> load(SettingsStore store) async {
    final values = {
      for (final key in ReminderSettingKeys.all) key: await store.getValue(key),
    };
    return ReminderSettings.fromStored((key) => values[key]);
  }

  /// Writes every key of [ReminderSettingKeys] to [store], together
  /// (S03-4 AC4, AC5).
  Future<void> save(SettingsStore store) => store.setValues(toStored());

  /// The value of each key of [ReminderSettingKeys]: switches as "true" or
  /// "false", the monthly day as a number and times as `HH:mm`.
  Map<String, String> toStored() => {
    ReminderSettingKeys.onlyMonthly: '$onlyMonthly',
    ReminderSettingKeys.monthly: '$monthly',
    ReminderSettingKeys.monthlyDay: '$monthlyDay',
    ReminderSettingKeys.monthlyTime: storedTimeOfDay(monthlyTime),
    ReminderSettingKeys.windowOpens: '$windowOpens',
    ReminderSettingKeys.windowMidpoint: '$windowMidpoint',
    ReminderSettingKeys.windowClosing: '$windowClosing',
    ReminderSettingKeys.time: storedTimeOfDay(time),
    ReminderSettingKeys.reportDue: '$reportDue',
    ReminderSettingKeys.chores: '$chores',
  };

  /// These settings with the given values changed. Throws a [RangeError]
  /// as the constructor does.
  ReminderSettings copyWith({
    bool? onlyMonthly,
    bool? monthly,
    int? monthlyDay,
    int? monthlyTime,
    bool? windowOpens,
    bool? windowMidpoint,
    bool? windowClosing,
    int? time,
    bool? reportDue,
    bool? chores,
  }) => ReminderSettings(
    onlyMonthly: onlyMonthly ?? this.onlyMonthly,
    monthly: monthly ?? this.monthly,
    monthlyDay: monthlyDay ?? this.monthlyDay,
    monthlyTime: monthlyTime ?? this.monthlyTime,
    windowOpens: windowOpens ?? this.windowOpens,
    windowMidpoint: windowMidpoint ?? this.windowMidpoint,
    windowClosing: windowClosing ?? this.windowClosing,
    time: time ?? this.time,
    reportDue: reportDue ?? this.reportDue,
    chores: chores ?? this.chores,
  );

  /// "Only the monthly plan notification" turned on or off (S03-4 AC2).
  /// Turning it on turns "Monthly plan notification" on too; the other
  /// switches keep their values, so turning it off again brings them back.
  ReminderSettings withOnlyMonthly(bool value) =>
      copyWith(onlyMonthly: value, monthly: value ? true : null);

  /// Whether a kind other than the monthly one is on (S09-9).
  bool get _anyKindButMonthly =>
      windowOpens || windowMidpoint || windowClosing || reportDue || chores;

  /// Which of the three choices these settings are (S09-9).
  ReminderChoice get choice {
    if (onlyMonthly) return ReminderChoice.monthlyOnly;
    final anyOn =
        monthly ||
        windowOpens ||
        windowMidpoint ||
        windowClosing ||
        reportDue ||
        chores;
    return anyOn ? ReminderChoice.all : ReminderChoice.none;
  }

  /// These settings with [choice] made (S09-9): "Monthly summary only" is
  /// [withOnlyMonthly] on; "None" turns it and every kind off; "All
  /// reminders" turns it off and keeps the kinds as they were, or, when no
  /// kind but the monthly one is on (from "None", or from "Monthly summary
  /// only" after "None"; QA round 1, observation 1), turns every kind on.
  ReminderSettings withChoice(ReminderChoice choice) => switch (choice) {
    ReminderChoice.monthlyOnly => withOnlyMonthly(true),
    ReminderChoice.none => copyWith(
      onlyMonthly: false,
      monthly: false,
      windowOpens: false,
      windowMidpoint: false,
      windowClosing: false,
      reportDue: false,
      chores: false,
    ),
    ReminderChoice.all when !_anyKindButMonthly => copyWith(
      onlyMonthly: false,
      monthly: true,
      windowOpens: true,
      windowMidpoint: true,
      windowClosing: true,
      reportDue: true,
      chores: true,
    ),
    ReminderChoice.all => withOnlyMonthly(false),
  };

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
  String toString() => 'ReminderSettings(${toStored()})';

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
