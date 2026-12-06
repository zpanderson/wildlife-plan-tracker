/// The map's filters and camera target (S03-6 AC11 to AC13; MAP-9, O9, O10).
library;

import 'dart:convert';

import '../activity.dart';
import 'geo_point.dart';
import 'geometry.dart';
import 'map_feature.dart';

/// What the map hides: activities, "No activity", feature types, and
/// features without work logged in a year. The default hides nothing and
/// shows any year, with "Only features with work logged" on. Kept per
/// property and phone (S03-7's `MapFilterStore`).
final class MapFilter {
  MapFilter({
    Iterable<Activity> hiddenActivities = const [],
    this.hideNoActivity = false,
    Iterable<MapFeatureType> hiddenTypes = const [],
    this.year,
    this.onlyWithWork = true,
  }) : hiddenActivities = Set.unmodifiable(hiddenActivities),
       hiddenTypes = Set.unmodifiable(hiddenTypes);

  /// The default filter: nothing hidden, any year, "Only features with
  /// work logged" on.
  factory MapFilter.none() => MapFilter();

  /// The filter in [text], as [toJson] writes it. Unknown activity or type
  /// names are ignored, a year that isn't a 4-digit whole number gives any
  /// year, only `false` turns `onlyWithWork` off (a missing key or any other
  /// value reads as on, S05-2 AC9), and anything that can't be read gives
  /// the default. Never throws (S03-6 AC12).
  factory MapFilter.fromJson(String? text) {
    if (text == null) return MapFilter.none();
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return MapFilter.none();
    }
    if (json is! Map<String, Object?>) return MapFilter.none();
    final activities = Activity.values.asNameMap();
    final types = MapFeatureType.values.asNameMap();
    final year = json['year'];
    return MapFilter(
      hiddenActivities: [
        for (final name in _strings(json['hiddenActivities']))
          ?activities[name],
      ],
      hideNoActivity: json['hideNoActivity'] == true,
      hiddenTypes: [
        for (final name in _strings(json['hiddenTypes'])) ?types[name],
      ],
      year: year is int && year >= 1000 && year <= 9999 ? year : null,
      onlyWithWork: json['onlyWithWork'] != false,
    );
  }

  /// The activities whose features are hidden.
  final Set<Activity> hiddenActivities;

  /// Whether features with no activity are hidden (O10).
  final bool hideNoActivity;

  /// The types whose features are hidden.
  final Set<MapFeatureType> hiddenTypes;

  /// Only features with work logged in this year show; null for any year.
  final int? year;

  /// "Only features with work logged" (S05-2 AC9; MAP-9, O49 question 4):
  /// with a [year], whether only features with work logged in it show. On
  /// by default, which is MAP-9 as v0.4.0 built it; off, the year's map
  /// shows everything that was there that year (S05-3). Stored as
  /// `onlyWithWork`, a name permanent from v0.5.0 (D6).
  final bool onlyWithWork;

  /// Whether this is the default filter ([MapFilter.none]): nothing
  /// hidden, no year set, and "Only features with work logged" on.
  bool get isDefault =>
      hiddenActivities.isEmpty &&
      !hideNoActivity &&
      hiddenTypes.isEmpty &&
      year == null &&
      onlyWithWork;

  /// The filter as JSON text, lists in their enum's order, `onlyWithWork`
  /// written every time after v0.4.0's four keys (S05-2 AC9):
  /// `{"hiddenActivities":["census"],"hideNoActivity":true,
  /// "hiddenTypes":["gate"],"year":2026,"onlyWithWork":true}`.
  String toJson() => jsonEncode({
    'hiddenActivities': [
      for (final activity in Activity.values)
        if (hiddenActivities.contains(activity)) activity.name,
    ],
    'hideNoActivity': hideNoActivity,
    'hiddenTypes': [
      for (final type in MapFeatureType.values)
        if (hiddenTypes.contains(type)) type.name,
    ],
    'year': year,
    'onlyWithWork': onlyWithWork,
  });

  /// Whether [feature]'s activity and type are on show, regardless of year.
  bool shows(MapFeatureInfo feature) {
    final activity = feature.activity;
    if (activity == null
        ? hideNoActivity
        : hiddenActivities.contains(activity)) {
      return false;
    }
    return !hiddenTypes.contains(feature.type);
  }

  /// Whether features with [activity] show; null for "No activity".
  bool showsActivity(Activity? activity) =>
      activity == null ? !hideNoActivity : !hiddenActivities.contains(activity);

  /// Whether features of [type] show.
  bool showsType(MapFeatureType type) => !hiddenTypes.contains(type);

  /// This filter with [activity]'s features shown or hidden; null for "No
  /// activity" (S03-13 AC1).
  MapFilter withActivity(Activity? activity, {required bool shown}) {
    if (activity == null) {
      return MapFilter(
        hiddenActivities: hiddenActivities,
        hideNoActivity: !shown,
        hiddenTypes: hiddenTypes,
        year: year,
        onlyWithWork: onlyWithWork,
      );
    }
    return MapFilter(
      hiddenActivities: shown
          ? hiddenActivities.where((a) => a != activity)
          : {...hiddenActivities, activity},
      hideNoActivity: hideNoActivity,
      hiddenTypes: hiddenTypes,
      year: year,
      onlyWithWork: onlyWithWork,
    );
  }

  /// This filter with [type]'s features shown or hidden (S03-13 AC1).
  MapFilter withType(MapFeatureType type, {required bool shown}) => MapFilter(
    hiddenActivities: hiddenActivities,
    hideNoActivity: hideNoActivity,
    hiddenTypes: shown
        ? hiddenTypes.where((t) => t != type)
        : {...hiddenTypes, type},
    year: year,
    onlyWithWork: onlyWithWork,
  );

  /// This filter with [year], or any year for null (S03-13 AC1).
  MapFilter withYear(int? year) => MapFilter(
    hiddenActivities: hiddenActivities,
    hideNoActivity: hideNoActivity,
    hiddenTypes: hiddenTypes,
    year: year,
    onlyWithWork: onlyWithWork,
  );

  /// This filter with "Only features with work logged" [on] or off (S05-2
  /// AC9).
  MapFilter withOnlyWithWork(bool on) => MapFilter(
    hiddenActivities: hiddenActivities,
    hideNoActivity: hideNoActivity,
    hiddenTypes: hiddenTypes,
    year: year,
    onlyWithWork: on,
  );

  /// This filter with [feature] on show again: the "Show" of S03-13 AC5,
  /// S04-31 and S04-38. Its activity (or "No activity") and its type are
  /// shown again, and the other hidden activities and types stay hidden.
  /// The year becomes any year only when it hides the feature
  /// ([hidesByYear] with [entryYearsByFeature], the years the map draws
  /// with): always for a new feature, which has no entries yet (Q121), and
  /// the year stays for a feature with work logged in it (S04-38, v0.4.0
  /// observation 26). With no [entryYearsByFeature], the feature has no
  /// work in any year.
  MapFilter showing(
    MapFeatureInfo feature, {
    Map<String, Set<int>> entryYearsByFeature = const {},
  }) {
    final shown = withActivity(
      feature.activity,
      shown: true,
    ).withType(feature.type, shown: true);
    // S04-38, for the owner to confirm. Going back to S04-31's "Any year"
    // every time is `return shown.withYear(null);` here.
    return hidesByYear(feature, entryYearsByFeature)
        ? shown.withYear(null)
        : shown;
  }

  /// Whether this filter's year keeps [feature] off the map: a year is set
  /// with "Only features with work logged" on, and [entryYearsByFeature]
  /// (as [visibleFeatures] takes it) has no work on the feature in it. The
  /// year part of [hides] (S04-38); false with the switch off (S05-2 AC9).
  bool hidesByYear(
    MapFeatureInfo feature,
    Map<String, Set<int>> entryYearsByFeature,
  ) {
    final year = this.year;
    return year != null &&
        onlyWithWork &&
        !(entryYearsByFeature[feature.id]?.contains(year) ?? false);
  }

  /// This filter with [feature] on show again, by design 6.3's "Show"
  /// table (S05-2 AC8; O38): its activity (or "No activity") and its type
  /// are shown again, then the smallest change that shows it.
  ///
  /// - Any year: nothing more when it is [onTodaysMap]; otherwise the year
  ///   becomes [lastYearThere], the last year it was there.
  /// - A year it was there ([thereInYear]): the year stays, and with no
  ///   work logged in it ([workYears]) "Only features with work logged"
  ///   goes off.
  /// - A year it wasn't there: "Any year" when it is [onTodaysMap];
  ///   otherwise [lastYearThere].
  ///
  /// Where the year becomes [lastYearThere], the switch also goes off when
  /// [workYears] hasn't that year. With no [lastYearThere] (never on any
  /// map), the year becomes "Any year". It takes plain values, so this
  /// file learns nothing about placements; [thereInYear] is ignored with
  /// any year.
  MapFilter showingOverTime(
    MapFeatureInfo feature, {
    required bool thereInYear,
    required bool onTodaysMap,
    required int? lastYearThere,
    required Set<int> workYears,
  }) {
    final shown = withActivity(
      feature.activity,
      shown: true,
    ).withType(feature.type, shown: true);
    final year = this.year;
    if (year != null && thereInYear) {
      return onlyWithWork && !workYears.contains(year)
          ? shown.withOnlyWithWork(false)
          : shown;
    }
    if (onTodaysMap) return shown.withYear(null);
    if (lastYearThere == null) return shown.withYear(null);
    final moved = shown.withYear(lastYearThere);
    return onlyWithWork && !workYears.contains(lastYearThere)
        ? moved.withOnlyWithWork(false)
        : moved;
  }

  /// Whether this filter keeps [feature] off the map, with
  /// [entryYearsByFeature] as [visibleFeatures] takes it (S04-31 AC3). A
  /// shape this version can't read is never drawn whatever the filter
  /// says (D16), so the filter doesn't hide it.
  bool hides(
    MapFeatureInfo feature,
    Map<String, Set<int>> entryYearsByFeature,
  ) =>
      feature.geometry != null &&
      visibleFeatures([feature], this, entryYearsByFeature).isEmpty;

  @override
  bool operator ==(Object other) =>
      other is MapFilter &&
      other.hideNoActivity == hideNoActivity &&
      other.year == year &&
      other.onlyWithWork == onlyWithWork &&
      other.hiddenActivities.length == hiddenActivities.length &&
      other.hiddenActivities.containsAll(hiddenActivities) &&
      other.hiddenTypes.length == hiddenTypes.length &&
      other.hiddenTypes.containsAll(hiddenTypes);

  @override
  int get hashCode => Object.hash(
    hideNoActivity,
    year,
    onlyWithWork,
    Object.hashAllUnordered(hiddenActivities),
    Object.hashAllUnordered(hiddenTypes),
  );

  @override
  String toString() => 'MapFilter(${toJson()})';
}

Iterable<String> _strings(Object? value) =>
    value is List<Object?> ? value.whereType<String>() : const [];

/// The features the map draws under [filter] (S03-6 AC11):
/// - not one whose activity, "No activity" or type the filter hides;
/// - with a year, only one with the year in [entryYearsByFeature], the
///   years of the entries (not deleted) linked to each feature by id, an
///   entry linked to several features giving its year to each (O9);
/// - never one whose shape can't be read, since it can't be drawn (D16).
///
/// The property boundary isn't a feature and is never filtered.
List<MapFeatureInfo> visibleFeatures(
  Iterable<MapFeatureInfo> features,
  MapFilter filter,
  Map<String, Set<int>> entryYearsByFeature,
) {
  return [
    for (final feature in features)
      if (feature.geometry != null &&
          filter.shows(feature) &&
          !filter.hidesByYear(feature, entryYearsByFeature))
        feature,
  ];
}

/// The bounds of the boundary or of features (S03-6 AC13): the boundary's
/// bounds over all its parts when there is a boundary, otherwise the bounds
/// of [visibleFeatures] that have a shape, otherwise null. One point gives
/// bounds of zero size, which the map shows at a fixed zoom. The screens
/// start where [mapStart] says, which builds on this.
GeoBounds? cameraTarget(
  AreaGeometry? boundary,
  Iterable<MapFeatureInfo> visibleFeatures,
) {
  if (boundary != null) return boundsOf(boundary);
  final points = [
    for (final feature in visibleFeatures) ...?feature.geometry?.allPoints,
  ];
  return points.isEmpty ? null : GeoBounds.around(points);
}

/// Where a map starts (S04-4 AC1): see [mapStart].
sealed class MapStart {
  const MapStart();
}

/// Fit [bounds]: the boundary's, or several features'.
final class MapStartFit extends MapStart {
  const MapStartFit(this.bounds);

  final GeoBounds bounds;

  @override
  bool operator ==(Object other) =>
      other is MapStartFit && other.bounds == bounds;

  @override
  int get hashCode => bounds.hashCode;

  @override
  String toString() => 'MapStartFit($bounds)';
}

/// Center on one feature's [point], at the zoom for one point (17).
final class MapStartFeaturePoint extends MapStart {
  const MapStartFeaturePoint(this.point);

  final GeoPoint point;

  @override
  bool operator ==(Object other) =>
      other is MapStartFeaturePoint && other.point == point;

  @override
  int get hashCode => point.hashCode;

  @override
  String toString() => 'MapStartFeaturePoint($point)';
}

/// Center on the property's map [point] (placed, or the address's), at the
/// zoom for a property (15), which shows about a mile across.
final class MapStartPropertyPoint extends MapStart {
  const MapStartPropertyPoint(this.point);

  final GeoPoint point;

  @override
  bool operator ==(Object other) =>
      other is MapStartPropertyPoint && other.point == point;

  @override
  int get hashCode => point.hashCode;

  @override
  String toString() => 'MapStartPropertyPoint($point)';
}

/// Nothing to show: Texas.
final class MapStartTexas extends MapStart {
  const MapStartTexas();

  @override
  bool operator ==(Object other) => other is MapStartTexas;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'MapStartTexas()';
}

/// Where the Map tab and "Place on map" start (S04-4 AC1; map and address
/// design 4.3). The first that applies:
/// - a readable [boundary]: fit its bounds (a boundary this version can't
///   read is passed as null, and falls through);
/// - [visible] features with a shape: fit them, one point centered at the
///   zoom for one point; when the filters hide every feature, every one of
///   [features] with a shape instead, so the camera goes where it would
///   with nothing hidden (carried-over item 16, Q122);
/// - the property's [mapPoint] (placed, or the address's; null when it
///   comes from the boundary or there is none): center on it at the zoom
///   for a property;
/// - nothing: Texas.
MapStart mapStart({
  required AreaGeometry? boundary,
  required Iterable<MapFeatureInfo> features,
  required Iterable<MapFeatureInfo> visible,
  required GeoPoint? mapPoint,
}) {
  final target =
      cameraTarget(boundary, visible) ?? cameraTarget(null, features);
  if (target != null) {
    return target.isPoint
        ? MapStartFeaturePoint(target.southWest)
        : MapStartFit(target);
  }
  if (mapPoint != null) return MapStartPropertyPoint(mapPoint);
  return const MapStartTexas();
}

/// Whether a property's map has nothing to show, so the empty card shows
/// (S04-4 AC5): no readable [boundary] (one this version can't read is
/// passed as null), no feature of [features] with a shape this version
/// can read, shown or hidden by the filters, and no [mapPoint] (placed, or
/// the address's; null when it comes from the boundary or there is none).
bool mapHasNothingToShow({
  required AreaGeometry? boundary,
  required Iterable<MapFeatureInfo> features,
  required GeoPoint? mapPoint,
}) =>
    boundary == null &&
    !features.any((feature) => feature.geometry != null) &&
    mapPoint == null;

/// How many of a property's features the map draws, and how many it could:
/// those with a shape this version can read (S03-13 AC2). [shown] is below
/// [total] when the filter hides something.
final class FeatureCounts {
  const FeatureCounts({required this.shown, required this.total});

  /// The features of [features] that the map can draw, and the
  /// [visible] ones among them.
  factory FeatureCounts.of(
    Iterable<MapFeatureInfo> features,
    Iterable<MapFeatureInfo> visible,
  ) => FeatureCounts(
    shown: visible.length,
    total: features.where((f) => f.geometry != null).length,
  );

  final int shown;
  final int total;

  /// Whether the filter hides any feature that could be drawn.
  bool get hidesAny => shown < total;

  @override
  bool operator ==(Object other) =>
      other is FeatureCounts && other.shown == shown && other.total == total;

  @override
  int get hashCode => Object.hash(shown, total);

  @override
  String toString() => 'FeatureCounts($shown of $total)';
}
