/// Rules for the "Repeating chores" screen and its editor (S03-4 AC6 to
/// AC10): the editor's validations, which `ReminderFields` also runs before
/// it writes (D11), what a practice's frequency preselects, and how a chore
/// is named, with advice when its practice has left the plan (O18).
library;

import '../advice.dart';
import '../dashboard.dart';
import '../frequency.dart';
import '../plan_rules.dart';
import '../reminder_rule.dart';
import '../text_input.dart';
import 'chore_reminders.dart';

/// The longest name of a chore that isn't for a practice, in characters as
/// the user sees them (S03-4 AC8).
const maxChoreNameLength = 100;

/// The editor's Name message for a blank name (S03-4 AC8).
const enterChoreNameMessage = 'Enter a name';

/// The editor's message for a weekly chore with no day (S03-4 AC8).
const chooseDayMessage = 'Choose at least one day';

/// The "Name" error of a chore that isn't for a practice, or null when it
/// is valid (S03-4 AC8).
String? choreNameError(String text) {
  if (text.trim().isEmpty) return enterChoreNameMessage;
  return maxLengthError(text, maxChoreNameLength);
}

/// The day chips' error: [chooseDayMessage] for a weekly chore with no
/// day, else null (S03-4 AC8).
String? choreWeekdaysError(ReminderRuleKind kind, Iterable<int> weekdays) =>
    kind == ReminderRuleKind.weekly && weekdays.isEmpty
    ? chooseDayMessage
    : null;

/// What picking a practice of [frequency] preselects (S03-4 AC7): a Weekly
/// practice gives Weekly on Monday, a Monthly one gives Monthly on day 1.
/// Null for other frequencies, which leave the editor as it is. It applies
/// only while [presetApplies] (S03-32 AC9).
({ReminderRuleKind kind, List<int> weekdays, int dayOfMonth})?
presetForFrequency(Frequency frequency) => switch (frequency.kind) {
  FrequencyKind.weekly => (
    kind: ReminderRuleKind.weekly,
    weekdays: const [DateTime.monday],
    dayOfMonth: 1,
  ),
  FrequencyKind.monthly => (
    kind: ReminderRuleKind.monthly,
    weekdays: const [],
    dayOfMonth: 1,
  ),
  _ => null,
};

/// Whether picking a practice may apply its preset ([presetForFrequency])
/// to a chore whose editor shows [kind] under "Repeats" (S03-32 AC9): only
/// while no day is chosen there, no weekday for Weekly ([weekdays] empty)
/// and no day of the month for Monthly ([dayOfMonthChosen] false). Once a
/// day is chosen, picking another practice changes only "For". A preset
/// never changes the time.
bool presetApplies({
  required ReminderRuleKind kind,
  required Iterable<int> weekdays,
  required bool dayOfMonthChosen,
}) => switch (kind) {
  ReminderRuleKind.weekly => weekdays.isEmpty,
  ReminderRuleKind.monthly => !dayOfMonthChosen,
};

/// The row's and the editor's text for a chore whose practice isn't in the
/// plan in effect today (S03-4 AC10, S03-32 AC1, O18).
const notInCurrentPlanText = 'Not in the current plan';

/// The editor's advice under "For" for such a chore: a caution
/// Recommendation with no link (S03-4 AC10). It never blocks saving.
const notInCurrentPlanAdvice = Advice.recommendation(notInCurrentPlanText);

/// A chore's title when its practice is in no saved version, and it has
/// no title of its own (a row from another phone, for instance).
const unknownPracticeTitle = 'A practice no longer in any plan';

/// The practices of the property's active version, in plan order: what
/// the editor's "For" offers (S03-4 AC7). Empty with no active version.
List<PlannedPracticeInfo> currentPlanPractices(PropertyPlans plans) {
  for (final version in plans.versions) {
    if (version.status == PlanVersionStatus.active) {
      return plans.practicesOf(version.id);
    }
  }
  return const [];
}

/// What a chore is for, as the screen shows it.
typedef ChoreSubject = ({
  /// The row's title: a practice's description, or the chore's own name.
  String title,

  /// Whether the chore is for a practice that isn't in the plan in effect
  /// today (S03-4 AC10, S03-32 AC1).
  bool notInCurrentPlan,
});

/// The title of a chore for [practiceKey] (or with its own [title]), and
/// whether its practice is out of the plan on [today] (S03-4 AC9, AC10;
/// S03-32 AC1).
///
/// "In the current plan" is among the practices of the version in effect
/// on [today] that apply in [today]'s year ([PropertyPlans.planOn]), as
/// S03-3 AC4's chore reminders read the plan, so a version saved to take
/// effect later changes nothing until its date. Such a practice gives its
/// description there. Any other gives its description from the latest
/// version that has it, and [ChoreSubject.notInCurrentPlan]; this is
/// advice, never a block (O18). A custom chore is never flagged.
ChoreSubject choreSubject({
  required String? practiceKey,
  required String? title,
  required PropertyPlans plans,
  required DateTime today,
}) {
  if (practiceKey == null) {
    return (title: title ?? '', notInCurrentPlan: false);
  }
  for (final practice
      in plans.planOn(today)?.practices ?? const <PlannedPracticeInfo>[]) {
    if (practice.practiceKey == practiceKey) {
      return (title: practice.description, notInCurrentPlan: false);
    }
  }
  final latest = plans.latestPractice(practiceKey);
  return (
    title: latest?.description ?? title ?? unknownPracticeTitle,
    notInCurrentPlan: true,
  );
}

/// The rule of a stored chore, or null when its fields don't make one (a
/// row from another phone that this version can't read; D16's spirit:
/// read tolerantly, never throw).
ChoreRule? choreRuleOf({
  required ReminderRuleKind kind,
  required List<int> weekdays,
  required int? dayOfMonth,
  required int timeOfDay,
}) {
  try {
    return switch (kind) {
      ReminderRuleKind.weekly => ChoreRule.weekly(
        weekdays,
        timeOfDay: timeOfDay,
      ),
      ReminderRuleKind.monthly => ChoreRule.monthly(
        dayOfMonth ?? 0,
        timeOfDay: timeOfDay,
      ),
    };
  } on ArgumentError {
    return null;
  }
}
