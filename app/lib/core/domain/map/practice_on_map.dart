/// A plan's practice and the places chosen for it (S15-7, S15-9;
/// docs/design/plan-places.md 2 and 4.3): what its "Places" row says in the
/// wizard and on the Plan screen, and what the plan's own words match. Pure.
library;

import '../count_word.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import '../text_input.dart';
import 'feature_details.dart';
import 'map_feature.dart';
import 'picked_places.dart';
import 'place_uses.dart';
import 'practice_places.dart';
import 'target_suggestion.dart';

/// The places of [live] with the [ids], by name with numbers in order.
List<MapFeatureInfo> placesWithIds(
  Set<String> ids,
  Iterable<MapFeatureInfo> live,
) => [
  for (final place in live)
    if (ids.contains(place.id)) place,
]..sort((a, b) => comparePlaceNames(a.name, b.name));

/// One practice against the property's map on a day.
final class PracticeOnMap {
  /// [places] is what it picks (`placesFor(entry, unit)`), and [ownTypes]
  /// whether its catalog entry says so. [chosenIds] are its places, saved or
  /// not, and [live] the property's. One no longer there [today] isn't where
  /// the work is done now, so nothing here names or counts it (D15-2).
  PracticeOnMap({
    required this.places,
    required bool ownTypes,
    required this.unit,
    required this.target,
    required this.countWord,
    required this.chosenIds,
    required Iterable<MapFeatureInfo> live,
    required this.today,
  }) : chosen = [
         for (final place in placesWithIds(chosenIds, live))
           if (isThereOn(place, today)) place,
       ],
       onMap = live.isNotEmpty,
       _firstType = switch (places) {
         final places? when ownTypes && !_catchAll(places.types.first) => [
           for (final place in live)
             if (place.type == places.types.first && isThereOn(place, today))
               place,
         ],
         _ => const [],
       };

  final PracticePlaces? places;
  final PracticeUnit? unit;
  final double? target;
  final CountWord? countWord;
  final DateTime today;

  /// Every place chosen, those no longer there too.
  final Set<String> chosenIds;

  /// Those of them there [today], by name.
  final List<MapFeatureInfo> chosen;

  /// Whether the property has any place.
  final bool onMap;
  final List<MapFeatureInfo> _firstType;

  static const noneChosen = 'None chosen';

  /// "North plot, Creek plot", "Box 1 and 11 more"; null with none chosen.
  String? get names => practiceWhere([for (final p in chosen) p.name], null);

  /// The places "Use all 6" would choose: every one of the practice's first
  /// type on the map today, while none is chosen. Empty for the types that
  /// say nothing of what a place is, such as "Other point".
  List<MapFeatureInfo> get useAll => chosen.isEmpty ? _firstType : const [];

  /// "Use all 6", or "Use it" for one.
  String? get useAllLabel => switch (useAll.length) {
    0 => null,
    1 => 'Use it',
    final n => 'Use all ${formatNumber(n)}',
  };

  /// What the places measure, as sizes are shown; null for nothing.
  late final double? _amount = switch (places?.inUnit(unit)) {
    final places? => planPlacesAmount(places, chosen, today).amount,
    null => null,
  };

  /// The row's words: "North plot, Creek plot · 6.5 of the plan's 8 acres",
  /// "None chosen. 6 feeders are on the map.", "None on the map yet".
  String get text {
    if (names case final names?) {
      return [names, ?_measured].join(' · ');
    }
    if (!onMap) return PlaceWords.noneOnMap;
    final n = useAll.length;
    if (n == 0) return noneChosen;
    final type = useAll.first.type.defaultName;
    final one = '${type[0].toLowerCase()}${type.substring(1)}';
    return '$noneChosen. ${formatNumber(n)} '
        '${n == 1 ? '$one is' : '${_plural(one)} are'} on the map.';
  }

  /// The editor's: "2 chosen · 6.5 acres". A count says itself.
  String get chosenText {
    if (chosen.isEmpty) return onMap ? noneChosen : PlaceWords.noneOnMap;
    final amount = places?.measure == PlaceMeasure.count ? null : _amount;
    return [
      '${formatNumber(chosen.length)} chosen',
      if (amount != null) _text(amount),
    ].join(' · ');
  }

  /// "6.5 acres"; where the two differ, "6.5 of the plan's 8 acres", or
  /// "6.5 acres, more than the plan's 4.5".
  String? get _measured {
    final amount = _amount;
    if (amount == null) return null;
    final says = suggestTarget(
      places: places,
      unit: unit,
      chosen: chosen,
      today: today,
      target: target,
      countWord: countWord,
    );
    if (says?.plan == null) return _text(amount);
    return amount > target!
        ? "${_text(amount)}, more than the plan's ${formatNumber(target!)}"
        : "${formatNumber(amount)} of the plan's ${_text(target!)}";
  }

  String _text(double amount) =>
      formatAmount(amount, unit, countWord: countWord);

  static String _plural(String noun) =>
      noun.endsWith('box') ? '${noun}es' : '${noun}s';

  static bool _catchAll(MapFeatureType type) =>
      type == MapFeatureType.otherOf(type.kind);
}

String _plain(String text) => collapseSpaces(text).toLowerCase();

/// The place whose name is exactly the [planWords], case and spaces aside
/// (D104): it is offered, never chosen. Null when none on the map [today]
/// is (D15-5), and once one of that name is among the [chosen].
MapFeatureInfo? placeInPlanWords(
  String planWords,
  Iterable<MapFeatureInfo> live, {
  required Set<String> chosen,
  required DateTime today,
}) {
  final words = _plain(planWords);
  if (words.isEmpty) return null;
  final called = [
    for (final place in live)
      if (_plain(place.name) == words && isThereOn(place, today)) place,
  ];
  if (called.any((place) => chosen.contains(place.id))) return null;
  return called.firstOrNull;
}

/// The name a place drawn from a practice starts with: its [planWords], when
/// they fit a name and none of the [taken] is the same. Null for the next
/// numbered name instead.
String? nameFromPlanWords(String? planWords, Iterable<String> taken) {
  final name = collapseSpaces(planWords ?? '');
  if (name.isEmpty || characterCount(name) > maxFeatureNameLength) {
    return null;
  }
  return taken.any((other) => _plain(other) == _plain(name)) ? null : name;
}
