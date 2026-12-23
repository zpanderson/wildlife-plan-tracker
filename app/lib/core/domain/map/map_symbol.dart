/// Which symbol a map feature shows (S04-6 AC1; D24, D26; design 4.4).
library;

import '../activity.dart';
import 'map_feature.dart';

/// A symbol on the map: one per specific feature type, one per activity
/// and [noActivity]. It is what a property can give another picture (O31),
/// so the property marker is not one (D26, Q172).
///
/// Each name is permanent (D6): it is the type's or the activity's stored
/// name, or `noActivity`, and it is stored as `map_symbol_choices.symbol`.
/// Which picture a symbol shows is `SymbolChoices.pictureFor`.
enum MapSymbol {
  // Point types.
  feeder,
  waterSource,
  nestBox,
  batHouse,
  raptorPole,
  blindOrStand,
  gameCamera,
  photoPoint,
  gate,
  trap,
  erosionStructure,
  // Line types.
  spotlightRoute,
  fence,
  road,
  // Area types.
  foodPlot,
  brushTreatment,
  burnUnit,
  pasture,
  // Activities, for "Other point", "Other line" and "Other area" (MAP-13).
  habitatControl,
  erosionControl,
  predatorControl,
  supplementalWater,
  supplementalFood,
  supplementalShelter,
  census,

  /// An "Other" feature with no activity (O10).
  noActivity,
}

/// The symbol of a feature of [type] with [activity] (S04-6 AC1): a
/// specific type's own symbol whatever the activity; "Other point", "Other
/// line" and "Other area" the activity's, or [MapSymbol.noActivity].
MapSymbol featureSymbol(MapFeatureType type, Activity? activity) =>
    switch (type) {
      MapFeatureType.feeder => MapSymbol.feeder,
      MapFeatureType.waterSource => MapSymbol.waterSource,
      MapFeatureType.nestBox => MapSymbol.nestBox,
      MapFeatureType.batHouse => MapSymbol.batHouse,
      MapFeatureType.raptorPole => MapSymbol.raptorPole,
      MapFeatureType.blindOrStand => MapSymbol.blindOrStand,
      MapFeatureType.gameCamera => MapSymbol.gameCamera,
      MapFeatureType.photoPoint => MapSymbol.photoPoint,
      MapFeatureType.gate => MapSymbol.gate,
      MapFeatureType.trap => MapSymbol.trap,
      MapFeatureType.erosionStructure => MapSymbol.erosionStructure,
      MapFeatureType.spotlightRoute => MapSymbol.spotlightRoute,
      MapFeatureType.fence => MapSymbol.fence,
      MapFeatureType.road => MapSymbol.road,
      MapFeatureType.foodPlot => MapSymbol.foodPlot,
      MapFeatureType.brushTreatment => MapSymbol.brushTreatment,
      MapFeatureType.burnUnit => MapSymbol.burnUnit,
      MapFeatureType.pasture => MapSymbol.pasture,
      MapFeatureType.otherPoint ||
      MapFeatureType.otherLine ||
      MapFeatureType.otherArea => activitySymbol(activity),
    };

/// The symbol of [activity], or [MapSymbol.noActivity] for none: what an
/// "Other" feature of that activity shows, and the legend's, the filter
/// chips' and the feature form's disc for it (S04-6 AC7).
MapSymbol activitySymbol(Activity? activity) => switch (activity) {
  null => MapSymbol.noActivity,
  Activity.habitatControl => MapSymbol.habitatControl,
  Activity.erosionControl => MapSymbol.erosionControl,
  Activity.predatorControl => MapSymbol.predatorControl,
  Activity.supplementalWater => MapSymbol.supplementalWater,
  Activity.supplementalFood => MapSymbol.supplementalFood,
  Activity.supplementalShelter => MapSymbol.supplementalShelter,
  Activity.census => MapSymbol.census,
};
