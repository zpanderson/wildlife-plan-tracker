import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/map/map_scene.dart';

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

/// The property's boundary (S03-7 AC6).
final mapBoundaryProvider = StreamProvider.autoDispose
    .family<BoundaryReading, String>(
      (ref, propertyId) =>
          ref.watch(propertyRepositoryProvider).watchBoundary(propertyId),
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
/// (S03-6 AC13), or null when there's nothing to fit.
final class MapView {
  const MapView({required this.scene, required this.target});

  final MapScene scene;
  final GeoBounds? target;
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
      return AsyncData(
        MapView(
          scene: scene,
          target: cameraTarget(
            area,
            visibleFeatures(
              features.requireValue,
              filter.requireValue,
              years.requireValue,
            ),
          ),
        ),
      );
    });
