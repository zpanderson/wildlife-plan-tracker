/// An observation's place (S07-10; design 6.1, "An observation"; the
/// backlog's "Texts and labels"): "Observed from"'s labels, the Entry
/// screen's line, and the place proposed from the entry's map features.
library;

import '../map/map_feature.dart';
import 'census_records.dart';

abstract final class ObservationTexts {
  /// The form's field, and the start of the Entry screen's line.
  static const observedFrom = 'Observed from';
}

/// "Observed from"'s label for the stored [word]: "Feeder", "Food plot",
/// "Blind", "Vehicle", "Other"; a word this build doesn't know, as stored
/// (design 6.2).
String observedFromLabel(String word) => switch (word) {
  ObservedFromWords.feeder => 'Feeder',
  ObservedFromWords.foodPlot => 'Food plot',
  ObservedFromWords.blind => 'Blind',
  ObservedFromWords.vehicle => 'Vehicle',
  ObservedFromWords.other => 'Other',
  _ => word,
};

/// The Entry screen's line for an observation's stored `observed_from`
/// (S07-10 AC4): "Observed from: Feeder", or a word this build doesn't
/// know as stored ("Observed from: treeStand"); null when it isn't
/// recorded.
String? observedFromLine(String? stored) =>
    stored == null || stored.trim().isEmpty
    ? null
    : '${ObservationTexts.observedFrom}: ${observedFromLabel(stored)}';

/// The place a map feature of [type] says an observation was made from
/// (S07-10 AC3): a feeder, a food plot, or a blind or stand; null for any
/// other type.
String? observedFromOf(MapFeatureType type) => switch (type) {
  MapFeatureType.feeder => ObservedFromWords.feeder,
  MapFeatureType.foodPlot => ObservedFromWords.foodPlot,
  MapFeatureType.blindOrStand => ObservedFromWords.blind,
  _ => null,
};

/// "Observed from" proposed from the entry's linked features' [types]
/// (S07-10 AC3): the one place they name; null when none names one, or
/// when they name different places (a feeder and a blind), since the form
/// can't tell which.
String? proposedObservedFrom(Iterable<MapFeatureType> types) {
  final named = {for (final type in types) ?observedFromOf(type)};
  return named.length == 1 ? named.single : null;
}
