/// The "Move" and "Edit shape" boxes (S05-4 on today's map, S05-10 on a
/// past year and on a date; MAP-15, D40, O49 questions 1 and 2, O50, Q201;
/// map history design 6.1 and 6.11): which box a change of place asks, its
/// title and texts, and the message after it. The answers' offers, dates
/// and advice are S05-13's (`placement_changes.dart`,
/// `placement_checks.dart`); nothing here reads a clock (D2).
library;

import '../formatting.dart';
import 'geometry.dart';
import 'placement_changes.dart';
import 'placement_texts.dart';
import 'placements.dart' show addDays, calendarDate;

/// The box a "Move" or a changed "Edit shape" asks on today's map (the
/// current year chosen in "Filters" counts as today, design 6.1).
enum TodaysChangeBox {
  /// The plain case (S05-13 AC4, O49): on the day the feature was added or
  /// the day of its latest move, the change is a fix and nothing more is
  /// asked. "Move" keeps today's "Cancel" and "Move"; "Edit shape" saves
  /// with no box.
  plain,

  /// "It moved" (from a date, today by default) or "Fix position"; for a
  /// line or an area "It changed" or "Fix the outline".
  movedOrFix,

  /// "Fix position" (or "Fix the outline") alone, with the dates of the
  /// place shown and the maps that change: nothing may follow the place
  /// shown, so "It moved" isn't offered (a feature taken down earlier this
  /// year, which the current year's map still shows, S05-4 AC8).
  fixOnly,
}

/// The box [q] asks (S05-4 AC1, AC4, AC8): [TodaysChangeBox.plain] by
/// `changeIsPlainFix`, else the two answers when `offerMoved` offers "It
/// moved", else "Fix position" alone.
TodaysChangeBox todaysChangeBox(PlaceQuestion q) {
  if (changeIsPlainFix(q)) return TodaysChangeBox.plain;
  return offerMoved(q).isOffered
      ? TodaysChangeBox.movedOrFix
      : TodaysChangeBox.fixOnly;
}

/// The box a "Move" or a changed "Edit shape" asks, in any view (S05-4,
/// S05-10).
enum ChangeBox {
  /// Today's plain case ([TodaysChangeBox.plain]): nothing more is asked.
  plain,

  /// Today's "It moved" or "Fix position" ([TodaysChangeBox.movedOrFix]).
  movedOrFix,

  /// "Fix position" (or "Fix the outline") alone, with the sentence that
  /// names the dates of the place shown and the maps that change: on a
  /// date (S05-10 AC8), for a tool started from "Where it's been" in any
  /// view (S05-6 AC4), and on today's map when nothing may follow the
  /// place shown ([TodaysChangeBox.fixOnly], S05-4 AC8).
  fixOnly,

  /// A past year's box, "Change the 2023 map?" (S05-10 AC1, AC2, AC12):
  /// "It moved later" (or "It changed later") when `offerMovedLater`
  /// offers it, else the line that says why; then "Fix position" (or "Fix
  /// the outline"), each with the dates it changes and the maps that
  /// change.
  pastYear,
}

/// The box [q] asks (S05-10): on a past year [ChangeBox.pastYear], on a
/// date [ChangeBox.fixOnly], on today's map [todaysChangeBox]'s. A tool
/// started for a fix ([fixOnly], from "Where it's been", S05-6 AC4) asks
/// [ChangeBox.fixOnly] in every view, the plain case included: the button
/// said fix (design 6.1, "Where it's been").
ChangeBox changeBoxFor(PlaceQuestion q, {bool fixOnly = false}) {
  if (fixOnly) return ChangeBox.fixOnly;
  if (q.pastYear != null) return ChangeBox.pastYear;
  if (!q.isTodays) return ChangeBox.fixOnly;
  return switch (todaysChangeBox(q)) {
    TodaysChangeBox.plain => ChangeBox.plain,
    TodaysChangeBox.movedOrFix => ChangeBox.movedOrFix,
    TodaysChangeBox.fixOnly => ChangeBox.fixOnly,
  };
}

/// The box's title (S05-10 AC1, AC8; design 6.1, 6.11): "Change the 2023
/// map?" on a past year, in every case; elsewhere the tool's own,
/// [toolTitle] ("Move Feeder 4 here?" or "Save the new shape of Food plot
/// 2?").
String changeBoxTitle(PlaceQuestion q, String toolTitle) {
  final year = q.pastYear;
  return year == null ? toolTitle : ChangeBoxTexts.pastYearTitle(year);
}

/// The message after a change of place is saved (S05-10 AC7; design 6.11,
/// "Messages after a change"), or null when there is none: "It moved
/// later" says "Feeder 4 was here until Dec 31, 2023."; "Fix position" on
/// a past year, on a date or started from "Where it's been" ([fixOnly])
/// says "Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.", with
/// the dates the box named for [q]; today's "It moved" and "Fix position"
/// say nothing more than today. [date] is "It moved later"'s.
String? changeSavedMessage(
  PlaceQuestion q,
  PlaceAnswer answer, {
  DateTime? date,
  required FeatureSubject subject,
  bool fixOnly = false,
}) {
  switch (answer) {
    case PlaceAnswer.movedLater when date != null:
      return changedLaterMessage(subject, addDays(calendarDate(date), -1));
    case PlaceAnswer.fix when fixOnly || !q.isTodays:
      return fixedMessage(subject, changedDates(q, PlaceAnswer.fix));
    default:
      return null;
  }
}

/// The texts of today's "Move" and "Edit shape" boxes (`sprint-05.md`,
/// "Texts and labels"; design 6.1 and 6.11). For a point they speak of its
/// place, for a line or an area of its shape.
abstract final class ChangeBoxTexts {
  /// "It moved"; "It changed" for a line or an area.
  static String moved(GeometryKind kind) =>
      kind == GeometryKind.point ? 'It moved' : 'It changed';

  /// "Fix position"; "Fix the outline" for a line or an area.
  static String fix(GeometryKind kind) =>
      kind == GeometryKind.point ? 'Fix position' : 'Fix the outline';

  /// The line under "Fix position": "It was always here."; under "Fix the
  /// outline": "It was always this shape."
  static String fixLine(GeometryKind kind) => kind == GeometryKind.point
      ? 'It was always here.'
      : 'It was always this shape.';

  /// The line under "It moved": "From today. Earlier dates keep the old
  /// place." After "Change date", "today" reads as the date chosen: "From
  /// Nov 20, 2026. Earlier dates keep the old place." For a line or an
  /// area, "… keep the old shape."
  static String movedLine(
    DateTime date, {
    required DateTime today,
    required GeometryKind kind,
  }) {
    final from = calendarDate(date) == calendarDate(today)
        ? 'today'
        : formatDate(calendarDate(date));
    final old = kind == GeometryKind.point ? 'place' : 'shape';
    return 'From $from. Earlier dates keep the old $old.';
  }

  /// The button beside the line that has a date.
  static const changeDate = 'Change date';

  /// The date picker's helper, in every "Change date" (S05-4, S05-5, S05-6,
  /// S05-8, S05-10, S05-14).
  static const changeDateHelp = 'Not sure of the day? Use Jan 1 of that year.';

  /// The box's "Cancel".
  static const cancel = 'Cancel';

  /// A past year's box, its title (S05-10 AC1): "Change the 2023 map?"
  static String pastYearTitle(int year) => 'Change the $year map?';

  /// "It moved later"; "It changed later" for a line or an area (S05-10
  /// AC2, AC6).
  static String movedLater(GeometryKind kind) =>
      kind == GeometryKind.point ? 'It moved later' : 'It changed later';

  /// The first line under "It moved later": "It was here until it moved on
  /// Jan 1, 2024."; under "It changed later": "It had this shape until it
  /// changed on Jan 1, 2024." [date] is the day of the move.
  static String movedLaterLine(DateTime date, {required GeometryKind kind}) {
    final day = formatDate(calendarDate(date));
    return kind == GeometryKind.point
        ? 'It was here until it moved on $day.'
        : 'It had this shape until it changed on $day.';
  }
}
