/// The map's filters and camera target (S03-6 AC11 to AC13; MAP-9, O9, O10).
library;

import 'dart:convert';

import '../activity.dart';
import 'geometry.dart';
import 'map_feature.dart';

/// What the map hides: activities, "No activity", feature types, and
/// features without work logged in a year. The default hides nothing and
/// shows any year. Kept per property and phone (S03-7's `MapFilterStore`).
final class MapFilter {
  MapFilter({
    Iterable<Activity> hiddenActivities = const [],
    this.hideNoActivity = false,
    Iterable<MapFeatureType> hiddenTypes = const [],
    this.year,
  }) : hiddenActivities = Set.unmodifiable(hiddenActivities),
       hiddenTypes = Set.unmodifiable(hiddenTypes);

  /// The default filter: nothing hidden, any year.
  factory MapFilter.none() => MapFilter();

  /// The filter in [text], as [toJson] writes it. Unknown activity or type
  /// names are ignored, a year that isn't a 4-digit whole number gives any
  /// year, and anything that can't be read gives the default. Never throws
  /// (S03-6 AC12).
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

  /// Whether nothing is hidden and no year is set.
  bool get isDefault =>
      hiddenActivities.isEmpty &&
      !hideNoActivity &&
      hiddenTypes.isEmpty &&
      year == null;

  /// The filter as JSON text, lists in their enum's order:
  /// `{"hiddenActivities":["census"],"hideNoActivity":true,
  /// "hiddenTypes":["gate"],"year":2026}`.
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
      );
    }
    return MapFilter(
      hiddenActivities: shown
          ? hiddenActivities.where((a) => a != activity)
          : {...hiddenActivities, activity},
      hideNoActivity: hideNoActivity,
      hiddenTypes: hiddenTypes,
      year: year,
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
  );

  /// This filter with [year], or any year for null (S03-13 AC1).
  MapFilter withYear(int? year) => MapFilter(
    hiddenActivities: hiddenActivities,
    hideNoActivity: hideNoActivity,
    hiddenTypes: hiddenTypes,
    year: year,
  );

  /// This filter with [feature]'s activity (or "No activity") and type on
  /// show again: the "Show" of S03-13 AC5. The year is kept.
  MapFilter showingActivityAndTypeOf(MapFeatureInfo feature) => withActivity(
    feature.activity,
    shown: true,
  ).withType(feature.type, shown: true);

  @override
  bool operator ==(Object other) =>
      other is MapFilter &&
      other.hideNoActivity == hideNoActivity &&
      other.year == year &&
      other.hiddenActivities.length == hiddenActivities.length &&
      other.hiddenActivities.containsAll(hiddenActivities) &&
      other.hiddenTypes.length == hiddenTypes.length &&
      other.hiddenTypes.containsAll(hiddenTypes);

  @override
  int get hashCode => Object.hash(
    hideNoActivity,
    year,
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
  final year = filter.year;
  return [
    for (final feature in features)
      if (feature.geometry != null &&
          filter.shows(feature) &&
          (year == null ||
              (entryYearsByFeature[feature.id]?.contains(year) ?? false)))
        feature,
  ];
}

/// Where the map's camera goes (S03-6 AC13): the boundary's bounds over all
/// its parts when there is a boundary, otherwise the bounds of
/// [visibleFeatures] that have a shape, otherwise null. One point gives
/// bounds of zero size, which the map shows at a fixed zoom.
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
