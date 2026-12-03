/// What the map's legend lists (S03-13 AC6; MAP-13, O10).
library;

import '../activity.dart';
import 'geometry.dart';
import 'map_feature.dart';

/// The legend of the features on show: each activity with a visible
/// feature, in the activities' order; "No activity" when a visible feature
/// has none (O10); each point type on show, in the types' order; and the
/// property boundary when there is one.
final class MapLegend {
  MapLegend({
    Iterable<Activity> activities = const [],
    this.noActivity = false,
    Iterable<MapFeatureType> pointTypes = const [],
    this.boundary = false,
  }) : activities = List.unmodifiable(activities),
       pointTypes = List.unmodifiable(pointTypes);

  /// The legend of [visibleFeatures] (`visibleFeatures` of S03-6 AC11),
  /// with the boundary when [hasBoundary].
  factory MapLegend.of(
    Iterable<MapFeatureInfo> visibleFeatures, {
    required bool hasBoundary,
  }) {
    final activities = <Activity>{};
    final pointTypes = <MapFeatureType>{};
    var noActivity = false;
    for (final feature in visibleFeatures) {
      final activity = feature.activity;
      if (activity == null) {
        noActivity = true;
      } else {
        activities.add(activity);
      }
      if (feature.kind == GeometryKind.point) pointTypes.add(feature.type);
    }
    return MapLegend(
      activities: [
        for (final activity in Activity.values)
          if (activities.contains(activity)) activity,
      ],
      noActivity: noActivity,
      pointTypes: [
        for (final type in MapFeatureType.values)
          if (pointTypes.contains(type)) type,
      ],
      boundary: hasBoundary,
    );
  }

  final List<Activity> activities;

  /// Whether a visible feature has no activity (O10).
  final bool noActivity;
  final List<MapFeatureType> pointTypes;

  /// Whether the property has a boundary.
  final bool boundary;

  /// Whether nothing is on show: no feature and no boundary.
  bool get isEmpty =>
      activities.isEmpty && !noActivity && pointTypes.isEmpty && !boundary;

  @override
  bool operator ==(Object other) =>
      other is MapLegend &&
      other.noActivity == noActivity &&
      other.boundary == boundary &&
      _sameList(other.activities, activities) &&
      _sameList(other.pointTypes, pointTypes);

  @override
  int get hashCode => Object.hash(
    noActivity,
    boundary,
    Object.hashAll(activities),
    Object.hashAll(pointTypes),
  );

  @override
  String toString() =>
      'MapLegend(${activities.map((a) => a.name)}, noActivity: $noActivity, '
      '${pointTypes.map((t) => t.name)}, boundary: $boundary)';
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
