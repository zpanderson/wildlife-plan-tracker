/// The property boundary's boxes (S05-8; MAP-6, MAP-18, D36, D40, O49
/// question 7, O50; map history design 6.5 and 6.11; `sprint-05.md`,
/// "Texts and labels"): their texts, the line of "Add to the 2023 map?",
/// and whether a change alters today's boundary (AC4's acreage offer).
/// What each box offers, its dates and limits are S05-13's
/// (`placement_changes.dart`), the functions a feature's boxes use, read
/// for the boundary's rows (design 6.5). Nothing here reads a clock (D2).
library;

import '../formatting.dart';
import 'placement_changes.dart';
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
  static String noBoundaryYetSecondLine(int year, DateTime date) =>
      'It comes off the $year map and earlier ones. From '
      '${formatDate(calendarDate(date))} nothing changes.';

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
