/// What "Choose places" lists for a practice of the plan, and what it says
/// of the places ticked (S15-6; docs/design/plan-places.md 2 and 4.2). Pure.
library;

import '../count_word.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import 'feature_details.dart';
import 'geometry.dart';
import 'map_feature.dart';
import 'picked_places.dart';
import 'practice_places.dart';
import 'target_suggestion.dart';

/// The list's places: [first] those offered, [other] the ones under "Other
/// places", and the ids of those [notThere] today, which are among them.
typedef OfferedPlaces = ({
  List<MapFeatureInfo> first,
  List<MapFeatureInfo> other,
  Set<String> notThere,
});

/// The places offered for one practice of the plan.
final class PlacesOffer {
  /// [places] is what the practice picks and measures, null when nothing
  /// says. [ownTypes] is whether they are its catalog entry's: only then are
  /// some places its own and the rest "Other places".
  PlacesOffer(
    this.places, {
    required bool ownTypes,
    required this.unit,
    this.countWord,
    this.target,
  }) : ownTypes = ownTypes && places != null;

  final PracticePlaces? places;
  final bool ownTypes;
  final PracticeUnit? unit;
  final CountWord? countWord;

  /// The plan's target in [unit]; null for none.
  final double? target;

  /// What the buttons add: the practice's first type, or a place of each
  /// kind when nothing says which.
  late final List<PlaceWords> adds = [
    if (places case final places?)
      PlaceWords(places, unit: unit, countWord: countWord)
    else
      for (final kind in const [
        GeometryKind.area,
        GeometryKind.line,
        GeometryKind.point,
      ])
        PlaceWords(PracticePlaces.any(kind), unit: null),
  ];

  /// Splits the property's [live] places: with [ownTypes], those of the
  /// practice's types there on [today], in their order, and every other
  /// place; without, every place by name. One not there today can still be
  /// ticked, and never comes before those that are.
  OfferedPlaces list(Iterable<MapFeatureInfo> live, DateTime today) {
    final groups = placeGroups(
      places: ownTypes ? places! : PracticePlaces(types: const []),
      date: today,
      live: live,
    );
    final rest = [...groups.other, ...groups.notThere];
    return (
      first: ownTypes ? groups.offered : rest,
      other: ownTypes ? rest : const [],
      notThere: {for (final place in groups.notThere) place.id},
    );
  }

  /// "6.5 acres chosen.", "2 boxes chosen, and 1 other place.", "3 places
  /// chosen." where the map measures nothing, or "None chosen.": every one of
  /// the [chosen] places is in it. A measure that differs from the plan's
  /// target adds "Your plan says 8 acres." (S15-7).
  String chosenText(List<MapFeatureInfo> chosen, DateTime today) {
    if (chosen.isEmpty) return 'None chosen.';
    final places = this.places;
    final measured =
        places == null ||
            (places.measure == PlaceMeasure.count && countWord == null)
        ? const PlacesAmount()
        : planPlacesAmount(places, chosen, today);
    if (measured.amount case final amount?) {
      final others = chosen.where(
        (p) => !places!.types.contains(p.type) || !_there(p, today),
      );
      final text = formatAmount(
        amount,
        places!.measure!.unit,
        countWord: countWord,
      );
      final says = suggestTarget(
        places: places,
        unit: unit,
        chosen: chosen,
        today: today,
        target: target,
        countWord: countWord,
      );
      return [
        others.isEmpty
            ? '$text chosen.'
            : '$text chosen, and ${_count(others.length, 'other place')}.',
        ?says?.plan,
      ].join(' ');
    }
    return [
      '${_count(chosen.length, 'place')} chosen.',
      if (measured.unmeasured.isNotEmpty)
        PlaceWords.cantMeasure(measured.unmeasured),
    ].join(' ');
  }

  /// Under a place's name: "Food plot · 4.5 acres", "Nest box or bird house".
  static String detail(
    MapFeatureInfo place,
    DateTime today, {
    bool notThere = false,
  }) => [
    place.type.defaultName,
    ?placeSizeOn((info: place, deleted: false), today),
    if (notThere) 'Not there today',
  ].join(' · ');

  static bool _there(MapFeatureInfo place, DateTime day) =>
      linkedFeatureThereOn(linkedFeatureHistory(place, deleted: false), day);

  static String _count(int n, String noun) =>
      '${formatNumber(n)} $noun${n == 1 ? '' : 's'}';
}
