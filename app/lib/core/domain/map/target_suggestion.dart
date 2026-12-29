/// What the map says about a practice's target amount (S15-8; D89, D105;
/// docs/design/plan-places.md 2). The map suggests and the plan's number
/// wins: nothing here changes a number or blocks a save (NFR-15). Pure.
library;

import '../count_word.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import 'feature_details.dart';
import 'map_feature.dart';
import 'picked_places.dart';
import 'plan_amount.dart';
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

  /// "Your plan says 8 acres. The places you chose measure 6.5 acres.", with
  /// what that means when they count as the plan's 8 ([isCloseToPlan]), or
  /// why there is no measure. Null when the two agree.
  final String? advice;

  /// The plan's half of [advice], "Your plan says 8 acres.", when the map's
  /// number differs from it; else null.
  final String? plan;

  @override
  String toString() => 'TargetSuggestion($amount; $offer; $advice)';
}

/// What a practice's [chosen] places measure together: [placesAmount], the
/// amount work at all of them logs, in one entry or several. So a target
/// taken from the map is met by that work (D15-1), though 6.49 acres may be
/// plots that read 4.5 and 2.0. Only places of the types [places]
/// offers count, and only those on the map [today]. No amount when none
/// does, or when one can't be measured ([PlacesAmount.unmeasured]).
PlacesAmount planPlacesAmount(
  PracticePlaces places,
  Iterable<MapFeatureInfo> chosen,
  DateTime today,
) => placesAmount(places, [
  for (final info in chosen)
    if (isThereOn(info, today)) (info: info, deleted: false),
], today);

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
/// a [unit] that isn't the measure's, or a target that agrees once it is
/// rounded as sizes are shown. A quarter acre doesn't agree with a plan's
/// 0.3, though both show as 0.3: the work wouldn't count as the plan's.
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
  final plan = words.planSays(target);
  if (measure == PlaceMeasure.count) {
    if (target == amount) return null;
    final chose = 'You chose ${formatNumber(amount)} on the map.';
    return TargetSuggestion._(
      amount: amount,
      advice: '$plan $chose',
      plan: plan,
    );
  }
  final scale = _scale(measure);
  final close = isCloseToPlan(amount, target);
  if (close && (target * scale).round() == (amount * scale).round()) {
    return null;
  }
  final says = words.planAndPlaces(target, amount);
  return TargetSuggestion._(
    amount: amount,
    advice: close
        ? "$says That's close enough: work at all of them counts as "
              '${words.amountText(target)}.'
        : says,
    plan: plan,
  );
}
