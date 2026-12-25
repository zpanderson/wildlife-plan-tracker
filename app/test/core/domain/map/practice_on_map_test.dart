// S15-7: what a practice's "Places" row says, and what the plan's own words
// match on the map (core/domain/map/practice_on_map.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_on_map.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/places_helpers.dart';

final _today = DateTime.utc(2026, 3, 14);

MapFeatureInfo _place(
  String name,
  MapFeatureType type, {
  double size = 0.001,
  bool gone = false,
}) {
  final shape = type.kind == GeometryKind.area
      ? squareArea(size)
      : PointGeometry(GeoPoint(30, -98));
  return MapFeatureInfo(
    id: name,
    type: type,
    name: name,
    geometry: shape,
    placements: gone
        ? [
            Placement(id: 'a', shapeText: 'shape', geometry: shape),
            Placement(id: 'b', effectiveFrom: DateTime.utc(2025)),
          ]
        : null,
  );
}

PracticeOnMap _practice(
  List<MapFeatureInfo> live, {
  List<MapFeatureType> types = const [MapFeatureType.foodPlot],
  PlaceMeasure? measure = PlaceMeasure.acres,
  PracticeUnit unit = PracticeUnit.acres,
  CountWord? word,
  bool ownTypes = true,
  double? target,
  Set<String> chosen = const {},
}) => PracticeOnMap(
  places: PracticePlaces(types: types, measure: measure),
  ownTypes: ownTypes,
  unit: unit,
  target: target,
  countWord: word,
  chosenIds: chosen,
  live: live,
  today: _today,
);

PracticeOnMap _feeders(
  List<MapFeatureInfo> live, {
  double? target,
  Set<String> chosen = const {},
}) => _practice(
  live,
  types: const [MapFeatureType.feeder],
  measure: PlaceMeasure.count,
  unit: PracticeUnit.each,
  word: const CountWord(one: 'feeder', other: 'feeders'),
  target: target,
  chosen: chosen,
);

void main() {
  // 2.0 and 4.5 acres as their sizes show; 1.99 and 4.5 as work logs them,
  // 6.49 together (D15-1).
  final creek = _place('Creek plot', MapFeatureType.foodPlot, size: 0.00087);
  final north = _place('North plot', MapFeatureType.foodPlot, size: 0.00131);
  final feeders = [
    for (var i = 1; i <= 6; i++) _place('Feeder $i', MapFeatureType.feeder),
  ];
  final both = {creek.id, north.id};

  group('S15-7: the row', () {
    test('S15-7: the names and what they measure, against the target only '
        'where the two differ', () {
      final live = [north, creek, ...feeders];
      expect(
        _practice(live, chosen: both, target: 8).text,
        "Creek plot, North plot · 6.49 of the plan's 8 acres",
      );
      for (final target in [6.5, null]) {
        expect(
          _practice(live, chosen: both, target: target).text,
          'Creek plot, North plot · 6.49 acres',
        );
      }
    });

    test('S15-7: many are "and 5 more", numbers in order; a count is in the '
        "plan's word", () {
      final chosen = {for (final feeder in feeders) feeder.id};
      expect(
        _feeders(feeders.reversed.toList(), chosen: chosen, target: 8).text,
        "Feeder 1 and 5 more · 6 of the plan's 8 feeders",
      );
      expect(
        _feeders(feeders, chosen: chosen).text,
        'Feeder 1 and 5 more · 6 feeders',
      );
    });

    test('S15-7: with none chosen it says what is on the map, and offers all '
        "of the practice's first type", () {
      final onMap = _feeders([...feeders, north]);
      expect(onMap.text, 'None chosen. 6 feeders are on the map.');
      expect(onMap.useAllLabel, 'Use all 6');
      expect(onMap.useAll, feeders);

      final one = _practice(
        [_place('Box 1', MapFeatureType.nestBox)],
        types: const [MapFeatureType.nestBox, MapFeatureType.batHouse],
      );
      expect(one.text, 'None chosen. 1 nest box is on the map.');
      expect(one.useAllLabel, 'Use it');
      final two = _practice(
        [
          _place('Box 1', MapFeatureType.nestBox),
          _place('Box 2', MapFeatureType.nestBox),
          _place('Bats', MapFeatureType.batHouse),
        ],
        types: const [MapFeatureType.nestBox, MapFeatureType.batHouse],
      );
      expect(two.text, 'None chosen. 2 nest boxes are on the map.');
      expect(two.useAll, hasLength(2), reason: 'the first type only');
    });

    test('S15-7: nothing is offered once one is chosen, for a place no longer '
        "there, for a type that says nothing, or in the plan's own words", () {
      expect(_feeders(feeders, chosen: {'Feeder 2'}).useAllLabel, isNull);
      final old = _place('Old plot', MapFeatureType.foodPlot, gone: true);
      final things = _place('Brush pile', MapFeatureType.otherPoint);
      for (final onMap in [
        _practice([old]),
        _practice([things], types: const [MapFeatureType.otherPoint]),
        _practice([north], ownTypes: false),
        _feeders([north]),
      ]) {
        expect(onMap.useAllLabel, isNull);
        expect(onMap.text, 'None chosen');
      }
      expect(_feeders(const []).text, 'None on the map yet');
    });

    test('S15-7: the editor says how many and their acres; a count says '
        'itself', () {
      expect(_practice([north, creek]).chosenText, 'None chosen');
      expect(_practice(const []).chosenText, 'None on the map yet');
      final chosen = _practice([north, creek], chosen: both, target: 8);
      expect(chosen.chosenText, '2 chosen · 6.49 acres');
      expect(chosen.names, 'Creek plot, North plot');
      expect(
        _feeders(feeders, chosen: {'Feeder 1', 'Feeder 2'}).chosenText,
        '2 chosen',
      );
    });
  });

  group("S15-7: the plan's words", () {
    final pasture = _place('North pasture', MapFeatureType.pasture);

    test('S15-7: words that are exactly a name match it, case and spaces '
        'aside; part of a name, or none, matches nothing', () {
      MapFeatureInfo? found(String words, [Set<String> chosen = const {}]) =>
          placeInPlanWords(
            words,
            [creek, pasture],
            chosen: chosen,
            today: _today,
          );
      expect(found('  north   Pasture '), pasture);
      expect(found('North pasture and the creek'), isNull);
      expect(found('North'), isNull);
      expect(found('  '), isNull);
      expect(found('North pasture', {pasture.id}), isNull);
    });

    test('S15-7: a new place starts with them while they fit a name and no '
        'place has it', () {
      expect(nameFromPlanWords(' East  field ', ['North']), 'East field');
      expect(nameFromPlanWords('East field', ['east field']), isNull);
      expect(nameFromPlanWords('é' * 100, const []), 'é' * 100);
      expect(nameFromPlanWords('é' * 101, const []), isNull);
      expect(nameFromPlanWords(' ', const []), isNull);
      expect(nameFromPlanWords(null, const []), isNull);
    });
  });

  test('S15-7: a chosen place no longer there is neither named nor counted, '
      'and "Use all" is offered again once none is left (D15-2)', () {
    final gone = _place('North plot', MapFeatureType.foodPlot, gone: true);
    final creek = _place('Creek plot', MapFeatureType.foodPlot, size: 0.00087);
    final row = _practice(
      [gone, creek],
      target: 8,
      chosen: {'North plot', 'Creek plot'},
    );
    expect(row.text, "Creek plot · 1.99 of the plan's 8 acres");
    expect(row.chosenText, '1 chosen · 1.99 acres');

    final none = _practice([gone, creek], chosen: {'North plot'});
    expect(none.names, isNull);
    expect(none.useAllLabel, 'Use it');
    expect(none.chosenIds, {'North plot'}, reason: 'it stays chosen');
  });

  test('S15-7: with more on the map than planned, the row says so', () {
    final creek = _place('Creek plot', MapFeatureType.foodPlot, size: 0.00087);
    final row = _practice([creek], target: 1.5, chosen: {'Creek plot'});
    expect(row.text, "Creek plot · 1.99 acres, more than the plan's 1.5");
  });

  test("S15-7: a place no longer there isn't offered for the plan's words; one "
      'there with the same name is (D15-5)', () {
    final gone = _place('North plot', MapFeatureType.foodPlot, gone: true);
    MapFeatureInfo? found(List<MapFeatureInfo> live) =>
        placeInPlanWords('North plot', live, chosen: const {}, today: _today);
    expect(found([gone]), isNull);
    final here = _place('north plot', MapFeatureType.foodPlot);
    expect(found([gone, here]), here);
  });
}
