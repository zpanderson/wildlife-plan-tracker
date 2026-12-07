import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/today.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/inner_point.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_filter.dart';
import '../../core/domain/map/map_legend.dart';
import '../../core/domain/map/map_shown.dart';
import '../../core/domain/map/map_views.dart';
import '../../core/domain/map/placement_changes.dart' show PlaceQuestion;
import '../../core/domain/map/placements.dart';
import '../../core/domain/map/show_property.dart';
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/map_scene.dart';

export '../../core/map/map_providers.dart' show mapBoundaryProvider;

/// The property's features as the map's rules read them (S03-7), mapped
/// once per change of the table, not per frame (map design 3.7). Each is
/// as stored, with its placements: the views read them through
/// [mapShownFeaturesProvider].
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

/// The view the property's map shows (S05-3; design 6.1): today's map with
/// "Any year", else the year chosen in "Filters" ([mapShownBy]).
final mapShownProvider = Provider.autoDispose
    .family<AsyncValue<MapShown>, String>(
      (ref, propertyId) =>
          ref.watch(mapFilterProvider(propertyId)).whenData(mapShownBy),
    );

/// The property's live boundary rows (S05-1 AC8), for a year's boundary
/// (S05-3 AC4) and for "nothing in any year" (AC3).
final mapBoundaryRowsProvider = StreamProvider.autoDispose
    .family<List<Placement>, String>(
      (ref, propertyId) =>
          ref.watch(propertyRepositoryProvider).watchBoundaryRows(propertyId),
      retry: noRetry,
    );

/// A property's map and the date it visits, if any (S05-12; design 6.1,
/// "On a date"): the key of the providers that resolve the map's view.
/// With no [visit], the view is the one its saved filter chooses
/// ([mapShownProvider]). A visit is the screen's, for as long as it lasts,
/// and is never stored.
typedef MapShownKey = ({String propertyId, MapOnDate? visit});

/// The view [key]'s map shows: its visit, else the saved filter's view
/// (S05-12 AC3: the year in "Filters" doesn't choose a visit's view).
final mapShownInProvider = Provider.autoDispose
    .family<AsyncValue<MapShown>, MapShownKey>((ref, key) {
      final visit = key.visit;
      if (visit != null) return AsyncData(visit);
      return ref.watch(mapShownProvider(key.propertyId));
    });

/// The property's features in the view its map shows (S05-3 AC1; design
/// 6.4): [features], every live feature as stored, and [shown], those the
/// view has, each as the view draws it with its place shown.
final class MapShownFeatures {
  MapShownFeatures({
    required this.view,
    required this.features,
    required this.shown,
  });

  /// The view resolved for.
  final MapShown view;

  /// Every live feature, as stored.
  final List<MapFeatureInfo> features;

  /// The features the view has, in [features]' order, each as the view
  /// draws it ([featureAt]) with its place.
  final List<PlaceShown<MapFeatureInfo>> shown;

  late final Map<String, PlaceShown<MapFeatureInfo>> _byId = {
    for (final item in shown) item.item.id: item,
  };

  /// Feature [id] as the view draws it, with its place; null when the view
  /// hasn't it.
  PlaceShown<MapFeatureInfo>? inView(String id) => _byId[id];

  /// Feature [id] as stored; null when it isn't a live feature.
  MapFeatureInfo? stored(String id) {
    for (final feature in features) {
      if (feature.id == id) return feature;
    }
    return null;
  }

  /// The features the view has, as it draws them.
  List<MapFeatureInfo> get drawn => [for (final item in shown) item.item];
}

/// [MapShownFeatures] of property [propertyId]: the one place the map's
/// features are resolved for its view, before the filter and the scene
/// see them (design 6.4, D37). The scene, the legend, the counts, the
/// feature sheet and the map's tools take the features from here.
final mapShownFeaturesProvider = Provider.autoDispose
    .family<AsyncValue<MapShownFeatures>, MapShownKey>((ref, key) {
      final features = ref.watch(mapFeaturesProvider(key.propertyId));
      final view = ref.watch(mapShownInProvider(key));
      for (final value in [features, view]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!features.hasValue || !view.hasValue) return const AsyncLoading();
      final all = features.requireValue;
      return AsyncData(
        MapShownFeatures(
          view: view.requireValue,
          features: all,
          shown: featuresIn(view.requireValue, all),
        ),
      );
    });

/// The boundary the property's map draws in its view (S05-3 AC4): today's
/// stored boundary on today's map, that year's on a year's map, that day's
/// on a visit (S05-12 AC2).
final mapShownBoundaryProvider = Provider.autoDispose
    .family<AsyncValue<BoundaryReading>, MapShownKey>((ref, key) {
      final propertyId = key.propertyId;
      final view = ref.watch(mapShownInProvider(key));
      final today = ref.watch(mapBoundaryProvider(propertyId));
      final rows = ref.watch(mapBoundaryRowsProvider(propertyId));
      for (final value in [view, today, rows]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!view.hasValue || !today.hasValue || !rows.hasValue) {
        return const AsyncLoading();
      }
      return AsyncData(
        boundaryIn(
          view.requireValue,
          propertyId: propertyId,
          today: today.requireValue,
          rows: rows.requireValue,
        ),
      );
    });

/// The property boundary in a view (S05-8; design 6.5): where it was over
/// time ([history], `boundaryHistory`), and the outline [view] shows, which
/// the boundary's boxes ask about (D40).
final class BoundaryInView {
  BoundaryInView({required this.view, required this.history});

  /// The view resolved for.
  final MapShown view;

  /// The boundary's rows, read (with the stored boundary standing in for a
  /// property with none).
  final PlaceHistory history;

  /// The outline [view] draws, as a place; null when it draws none.
  late final Place? shown = history.shownIn(view);

  /// Whether the outline shown is today's (S05-8 AC4): "Use as total
  /// acres" is offered only then, since total acres is one number.
  bool get showsTodays {
    final shown = this.shown;
    return shown != null && shown.id == history.today?.id;
  }

  /// The question a box asks about the outline shown, on [today], with the
  /// boundary's added date [addedOn] for today's plain case (S05-8 AC9;
  /// `PropertyRepository.boundaryAddedOn`). Take it each time a box opens
  /// (design 6.10). Null when the view draws no outline.
  PlaceQuestion? question(DateTime today, {DateTime? addedOn}) {
    final shown = this.shown;
    if (shown == null) return null;
    return PlaceQuestion(
      shown: shown,
      view: view,
      today: today,
      addedOn: addedOn,
    );
  }
}

/// [BoundaryInView] of [MapShownKey]'s property and view (S05-8): what the
/// boundary's sheet and boxes read, from the same rows as
/// [mapShownBoundaryProvider].
final mapBoundaryInViewProvider = Provider.autoDispose
    .family<AsyncValue<BoundaryInView>, MapShownKey>((ref, key) {
      final propertyId = key.propertyId;
      final view = ref.watch(mapShownInProvider(key));
      final today = ref.watch(mapBoundaryProvider(propertyId));
      final rows = ref.watch(mapBoundaryRowsProvider(propertyId));
      for (final value in [view, today, rows]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!view.hasValue || !today.hasValue || !rows.hasValue) {
        return const AsyncLoading();
      }
      return AsyncData(
        BoundaryInView(
          view: view.requireValue,
          history: boundaryHistory(
            propertyId,
            today: today.requireValue,
            rows: rows.requireValue,
          ),
        ),
      );
    });

/// "Show" (S03-13 AC5, S04-31, S04-38, S05-3 AC8): saves property
/// [propertyId]'s filter with [feature] on show again, by design 6.3's
/// "Show" table ([showingInView]): its activity and type, then the
/// smallest change that shows it (the year kept when it was there that
/// year, "Only features with work logged" turned off when that is what
/// hides it). The years of work are the ones the map draws with, read at
/// the tap; while they aren't loaded, the feature counts as having none.
///
/// On a visit to a date ([onDate]), only its activity and type are shown
/// again: the year and the switch don't apply there, and stay as saved
/// ([showingOnDate], S05-12 AC3).
///
/// Returns whether it was saved. A filter that can't be saved (an
/// `Exception`, an `ArgumentError` or a `StateError`) leaves the map and
/// the stored filter as they were, and the caller says "The change
/// couldn't be saved." (S04-34 AC6). Other errors are bugs and still
/// surface.
///
/// With [askBefore], the filter to be saved is first given to it: the Map
/// tab's question before a change of the view shown (D43, S05-20 AC9),
/// null when it asks nothing. Its "Keep editing" (false) saves nothing,
/// and this is true: nothing failed.
Future<bool> showHiddenFeature(
  WidgetRef ref,
  String propertyId,
  MapFeatureInfo feature, {
  bool onDate = false,
  Future<bool>? Function(MapFilter filter)? askBefore,
}) => writeSucceeded(() async {
  final years =
      ref.read(entryYearsByFeatureProvider(propertyId)).value ?? const {};
  final currentYear = ref.read(todayProvider).year;
  final store = ref.read(mapFilterStoreProvider);
  // The filter saved now, not one the map read earlier (S04-31 AC4).
  // No check: the filter is the property's own, read and saved whatever
  // shows, as MapFilterStore.showFeature did; only a failure is said.
  final filter = await store.load(propertyId);
  final next = onDate
      ? showingOnDate(filter, feature)
      : showingInView(
          filter,
          feature,
          entryYearsByFeature: years,
          currentYear: currentYear,
        );
  // No check: the Map tab's own question says whether to go on, and the
  // filter is the property's own, saved whatever shows (S05-20 AC9).
  if (askBefore?.call(next) case final asking? when !await asking) return;
  await store.save(propertyId, next);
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
/// shows, and its legend (S03-13); the property's icon choices, which the
/// legend and the filter sheet draw with (S04-6 AC6); the view it shows
/// (S05-3); and where "Show property" moves the camera (S05-26).
final class MapView {
  MapView({
    required this.scene,
    required this.start,
    required this.isEmpty,
    this.propertyPoint,
    this.propertyTarget,
    MapFilter? filter,
    this.counts = const FeatureCounts(shown: 0, total: 0),
    MapLegend? legend,
    required this.choices,
    this.shown = MapShown.today,
    this.pastYear = false,
  }) : filter = filter ?? MapFilter.none(),
       legend = legend ?? MapLegend();

  final MapScene scene;

  /// Where the camera starts (S04-4 AC1).
  final MapStart start;

  /// The property's map point when it is placed or the address's; null
  /// when it comes from the boundary, or there is none (S04-4 AC6).
  final GeoPoint? propertyPoint;

  /// Where "Show property" moves the camera ([showPropertyTarget], S05-26
  /// AC1): the view's boundary, else today's, else the property's placed
  /// or address's point; null with none of them, and then the button
  /// isn't shown (AC3).
  final MapStart? propertyTarget;

  /// Whether the property has nothing to show in any year, so the empty
  /// card shows (S04-4 AC5, S05-3 AC3; [nothingInAnyYear]).
  final bool isEmpty;

  /// The property's filter on this phone (S03-7 AC7).
  final MapFilter filter;

  /// "Showing 8 of 12 features" (S03-13 AC2): of the view's features.
  final FeatureCounts counts;

  /// The legend of what is on show (S03-13 AC6).
  final MapLegend legend;

  /// The property's icon choices, as the scene's points were drawn with
  /// (S04-6 AC6).
  final SymbolChoices choices;

  /// The view the map shows (S05-3).
  final MapShown shown;

  /// Whether [shown] is a year before today's: the year's card shows
  /// (S05-3 AC5).
  final bool pastYear;

  /// The year [shown] shows when it is a past year; else null.
  int? get pastYearShown => switch (shown) {
    YearMap(:final year) when pastYear => year,
    _ => null,
  };

  /// The date the map visits (S05-12), when [shown] is the map on a date;
  /// else null.
  MapOnDate? get visit => switch (shown) {
    final MapOnDate visit => visit,
    _ => null,
  };

  /// Whether "Add" is on (`addOnIn`): not on a date (S05-12 AC5, S05-11
  /// AC8); on a past year since S05-11, whose form asks when the feature
  /// was there. "Move" and "Edit shape" are on in every view (S05-10), and
  /// the boundary's tools by [boundaryChangeable].
  bool get changeable => addOnIn(shown);

  /// Whether the boundary's tools are on (S05-8; design 6.5): on today's
  /// map and on a past year, where they ask about the dates they change;
  /// off on a date (S05-12 AC5), with "The boundary can be changed on
  /// today's map."
  bool get boundaryChangeable => visit == null;

  /// This view with [scene] in place of its own: the shape being drawn or
  /// edited, or the point being moved, drawn over it.
  MapView withScene(MapScene scene) => MapView(
    scene: scene,
    start: start,
    isEmpty: isEmpty,
    propertyPoint: propertyPoint,
    // While a tool runs the button stays (S05-26 AC5).
    propertyTarget: propertyTarget,
    filter: filter,
    counts: counts,
    legend: legend,
    choices: choices,
    shown: shown,
    pastYear: pastYear,
  );
}

/// A property, the date its map visits if any (S05-12), and the selected
/// feature: the key of [mapViewProvider].
typedef MapViewKey = ({String propertyId, MapOnDate? visit, String? selection});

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

/// The property's [MapView], in the view its filter chooses (S05-3), or on
/// the date it visits (S05-12; the key gains the view, design 6.4): the
/// features and the boundary are resolved for the view once
/// ([mapShownFeaturesProvider], [mapShownBoundaryProvider]) and the scene,
/// the legend and the counts are given them (D21). The scene is built
/// again only when the features, boundary, map point, filter, entry years,
/// icon choices or selection change (map design 3.7, S04-9).
final mapViewProvider = Provider.autoDispose
    .family<AsyncValue<MapView>, MapViewKey>((ref, key) {
      final shown = (propertyId: key.propertyId, visit: key.visit);
      final shownFeatures = ref.watch(mapShownFeaturesProvider(shown));
      final shownBoundary = ref.watch(mapShownBoundaryProvider(shown));
      final todaysBoundary = ref.watch(mapBoundaryProvider(key.propertyId));
      final boundaryRows = ref.watch(mapBoundaryRowsProvider(key.propertyId));
      final property = ref.watch(mapPropertyPointProvider(key.propertyId));
      final filter = ref.watch(mapFilterProvider(key.propertyId));
      final years = ref.watch(entryYearsByFeatureProvider(key.propertyId));
      // The property's own icons (S04-9): the map draws once they are read.
      final symbols = ref.watch(symbolChoicesProvider(key.propertyId));
      final today = ref.watch(todayProvider);
      for (final value in [
        shownFeatures,
        shownBoundary,
        todaysBoundary,
        boundaryRows,
        property,
        filter,
        years,
        symbols,
      ]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!shownFeatures.hasValue ||
          !shownBoundary.hasValue ||
          !todaysBoundary.hasValue ||
          !boundaryRows.hasValue ||
          !property.hasValue ||
          !filter.hasValue ||
          !years.hasValue ||
          !symbols.hasValue) {
        return const AsyncLoading();
      }
      final resolved = shownFeatures.requireValue;
      final features = resolved.drawn;
      final area = shownBoundary.requireValue.area;
      final todaysArea = todaysBoundary.requireValue.area;
      final (:name, point: mapPoint) = property.requireValue;
      // The marker shows a placed point or the address's; with a readable
      // boundary in the view its outline shows the property instead
      // (S04-4 AC3).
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
      final saved = filter.requireValue;
      // On a date the year in "Filters" doesn't apply; the other filters
      // do (S05-12 AC3).
      final applied = filterIn(resolved.view, saved);
      final workYears = years.requireValue;
      final scene = buildMapScene(
        features,
        area,
        applied,
        key.selection,
        entryYearsByFeature: workYears,
        properties: markers,
        choices: choices,
      );
      final visible = visibleFeatures(features, applied, workYears);
      // A view that shows nothing starts where today's map would (S05-3
      // AC3); changing the view never moves the camera (the screen fits
      // once per property).
      final viewShowsNothing =
          area == null && !features.any((f) => f.geometry != null);
      final start = viewShowsNothing && resolved.view is! TodaysMap
          ? _todaysStart(
              resolved.features,
              todaysArea,
              applied,
              workYears,
              propertyPoint,
            )
          : mapStart(
              boundary: area,
              features: features,
              visible: visible,
              mapPoint: propertyPoint,
            );
      return AsyncData(
        MapView(
          scene: scene,
          start: start,
          isEmpty: nothingInAnyYear(
            todaysBoundary: todaysArea,
            boundaryRows: boundaryRows.requireValue,
            features: resolved.features,
            mapPoint: propertyPoint,
          ),
          propertyPoint: propertyPoint,
          propertyTarget: showPropertyTarget(
            viewBoundary: area,
            todaysBoundary: todaysArea,
            mapPoint: mapPoint,
          ),
          filter: saved,
          counts: FeatureCounts.of(features, visible),
          legend: MapLegend.of(
            visible,
            hasBoundary: area != null,
            hasPropertyLocation: markers.isNotEmpty,
          ),
          choices: choices,
          shown: resolved.view,
          pastYear: isPastYear(resolved.view, today),
        ),
      );
    });

/// Where today's map would start ([mapStart]) for [stored], the live
/// features, with [todaysArea] and the filter's other choices under "Any
/// year".
MapStart _todaysStart(
  List<MapFeatureInfo> stored,
  AreaGeometry? todaysArea,
  MapFilter filter,
  Map<String, Set<int>> workYears,
  GeoPoint? propertyPoint,
) {
  final todays = featuresIn(MapShown.today, stored).map((f) => f.item).toList();
  return mapStart(
    boundary: todaysArea,
    features: todays,
    visible: visibleFeatures(todays, filter.withYear(null), workYears),
    mapPoint: propertyPoint,
  );
}
