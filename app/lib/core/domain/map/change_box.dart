/// Today's "Move" and "Edit shape" boxes (S05-4; MAP-15, D40, O49
/// questions 1 and 2; map history design 6.1, "On today's map", and 6.11):
/// which box a change of place asks, and its texts. The answers' offers,
/// dates and advice are S05-13's (`placement_changes.dart`,
/// `placement_checks.dart`); nothing here reads a clock (D2).
library;

import '../formatting.dart';
import 'geometry.dart';
import 'placement_changes.dart';
import 'placements.dart' show calendarDate;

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
}
