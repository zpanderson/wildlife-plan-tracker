/// The property boundary's boxes (S05-8; MAP-6, MAP-18, D36, D40, O49
/// question 7, O50; map history design 6.5 and 6.11; `sprint-05.md`,
/// "Texts and labels"): their texts, the line of "Add to the 2023 map?",
/// the lines that say why an answer isn't offered (AC11), and whether a
/// change alters today's boundary (AC4's acreage offer).
/// What each box offers, its dates and limits are S05-13's
/// (`placement_changes.dart`), the functions a feature's boxes use, read
/// for the boundary's rows (design 6.5). Nothing here reads a clock (D2).
library;

import '../formatting.dart';
import 'placement_changes.dart';
import 'placement_texts.dart' show notThereYetSecondLine;
import 'placements.dart' show calendarDate;

/// The texts of the boundary's boxes (design 6.11).
abstract final class BoundaryBoxTexts {
  /// "Edit shape"'s Save on today's map (AC1).
  static const saveTitle = 'Save the new property boundary?';

  /// "The property changed": a new outline from a date, today by default.
  static const propertyChanged = 'The property changed';

  /// The line under "The property changed": "From today. Earlier dates
  /// keep the old boundary."; after "Change date", "From Nov 20, 2026. …".
  static String propertyChangedLine(DateTime date, {required DateTime today}) =>
      'From ${_from(date, today)}. Earlier dates keep the old boundary.';

  /// "Fix the outline", and its line on today's map.
  static const fixOutline = 'Fix the outline';
  static const fixLine = 'It was always this shape.';

  /// "Delete boundary" on today's map: today's title (S03-12 AC7, AC2).
  static const deleteTitle = 'Delete the property boundary?';

  /// "No boundary from": no boundary from a date, today by default.
  static const noBoundaryFrom = 'No boundary from';

  /// The line under "No boundary from" on today's map: "From today.
  /// Earlier dates keep the boundary."; after "Change date", "From Nov 20,
  /// 2026. …".
  static String noBoundaryFromLine(DateTime date, {required DateTime today}) =>
      'From ${_from(date, today)}. Earlier dates keep the boundary.';

  /// "Remove it from every year", and its line.
  static const removeFromEveryYear = 'Remove it from every year';
  static const removeFromEveryYearLine =
      'It was a mistake. It goes from every year.';

  /// Today's sentence under the delete box's answers (S03-12 AC7).
  static const totalAcresStays = 'Total acres stays as it is.';

  /// "It changed later" on a past year (AC5).
  static const changedLater = 'It changed later';

  /// Its first line: "The property had this boundary until it changed on
  /// Jan 1, 2024." [date] is the day of the change.
  static String changedLaterLine(DateTime date) =>
      'The property had this boundary until it changed on '
      '${formatDate(calendarDate(date))}.';

  /// "No boundary yet" on a past year (AC5).
  static const noBoundaryYet = 'No boundary yet';

  /// Its first line: "The property had no boundary until Jan 1, 2024."
  static String noBoundaryYetLine(DateTime date) =>
      'The property had no boundary until ${formatDate(calendarDate(date))}.';

  /// Its second line: "It comes off the 2023 map and earlier ones. From
  /// Jan 1, 2024 nothing changes." [year] is the last year whose map
  /// changes; [date] the day the boundary begins.
  /// The features' "It wasn't there yet" has the same line (S05-14), from
  /// one function.
  static String noBoundaryYetSecondLine(int year, DateTime date) =>
      notThereYetSecondLine(year, date);

  /// "No boundary from" on a past year, its first line: "The property had
  /// no boundary from Jan 1, 2023." Its second is
  /// `noLongerThereSecondLine` (S05-14 AC8).
  static String noBoundaryFromPastLine(DateTime date) =>
      'The property had no boundary from ${formatDate(calendarDate(date))}.';

  /// "Draw boundary"'s Save on a past year with none: "Add to the 2023
  /// map?", with "Add" and "Cancel" (as a feature's, design 10).
  static String yearAddTitle(int year) => 'Add to the $year map?';
  static const add = 'Add';
  static const cancel = 'Cancel';

  static String _from(DateTime date, DateTime today) =>
      calendarDate(date) == calendarDate(today)
      ? 'today'
      : formatDate(calendarDate(date));
}

/// The line of "Add to the 2023 map?" for the boundary (design 6.5, 6.11),
/// from the [dates] the new outline holds (`yearAddDates`): "The boundary
/// will be on the map in every year, today's included." (no boundary in
/// any year); "The boundary will be on the map up to Dec 31, 2023: the
/// maps of 2023 and earlier." (before an outline that begins later); "The
/// boundary will be on the map from Jan 1, 2023 until today: the maps of
/// 2023 to 2026, and today's." (removed before). Between an earlier
/// removal and a later outline, "from Jan 1, 2023 to Dec 31, 2024: the
/// maps of 2023 to 2024." (or "the 2023 map only."), in the pattern of a
/// feature's "Add to the 2023 map?".
String boundaryYearAddLine(ChangedDates dates) {
  final first = dates.first;
  final last = dates.last;
  if (first == null && last == null) {
    return "The boundary will be on the map in every year, today's included.";
  }
  final when = first == null
      ? 'up to ${formatDate(last!)}'
      : last == null
      ? 'from ${formatDate(first)} until today'
      : 'from ${formatDate(first)} to ${formatDate(last)}';
  final maps = dates.maps;
  final firstYear = maps.first;
  final lastYear = maps.last;
  final today = maps.today ? ", and today's" : '';
  if (lastYear == null) {
    return 'The boundary will be on the map $when.';
  }
  final which = firstYear == null
      ? 'the maps of $lastYear and earlier'
      : firstYear == lastYear
      ? (maps.today ? 'the $lastYear map' : 'the $lastYear map only')
      : 'the maps of $firstYear to $lastYear';
  return 'The boundary will be on the map $when: $which$today.';
}

/// The one line that says why an answer in a boundary box isn't offered
/// (S05-8 AC11; QA observations 56 and 59; "Texts and labels", the row
/// dated 2026-12-07): S05-13's reason [why] in the boundary's words.
/// - "It changed later": "The property had no boundary from Jun 2, 2023,
///   so this boundary didn't change after that."
/// - "No boundary yet": "This boundary began on Jun 14, 2022, so it wasn't
///   the property's first." or "The property had no boundary from Jun 2,
///   2023, so it had this boundary before that."
/// - "No boundary from": "The boundary changed on Mar 3, 2024, so the
///   property still had one after 2023.", "The property already has no
///   boundary from Jun 2, 2025.", or on the day the outline shown began,
///   "The property has had this boundary since today, so "No boundary
///   from" can be chosen from tomorrow."
/// - Any of the three, for an outline that ended on Dec 31 with a change
///   on Jan 1 after it: "The boundary changed on Jan 1, 2024, so 2023 was
///   its last year with this outline."
String boundaryWhyNotOfferedLine(WhyNotOffered why) {
  final date = formatDate(calendarDate(why.date));
  return switch (why.kind) {
    WhyNotOfferedKind.removedSoDidNotMoveAfter =>
      "The property had no boundary from $date, so this boundary didn't "
          'change after that.',
    WhyNotOfferedKind.somewhereElseBefore =>
      "This boundary began on $date, so it wasn't the property's first.",
    WhyNotOfferedKind.removedSoPutInBefore =>
      'The property had no boundary from $date, so it had this boundary '
          'before that.',
    WhyNotOfferedKind.movedSoStillThereAfter =>
      'The boundary changed on $date, so the property still had one after '
          '${why.year}.',
    WhyNotOfferedKind.alreadyRemoved =>
      'The property already has no boundary from $date.',
    WhyNotOfferedKind.lastYearBeforeMove =>
      'The boundary changed on $date, so ${why.year} was its last year with '
          'this outline.',
    WhyNotOfferedKind.beganToday =>
      'The property has had this boundary since today, so "No boundary '
          'from" can be chosen from tomorrow.',
  };
}

/// The lines of a boundary box for the answers [offers] doesn't offer with
/// a reason, in order, each once ([boundaryWhyNotOfferedLine]); none when
/// every answer is offered or has no line. No closing line follows: the
/// boundary has no "Where it's been" (S05-8 AC11).
List<String> boundaryWhyNotOfferedLines(Iterable<AnswerOffer> offers) => [
  ...{
    for (final offer in offers)
      if (offer case NotOffered(:final why?)) boundaryWhyNotOfferedLine(why),
  },
];

/// Whether [answer] (with [date]) about [q]'s outline changes today's
/// boundary (S05-8 AC4): only then is "Use the boundary's acreage?"
/// offered, since total acres is one number (design 6.5). "The property
/// changed" does; "It changed later" never does; "Fix the outline" does
/// when the outline shown holds until today.
bool changesTodaysBoundary(
  PlaceQuestion q,
  PlaceAnswer answer, {
  DateTime? date,
}) => changedDates(q, answer, date: date).includesToday;
