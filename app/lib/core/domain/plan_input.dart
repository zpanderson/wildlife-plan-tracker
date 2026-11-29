/// Rules for the guided import's plan fields (S01-8, S01-9).
library;

import 'activity.dart';
import 'text_input.dart';

/// The earliest plan start year accepted (Q14).
const minPlanYear = 1990;

/// The latest plan end year accepted.
const maxPlanEndYear = 2100;

/// The latest plan start year accepted on [today]: next year (Q14).
int maxPlanStartYear(DateTime today) => today.year + 1;

/// [text] as a whole number, or null.
int? _readYear(String text) => int.tryParse(text.trim());

/// The error text for the plan's start year on [today], or null when it is
/// valid.
String? planStartYearError(String text, {required DateTime today}) {
  if (text.trim().isEmpty) return "Enter the plan's start year";
  final year = _readYear(text);
  final latest = maxPlanStartYear(today);
  if (year == null || year < minPlanYear || year > latest) {
    return 'Enter a year between $minPlanYear and $latest';
  }
  return null;
}

/// The error text for the plan's end year (asked for when the plan is not
/// ongoing), or null when it is valid. [startYear] is the valid start year,
/// if any.
String? planEndYearError(String text, {required int? startYear}) {
  if (text.trim().isEmpty) return "Enter the plan's end year";
  final year = _readYear(text);
  if (year == null || year < minPlanYear || year > maxPlanEndYear) {
    return 'Enter a year between $minPlanYear and $maxPlanEndYear';
  }
  if (startYear != null && year < startYear) {
    return "End year can't be before the start year";
  }
  return null;
}

/// The wizard's message when ticked activities have no practice (S01-9
/// AC11), with [missing] in enum order: "Add at least one practice under
/// Supplemental water, or go back and untick it."
String missingPracticesMessage(List<Activity> missing) {
  final names = joinWithAnd([for (final activity in missing) activity.label]);
  final pronoun = missing.length == 1 ? 'it' : 'them';
  return 'Add at least one practice under $names, or go back and untick '
      '$pronoun.';
}

/// The question asked before unticking an activity that has practices
/// (S01-9 AC12): "Remove 2 practices under Habitat control?"
String removePracticesQuestion(Activity activity, int count) {
  final noun = count == 1 ? 'practice' : 'practices';
  return 'Remove $count $noun under ${activity.label}?';
}
