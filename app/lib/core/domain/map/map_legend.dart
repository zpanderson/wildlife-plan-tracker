/// What the map's legend lists (S03-13 AC6; MAP-13, O10).
library;

import '../activity.dart';
import 'geometry.dart';
import 'map_feature.dart';

/// The legend of the features on show: each activity with a visible
/// feature, in the activities' order; "No activity" when a visible feature
/// has none (O10); each point type on show but "Other point", in the
/// types' order (S04-6 AC7); the
/// property boundary when there is one; and the property's marker,
/// "Property location", while it shows (S04-4 AC4).
final class MapLegend {
  MapLegend({
    Iterable<Activity> activities = const [],
    this.noActivity = false,
    Iterable<MapFeatureType> pointTypes = const [],
    this.boundary = false,
    this.propertyLocation = false,
  }) : activities = List.unmodifiable(activities),
       pointTypes = List.unmodifiable(pointTypes);

  /// The legend of [visibleFeatures] (`visibleFeatures` of S03-6 AC11),
  /// with the boundary when [hasBoundary] and the property's marker when
  /// [hasPropertyLocation].
  factory MapLegend.of(
    Iterable<MapFeatureInfo> visibleFeatures, {
    required bool hasBoundary,
    bool hasPropertyLocation = false,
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
      // An "Other point" shows its activity's picture, which the activity's
      // row already shows, so it has no row of its own (S04-6 AC7).
      if (feature.kind == GeometryKind.point &&
          feature.type != MapFeatureType.otherPoint) {
        pointTypes.add(feature.type);
      }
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
      propertyLocation: hasPropertyLocation,
    );
  }

  final List<Activity> activities;

  /// Whether a visible feature has no activity (O10).
  final bool noActivity;
  final List<MapFeatureType> pointTypes;

  /// Whether the property has a boundary.
  final bool boundary;

  /// Whether the property's marker shows (S04-4 AC4).
  final bool propertyLocation;

  /// Whether nothing is on show: no feature, no boundary and no marker.
  bool get isEmpty =>
      activities.isEmpty &&
      !noActivity &&
      pointTypes.isEmpty &&
      !boundary &&
      !propertyLocation;

  @override
  bool operator ==(Object other) =>
      other is MapLegend &&
      other.noActivity == noActivity &&
      other.boundary == boundary &&
      other.propertyLocation == propertyLocation &&
      _sameList(other.activities, activities) &&
      _sameList(other.pointTypes, pointTypes);

  @override
  int get hashCode => Object.hash(
    noActivity,
    boundary,
    propertyLocation,
    Object.hashAll(activities),
    Object.hashAll(pointTypes),
  );

  @override
  String toString() =>
      'MapLegend(${activities.map((a) => a.name)}, noActivity: $noActivity, '
      '${pointTypes.map((t) => t.name)}, boundary: $boundary, '
      'propertyLocation: $propertyLocation)';
}

bool _sameList<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
