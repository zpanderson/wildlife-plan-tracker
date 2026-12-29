/// The places picked for a job on Log work, and the amount they give
/// (S12-2; D90, D92; docs/design/map-work.md 4.1 and 4.2). Pure.
library;

import 'dart:math' as math;

import '../count_word.dart';
import '../formatting.dart';
import '../practice_unit.dart';
import 'drawing.dart';
import 'feature_details.dart';
import 'geo_point.dart';
import 'geometry.dart';
import 'map_feature.dart';
import 'map_views.dart' show lastStood;
import 'practice_places.dart';

/// [feature]'s shape for work on [date]: the one it had that day (D37). For
/// a day it wasn't on the map, the nearest it had: its first, before it was
/// put in, else its last. Null when this version can't read it.
Geometry? placeShapeOn(NamedFeature feature, DateTime date) {
  final history = linkedFeatureHistory(feature.info, deleted: feature.deleted);
  if (history.isEmpty) return feature.info.geometry;
  if (history.onDate(date) case final place?) return place.shape;
  for (final place in history.places) {
    if (place.isNotThere || place.holdsNoDay) continue;
    if (place.firstDay?.isAfter(date) ?? false) return place.shape;
  }
  return lastStood(history)?.shape;
}

/// The size of an area or a line for work on [date] ([placeShapeOn]), "4.5
/// acres" or "3.18 miles". Null for a point and for a shape this version
/// can't read.
String? placeSizeOn(NamedFeature place, DateTime date) {
  final shape = placeShapeOn(place, date);
  if (shape == null || shape is PointGeometry) return null;
  final info = place.info;
  return featureMeasure(
    MapFeatureInfo(
      id: info.id,
      type: info.type,
      name: info.name,
      geometry: shape,
    ),
  ).text;
}

/// What [measure] makes of one place with [shape]; null when it can't be
/// measured. A place counts as one whatever its shape.
double? _measured(PlaceMeasure measure, Geometry? shape) => switch (measure) {
  PlaceMeasure.count => 1,
  PlaceMeasure.acres => shape is AreaGeometry ? areaAcres(shape) : null,
  PlaceMeasure.miles =>
    shape is LineGeometry ? lengthMeters(shape) / metersPerMile : null,
};

/// What [measure] makes of [place] for work on [date] ([placeShapeOn]); null
/// when it can't be measured.
double? placeMeasureOn(
  PlaceMeasure measure,
  NamedFeature place,
  DateTime date,
) => _measured(measure, placeShapeOn(place, date));

/// What the map makes of the places chosen for an entry.
final class PlacesAmount {
  const PlacesAmount({
    this.amount,
    this.measured,
    this.offPlan,
    this.unmeasured = const [],
  });

  /// The amount, with two decimals at most, as an amount is typed. Null when
  /// no chosen place gives one, and when one can't be measured: part of the
  /// acres would read as all of them.
  final double? amount;

  /// What the map measures, where [amount] has the plan's number in its
  /// place (S16-1); else null.
  final double? measured;

  /// The plan's target and what the practice's own places measure, when
  /// they are all chosen and the two are too far apart for that (S16-1).
  final ({double target, double measured})? offPlan;

  /// The names of the chosen places that can't be measured.
  final List<String> unmeasured;
}

/// The amount of the [chosen] places for work on [date], measured as they
/// were that day. Only places of the types [places] offers count: a gate
/// ticked beside twelve boxes says where, and isn't a box.
PlacesAmount placesAmount(
  PracticePlaces places,
  Iterable<NamedFeature> chosen,
  DateTime date,
) {
  final measure = places.measure;
  if (measure == null) return const PlacesAmount();
  var sum = 0.0;
  final unmeasured = <String>[];
  for (final place in chosen) {
    if (!places.types.contains(place.info.type)) continue;
    final value = placeMeasureOn(measure, place, date);
    if (value == null) {
      unmeasured.add(place.info.name);
    } else {
      sum += value;
    }
  }
  // The smallest amount a person can type stands for less than it.
  final amount = math.max((sum * 100).round() / 100, 0.01);
  return PlacesAmount(
    amount: unmeasured.isEmpty && sum > 0 ? amount : null,
    unmeasured: unmeasured,
  );
}

final _digits = RegExp('[0-9]+');

/// Orders names as people number things: "Box 2" before "Box 10". Case
/// doesn't matter; the exact text breaks a tie.
int comparePlaceNames(String a, String b) {
  String padded(String name) => name.toLowerCase().replaceAllMapped(
    _digits,
    (match) => match[0]!.padLeft(12, '0'),
  );
  final order = padded(a).compareTo(padded(b));
  return order != 0 ? order : a.compareTo(b);
}

/// The place list's groups: the places chosen [forPractice] (S15-10), the
/// others [offered] and the [other] features, each there on the entry's
/// date; those [notThere] that day; and the [deleted] ones the entry names.
typedef PlaceGroups = ({
  List<MapFeatureInfo> forPractice,
  List<MapFeatureInfo> offered,
  List<MapFeatureInfo> other,
  List<MapFeatureInfo> notThere,
  List<MapFeatureInfo> deleted,
});

/// Splits the property's features for a job that picks [places] on [date].
/// Those [used] for the practice, by id (`PlaceUses.placesOf`), are its own
/// group whatever their type. That group and the offered are by type as
/// [places] names them, then by name.
PlaceGroups placeGroups({
  required PracticePlaces places,
  required DateTime date,
  required Iterable<MapFeatureInfo> live,
  Set<String> used = const {},
  Iterable<MapFeatureInfo> deletedLinked = const [],
}) {
  int byName(MapFeatureInfo a, MapFeatureInfo b) {
    final order = comparePlaceNames(a.name, b.name);
    return order != 0 ? order : a.id.compareTo(b.id);
  }

  // A type the practice doesn't name comes after those it does.
  int rank(MapFeatureInfo f) => switch (places.types.indexOf(f.type)) {
    -1 => places.types.length,
    final named => named,
  };
  int byType(MapFeatureInfo a, MapFeatureInfo b) {
    final order = rank(a).compareTo(rank(b));
    return order != 0 ? order : byName(a, b);
  }

  final forPractice = <MapFeatureInfo>[];
  final offered = <MapFeatureInfo>[];
  final other = <MapFeatureInfo>[];
  final notThere = <MapFeatureInfo>[];
  for (final f in live) {
    if (!isThereOn(f, date)) {
      notThere.add(f);
    } else if (used.contains(f.id)) {
      forPractice.add(f);
    } else {
      (places.types.contains(f.type) ? offered : other).add(f);
    }
  }
  return (
    forPractice: forPractice..sort(byType),
    offered: offered..sort(byType),
    other: other..sort(byName),
    notThere: notThere..sort(byName),
    deleted: [...deletedLinked]..sort(byName),
  );
}

/// [places] with the nearest to [from] first, each as it stood on [date]; a
/// place with no shape to read comes last.
List<MapFeatureInfo> nearestFirst(
  List<MapFeatureInfo> places,
  GeoPoint from,
  DateTime date,
) {
  double away(MapFeatureInfo place) {
    final points =
        placeShapeOn((info: place, deleted: false), date)?.allPoints ??
        const <GeoPoint>[];
    return points.fold(double.infinity, (nearest, point) {
      final meters = lengthMeters(LineGeometry([from, point]));
      return meters < nearest ? meters : nearest;
    });
  }

  final distances = {for (final place in places) place.id: away(place)};
  // Those at one distance stay in the order given.
  final order = {for (final (i, place) in places.indexed) place.id: i};
  return [...places]..sort((a, b) {
    final byDistance = distances[a.id]!.compareTo(distances[b.id]!);
    return byDistance != 0 ? byDistance : order[a.id]!.compareTo(order[b.id]!);
  });
}

/// The words of Log work's places row and its list (S12-2).
final class PlaceWords {
  PlaceWords(this.places, {required PracticeUnit? unit, this.countWord})
    : unit = unit ?? places.measure?.unit;

  final PracticePlaces places;
  final PracticeUnit? unit;
  final CountWord? countWord;

  GeometryKind get _kind => places.types.first.kind;

  /// Whether [place] is of the practice's types; any place is when it names
  /// none (S15-10).
  bool picks(MapFeatureInfo place) =>
      places.types.isEmpty || places.types.contains(place.type);

  /// What is picked, "Boxes", "Food plots", "Fence", "Areas": the practice's
  /// count word when the places are counted, else their type, else their
  /// kind; "Places" when it names no types.
  String get label {
    if (places.measure == PlaceMeasure.count && countWord != null) {
      return amountFieldLabel(PracticeUnit.each, word: countWord);
    }
    return switch (places.types) {
      [] => 'Places',
      [MapFeatureType.nestBox, ...] => 'Nest boxes',
      [MapFeatureType.fence] => 'Fence',
      [final type] => '${type.defaultName}s',
      _ => '${MapFeatureType.otherOf(_kind).defaultName}s',
    };
  }

  /// The row's label, always its own beside the amount's: "Boxes on the
  /// map".
  String get rowLabel => '$label on the map';

  /// The list's title: "Choose boxes".
  String get chooseTitle => 'Choose ${_lower(label)}';

  /// The fold after "For this practice" (S15-10): "Other food plots".
  String get otherLabel => 'Other ${_lower(label)}';

  /// The row with [chosen] of [offered] ticked: "12 of 14 chosen", "None of
  /// 14 chosen". With none to offer, [noneThatDay] when there are [some] on
  /// the map on other dates, else [noneOnMap].
  String chosenText({
    required int chosen,
    required int offered,
    bool some = false,
  }) => offered == 0
      ? (some ? noneThatDay : noneOnMap)
      : '${chosen == 0 ? 'None' : formatNumber(chosen)} of '
            '${formatNumber(offered)} chosen';

  static const noneOnMap = 'None on the map yet';

  static const noneThatDay = 'None there on that date';

  /// Whether the list can add one: a practice that names no types doesn't
  /// say what that would be, and has none of the words below.
  bool get canAdd => places.types.isNotEmpty;

  /// The type "Add a box here" (S12-3) and "Draw a food plot" (S15-2) add:
  /// the first the practice picks.
  MapFeatureType get addedType => places.types.first;

  /// What adding a place draws (S15-2): an area or a line; null for points,
  /// which are placed.
  DrawingTarget? get drawn => switch (_kind) {
    GeometryKind.point => null,
    GeometryKind.line => DrawingTarget.line,
    GeometryKind.area => DrawingTarget.area,
  };

  /// One of the places, in the plan's word when they are counted: "box",
  /// "trap".
  String get _one => switch (countWord) {
    final word? when places.measure == PlaceMeasure.count => word.one,
    _ => _lower(places.types.first.defaultName),
  };

  /// The button that adds one: "Add a box here", "Draw a food plot".
  String get addLabel => switch (drawn) {
    null => 'Add ${'aeiou'.contains(_one[0]) ? 'an' : 'a'} $_one here',
    final target => drawTitle(target, addedType),
  };

  /// The name of a new place among the property's [names]: the next number
  /// after "Box 13", or after "Nest box 13" where the map's own name is the
  /// one in use.
  String newName(Iterable<String> names) {
    final byWord = '${_one[0].toUpperCase()}${_one.substring(1)}';
    final byType = places.types.first.defaultName;
    final start =
        highestNumberOf(byType, names) > highestNumberOf(byWord, names)
        ? byType
        : byWord;
    return nextNumberedName(start, names);
  }

  /// Once [names] were added from the form or its list: they are saved.
  static String added(List<String> names) => names.length == 1
      ? '${names.single} is on the map now. It stays there even if you '
            "don't save this entry."
      : '${cappedList(names)} are on the map now. They stay there even if '
            "you don't save this entry.";

  /// [amount] in words: "12 boxes", "2.5 acres".
  String amountText(double amount) =>
      formatAmount(amount, unit, countWord: countWord);

  /// Under the row: "12 boxes · from the map".
  String fromTheMap(double amount) => '${amountText(amount)} · from the map';

  /// The same where the plan's number stands for the map's (S16-1): "2
  /// acres · from your plan".
  String fromYourPlan(double amount) =>
      '${amountText(amount)} · from your plan';

  /// Under [fromYourPlan]: "The map measures 1.99 acres."
  String theMapMeasures(double measured) =>
      'The map measures ${amountText(measured)}.';

  /// "Your plan says 8 acres."
  String planSays(double target) => 'Your plan says ${amountText(target)}.';

  /// "Your plan says 8 acres. The places you chose measure 6.49 acres."
  String planAndPlaces(double target, double measured) =>
      '${planSays(target)} '
      'The places you chose measure ${amountText(measured)}.';

  static const typeNumber = 'Type a number instead';

  /// Back from a typed number: "Use the map: 12 boxes".
  String useTheMap(double amount) => 'Use the map: ${amountText(amount)}';

  /// The same where that is the plan's number (S16-1): "Use your plan: 2
  /// acres".
  String useYourPlan(double amount) => 'Use your plan: ${amountText(amount)}';

  /// Why there is no amount: "The map can't measure North plot."
  static String cantMeasure(List<String> names) =>
      "The map can't measure ${cappedList(names)}.";

  static String _lower(String text) =>
      '${text[0].toLowerCase()}${text.substring(1)}';
}
