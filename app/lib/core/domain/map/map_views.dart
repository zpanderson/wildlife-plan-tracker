/// The map's views, read for the property map (S05-3; MAP-9, MAP-17, D37,
/// O49 questions 3 and 4; map history design 6.1, 6.3, 6.4): the view a
/// filter shows, each feature and the boundary as that view draws them,
/// the feature sheet's line for the place shown, and "Show" with plain
/// values. Pure: today's year is passed in, and nothing reads a clock (D2).
///
/// One place resolves (design 6.4): the map's provider calls these and
/// hands plain [MapFeatureInfo]s, each holding the shape its view draws, to
/// the filter, the scene, the legend and the counts, which learn nothing
/// about dates (D21).
library;

import '../formatting.dart';
import '../ids.dart';
import 'boundary.dart';
import 'geo_point.dart';
import 'geometry.dart';
import 'map_feature.dart';
import 'map_filter.dart';
import 'map_shown.dart';
import 'placements.dart';

/// The view [filter] shows (design 6.1, "The map has three views"):
/// today's map with "Any year", else that year's map. The current year is
/// a year's map too: today's map and what was taken down earlier this year
/// (S05-3 AC1).
MapShown mapShownBy(MapFilter filter) => switch (filter.year) {
  null => MapShown.today,
  final year => MapShown.year(year),
};

/// Whether [view] is a year before [today]'s (S05-3 AC5, AC7): the map's
/// card says so, and "Remove" and "It's back" are off until S05-14
/// ("Move" and "Edit shape" are on since S05-10, the boundary's tools
/// since S05-8, and "Add" since S05-11). The current year counts as today
/// for every change (design 6.1), and a later year reads as today's map.
bool isPastYear(MapShown view, DateTime today) =>
    view is YearMap && view.year < today.year;

/// Whether the feature sheet's "Remove" and "It's back" are on in [view]
/// (S05-3 AC7, S05-12 AC5, S05-5 AC5): not on a past year nor on the map on
/// a date until S05-14. "Move" and "Edit shape" are on in every view since
/// S05-10, whose boxes name the dates they change; "Add" follows [addOnIn].
bool toolsOnIn(MapShown view, DateTime today) =>
    view is! MapOnDate && !isPastYear(view, today);

/// Whether "Add" is on in [view] (S05-11 AC8, S05-12 AC5): on today's map
/// and on a year's, where on a past year the form asks when the feature
/// was there (S05-11); never on the map on a date, a visit for one feature
/// whose card's button leaves it (design 6.1, "On a date").
bool addOnIn(MapShown view) => view is! MapOnDate;

/// The placement a feature handed out with no live row reads as (QA round
/// 4, observation 30): one from the beginning holding its stored shape,
/// with the id of its first placement, as `MapFeatureInfo.placements`
/// builds it (S05-1 AC8). A feature written without placements (a test's
/// raw row, a row lost in a merge before sync repairs it) so stays on the
/// map.
Placement defaultPlacementFor(MapFeatureInfo feature) => Placement(
  id: firstPlacementId(feature.id),
  geometry: feature.geometry,
  unreadableReason: feature.unreadableReason,
);

/// Where [feature] was over time: its live placements, or with none its
/// [defaultPlacementFor].
PlaceHistory featureHistory(MapFeatureInfo feature) =>
    PlaceHistory(feature.placements, whenEmpty: defaultPlacementFor(feature));

/// [feature] as a view draws it at [place]: the place's shape, or none
/// with the reason when this version can't read it (D16). Its placements
/// stay as they are.
MapFeatureInfo featureAt(MapFeatureInfo feature, Place place) => MapFeatureInfo(
  id: feature.id,
  type: feature.type,
  name: feature.name,
  geometry: place.shape,
  activity: feature.activity,
  practiceKey: feature.practiceKey,
  notes: feature.notes,
  unreadableReason: place.shape == null
      ? place.placement.unreadableReason
      : null,
  placements: feature.placements,
  addedOn: feature.addedOn,
);

/// The features on [view]'s map, in the order given, each as the view
/// draws it ([featureAt]) with its place shown (S05-3 AC1, AC9; S05-2
/// AC5). A feature that wasn't there in the view is left out; one whose
/// place this version can't read is kept, listed and not drawn (D16).
List<PlaceShown<MapFeatureInfo>> featuresIn(
  MapShown view,
  Iterable<MapFeatureInfo> features,
) => [
  for (final shown in placesShown(
    features,
    historyOf: featureHistory,
    view: view,
  ))
    PlaceShown(featureAt(shown.item, shown.place), shown.place),
];

/// The last place with a shape that held on some day: where the feature
/// last stood (QA round 4, observation 25: from the rows, not the derived
/// `geometry`). Null when it never had one.
Place? lastStood(PlaceHistory history) {
  final places = history.places;
  for (var i = places.length - 1; i >= 0; i--) {
    final place = places[i];
    if (place.isNotThere || place.holdsNoDay) continue;
    return place;
  }
  return null;
}

/// The last year the feature was on a map: [currentYear] when it is on
/// today's map, else the year of the last day of [lastStood]; null when
/// it never was (design 6.3's "Show" table).
int? lastYearThere(PlaceHistory history, {required int currentYear}) {
  if (history.today != null) return currentYear;
  final place = lastStood(history);
  if (place == null) return null;
  return place.lastDay?.year ?? currentYear;
}

/// [filter] with [feature] on show again (S05-3 AC8; design 6.3's "Show"
/// table through S05-2 AC8's [MapFilter.showingOverTime]): its activity
/// and type, then the smallest change that shows it. The plain values are
/// read here from its rows, so `map_filter.dart` learns nothing about
/// placements. [entryYearsByFeature] is the years of work the map draws
/// with; [currentYear] is today's.
MapFilter showingInView(
  MapFilter filter,
  MapFeatureInfo feature, {
  required Map<String, Set<int>> entryYearsByFeature,
  required int currentYear,
}) {
  final history = featureHistory(feature);
  final year = filter.year;
  return filter.showingOverTime(
    feature,
    thereInYear: year != null && history.inYear(year) != null,
    onTodaysMap: history.today != null,
    lastYearThere: lastYearThere(history, currentYear: currentYear),
    workYears: entryYearsByFeature[feature.id] ?? const {},
  );
}

/// The filter the filter bar's "Clear" saves on [view] (S03-13 AC2, S05-3
/// AC5): everything shown. On a year's map, a past year's or the current
/// year's, it keeps the year and shows everything there that year, so
/// "Clear" never changes the view and never ends a running tool with
/// nothing asked (D05-4, QA round 6). Elsewhere, [MapFilter.none] as
/// before.
MapFilter clearedFilter(MapShown view) => switch (view) {
  YearMap(:final year) => MapFilter(year: year, onlyWithWork: false),
  _ => MapFilter.none(),
};

/// The filter [view] applies of [saved], the property's saved filter: on
/// the map on a date the year chosen in "Filters" doesn't apply and the
/// other filters do (S05-12 AC3; design 6.4); elsewhere [saved] as it is.
MapFilter filterIn(MapShown view, MapFilter saved) =>
    view is MapOnDate ? saved.withYear(null) : saved;

/// [filter] with [feature] on show again on the map on a date (S05-12 AC3):
/// only its activity and type, the filters a visit applies. The year and
/// "Only features with work logged" stay as saved, since a visit doesn't
/// apply them and "Show today" or "Show 2024" goes back to them.
MapFilter showingOnDate(MapFilter filter, MapFeatureInfo feature) => filter
    .withActivity(feature.activity, shown: true)
    .withType(feature.type, shown: true);

/// The feature sheet's line for the place shown (S05-3 AC6; design 6.11).
///
/// - A place followed by "not there": "Removed Jun 2, 2025", in every view.
/// - On today's map: "Here since Jun 14, 2022" for a place with a first
///   day, and no line for one from the beginning (a feature with one place
///   and no date, as before).
/// - On a year's map or a date, by the place's dates: "Here from Jun 14,
///   2022 to Mar 2, 2024", "Here since Jun 14, 2022", "Here until Mar 2,
///   2024" (from the beginning), or "Here in every year" (the only place).
String? placeLine(Place place, MapShown view) {
  final removed = place.removedOn;
  if (removed != null) return PlaceLineTexts.removed(removed);
  final first = place.firstDay;
  final last = place.lastDay;
  if (view is TodaysMap) {
    return first == null ? null : PlaceLineTexts.since(first);
  }
  if (first != null) {
    return last == null
        ? PlaceLineTexts.since(first)
        : PlaceLineTexts.fromTo(first, last);
  }
  return last == null ? PlaceLineTexts.everyYear : PlaceLineTexts.until(last);
}

/// The texts of [placeLine] (`sprint-05.md`, "Texts and labels").
abstract final class PlaceLineTexts {
  /// "Removed Jun 2, 2025": the day it was taken down.
  static String removed(DateTime day) => 'Removed ${formatDate(day)}';

  /// "Here since Jun 14, 2022".
  static String since(DateTime first) => 'Here since ${formatDate(first)}';

  /// "Here from Jun 14, 2022 to Mar 2, 2024".
  static String fromTo(DateTime first, DateTime last) =>
      'Here from ${formatDate(first)} to ${formatDate(last)}';

  /// "Here until Mar 2, 2024": from the beginning.
  static String until(DateTime last) => 'Here until ${formatDate(last)}';

  /// The only place.
  static const everyYear = 'Here in every year';
}

/// The placement today's stored boundary, [today], reads as when the
/// property has no live boundary row (a test's raw property row, as
/// [defaultPlacementFor] for a feature): one from the beginning, with the
/// first boundary row's id. Null when there is no stored boundary, so no
/// row is still no boundary.
Placement? defaultBoundaryPlacement(String propertyId, BoundaryReading today) {
  final area = today.area;
  final reason = today.reason;
  if (area == null && reason == null) return null;
  return Placement(
    id: firstBoundaryId(propertyId),
    geometry: area,
    unreadableReason: reason,
  );
}

/// Where property [propertyId]'s boundary was over time (design 6.5): its
/// live boundary [rows], or with none, [today]'s stored boundary as one
/// row from the beginning ([defaultBoundaryPlacement]). What the boundary's
/// boxes ask about (S05-8) and what [boundaryIn] draws.
PlaceHistory boundaryHistory(
  String propertyId, {
  required BoundaryReading today,
  required Iterable<Placement> rows,
}) =>
    PlaceHistory(rows, whenEmpty: defaultBoundaryPlacement(propertyId, today));

/// The boundary [view]'s map draws (S05-3 AC4; design 6.5): [today], the
/// stored boundary, on today's map; on a year's map or a date, the place
/// of [rows] (the live boundary rows) in it, read as [readBoundary] reads
/// one: an area, none, or one this version can't read (D16).
BoundaryReading boundaryIn(
  MapShown view, {
  required String propertyId,
  required BoundaryReading today,
  required Iterable<Placement> rows,
}) {
  if (view is TodaysMap) return today;
  final history = boundaryHistory(propertyId, today: today, rows: rows);
  final place = history.shownIn(view);
  if (place == null) return const BoundaryReading.none();
  return switch (place.shape) {
    final AreaGeometry area => BoundaryReading.readable(area),
    _ => BoundaryReading.unreadable(
      place.placement.unreadableReason ?? 'A boundary must be an area',
    ),
  };
}

/// Whether the property has nothing to show in any year, so "Put your
/// property on the map" shows (S05-3 AC3; S04-4 AC5, S04-35 AC6): no
/// boundary this version can read today ([todaysBoundary]) or in any of
/// [boundaryRows], no feature of [features] with a readable shape in any
/// of its places, and no [mapPoint].
bool nothingInAnyYear({
  required AreaGeometry? todaysBoundary,
  required Iterable<Placement> boundaryRows,
  required Iterable<MapFeatureInfo> features,
  required GeoPoint? mapPoint,
}) =>
    todaysBoundary == null &&
    !boundaryRows.any((row) => row.geometry != null) &&
    !features.any(
      (feature) =>
          featureHistory(feature).rows.any((row) => row.geometry != null),
    ) &&
    mapPoint == null;
