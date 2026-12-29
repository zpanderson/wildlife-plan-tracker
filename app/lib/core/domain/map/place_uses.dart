/// What a property's places are used for (S15-4, S15-5; D102): which
/// practices each place on the map serves, which places each practice has,
/// and how the Map tab names and offers them. Pure.
library;

import '../dashboard.dart';
import '../plan_rules.dart';
import 'feature_details.dart' show isThereOn;
import 'map_feature.dart' show MapFeatureInfo;
import 'picked_places.dart' show comparePlaceNames;

/// The live places of a property and the practices they are used for, read
/// both ways. A deleted place isn't in it; a practice is its stable key, so
/// it may be one this year's plan doesn't have.
final class PlaceUses {
  factory PlaceUses(Iterable<({String featureId, String practiceKey})> uses) {
    final byPractice = <String, Set<String>>{};
    final byPlace = <String, Set<String>>{};
    for (final (:featureId, :practiceKey) in uses) {
      (byPractice[practiceKey] ??= {}).add(featureId);
      (byPlace[featureId] ??= {}).add(practiceKey);
    }
    return PlaceUses._(byPractice, byPlace, const {});
  }

  /// The [uses] as they are stored: also when each place was chosen, and the
  /// places taken off or deleted since, which only [everChosenFor] gives.
  factory PlaceUses.stored(Iterable<StoredPlaceUse> uses) {
    final live = PlaceUses([
      for (final use in uses)
        if (!use.deleted && use.untilYear == null)
          (featureId: use.featureId, practiceKey: use.practiceKey),
    ]);
    final ever = <String, List<PlaceChoice>>{};
    for (final use in uses) {
      (ever[use.practiceKey] ??= []).add((
        featureId: use.featureId,
        sinceYear: use.sinceYear,
        untilYear: use.untilYear,
      ));
    }
    return PlaceUses._(live._byPractice, live._byPlace, ever);
  }

  const PlaceUses._(this._byPractice, this._byPlace, this._ever);

  static const none = PlaceUses._({}, {}, {});

  final Map<String, Set<String>> _byPractice;
  final Map<String, Set<String>> _byPlace;
  final Map<String, List<PlaceChoice>> _ever;

  /// The ids of the places used for practice [practiceKey]; empty for none
  /// and for no practice (unplanned work, a practice not saved yet).
  Set<String> placesOf(String? practiceKey) =>
      _byPractice[practiceKey] ?? const {};

  /// The places ever chosen for practice [practiceKey], those taken off or
  /// deleted since included (S16-1).
  List<PlaceChoice> everChosenFor(String practiceKey) =>
      _ever[practiceKey] ??
      [
        for (final id in placesOf(practiceKey))
          (featureId: id, sinceYear: null, untilYear: null),
      ];

  /// The keys of the practices place [featureId] is used for.
  Set<String> practicesOf(String? featureId) => _byPlace[featureId] ?? const {};
}

/// A place chosen for a practice in [sinceYear], null when that isn't known,
/// and taken off it in [untilYear], null while it is still chosen. Years are
/// the phone's calendar's.
typedef PlaceChoice = ({String featureId, int? sinceYear, int? untilYear});

/// A [PlaceChoice] with its practice, as it is stored; [deleted] when its
/// place is.
typedef StoredPlaceUse = ({
  String featureId,
  String practiceKey,
  int sinceYear,
  int? untilYear,
  bool deleted,
});

/// One practice a place is used for, as the Map tab names it.
final class PlaceUse {
  const PlaceUse({
    required this.practiceKey,
    required this.description,
    required this.inPlan,
  });

  final String practiceKey;

  /// The practice's description: this year's plan's, else the latest saved
  /// version's that has it, else [unsavedPlanPractice].
  final String description;

  /// Whether this year's plan has the practice.
  final bool inPlan;

  /// "Warm-season food plots", or "Prescribed burning (not in this year's
  /// plan)": a mark, never a block (O18).
  String get label => inPlan || description == unsavedPlanPractice
      ? description
      : "$description (not in this year's plan)";

  @override
  String toString() => 'PlaceUse($practiceKey, "$label")';
}

/// A practice no saved plan has. A use always has a plan row (D103), so
/// only a plan being imported or edited has this one.
const unsavedPlanPractice = 'A practice in a plan not saved yet';

/// The practices [keys] a place is used for: this year's first, in plan
/// order, then the others by name. This year's plan is the version in
/// effect on [today] with the practices that apply in [today]'s year.
List<PlaceUse> placeUsesOf(
  Set<String> keys, {
  required PropertyPlans plans,
  required DateTime today,
}) {
  final planned = [
    for (final practice in _thisYears(plans, today))
      if (keys.contains(practice.practiceKey))
        PlaceUse(
          practiceKey: practice.practiceKey,
          description: practice.description,
          inPlan: true,
        ),
  ];
  final named = {for (final use in planned) use.practiceKey};
  final others = [
    for (final key in keys)
      if (!named.contains(key))
        PlaceUse(
          practiceKey: key,
          description:
              plans.latestPractice(key)?.description ?? unsavedPlanPractice,
          inPlan: false,
        ),
  ];
  return [
    ...planned,
    ...others..sort((a, b) {
      final byName = a.description.compareTo(b.description);
      return byName != 0 ? byName : a.practiceKey.compareTo(b.practiceKey);
    }),
  ];
}

/// [uses] on one line: "Warm-season food plots, Cool-season food plots";
/// null for none.
String? placeUsesText(List<PlaceUse> uses) =>
    uses.isEmpty ? null : [for (final use in uses) use.label].join(', ');

/// The one practice of [keys] that this year's plan has: "Log work here"
/// opens its form. Null with none or several, and "Pick a practice" opens
/// instead (S15-5).
String? logWorkPracticeKey(
  Set<String> keys, {
  required PropertyPlans plans,
  required DateTime today,
}) {
  final planned = placeUsesOf(
    keys,
    plans: plans,
    today: today,
  ).where((use) => use.inPlan);
  return planned.length == 1 ? planned.single.practiceKey : null;
}

/// What "Used for" lists for a place (S15-5): this year's practices that
/// [pick] places of its type, the plan's other practices, both in plan
/// order, and those it is [used] for that the plan doesn't have.
typedef UsedForChoices = ({
  List<PlannedPracticeInfo> picking,
  List<PlannedPracticeInfo> others,
  List<PlaceUse> notInPlan,
});

/// [UsedForChoices] on [today].
UsedForChoices usedForChoices({
  required PropertyPlans plans,
  required DateTime today,
  required bool Function(PlannedPracticeInfo practice) picks,
  Set<String> used = const {},
}) {
  final picking = <PlannedPracticeInfo>[];
  final others = <PlannedPracticeInfo>[];
  for (final practice in _thisYears(plans, today)) {
    (picks(practice) ? picking : others).add(practice);
  }
  return (
    picking: picking,
    others: others,
    notInPlan: [
      for (final use in placeUsesOf(used, plans: plans, today: today))
        if (!use.inPlan) use,
    ],
  );
}

List<PlannedPracticeInfo> _thisYears(PropertyPlans plans, DateTime today) =>
    plans.forYear(today.year, today)?.practices ?? const [];

/// The names of each practice's places, by practice key, numbers in order:
/// [practiceWhere]'s. [live] are the property's places; one no longer there
/// [today] isn't where the work is done now (D15-2).
Map<String, List<String>> placeNamesByPractice(
  PlaceUses uses,
  Iterable<MapFeatureInfo> live, {
  required DateTime today,
}) {
  final names = <String, List<String>>{};
  for (final place in [
    for (final place in live)
      if (isThereOn(place, today)) place,
  ]..sort((a, b) => comparePlaceNames(a.name, b.name))) {
    for (final key in uses.practicesOf(place.id)) {
      (names[key] ??= []).add(place.name);
    }
  }
  return names;
}

/// The one line that says where a practice is done, wherever a practice is
/// listed (S15-11; plan places design 4.3): its places on the map by name,
/// as "North plot, Creek plot" or "North plot and 2 more", else the plan's
/// own [planWords]. Null when neither says.
String? practiceWhere(List<String> placeNames, String? planWords) =>
    switch (placeNames) {
      [] => planWords,
      [final one] => one,
      [final one, final two] => '$one, $two',
      [final one, ...] => '$one and ${placeNames.length - 1} more',
    };
