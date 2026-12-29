// S15-8 (docs/design/plan-places.md 2; D89, D105): what the map says about
// a practice's target.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/picked_places.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/map/target_suggestion.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/places_helpers.dart' show squareArea;

final _today = DateTime.utc(2026, 6, 15);

/// A rectangle [width] thousandths of a degree wide and one tall, about
/// 2.64 acres for each.
AreaGeometry _area(double width) => AreaGeometry([
  AreaPart([
    GeoPoint(30, -98),
    GeoPoint(30, -98 + width / 1000),
    GeoPoint(30.001, -98 + width / 1000),
    GeoPoint(30.001, -98),
  ]),
]);

/// An area of about [acres].
AreaGeometry _acres(double acres) => _area(acres / areaAcres(_area(1))!);

/// [miles] north, in degrees of latitude.
double _degrees(double miles) =>
    miles *
    metersPerMile /
    lengthMeters(LineGeometry([GeoPoint(30, -98), GeoPoint(31, -98)]));

final _point = PointGeometry(GeoPoint(30, -98));

MapFeatureInfo _place(
  String name,
  Geometry? geometry, {
  MapFeatureType type = MapFeatureType.foodPlot,
  List<Placement> placements = const [],
}) => MapFeatureInfo(
  id: name,
  type: type,
  name: name,
  geometry: geometry,
  placements: placements,
);

final _plots = PracticePlaces(
  types: [MapFeatureType.foodPlot],
  measure: PlaceMeasure.acres,
);
final _boxes = PracticePlaces(
  types: [MapFeatureType.nestBox],
  measure: PlaceMeasure.count,
);
final _fences = PracticePlaces(
  types: [MapFeatureType.fence],
  measure: PlaceMeasure.miles,
);
const _box = CountWord(one: 'box', other: 'boxes');

void main() {
  TargetSuggestion? suggest(
    PracticePlaces? places,
    PracticeUnit? unit,
    List<MapFeatureInfo> chosen, {
    double? target,
    CountWord? countWord,
  }) => suggestTarget(
    places: places,
    unit: unit,
    chosen: chosen,
    today: _today,
    target: target,
    countWord: countWord,
  );

  List<MapFeatureInfo> boxes(int count) => [
    for (var i = 1; i <= count; i++)
      _place('Box $i', _point, type: MapFeatureType.nestBox),
  ];

  test('S15-8: a count is offered for an empty target, in the practice\'s '
      'word, and a different one is said', () {
    final offer = suggest(
      _boxes,
      PracticeUnit.each,
      boxes(12),
      countWord: _box,
    )!;
    expect(offer.amount, 12);
    expect(offer.offer, 'Use the map: 12 boxes');
    expect(offer.advice, isNull);
    final one = suggest(
      _boxes,
      PracticeUnit.each,
      boxes(1),
      target: 12,
      countWord: _box,
    )!;
    expect(one.offer, isNull);
    expect(one.advice, 'Your plan says 12 boxes. You chose 1 on the map.');
    expect(suggest(_boxes, PracticeUnit.each, boxes(12), target: 12), isNull);
  });

  test('S15-8: acres are added up and rounded once, offered, and the '
      'difference said; equal once rounded is no difference', () {
    // As drawn, each a little under what its line reads.
    final north = _place('North plot', _acres(1.96));
    final creek = _place('Creek plot', _acres(4.46));
    expect(featureMeasure(north).text, '2.0 acres');
    expect(featureMeasure(creek).text, '4.5 acres');
    final chosen = [north, creek];
    final offer = suggest(_plots, PracticeUnit.acres, chosen)!;
    expect(offer.amount, 6.42);
    expect(offer.offer, 'Use the map: 6.42 acres');
    expect(
      suggest(_plots, PracticeUnit.acres, chosen, target: 8)!.advice,
      'Your plan says 8 acres. The places you chose measure 6.42 acres.',
    );
    for (final same in [6.4, 6.42, 6.44]) {
      expect(
        suggest(_plots, PracticeUnit.acres, chosen, target: same),
        isNull,
        reason: '$same',
      );
    }
    expect(
      suggest(_plots, PracticeUnit.acres, chosen, target: 6.5)!.advice,
      'Your plan says 6.5 acres. The places you chose measure 6.42 acres. '
      "That's close enough: work at all of them counts as 6.5 acres.",
      reason: 'S16-1',
    );
  });

  test("S16-1: a quarter acre and the plan's 0.3 both show as 0.3, but are "
      'more than a tenth apart, so the difference is said', () {
    final says = suggest(_plots, PracticeUnit.acres, [
      _place('Small plot', _acres(0.25)),
    ], target: 0.3)!;
    expect(
      says.advice,
      'Your plan says 0.3 acres. The places you chose measure 0.25 acres.',
    );
  });

  test('S15-8: places too small for a tenth of an acre count in hundredths, '
      'and never make nothing', () {
    double? of(int count) => suggest(_plots, PracticeUnit.acres, [
      for (var i = 0; i < count; i++) _place('Plot $i', _acres(0.04)),
    ])!.amount;
    expect(of(1), 0.04);
    expect(of(10), 0.4);
  });

  test('S15-8: miles are added up the same way, short lines, which read in '
      'feet, too', () {
    MapFeatureInfo fence(String name, double miles) => _place(
      name,
      LineGeometry([GeoPoint(30, -98), GeoPoint(30 + _degrees(miles), -98)]),
      type: MapFeatureType.fence,
    );
    final chosen = [fence('East', 1.246), fence('West', 2.246)];
    expect(featureMeasure(chosen.first).text, '1.25 miles');
    expect(
      suggest(_fences, PracticeUnit.miles, chosen)!.offer,
      'Use the map: 3.49 miles',
    );
    expect(
      suggest(_fences, PracticeUnit.miles, chosen, target: 3)!.advice,
      'Your plan says 3 miles. The places you chose measure 3.49 miles.',
    );
    expect(suggest(_fences, PracticeUnit.miles, chosen, target: 3.49), isNull);
    final short = [fence('Gap 1', 0.054), fence('Gap 2', 0.054)];
    expect(featureMeasure(short.first).text, endsWith('ft'));
    expect(suggest(_fences, PracticeUnit.miles, short)!.amount, 0.11);
  });

  test("S15-8: a unit that isn't the measure's, places that only say where, "
      'and a practice that picks none say nothing', () {
    final plot = [_place('North plot', _area(1))];
    for (final target in [null, 8.0]) {
      for (final unit in PracticeUnit.values) {
        if (unit == PracticeUnit.acres) continue;
        expect(suggest(_plots, unit, plot, target: target), isNull);
      }
      expect(suggest(_plots, null, plot, target: target), isNull);
      expect(
        suggest(
          PracticePlaces(types: [MapFeatureType.foodPlot]),
          PracticeUnit.acres,
          plot,
          target: target,
        ),
        isNull,
      );
      expect(suggest(null, PracticeUnit.each, plot, target: target), isNull);
    }
  });

  test("S15-8: with a place that can't be measured there is no number, and "
      'the words name it: a part would read as the whole', () {
    final chosen = [_place('North plot', _area(1)), _place('Old plot', null)];
    for (final target in [null, 8.0]) {
      final says = suggest(_plots, PracticeUnit.acres, chosen, target: target)!;
      expect(says.amount, isNull);
      expect(says.offer, isNull);
      expect(says.advice, "The map can't measure Old plot.");
    }
  });

  test('S15-8: nothing chosen, only places of other types, or only ones '
      "that aren't on the map today, say nothing", () {
    final gone = _place(
      'Gone plot',
      _area(3),
      placements: [
        Placement(id: 'a', geometry: _area(3), createdAt: DateTime.utc(2024)),
        Placement(
          id: 'b',
          effectiveFrom: DateTime.utc(2025),
          createdAt: DateTime.utc(2025),
        ),
      ],
    );
    final pasture = _place(
      'Pasture',
      _area(9),
      type: MapFeatureType.otherOf(GeometryKind.area),
    );
    for (final chosen in [
      <MapFeatureInfo>[],
      [pasture],
      [gone],
    ]) {
      expect(suggest(_plots, PracticeUnit.acres, chosen), isNull);
      expect(suggest(_plots, PracticeUnit.acres, chosen, target: 8), isNull);
    }
    final north = _place('North plot', _area(1));
    expect(
      suggest(_plots, PracticeUnit.acres, [north, pasture, gone])!.amount,
      suggest(_plots, PracticeUnit.acres, [north])!.amount,
    );
  });

  test('S15-8: a target taken from "Use the map" is what Log work gives for '
      'the same places, so that work meets it (D15-1)', () {
    final chosen = [
      _place('North plot', squareArea(0.00131)),
      _place('Creek plot', squareArea(0.00087)),
    ];
    final offered = suggest(_plots, PracticeUnit.acres, chosen)!.amount;
    final logged = placesAmount(_plots, [
      for (final place in chosen) (info: place, deleted: false),
    ], _today).amount;
    expect(offered, 6.49);
    expect(logged, offered);
  });
}
