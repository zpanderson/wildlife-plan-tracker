/// Rules for the guided import's plan fields (S01-8, S01-9).
library;

import 'activity.dart';
import 'advice.dart';
import 'text_input.dart';

/// The earliest plan start year accepted (Q14).
const minPlanYear = 1990;

/// The latest plan end year accepted.
const maxPlanEndYear = 2100;

/// The latest plan start year accepted on [today]: next year (Q14).
int maxPlanStartYear(DateTime today) => today.year + 1;

/// The longest target species name, in characters (Q45).
const maxSpeciesNameLength = 100;

/// The most target species a plan may list (Q45).
const maxSpeciesCount = 20;

/// The longest "Prepared by" text, in characters (Q45).
const maxPreparerLength = 100;

/// Exactly 4 ASCII digits: "+2026", "02026", "0x7EA", "2026.0" and
/// full-width digits don't match (S02-7 AC3, Q14).
final _yearPattern = RegExp(r'^[0-9]{4}$');

/// [text] (trimmed) as a year, or null unless it is exactly 4 digits.
int? readYear(String text) {
  final trimmed = text.trim();
  return _yearPattern.hasMatch(trimmed) ? int.parse(trimmed) : null;
}

int? _readYear(String text) => readYear(text);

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

/// The target species typed as a comma-separated list, trimmed, without
/// blanks, and without repeats (ignoring case), keeping the first (S02-7
/// AC4): "Deer, deer, Quail" gives ["Deer", "Quail"].
List<String> cleanSpecies(String text) {
  final seen = <String>{};
  return [
    for (final name in splitCommaList(text))
      if (seen.add(name.toLowerCase())) name,
  ];
}

/// The error text for "Target species", or null: each name at most
/// [maxSpeciesNameLength] characters, and at most [maxSpeciesCount] names
/// after repeats are dropped.
String? targetSpeciesError(String text) {
  final names = cleanSpecies(text);
  for (final name in names) {
    if (characterCount(name) > maxSpeciesNameLength) {
      return 'Keep each species name to $maxSpeciesNameLength characters or '
          'fewer';
    }
  }
  if (names.length > maxSpeciesCount) {
    return 'List $maxSpeciesCount species or fewer';
  }
  return null;
}

/// The error text for "Prepared by", or null. Empty is valid.
String? preparerError(String text) => maxLengthError(text, maxPreparerLength);

/// The advice for ticked activities that have no practice yet (S02-19
/// AC11), shown on step 4 and Review: a caution Recommendation based on the
/// 3-of-7 rule, or null when every ticked activity has one. Activities are
/// joined as in S01-9 AC11 ("A, B and C").
Advice? missingPracticesAdvice(List<Activity> missing) => _missingPractices(
  missing,
  one: 'Add one, or go back and untick it.',
  many: 'Add practices, or go back and untick them.',
);

/// The same advice on the Plan screen (S02-23 AC6, observation 85), which
/// points to "Edit plan": null when every ticked activity has a practice.
Advice? planScreenMissingPracticesAdvice(List<Activity> missing) =>
    _missingPractices(
      missing,
      one: 'Edit the plan to add one, or untick it.',
      many: 'Edit the plan to add practices, or untick them.',
    );

/// The missing-practices advice ending with [one] for one activity, or
/// [many] for several.
Advice? _missingPractices(
  List<Activity> missing, {
  required String one,
  required String many,
}) {
  if (missing.isEmpty) return null;
  final names = joinWithAnd([for (final activity in missing) activity.label]);
  final text = missing.length == 1
      ? "$names has no practice yet, so it can't count toward 3-of-7. $one"
      : "$names have no practices yet, so they can't count toward 3-of-7. "
            '$many';
  return Advice.recommendation(
    text,
    referenceId: ReferenceIds.threeOfSevenRule,
  );
}

/// The question asked before unticking an activity that has practices
/// (S01-9 AC12): "Remove 2 practices under Habitat control?"
String removePracticesQuestion(Activity activity, int count) {
  final noun = count == 1 ? 'practice' : 'practices';
  return 'Remove $count $noun under ${activity.label}?';
}
