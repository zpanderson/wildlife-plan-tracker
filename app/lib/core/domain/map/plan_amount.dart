/// When the map's acres stand for the plan's (S16-1; D108): once the places
/// chosen for a practice are all worked and measure within a tenth of its
/// target, they count as the target. Pure.
///
/// An outline drawn by hand is never exactly the plan's 2 acres, and at 1.99
/// the practice would never be done. Past a tenth the two disagree about the
/// work itself, so what was measured stays and the person is told: the
/// PWD-888 they sign and the report's own map would otherwise differ.
///
/// Areas and lines only: 11 boxes are never the plan's 12.
library;

import '../dashboard.dart';
import '../plan_rules.dart';
import '../practice_unit.dart';
import 'feature_details.dart';
import 'map_feature.dart';
import 'picked_places.dart';
import 'place_uses.dart';
import 'practice_places.dart';

/// Whether [measured] is within a tenth of the plan's [target], both in the
/// hundredths they are stored in.
bool isCloseToPlan(double measured, double target) {
  final plan = _hundredths(target);
  return (_hundredths(measured) - plan).abs() * 10 <= plan;
}

int _hundredths(double value) => (value * 100).round();

/// A property's places and what they are used for, read together.
typedef PropertyPlaces = ({PlaceUses uses, List<MapFeatureInfo> live});

/// A practice's target for a year and the places chosen for it, which
/// together stand for it.
final class PlanAmount {
  PlanAmount(this.target, {Iterable<ChosenPlace> chosen = const []})
    : _chosen = List.unmodifiable(chosen);

  final double target;
  final List<ChosenPlace> _chosen;

  /// The places that stand for [target] in work on [date], when those that
  /// [worked] says have been worked: these, and every other one there that
  /// day. One chosen in a later year isn't waited for, so a plot added next
  /// year doesn't take this year's work back; nor is one deleted, or taken
  /// off in a later year.
  Set<String> placesOn(DateTime date, bool Function(String id) worked) => {
    for (final place in _chosen)
      if (worked(place.id) || _isWaitedFor(place, date)) place.id,
  };

  static bool _isWaitedFor(ChosenPlace place, DateTime date) =>
      switch (place.info) {
        final info? =>
          (place.sinceYear ?? date.year) <= date.year && isThereOn(info, date),
        null => false,
      };
}

/// A place chosen for a practice, for work from [sinceYear] on, or for any
/// year when null. [info] is null for one that counts where it was worked and
/// isn't waited for.
typedef ChosenPlace = ({String id, MapFeatureInfo? info, int? sinceYear});

/// The [PlanAmount] of practice [practiceKey] in [year], as the plans have it
/// on [today]. [picks] is what it picks on the map in [unit]. Null when the
/// map's amount never stands for the plan's: a count, a unit that isn't the
/// measure's, no target, or a practice the year's plan doesn't have.
PlanAmount? planAmountOf({
  required PropertyPlans plans,
  required String? practiceKey,
  required PracticePlaces? picks,
  required PracticeUnit? unit,
  required PropertyPlaces places,
  required int year,
  required DateTime today,
}) {
  final measured = picks?.inUnit(unit);
  final measure = measured?.measure;
  if (practiceKey == null ||
      measured == null ||
      measure == null ||
      measure == PlaceMeasure.count) {
    return null;
  }
  final practice = _practiceIn(plans, practiceKey, year, today);
  final target = practice?.targetAmount;
  if (target == null || target <= 0 || practice!.unit != unit) return null;
  return PlanAmount(
    target,
    chosen: _chosenFor(practiceKey, year, places, measured),
  );
}

/// The places of practice [practiceKey] for work in [year]: those chosen now
/// and those chosen then. The first ever chosen are for the years before it
/// too, for a plan set up in January and last year's work.
List<ChosenPlace> _chosenFor(
  String practiceKey,
  int year,
  PropertyPlaces places,
  PracticePlaces picks,
) {
  final live = {for (final info in places.live) info.id: info};
  final ever = places.uses.everChosenFor(practiceKey);
  final first = [for (final use in ever) ?use.sinceYear]..sort();
  return [
    for (final use in ever)
      if ((use.untilYear ?? year + 1) > year)
        if (use.untilYear == null ? live[use.featureId] : null case final info
            when info == null || picks.types.contains(info.type))
          (
            id: use.featureId,
            info: info,
            sinceYear: use.sinceYear == first.firstOrNull
                ? null
                : use.sinceYear,
          ),
  ];
}

PlannedPracticeInfo? _practiceIn(
  PropertyPlans plans,
  String practiceKey,
  int year,
  DateTime today,
) {
  final planned = plans.forYear(year, today)?.practice(practiceKey);
  if (planned != null) return planned;
  for (final retired in plans.retiredIn(year, today)) {
    if (retired.practiceKey == practiceKey) return retired.practice;
  }
  return null;
}

/// What work at the [chosen] places on [date] records: what the map measures
/// ([placesAmount]), or the [plan]'s amount for the practice's own places
/// when they are all here and close to it. A place ticked beside them adds
/// what it measures.
PlacesAmount workAmount(
  PracticePlaces places,
  Iterable<NamedFeature> chosen,
  DateTime date, {
  required PlanAmount? plan,
}) {
  final map = placesAmount(places, chosen, date);
  final amount = map.amount;
  if (plan == null || amount == null) return map;
  final own = _ownPlaces(places, chosen, date, plan);
  final measured = own == null ? null : placesAmount(places, own, date).amount;
  if (measured == null) return map;
  if (!isCloseToPlan(measured, plan.target)) {
    return PlacesAmount(
      amount: amount,
      offPlan: (target: plan.target, measured: measured),
    );
  }
  final recorded = _hundredths(amount - measured + plan.target) / 100;
  return recorded == amount
      ? map
      : PlacesAmount(amount: recorded, measured: amount);
}

/// The [chosen] places that are the practice's own; null unless they are all
/// of them.
List<NamedFeature>? _ownPlaces(
  PracticePlaces places,
  Iterable<NamedFeature> chosen,
  DateTime date,
  PlanAmount plan,
) {
  final ids = {
    for (final place in chosen)
      if (places.types.contains(place.info.type)) place.info.id,
  };
  final all = plan.placesOn(date, ids.contains);
  if (all.isEmpty || !ids.containsAll(all)) return null;
  return [
    for (final place in chosen)
      if (all.contains(place.info.id)) place,
  ];
}
