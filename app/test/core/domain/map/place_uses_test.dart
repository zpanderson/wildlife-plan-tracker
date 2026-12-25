// What a place is used for (S15-4, S15-5; D102), read both ways and named.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/place_uses.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

PlannedPracticeInfo _practice(
  String key,
  String description, {
  Activity activity = Activity.supplementalFood,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  years: years,
);

PlanVersionInfo _version(String id, int number, int from, {int? to}) =>
    PlanVersionInfo(
      id: id,
      versionNumber: number,
      status: PlanVersionStatus.active,
      startYear: from,
      effectiveFrom: DateTime.utc(from),
      effectiveTo: to == null ? null : DateTime.utc(to, 12, 31),
    );

void main() {
  final today = DateTime(2026, 6, 15);

  /// Version 1 to 2025 had burning; version 2 from 2026 has warm plots,
  /// cool plots, grazing and, in 2027 only, a fish pond.
  final plans = PropertyPlans(
    versions: [_version('v1', 1, 2024, to: 2025), _version('v2', 2, 2026)],
    practicesByVersion: {
      'v1': [
        _practice('burn', 'Prescribed burning'),
        _practice('warm', 'Old warm plots'),
      ],
      'v2': [
        _practice('warm', 'Warm-season food plots'),
        _practice('cool', 'Cool-season food plots'),
        _practice('graze', 'Grazing', activity: Activity.habitatControl),
        _practice('pond', 'Fish pond', years: const [2027]),
      ],
    },
  );

  List<String> labels(Set<String> keys) => [
    for (final use in placeUsesOf(keys, plans: plans, today: today)) use.label,
  ];

  String? logWork(Set<String> keys) =>
      logWorkPracticeKey(keys, plans: plans, today: today);

  test('S15-4: the uses read both ways; a place or practice with none, and '
      'none at all, are empty', () {
    final uses = PlaceUses([
      (featureId: 'north', practiceKey: 'warm'),
      (featureId: 'north', practiceKey: 'cool'),
      (featureId: 'south', practiceKey: 'warm'),
    ]);
    expect(uses.placesOf('warm'), {'north', 'south'});
    expect(uses.placesOf('burn'), isEmpty);
    expect(uses.placesOf(null), isEmpty);
    expect(uses.practicesOf('north'), {'warm', 'cool'});
    expect(uses.practicesOf(null), isEmpty);
    expect(PlaceUses.none.placesOf('warm'), isEmpty);
  });

  test("S15-5: uses are named in the plan's order, then those not in this "
      "year's plan by name, marked; a practice no saved plan has is named "
      'as that', () {
    expect(labels({}), isEmpty);
    expect(labels({'cool', 'warm'}), [
      'Warm-season food plots',
      'Cool-season food plots',
    ]);
    expect(labels({'pond', 'burn', 'new', 'cool'}), [
      'Cool-season food plots',
      unsavedPlanPractice,
      "Fish pond (not in this year's plan)",
      "Prescribed burning (not in this year's plan)",
    ]);
  });

  test('S15-5: the line joins the names, and is null for none', () {
    List<PlaceUse> of(Set<String> keys) =>
        placeUsesOf(keys, plans: plans, today: today);
    expect(placeUsesText(of({})), isNull);
    expect(placeUsesText(of({'warm'})), 'Warm-season food plots');
    expect(
      placeUsesText(of({'warm', 'burn'})),
      "Warm-season food plots, Prescribed burning (not in this year's plan)",
    );
  });

  test('S15-5: "Log work here" has a practice only when exactly one of the '
      "place's is in this year's plan", () {
    expect(logWork({}), isNull);
    expect(logWork({'burn'}), isNull);
    expect(logWork({'pond'}), isNull);
    expect(logWork({'warm'}), 'warm');
    expect(logWork({'warm', 'burn'}), 'warm');
    expect(logWork({'warm', 'cool'}), isNull);
  });

  test("S15-5: the choices are the type's practices, the plan's others, and "
      "those in use that this year's plan doesn't have", () {
    final choices = usedForChoices(
      plans: plans,
      today: today,
      picks: (practice) => practice.activity == Activity.supplementalFood,
      used: {'cool', 'burn'},
    );
    List<String> keys(List<PlannedPracticeInfo> list) => [
      for (final practice in list) practice.practiceKey,
    ];
    expect(keys(choices.picking), ['warm', 'cool']);
    expect(keys(choices.others), ['graze']);
    expect([for (final use in choices.notInPlan) use.practiceKey], ['burn']);
  });

  test('S15-5: without a saved plan there is nothing to choose', () {
    final choices = usedForChoices(
      plans: PropertyPlans(versions: const [], practicesByVersion: const {}),
      today: today,
      picks: (_) => true,
    );
    expect(choices.picking, isEmpty);
    expect(choices.others, isEmpty);
    expect(choices.notInPlan, isEmpty);
  });

  test("S15-11: where a practice is done: its places by name, else the plan's "
      'words', () {
    const plots = ['North plot', 'Creek plot', 'South plot'];
    expect(practiceWhere(plots, 'North pasture'), 'North plot and 2 more');
    expect(practiceWhere(plots.sublist(0, 2), null), 'North plot, Creek plot');
    expect(practiceWhere(plots.sublist(0, 1), 'x'), 'North plot');
    expect(practiceWhere([], 'North pasture'), 'North pasture');
    expect(practiceWhere([], null), isNull);
  });

  test('S15-11: each practice has the names of its live places, numbers in '
      'order', () {
    MapFeatureInfo box(String id, String name) => MapFeatureInfo(
      id: id,
      type: MapFeatureType.nestBox,
      name: name,
      geometry: null,
    );
    final uses = PlaceUses([
      for (final id in ['a', 'b', 'gone']) (featureId: id, practiceKey: 'nest'),
      (featureId: 'b', practiceKey: 'count'),
    ]);
    expect(
      placeNamesByPractice(uses, [
        box('a', 'Box 10'),
        box('b', 'Box 2'),
        box('c', 'Box 3'),
      ], today: today),
      {
        'nest': ['Box 2', 'Box 10'],
        'count': ['Box 2'],
      },
    );
  });

  test("S15-11: a place no longer there isn't named, so its practice says the "
      "plan's words again (D15-2)", () {
    final point = PointGeometry(GeoPoint(30, -98));
    final box = MapFeatureInfo(
      id: 'a',
      type: MapFeatureType.nestBox,
      name: 'Box 1',
      geometry: point,
      placements: [
        Placement(id: 'in', shapeText: 'shape', geometry: point),
        Placement(id: 'out', effectiveFrom: DateTime.utc(2026, 5)),
      ],
    );
    final uses = PlaceUses([(featureId: 'a', practiceKey: 'nest')]);
    Map<String, List<String>> on(DateTime day) =>
        placeNamesByPractice(uses, [box], today: day);
    expect(on(DateTime.utc(2026, 4, 30)), {
      'nest': ['Box 1'],
    });
    expect(on(DateTime.utc(2026, 5)), isEmpty);
  });
}
