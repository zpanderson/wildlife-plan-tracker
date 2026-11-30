/// How a chore reminder repeats (SCH-6). Persisted by name.
enum ReminderRuleKind {
  /// On the chosen ISO weekdays (1 = Monday … 7 = Sunday).
  weekly,

  /// On one day of the month (1–31).
  monthly,
}

/// The last minute of a day, as minutes after midnight.
const lastMinuteOfDay = 24 * 60 - 1;
