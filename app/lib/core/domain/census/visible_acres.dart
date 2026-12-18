/// A route's visible acres as the Map tab shows them (S07-6; CEN-3, D61;
/// design 6.1, "Routes and visible acres"): the sheet's line, the
/// "Visible acres" screen's lines and the editor's texts, and which date a
/// sheet reads. Pure: today is passed in, and nothing reads a clock (D2).
/// The count's form (S07-8) reads its route's acres with the same words.
library;

import '../formatting.dart' show formatDate;
import '../map/geometry.dart';
import '../map/map_shown.dart';
import '../map/map_views.dart' show lastStood;
import '../map/placement.dart' show readWorkDate;
import '../map/placements.dart';
import 'herd_figures.dart' show twoDecimalsText;
import 'route_rules.dart';

/// The texts of a route's visible acres (the backlog's "Texts and labels",
/// "Routes and visible acres").
abstract final class VisibleAcresTexts {
  /// The sheet's button and the screen's title.
  static const title = 'Visible acres';

  /// The sheet's line with no measurement on the date it reads.
  static const notMeasuredYet = 'Visible acres not measured yet';

  /// The screen with no measurement.
  static const noneYet =
      'No visible acres yet. Add the route\'s measurement to work out acres '
      'per deer.';

  /// The screen's button, and the editor's title for a new measurement.
  static const add = 'Add a measurement';

  /// The editor's title for a saved measurement.
  static const edit = 'Edit measurement';

  /// The chip on the measurement in effect today.
  static const inEffectNow = 'In effect now';

  /// The editor's fields and buttons.
  static const inEffectFrom = 'In effect from';
  static const fromTheBeginning = 'From the beginning';
  static const visibleAcres = 'Visible acres';
  static const milesDriven = 'Miles driven';
  static const notes = 'Notes';
  static const save = 'Save';
  static const delete = 'Delete measurement';

  /// "Delete measurement"'s box.
  static const deleteTitle = 'Delete this measurement?';
  static const cancel = 'Cancel';
  static const deleteButton = 'Delete';

  /// A refused or failed write.
  static const saveFailed = "The measurement couldn't be saved.";
  static const deleteFailed = "The measurement couldn't be deleted.";

  /// The screen, or the editor, of a route since deleted.
  static const featureDeleted = 'This feature was deleted.';

  /// The screen when the route or its measurements can't be read.
  static const loadFailed = "This feature couldn't be loaded.";

  /// The editor of a measurement that is no longer there (a link to one
  /// deleted on another phone).
  static const measurementDeleted = 'This measurement was deleted.';
}

/// [acres] with two decimals, half up: "420.00 visible acres".
String visibleAcresText(double acres) =>
    '${twoDecimalsText(acres)} visible acres';

/// A measurement's date as a phrase: "the beginning" or "Sep 1, 2026"; a
/// stored date that isn't a real date as stored (D16).
String _fromText(VisibilityMeasurement measurement) {
  final stored = measurement.effectiveFrom;
  if (stored == null) return 'the beginning';
  final day = readWorkDate(stored);
  return day == null ? stored : formatDate(day);
}

/// The sheet's line for the measurement in effect on the date it reads
/// (S07-6 AC1): "420.00 visible acres, from the beginning", "380.00
/// visible acres, from Sep 1, 2026", or, with no measurement or no acres
/// from it, "Visible acres not measured yet".
String sheetAcresLine(RunAcres acres) {
  final measurement = acres.measurement;
  final visible = acres.visibleAcres;
  if (measurement == null || visible == null || !visible.isFinite) {
    return VisibleAcresTexts.notMeasuredYet;
  }
  return '${visibleAcresText(visible)}, from ${_fromText(measurement)}';
}

/// A measurement's row on the screen (S07-6 AC2): "From Sep 1, 2026 ·
/// 380.00 visible acres" or "From the beginning · 420.00 visible acres";
/// "From Sep 1, 2026" alone with no acres to show.
String measurementRowTitle(VisibilityMeasurement measurement, double? acres) {
  final from = measurement.effectiveFrom == null
      ? 'From the beginning'
      : 'From ${_fromText(measurement)}';
  if (acres == null || !acres.isFinite) return from;
  return '$from · ${visibleAcresText(acres)}';
}

/// "8.40 miles driven".
String milesDrivenText(double miles) =>
    '${twoDecimalsText(miles)} miles driven';

/// "From 78 visibility readings" (one: "From 1 visibility reading").
String fromReadingsText(int count) =>
    'From $count visibility reading${count == 1 ? '' : 's'}';

/// The screen's line under the route's name (S07-6 AC2): "The map's line
/// is 7.42 miles."
String mappedLineText(double meters) =>
    "The map's line is ${twoDecimalsText(meters / metersPerMile)} miles.";

/// "Delete this measurement?"'s text (S07-6 AC4): "Counts from Sep 1, 2026
/// will use the measurement before it, if there is one."; for the one from
/// the beginning, "Counts before the next measurement will have no visible
/// acres."
String deleteMeasurementText(VisibilityMeasurement measurement) =>
    measurement.effectiveFrom == null
    ? 'Counts before the next measurement will have no visible acres.'
    : 'Counts from ${_fromText(measurement)} will use the measurement '
          'before it, if there is one.';

/// [measurements] newest first: D35's order (`compareMeasurements`),
/// reversed, so the one in effect today is first.
List<VisibilityMeasurement> newestFirst(
  Iterable<VisibilityMeasurement> measurements,
) => [...measurements]..sort((a, b) => compareMeasurements(b, a));

/// The date a feature's sheet reads the route's visible acres for (S07-6
/// AC1; design 9): today on today's map; the date on the map on a date;
/// on a year's map, the last day the route stood that year, so the
/// current year and a later one read today, a past year its Dec 31, and a
/// route taken down during the year the day before it was ([place], the
/// place the view shows; null when the view hasn't the feature).
DateTime routeDateShown(
  MapShown view, {
  required Place? place,
  required DateTime today,
}) {
  final day = calendarDate(today);
  switch (view) {
    case MapOnDate(:final date):
      return date;
    case YearMap(:final year) when year < day.year:
      final yearEnd = DateTime.utc(year, 12, 31);
      final last = place?.lastDay;
      return last != null && last.isBefore(yearEnd) ? last : yearEnd;
    case YearMap():
      final last = place?.lastDay;
      return last != null && last.isBefore(day) ? last : day;
    default:
      return day;
  }
}

/// The route's shape the "Visible acres" screen measures (S07-6 AC2, AC8):
/// today's; for a route no longer on the map, the last it had. Null when
/// it has no line this version can read.
LineGeometry? routeLineToday(PlaceHistory history) {
  final shape = (history.today ?? lastStood(history))?.shape;
  return shape is LineGeometry ? shape : null;
}
