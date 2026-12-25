/// What the map says about a practice's target amount (S15-8; D89, D105;
/// docs/design/plan-places.md 2). The map suggests and the plan's number
/// wins: nothing here changes a number or blocks a save (NFR-15). Pure.
library;

import 'dart:math' as math;

import '../count_word.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import 'feature_details.dart';
import 'geometry.dart';
import 'map_feature.dart';
import 'picked_places.dart';
import 'practice_places.dart';

/// The map's word on one practice's target.
final class TargetSuggestion {
  const TargetSuggestion._({this.amount, this.offer, this.advice, this.plan});

  /// What the places measure in the plan's unit ([planPlacesAmount]), as
  /// [offer] says it; null when one can't be measured.
  final double? amount;

  /// For an empty target: "Use the map: 6.5 acres". It fills in [amount],
  /// and only when it is tapped. Null when there is nothing to offer.
  final String? offer;

  /// "Your plan says 8 acres. The places you chose measure 6.5 acres.", or
  /// why there is no measure. Null when the two agree.
  final String? advice;

  /// The plan's half of [advice], "Your plan says 8 acres.", when the map's
  /// number differs from it; else null.
  final String? plan;

  @override
  String toString() => 'TargetSuggestion($amount; $offer; $advice)';
}

/// What a practice's [chosen] places measure together, as the plan's words
/// say it (S15-8): each as its own size reads, acres to a tenth and miles to
/// a hundredth, then added, so 2.0 and 4.5 acres are 6.5 and never 6.49. A
/// place too small for that ("<0.1 acres", "850 ft") adds its exact size,
/// and a total is never less than the smallest one shown. A count is whole.
///
/// Only places of the types [places] offers count, and only those on the map
/// [today]. No amount when none does, or when one can't be measured
/// ([PlacesAmount.unmeasured]). Log work's own amounts are [placesAmount]'s.
PlacesAmount planPlacesAmount(
  PracticePlaces places,
  Iterable<MapFeatureInfo> chosen,
  DateTime today,
) {
  final measure = places.measure;
  if (measure == null) return const PlacesAmount();
  final scale = _scale(measure);
  // The smallest size a place shows in the plan's unit.
  final shownFrom = switch (measure) {
    PlaceMeasure.count => 0,
    PlaceMeasure.acres => 0.05,
    PlaceMeasure.miles => 999.5 / (feetPerMeter * metersPerMile),
  };
  var steps = 0.0;
  final unmeasured = <String>[];
  for (final info in chosen) {
    final place = (info: info, deleted: false);
    if (!places.types.contains(info.type) ||
        !linkedFeatureThereOn(
          linkedFeatureHistory(info, deleted: false),
          today,
        )) {
      continue;
    }
    final size = placeMeasureOn(measure, place, today);
    if (size == null) {
      unmeasured.add(info.name);
    } else {
      final exact = size * scale;
      steps += size < shownFrom ? exact : exact.round();
    }
  }
  return PlacesAmount(
    amount: unmeasured.isEmpty && steps > 0
        ? math.max(steps.round(), 1) / scale
        : null,
    unmeasured: unmeasured,
  );
}

/// How many steps a whole acre, mile or thing has in the size shown.
int _scale(PlaceMeasure measure) => switch (measure) {
  PlaceMeasure.count => 1,
  PlaceMeasure.acres => 10,
  PlaceMeasure.miles => 100,
};

/// Measures a practice's [chosen] places against the [target] its plan has,
/// or none. [places] is what it picks on the map in [unit]
/// (`placesFor(entry, unit)`), measured by [planPlacesAmount].
///
/// Null when the map has nothing to say: nothing chosen that it measures,
/// a [unit] that isn't the measure's, or a target that agrees once it
/// is rounded as the measure is.
TargetSuggestion? suggestTarget({
  required PracticePlaces? places,
  required PracticeUnit? unit,
  required Iterable<MapFeatureInfo> chosen,
  required DateTime today,
  required double? target,
  CountWord? countWord,
}) {
  final measured = places?.inUnit(unit);
  final measure = measured?.measure;
  if (measured == null || measure == null) return null;
  final PlacesAmount(:amount, :unmeasured) = planPlacesAmount(
    measured,
    chosen,
    today,
  );
  if (unmeasured.isNotEmpty) {
    return TargetSuggestion._(advice: PlaceWords.cantMeasure(unmeasured));
  }
  if (amount == null) return null;
  final words = PlaceWords(measured, unit: unit, countWord: countWord);
  if (target == null) {
    return TargetSuggestion._(amount: amount, offer: words.useTheMap(amount));
  }
  final scale = _scale(measure);
  if ((target * scale).round() == (amount * scale).round() &&
      (measure != PlaceMeasure.count || target == amount)) {
    return null;
  }
  final says = measure == PlaceMeasure.count
      ? 'You chose ${formatNumber(amount)} on the map.'
      : 'The places you chose measure ${words.amountText(amount)}.';
  final plan = 'Your plan says ${words.amountText(target)}.';
  return TargetSuggestion._(amount: amount, advice: '$plan $says', plan: plan);
}
