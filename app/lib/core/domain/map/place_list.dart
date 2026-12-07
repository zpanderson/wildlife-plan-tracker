/// "Where it's been" (S05-6; MAP-17, D35, D40, O49 question 8; map history
/// design 6.1, "Where it's been", 6.3 and 6.11): a feature's places as the
/// list shows them, newest first, each with its dates and the buttons its
/// row has, and "Add an earlier place". Pure: today is passed in as a
/// calendar date, and nothing reads a clock (D2).
///
/// The rows' buttons follow design 6.1's table, and never offer what the
/// writes (S05-9) refuse: a "Removed" row and a row whose shape this
/// version can't read have nothing to show or fix (S05-25 AC2), a replaced
/// row takes "Remove this change" only (S05-25 AC3), and the last place
/// with a shape can't be removed (`removePlacementProblem`).
library;

import '../formatting.dart';
import 'drawing.dart' show canEditShape;
import 'geometry.dart';
import 'placement_changes.dart';
import 'placement_checks.dart';
import 'placements.dart';

/// The texts of "Where it's been" (`sprint-05.md`, "Texts and labels";
/// design 6.1, 6.11).
abstract final class PlaceListTexts {
  /// The feature sheet's button that opens the list, and the list's title.
  static const title = "Where it's been";

  /// A row's dates: "Since Jun 14, 2024" (it holds until today).
  static String since(DateTime first) => 'Since ${formatDate(first)}';

  /// "Jun 14, 2022 to Jun 13, 2024".
  static String fromTo(DateTime first, DateTime last) =>
      '${formatDate(first)} to ${formatDate(last)}';

  /// "Until Jun 13, 2022" (from the beginning).
  static String until(DateTime last) => 'Until ${formatDate(last)}';

  /// The only place, with no date.
  static const everyYear = 'In every year';

  /// A "not there" row: "Removed Jun 2, 2025".
  static String removed(DateTime day) => 'Removed ${formatDate(day)}';

  /// A row replaced by another with the same date (design 6.3).
  static const replaced = 'Replaced: another place has the same date.';

  /// A row whose shape this version can't read, under its dates: today's
  /// text (D16).
  static const unreadable = unreadableShapeLabel;

  /// A row's buttons.
  static const show = 'Show';
  static const changeDate = 'Change date';
  static const removeChange = 'Remove this change';

  /// "Fix position" for a point; "Fix the outline" for a line or an area.
  static String fix(GeometryKind kind) =>
      kind == GeometryKind.point ? 'Fix position' : 'Fix the outline';

  /// The list's button, under the rows.
  static const addEarlier = 'Add an earlier place';
}

/// One row of "Where it's been": a live placement, its line, and the
/// buttons it has.
final class PlaceRow {
  const PlaceRow({
    required this.placement,
    required this.place,
    required this.line,
    this.unreadable = false,
    required this.show,
    required this.fix,
    required this.changeDate,
    required this.remove,
  });

  /// The row.
  final Placement placement;

  /// Its place, or null for a replaced row (it doesn't count).
  final Place? place;

  /// Its dates ("Since Jun 14, 2024", "Removed Jun 2, 2025", …) or, for a
  /// replaced row, [PlaceListTexts.replaced].
  final String line;

  /// Whether its shape can't be read by this version: the row adds
  /// [PlaceListTexts.unreadable] under its dates.
  final bool unreadable;

  /// "Show" (S05-6 AC1): a place that counts, with a shape this version
  /// can read.
  final bool show;

  /// "Fix position" / "Fix the outline" (AC4): as [show], when the map can
  /// move it ("Move" for a point, "Edit shape" for a line or an area of one
  /// part, as the sheet offers them).
  final bool fix;

  /// "Change date" (AC3): a row that counts (AC5, AC6).
  final bool changeDate;

  /// "Remove this change" (AC3, AC5, AC6): unless a place with a shape
  /// would no longer count without it.
  final bool remove;

  /// The row's id.
  String get id => placement.id;

  /// Whether another row with the same date counts instead (AC6).
  bool get isReplaced => place == null;
}

/// The rows of "Where it's been" for [history] (S05-6 AC1, AC5, AC6): every
/// live row that says something, the newest first (by `comparePlacements`,
/// so of two rows with one date the one that counts comes first), each
/// with its line and buttons.
List<PlaceRow> placeRows(PlaceHistory history) {
  final live = [...history.rows, ...history.replaced]..sort(comparePlacements);
  return [
    for (final row in live.reversed)
      _rowOf(
        history,
        row,
        removable: removePlacementProblem(live, row.id) == null,
      ),
  ];
}

PlaceRow _rowOf(
  PlaceHistory history,
  Placement row, {
  required bool removable,
}) {
  final place = history.placeWithId(row.id);
  if (place == null) {
    return PlaceRow(
      placement: row,
      place: null,
      line: PlaceListTexts.replaced,
      show: false,
      fix: false,
      changeDate: false,
      remove: removable,
    );
  }
  final drawn = !place.isNotThere && place.isDrawn && !place.holdsNoDay;
  return PlaceRow(
    placement: row,
    place: place,
    line: placeDatesLine(place),
    unreadable: !place.isNotThere && !place.isDrawn,
    show: drawn,
    fix: drawn && _movable(place.shape),
    changeDate: true,
    remove: removable,
  );
}

/// [place]'s dates as its row reads them (design 6.11): "Removed Jun 2,
/// 2025" for a "not there" row; else "Since Jun 14, 2024", "Jun 14, 2022
/// to Jun 13, 2024", "Until Jun 13, 2022" or "In every year".
String placeDatesLine(Place place) {
  final first = place.firstDay;
  if (place.isNotThere && first != null) return PlaceListTexts.removed(first);
  final last = place.lastDay;
  if (first == null) {
    return last == null ? PlaceListTexts.everyYear : PlaceListTexts.until(last);
  }
  return last == null
      ? PlaceListTexts.since(first)
      : PlaceListTexts.fromTo(first, last);
}

/// "Add an earlier place" on [history] (S05-6 AC2): the day it moved from
/// there, asked about the earliest place, with the limits S05-9's
/// `movedLater` takes without a view: after the earliest place's first day
/// (any day when it holds from the beginning), up to its last day or
/// [today], "before the next move"; that last day by default. Not offered
/// when there is no earliest place the map can start from (a "not there"
/// row first, a shape this version can't read, an area of several parts,
/// D16) or no day is left (the earliest place began today).
EarlierPlaceOffer? offerEarlierPlace(PlaceHistory history, DateTime today) {
  final places = history.places;
  if (places.isEmpty) return null;
  final earliest = places.first;
  if (earliest.isNotThere || !earliest.isDrawn || earliest.holdsNoDay) {
    return null;
  }
  if (!_movable(earliest.shape)) return null;
  final first = earliest.firstDay;
  final limits = DateLimits(
    first == null ? null : addDays(first, 1),
    earliest.lastDay ?? calendarDate(today),
  );
  final firstDay = limits.first;
  if (firstDay != null && firstDay.isAfter(limits.last)) return null;
  return EarlierPlaceOffer(earliest, limits);
}

/// "Add an earlier place" offered: about [earliest], the place that was
/// earliest, with the [limits] of the day it moved from there.
final class EarlierPlaceOffer {
  const EarlierPlaceOffer(this.earliest, this.limits);

  final Place earliest;
  final DateLimits limits;

  /// The day the picker opens on: the last day allowed.
  DateTime get defaultDate => limits.last;
}

/// Whether the map can start "Move" or "Edit shape" from [shape].
bool _movable(Geometry? shape) => shape is PointGeometry || canEditShape(shape);
