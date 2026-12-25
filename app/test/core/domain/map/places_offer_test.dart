// S15-6: what "Choose places" lists for a practice of the plan and says of the
// places ticked (core/domain/map/places_offer.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/places_offer.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/places_helpers.dart';

final _today = DateTime.utc(2026, 3, 14);
final _point = PointGeometry(GeoPoint(30, -98));

MapFeatureInfo _place(
  String name,
  MapFeatureType type, {
  Geometry? shape,
  bool readable = true,
}) => MapFeatureInfo(
  id: name,
  type: type,
  name: name,
  geometry: readable
      ? shape ?? (type.kind == GeometryKind.area ? squareArea(0.001) : _point)
      : null,
);

final _north = _place('North plot', MapFeatureType.foodPlot);
final _creek = _place('Creek plot', MapFeatureType.foodPlot);
final _pasture = _place('East pasture', MapFeatureType.pasture);
final _pond = _place('Pond', MapFeatureType.waterSource);

final _plots = PlacesOffer(
  PracticePlaces(
    types: const [MapFeatureType.foodPlot],
    measure: PlaceMeasure.acres,
  ),
  ownTypes: true,
  unit: PracticeUnit.acres,
);

final _boxes = PlacesOffer(
  PracticePlaces(
    types: const [MapFeatureType.nestBox],
    measure: PlaceMeasure.count,
  ),
  ownTypes: true,
  unit: PracticeUnit.each,
  countWord: const CountWord(one: 'box', other: 'boxes'),
);

/// Nothing says what it picks.
final _surveys = PlacesOffer(null, ownTypes: true, unit: PracticeUnit.each);

/// In the plan's own words, in acres.
final _ownWords = PlacesOffer(
  ownWordsPlaces(PracticeUnit.acres),
  ownTypes: false,
  unit: PracticeUnit.acres,
);

List<String> _names(List<MapFeatureInfo> places) => [
  for (final place in places) place.name,
];

void main() {
  final live = [_pond, _north, _pasture, _creek];
  final acre = (areaAcres(squareArea(0.001))! * 10).round() / 10;

  group('S15-6: the list', () {
    test("S15-6: the practice's types first, by name; the rest are other "
        'places', () {
      final list = _plots.list(live, _today);
      expect(_names(list.first), ['Creek plot', 'North plot']);
      expect(_names(list.other), ['East pasture', 'Pond']);
      expect(list.notThere, isEmpty);
    });

    test('S15-6: with no catalog types, and in the plan\'s own words, every '
        'place is in the one list', () {
      for (final offer in [_surveys, _ownWords]) {
        expect(offer.ownTypes, isFalse);
        final list = offer.list(live, _today);
        expect(_names(list.first), [
          'Creek plot',
          'East pasture',
          'North plot',
          'Pond',
        ]);
        expect(list.other, isEmpty);
      }
    });

    test('S15-6: a place no longer on the map comes last, under "Other '
        'places", and says so', () {
      final old = MapFeatureInfo(
        id: 'old',
        type: MapFeatureType.foodPlot,
        name: 'A old plot',
        geometry: squareArea(0.001),
        placements: [
          Placement(
            id: 'there',
            shapeText: 'shape',
            geometry: squareArea(0.001),
          ),
          Placement(id: 'gone', effectiveFrom: DateTime.utc(2025)),
        ],
      );
      final list = _plots.list([...live, old], _today);
      expect(_names(list.first), ['Creek plot', 'North plot']);
      expect(_names(list.other).last, 'A old plot');
      expect(list.notThere, {'old'});
      expect(
        PlacesOffer.detail(old, _today, notThere: true),
        endsWith(' · Not there today'),
      );
    });

    test('S15-6: under a name, its type and its size; a point has no size', () {
      expect(PlacesOffer.detail(_north, _today), startsWith('Food plot · '));
      expect(PlacesOffer.detail(_north, _today), endsWith(' acres'));
      expect(
        PlacesOffer.detail(_pond, _today),
        MapFeatureType.waterSource.defaultName,
      );
    });
  });

  group('S15-6: what is added', () {
    test("S15-6: the practice's first type; with none, one of each kind", () {
      expect(_plots.adds.single.addLabel, 'Draw a food plot');
      expect(_boxes.adds.single.addedType, MapFeatureType.nestBox);
      expect(_ownWords.adds.single.addedType, MapFeatureType.otherArea);
      expect(
        [for (final words in _surveys.adds) words.addedType],
        [
          MapFeatureType.otherArea,
          MapFeatureType.otherLine,
          MapFeatureType.otherPoint,
        ],
      );
    });
  });

  group('S15-6: what is chosen', () {
    test('S15-6: nothing, acres, and a count in the plan\'s word', () {
      final box = _place('Box 1', MapFeatureType.nestBox);
      final two = _place('Box 2', MapFeatureType.nestBox);
      expect(_plots.chosenText([], _today), 'None chosen.');
      expect(_plots.chosenText([_north], _today), '$acre acres chosen.');
      expect(_boxes.chosenText([box], _today), '1 box chosen.');
      expect(_boxes.chosenText([box, two], _today), '2 boxes chosen.');
    });

    test('S15-6: other places are counted beside the amount, never in it', () {
      expect(
        _plots.chosenText([_north, _pasture], _today),
        '$acre acres chosen, and 1 other place.',
      );
      expect(
        _plots.chosenText([_north, _pasture, _pond], _today),
        '$acre acres chosen, and 2 other places.',
      );
      expect(_plots.chosenText([_pasture], _today), '1 place chosen.');
    });

    test('S15-6: with nothing to measure, the places are counted', () {
      expect(_surveys.chosenText([_north], _today), '1 place chosen.');
      expect(_surveys.chosenText([_north, _pond], _today), '2 places chosen.');
    });

    test('S15-6: a plot the map can\'t measure is named, and no part of the '
        'acres reads as all of them', () {
      final odd = _place('Odd plot', MapFeatureType.foodPlot, readable: false);
      expect(
        _plots.chosenText([_north, odd], _today),
        "2 places chosen. The map can't measure Odd plot.",
      );
    });

    test("S15-7: the plan's target is said when the measure differs from it, "
        'and not without a measure', () {
      PlacesOffer offer(double target) => PlacesOffer(
        _plots.places,
        ownTypes: true,
        unit: PracticeUnit.acres,
        target: target,
      );
      final shown = acresLabel(areaAcres(squareArea(0.001)));
      expect(
        offer(8).chosenText([_north], _today),
        '$shown chosen. Your plan says 8 acres.',
      );
      expect(
        offer(8).chosenText([_north, _pond], _today),
        '$shown chosen, and 1 other place. Your plan says 8 acres.',
      );
      expect(
        offer(double.parse(shown.split(' ').first))
            .chosenText([_north], _today),
        '$shown chosen.',
      );
      expect(offer(8).chosenText([_pond], _today), '1 place chosen.');
      expect(offer(8).chosenText([], _today), 'None chosen.');
    });
  });
}
