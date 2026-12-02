import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_legend.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';

export '../../core/map/map_providers.dart' show mapBoundaryProvider;

/// The property's features as the map's rules read them (S03-7), mapped
/// once per change of the table, not per frame (map design 3.7).
final mapFeaturesProvider = StreamProvider.autoDispose
    .family<List<MapFeatureInfo>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId)
          .map((rows) => [for (final row in rows) row.info]),
      retry: noRetry,
    );

/// The property's map filter on this phone (S03-7 AC7).
final mapFilterProvider = StreamProvider.autoDispose.family<MapFilter, String>(
  (ref, propertyId) => ref.watch(mapFilterStoreProvider).watch(propertyId),
  retry: noRetry,
);

/// The years of each feature's linked entries, for the year filter (S03-7
/// AC8).
final entryYearsByFeatureProvider = StreamProvider.autoDispose
    .family<Map<String, Set<int>>, String>(
      (ref, propertyId) => ref
          .watch(entryFeatureRepositoryProvider)
          .watchEntryYearsByFeature(propertyId),
      retry: noRetry,
    );

/// What the map shows for a property: the scene, and where the camera goes
/// (S03-6 AC13), or null when there's nothing to fit; with the filter, how
/// many features it shows, and its legend (S03-13).
final class MapView {
  MapView({
    required this.scene,
    required this.target,
    MapFilter? filter,
    this.counts = const FeatureCounts(shown: 0, total: 0),
    MapLegend? legend,
  }) : filter = filter ?? MapFilter.none(),
       legend = legend ?? MapLegend();

  final MapScene scene;
  final GeoBounds? target;

  /// The property's filter on this phone (S03-7 AC7).
  final MapFilter filter;

  /// "Showing 8 of 12 features" (S03-13 AC2).
  final FeatureCounts counts;

  /// The legend of what is on show (S03-13 AC6).
  final MapLegend legend;

  /// This view with [scene] in place of its own: the shape being drawn or
  /// edited, or the point being moved, drawn over it.
  MapView withScene(MapScene scene) => MapView(
    scene: scene,
    target: target,
    filter: filter,
    counts: counts,
    legend: legend,
  );
}

/// A property and the selected feature: the key of [mapViewProvider].
typedef MapViewKey = ({String propertyId, String? selection});

/// The property's [MapView]. The scene is built again only when the
/// features, boundary, filter, entry years or selection change (map design
/// 3.7).
final mapViewProvider = Provider.autoDispose
    .family<AsyncValue<MapView>, MapViewKey>((ref, key) {
      final features = ref.watch(mapFeaturesProvider(key.propertyId));
      final boundary = ref.watch(mapBoundaryProvider(key.propertyId));
      final filter = ref.watch(mapFilterProvider(key.propertyId));
      final years = ref.watch(entryYearsByFeatureProvider(key.propertyId));
      for (final value in [features, boundary, filter, years]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!features.hasValue ||
          !boundary.hasValue ||
          !filter.hasValue ||
          !years.hasValue) {
        return const AsyncLoading();
      }
      final area = boundary.requireValue.area;
      final scene = buildMapScene(
        features.requireValue,
        area,
        filter.requireValue,
        key.selection,
        entryYearsByFeature: years.requireValue,
      );
      final visible = visibleFeatures(
        features.requireValue,
        filter.requireValue,
        years.requireValue,
      );
      return AsyncData(
        MapView(
          scene: scene,
          target: cameraTarget(area, visible),
          filter: filter.requireValue,
          counts: FeatureCounts.of(features.requireValue, visible),
          legend: MapLegend.of(visible, hasBoundary: area != null),
        ),
      );
    });
