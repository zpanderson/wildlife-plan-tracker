// S12-2 AC (design A2): the places picked for a job and the amount they
// give (core/domain/map/picked_places.dart; docs/design/map-work.md 4.1,
// 4.2; D90).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/picked_places.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

final _boxes = PracticePlaces(
  types: const [MapFeatureType.nestBox],
  measure: PlaceMeasure.count,
);
final _plots = PracticePlaces(
  types: const [MapFeatureType.foodPlot],
  measure: PlaceMeasure.acres,
);
final _fence = PracticePlaces(
  types: const [MapFeatureType.fence],
  measure: PlaceMeasure.miles,
);

final _day = DateTime.utc(2026, 6, 1);

/// A square with sides of [size] degrees of latitude.
AreaGeometry _square(double size) => AreaGeometry.ring([
  GeoPoint(30, -98),
  GeoPoint(30, -98 + size),
  GeoPoint(30 + size, -98 + size),
  GeoPoint(30 + size, -98),
]);

/// Two edges that cross, which can't be measured.
final _bowTie = AreaGeometry.ring([
  GeoPoint(30, -98),
  GeoPoint(30.01, -97.99),
  GeoPoint(30.01, -98),
  GeoPoint(30, -97.99),
]);

MapFeatureInfo _place(
  String name,
  MapFeatureType type, {
  Geometry? shape,
  List<(DateTime?, Geometry?)>? was,
}) => MapFeatureInfo(
  id: name,
  type: type,
  name: name,
  geometry: shape ?? PointGeometry(GeoPoint(30, -98)),
  placements: was == null
      ? null
      : [
          for (final (i, (from, shape)) in was.indexed)
            Placement(
              id: '$name-$i',
              effectiveFrom: from,
              shapeText: shape == null ? null : 'shape',
              geometry: shape,
            ),
        ],
);

NamedFeature _live(MapFeatureInfo info) => (info: info, deleted: false);

double _acres(double size) => (areaAcres(_square(size))! * 100).round() / 100;

void main() {
  group('S12-2: the amount of the places picked', () {
    double? amount(PracticePlaces places, List<MapFeatureInfo> chosen) =>
        placesAmount(places, chosen.map(_live), _day).amount;

    test('S12-2: boxes are counted, and a place of another type only says '
        'where', () {
      final chosen = [
        _place('Box 1', MapFeatureType.nestBox),
        _place('Box 2', MapFeatureType.nestBox),
        _place('Gate', MapFeatureType.gate),
      ];
      expect(amount(_boxes, chosen), 2);
      expect(amount(_boxes, [chosen.last]), isNull);
      expect(amount(_boxes, const []), isNull);
    });

    test('S12-2: areas give their acres and lines their miles, added up and '
        'rounded once', () {
      final small = _place('A', MapFeatureType.foodPlot, shape: _square(.001));
      final large = _place('B', MapFeatureType.foodPlot, shape: _square(.002));
      final sum = areaAcres(_square(.001))! + areaAcres(_square(.002))!;
      expect(amount(_plots, [small, large]), (sum * 100).round() / 100);
      final line = LineGeometry([GeoPoint(30, -98), GeoPoint(30.02, -98)]);
      final miles = lengthMeters(line) / metersPerMile;
      expect(
        amount(_fence, [_place('North', MapFeatureType.fence, shape: line)]),
        (miles * 100).round() / 100,
      );
    });

    test('S12-2: a place too small for two decimals gives the smallest '
        'amount, never none', () {
      expect(
        amount(_plots, [
          _place('Tiny', MapFeatureType.foodPlot, shape: _square(.00002)),
        ]),
        0.01,
      );
    });

    test("S12-2: with one place that can't be measured there is no amount, "
        'and it is named: part of the acres is not all of them', () {
      final now = placesAmount(_plots, [
        _live(_place('A', MapFeatureType.foodPlot, shape: _square(.001))),
        _live(_place('Bow tie', MapFeatureType.foodPlot, shape: _bowTie)),
      ], _day);
      expect(now.amount, isNull);
      expect(now.unmeasured, ['Bow tie']);
      expect(
        PlaceWords.cantMeasure(now.unmeasured),
        "The map can't measure Bow tie.",
      );
    });

    test('S12-2: a practice whose places only say where gets no amount', () {
      final traps = PracticePlaces(types: const [MapFeatureType.trap]);
      expect(amount(traps, [_place('T', MapFeatureType.trap)]), isNull);
    });

    test("S12-2: each place is measured as it was on the entry's date", () {
      final plot = _place(
        'Plot',
        MapFeatureType.foodPlot,
        shape: _square(.002),
        was: [
          (null, _square(.001)),
          (DateTime.utc(2026, 5, 1), _square(.002)),
          (DateTime.utc(2026, 9, 1), null),
        ],
      );
      double? on(DateTime day) =>
          placesAmount(_plots, [_live(plot)], day).amount;
      expect(on(DateTime.utc(2026, 4, 30)), _acres(.001));
      expect(on(DateTime.utc(2026, 5, 1)), _acres(.002));
      // Taken down: as it last stood.
      expect(on(DateTime.utc(2026, 10, 1)), _acres(.002));
    });

    test('S12-2: before a place was put in, it is measured as it first '
        'stood', () {
      final plot = _place(
        'Plot',
        MapFeatureType.foodPlot,
        shape: _square(.002),
        was: [
          (DateTime.utc(2026, 5, 1), _square(.001)),
          (DateTime.utc(2026, 8, 1), _square(.002)),
        ],
      );
      expect(
        placesAmount(_plots, [_live(plot)], DateTime.utc(2025)).amount,
        _acres(.001),
      );
    });

    test('S12-2: a deleted place keeps the shape it had', () {
      final plot = _place('P', MapFeatureType.foodPlot, shape: _square(.001));
      expect(
        placesAmount(_plots, [(info: plot, deleted: true)], _day).amount,
        _acres(.001),
      );
    });
  });

  group('S12-2: the list', () {
    test("S12-2: the practice's types come first, numbers in order; then the "
        'others, those not there that day and the deleted', () {
      final groups = placeGroups(
        places: _boxes,
        date: _day,
        live: [
          for (final n in [10, 2, 1]) _place('Box $n', MapFeatureType.nestBox),
          _place('box 3', MapFeatureType.nestBox),
          _place('Gate', MapFeatureType.gate),
          _place(
            'Box 4',
            MapFeatureType.nestBox,
            was: [(DateTime.utc(2026, 7, 1), PointGeometry(GeoPoint(30, -98)))],
          ),
        ],
        deletedLinked: [_place('Box 9', MapFeatureType.nestBox)],
      );
      List<String> names(List<MapFeatureInfo> places) => [
        for (final place in places) place.name,
      ];
      expect(names(groups.offered), ['Box 1', 'Box 2', 'box 3', 'Box 10']);
      expect(names(groups.other), ['Gate']);
      expect(names(groups.notThere), ['Box 4']);
      expect(names(groups.deleted), ['Box 9']);
    });

    test('S12-2: the practice\'s types are in the file\'s order', () {
      // S15-10 (2026-12-25): was with S15-4's order for the places used,
      // which are a group of their own now.
      final groups = placeGroups(
        places: PracticePlaces(
          types: const [MapFeatureType.pasture, MapFeatureType.foodPlot],
          measure: PlaceMeasure.acres,
        ),
        date: _day,
        live: [
          _place('A plot', MapFeatureType.foodPlot, shape: _square(.001)),
          _place('B pasture', MapFeatureType.pasture, shape: _square(.001)),
        ],
      );
      expect(groups.offered.map((p) => p.name), ['B pasture', 'A plot']);
      expect(groups.forPractice, isEmpty);
    });

    test('S15-10: the places chosen for the practice are a group of their '
        'own, whatever their type, its types first; one not there that day '
        'stays with those not there', () {
      final groups = placeGroups(
        places: _boxes,
        used: {'Box 10', 'Box 2', 'Gate', 'Box 4'},
        date: _day,
        live: [
          for (final n in [10, 2, 1]) _place('Box $n', MapFeatureType.nestBox),
          _place('Gate', MapFeatureType.gate),
          _place('Barn gate', MapFeatureType.gate),
          _place(
            'Box 4',
            MapFeatureType.nestBox,
            was: [(DateTime.utc(2026, 7, 1), PointGeometry(GeoPoint(30, -98)))],
          ),
        ],
      );
      List<String> names(List<MapFeatureInfo> places) => [
        for (final place in places) place.name,
      ];
      expect(names(groups.forPractice), ['Box 2', 'Box 10', 'Gate']);
      expect(names(groups.offered), ['Box 1']);
      expect(names(groups.other), ['Barn gate']);
      expect(names(groups.notThere), ['Box 4']);
    });

    test('S15-10: a practice that names no types has its chosen places, and '
        'every other place by name', () {
      final groups = placeGroups(
        places: PracticePlaces(types: const []),
        used: {'Tank'},
        date: _day,
        live: [
          _place('Gate', MapFeatureType.gate),
          _place('Tank', MapFeatureType.waterSource),
          _place('Box 1', MapFeatureType.nestBox),
        ],
      );
      expect(groups.forPractice.map((p) => p.name), ['Tank']);
      expect(groups.offered, isEmpty);
      expect(groups.other.map((p) => p.name), ['Box 1', 'Gate']);
    });

    test('S12-2: nearest first goes by where each place is', () {
      MapFeatureInfo at(String name, double lat) => _place(
        name,
        MapFeatureType.nestBox,
        shape: PointGeometry(GeoPoint(lat, -98)),
      );
      expect(
        nearestFirst(
          [at('Box 1', 30.3), at('Box 2', 30.1), at('Box 3', 30.2)],
          GeoPoint(30.11, -98),
          _day,
        ).map((p) => p.name),
        ['Box 2', 'Box 3', 'Box 1'],
      );
    });
  });

  group('S12-2: the words', () {
    PlaceWords words(
      List<MapFeatureType> types,
      PlaceMeasure? measure, {
      CountWord? word,
    }) => PlaceWords(
      PracticePlaces(types: types, measure: measure),
      unit: measure?.unit,
      countWord: word,
    );
    const box = CountWord(one: 'box', other: 'boxes');

    test('S12-2: the row is named for what is picked', () {
      expect(
        words([MapFeatureType.nestBox], PlaceMeasure.count, word: box).label,
        'Boxes',
      );
      expect(
        words([MapFeatureType.foodPlot], PlaceMeasure.acres).label,
        'Food plots',
      );
      expect(words([MapFeatureType.fence], PlaceMeasure.miles).label, 'Fence');
      expect(words([MapFeatureType.trap], null).label, 'Traps');
      expect(words([MapFeatureType.waterSource], null).label, 'Water sources');
      expect(
        words(
          PracticePlaces.any(GeometryKind.area).types,
          PlaceMeasure.acres,
        ).label,
        'Areas',
      );
      expect(
        words([MapFeatureType.foodPlot], PlaceMeasure.acres).chooseTitle,
        'Choose food plots',
      );
    });

    test('S15-10: the fold after "For this practice" is named for the '
        'others; a practice that names no types picks "Places", and any '
        'place is one', () {
      final plots = words([MapFeatureType.foodPlot], PlaceMeasure.acres);
      final none = words([], null);
      expect(plots.otherLabel, 'Other food plots');
      expect(plots.canAdd, isTrue);
      expect(plots.picks(_place('Gate', MapFeatureType.gate)), isFalse);
      expect(none.rowLabel, 'Places on the map');
      expect(none.chooseTitle, 'Choose places');
      expect(none.canAdd, isFalse);
      expect(none.picks(_place('Gate', MapFeatureType.gate)), isTrue);
    });

    test('S12-2: how many are chosen, and their amount', () {
      final boxes = words(
        [MapFeatureType.nestBox],
        PlaceMeasure.count,
        word: box,
      );
      expect(boxes.chosenText(chosen: 12, offered: 14), '12 of 14 chosen');
      expect(boxes.chosenText(chosen: 0, offered: 14), 'None of 14 chosen');
      expect(boxes.chosenText(chosen: 0, offered: 0), 'None on the map yet');
      expect(boxes.fromTheMap(12), '12 boxes · from the map');
      expect(boxes.useTheMap(1), 'Use the map: 1 box');
      expect(
        words([MapFeatureType.foodPlot], PlaceMeasure.acres).fromTheMap(2.04),
        '2.04 acres · from the map',
      );
    });

    test(
      'S12-2: the row is named apart from the amount: "Boxes on the map"',
      () {
        expect(
          words(
            [MapFeatureType.nestBox],
            PlaceMeasure.count,
            word: box,
          ).rowLabel,
          'Boxes on the map',
        );
        expect(
          words([MapFeatureType.fence], PlaceMeasure.miles).rowLabel,
          'Fence on the map',
        );
      },
    );

    test('S15-2: areas and lines are drawn, points are added here; with none '
        'there that day the row says so', () {
      final plots = words([MapFeatureType.foodPlot], PlaceMeasure.acres);
      final fence = words([MapFeatureType.fence], PlaceMeasure.miles);
      final any = words(
        PracticePlaces.any(GeometryKind.area).types,
        PlaceMeasure.acres,
      );
      expect(
        (plots.drawn, plots.addedType, plots.addLabel),
        (DrawingTarget.area, MapFeatureType.foodPlot, 'Draw a food plot'),
      );
      expect(
        (fence.drawn, fence.addLabel),
        (DrawingTarget.line, 'Draw a fence'),
      );
      expect(any.addLabel, 'Draw an area');
      expect(plots.newName(['Food plot 2']), 'Food plot 3');
      final boxes = words(
        [MapFeatureType.nestBox],
        PlaceMeasure.count,
        word: box,
      );
      expect((boxes.drawn, boxes.addedType), (null, MapFeatureType.nestBox));
      expect(
        boxes.chosenText(chosen: 0, offered: 0, some: true),
        'None there on that date',
      );
    });

    test('S12-3: "Add a box here", in the plan\'s word when they are counted, '
        'else the map\'s', () {
      expect(
        words([MapFeatureType.nestBox], PlaceMeasure.count, word: box).addLabel,
        'Add a box here',
      );
      expect(
        words(
          [MapFeatureType.waterSource],
          PlaceMeasure.count,
          word: const CountWord(one: 'overflow', other: 'overflows'),
        ).addLabel,
        'Add an overflow here',
      );
      // "checks" counts checks, not water sources.
      expect(
        words(
          [MapFeatureType.waterSource],
          null,
          word: const CountWord(one: 'check', other: 'checks'),
        ).addLabel,
        'Add a water source here',
      );
      expect(words([MapFeatureType.trap], null).addLabel, 'Add a trap here');
      expect(
        words(
          PracticePlaces.any(GeometryKind.point).types,
          PlaceMeasure.count,
          word: const CountWord(one: 'snag', other: 'snags'),
        ).addLabel,
        'Add a snag here',
      );
    });

    test('S12-3: the next name goes on from the names in use', () {
      final boxes = words(
        [MapFeatureType.nestBox],
        PlaceMeasure.count,
        word: box,
      );
      expect(boxes.newName(const []), 'Box 1');
      expect(boxes.newName(['Box 2', 'box 13', 'Gate 20']), 'Box 14');
      expect(boxes.newName(['Nest box 3', 'Box by the gate']), 'Nest box 4');
      expect(boxes.newName(['Nest box 3', 'Box 5']), 'Box 6');
    });

    test('S12-3: what was added stays on the map', () {
      expect(
        PlaceWords.added(['Box 14']),
        "Box 14 is on the map now. It stays there even if you don't save this "
        'entry.',
      );
      expect(
        PlaceWords.added(['Box 14', 'Box 15']),
        'Box 14 and Box 15 are on the map now. They stay there even if you '
        "don't save this entry.",
      );
    });
  });

  test('S12-2: a unit of the plan names the amount', () {
    expect(
      PlaceWords(_plots, unit: PracticeUnit.acres).amountText(2),
      '2 acres',
    );
  });
}
