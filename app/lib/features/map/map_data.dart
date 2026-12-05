import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/inner_point.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_legend.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/write_refusal.dart';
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

/// "Show" (S03-13 AC5, S04-31, S04-38): saves property [propertyId]'s
/// filter with [feature] on show again (its activity and type, and any
/// year when the year hides it), and the map follows it. The years of
/// work are the ones the map draws with, read at the tap; while they
/// aren't loaded, the feature counts as having none, so the year goes.
///
/// Returns whether it was saved. A filter that can't be saved (an
/// `Exception`, an `ArgumentError` or a `StateError`) leaves the map and
/// the stored filter as they were, and the caller says "The change
/// couldn't be saved." (S04-34 AC6). Other errors are bugs and still
/// surface.
Future<bool> showHiddenFeature(
  WidgetRef ref,
  String propertyId,
  MapFeatureInfo feature,
) => writeSucceeded(() async {
  final years =
      ref.read(entryYearsByFeatureProvider(propertyId)).value ?? const {};
  await ref
      .read(mapFilterStoreProvider)
      .showFeature(propertyId, feature, entryYearsByFeature: years);
});

/// Saves [filter] for property [propertyId] on this phone (S03-7 AC7), and
/// the map follows it. Returns whether it was saved: a filter that can't
/// be saved leaves the map and the stored filter as they were, and the
/// caller says so (S04-34 AC6).
Future<bool> saveMapFilter(
  WidgetRef ref,
  String propertyId,
  MapFilter filter,
) => writeSucceeded(
  () => ref.read(mapFilterStoreProvider).save(propertyId, filter),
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

/// What the map shows for a property: the scene, and where the camera
/// starts ([mapStart], S04-4 AC1); with the filter, how many features it
/// shows, and its legend (S03-13); and the property's icon choices, which
/// the legend and the filter sheet draw with (S04-6 AC6).
final class MapView {
  MapView({
    required this.scene,
    required this.start,
    required this.isEmpty,
    this.propertyPoint,
    MapFilter? filter,
    this.counts = const FeatureCounts(shown: 0, total: 0),
    MapLegend? legend,
    required this.choices,
  }) : filter = filter ?? MapFilter.none(),
       legend = legend ?? MapLegend();

  final MapScene scene;

  /// Where the camera starts (S04-4 AC1).
  final MapStart start;

  /// The property's map point when it is placed or the address's; null
  /// when it comes from the boundary, or there is none (S04-4 AC6).
  final GeoPoint? propertyPoint;

  /// Whether the property has nothing to show, so the empty card shows
  /// (S04-4 AC5): no readable boundary, no feature with a readable shape
  /// (shown or hidden by the filters) and no map point
  /// ([mapHasNothingToShow]).
  final bool isEmpty;

  /// The property's filter on this phone (S03-7 AC7).
  final MapFilter filter;

  /// "Showing 8 of 12 features" (S03-13 AC2).
  final FeatureCounts counts;

  /// The legend of what is on show (S03-13 AC6).
  final MapLegend legend;

  /// The property's icon choices, as the scene's points were drawn with
  /// (S04-6 AC6).
  final SymbolChoices choices;

  /// This view with [scene] in place of its own: the shape being drawn or
  /// edited, or the point being moved, drawn over it.
  MapView withScene(MapScene scene) => MapView(
    scene: scene,
    start: start,
    isEmpty: isEmpty,
    propertyPoint: propertyPoint,
    filter: filter,
    counts: counts,
    legend: legend,
    choices: choices,
  );
}

/// A property and the selected feature: the key of [mapViewProvider].
typedef MapViewKey = ({String propertyId, String? selection});

/// The property's name and map point (S04-4 AC3): the marker's, from
/// `propertyMapPoint`. Emitted again only when one of them changes.
typedef MapPropertyPoint = ({String name, PropertyMapPoint point});

/// [MapPropertyPoint] of property [propertyId]; none for a property that
/// is gone.
final mapPropertyPointProvider = StreamProvider.autoDispose
    .family<MapPropertyPoint, String>(
      (ref, propertyId) => ref
          .watch(propertyRepositoryProvider)
          .watchById(propertyId)
          .map(
            (property) => (
              name: property?.name ?? '',
              point: property == null
                  ? const PropertyMapPoint.none()
                  : propertyMapPoint(
                      boundary: property.boundary,
                      mapPoint: property.mapPoint,
                      addressPoint: property.addressPoint,
                    ),
            ),
          )
          .distinct(),
      retry: noRetry,
    );

/// The property's [MapView]. The scene is built again only when the
/// features, boundary, map point, filter, entry years, icon choices or
/// selection change (map design 3.7, S04-9).
final mapViewProvider = Provider.autoDispose
    .family<AsyncValue<MapView>, MapViewKey>((ref, key) {
      final features = ref.watch(mapFeaturesProvider(key.propertyId));
      final boundary = ref.watch(mapBoundaryProvider(key.propertyId));
      final property = ref.watch(mapPropertyPointProvider(key.propertyId));
      final filter = ref.watch(mapFilterProvider(key.propertyId));
      final years = ref.watch(entryYearsByFeatureProvider(key.propertyId));
      // The property's own icons (S04-9): the map draws once they are read.
      final symbols = ref.watch(symbolChoicesProvider(key.propertyId));
      for (final value in [
        features,
        boundary,
        property,
        filter,
        years,
        symbols,
      ]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!features.hasValue ||
          !boundary.hasValue ||
          !property.hasValue ||
          !filter.hasValue ||
          !years.hasValue ||
          !symbols.hasValue) {
        return const AsyncLoading();
      }
      final area = boundary.requireValue.area;
      final (:name, point: mapPoint) = property.requireValue;
      // The marker shows a placed point or the address's; with a readable
      // boundary its outline shows the property instead (S04-4 AC3).
      final propertyPoint = switch (mapPoint) {
        PropertyMapPoint(
          :final point?,
          source: MapPointSource.placed || MapPointSource.address,
        )
            when area == null =>
          point,
        _ => null,
      };
      final markers = [
        if (propertyPoint != null)
          SceneProperty(
            propertyId: key.propertyId,
            name: name,
            point: propertyPoint,
            approximate: mapPoint.source == MapPointSource.address,
          ),
      ];
      final choices = symbols.requireValue;
      final scene = buildMapScene(
        features.requireValue,
        area,
        filter.requireValue,
        key.selection,
        entryYearsByFeature: years.requireValue,
        properties: markers,
        choices: choices,
      );
      final visible = visibleFeatures(
        features.requireValue,
        filter.requireValue,
        years.requireValue,
      );
      return AsyncData(
        MapView(
          scene: scene,
          start: mapStart(
            boundary: area,
            features: features.requireValue,
            visible: visible,
            mapPoint: propertyPoint,
          ),
          isEmpty: mapHasNothingToShow(
            boundary: area,
            features: features.requireValue,
            mapPoint: propertyPoint,
          ),
          propertyPoint: propertyPoint,
          filter: filter.requireValue,
          counts: FeatureCounts.of(features.requireValue, visible),
          legend: MapLegend.of(
            visible,
            hasBoundary: area != null,
            hasPropertyLocation: markers.isNotEmpty,
          ),
          choices: choices,
        ),
      );
    });
