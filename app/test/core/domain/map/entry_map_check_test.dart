// S13-1 (O18; docs/design/map-work.md 4.2): what an entry says when the map
// has changed under it (core/domain/map/entry_map_check.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/count_word.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/counted_once.dart';
import 'package:wildlife_plan_tracker/core/domain/map/entry_map_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement.dart';
import 'package:wildlife_plan_tracker/core/domain/map/practice_places.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/places_helpers.dart';

final _plots = PracticePlaces(
  types: const [MapFeatureType.foodPlot],
  measure: PlaceMeasure.acres,
);
final _boxes = PracticePlaces(
  types: const [MapFeatureType.nestBox],
  measure: PlaceMeasure.count,
);
final _small = squareArea(0.001);
final _large = squareArea(0.002);

NamedFeature _place(
  Geometry shape, {
  String id = 'North',
  MapFeatureType type = MapFeatureType.foodPlot,
  bool deleted = false,
  List<(DateTime?, Geometry?)>? was,
}) => (
  info: MapFeatureInfo(
    id: id,
    type: type,
    name: id,
    geometry: shape,
    placements: was == null
        ? null
        : [
            for (final (i, (from, shape)) in was.indexed)
              Placement(
                id: '$id-$i',
                effectiveFrom: from,
                shapeText: shape == null ? null : 'shape',
                geometry: shape,
              ),
          ],
  ),
  deleted: deleted,
);

EntryMapCheck _check(
  double amount,
  List<NamedFeature> places, {
  PracticePlaces? picks,
  PracticeUnit unit = PracticeUnit.acres,
}) => entryMapCheck(
  EntryInfo(
    id: 'e',
    practiceKey: 'p',
    activity: Activity.supplementalFood,
    startDate: DateTime.utc(2026, 4, 12),
    amount: amount,
    unit: unit,
  ),
  PickedPlaces(places, picks: picks ?? _plots),
  countWord: const CountWord(one: 'box', other: 'boxes'),
);

void main() {
  final small = storedAcres(_small);
  final large = storedAcres(_large);
  final june = DateTime.utc(2026, 6);

  test('S13-1: a corrected shape says what the map measures now, for "Update '
      'amount"', () {
    final check = _check(small, [_place(_large)]);
    expect(
      check.measureAdvice!.text,
      'The map now measures ${formatNumber(large)} acres.',
    );
    expect(check.mapAmount, large);
    expect(check.deletedAdvice, isNull);
  });

  test('S13-1: an amount that agrees to two decimals says nothing', () {
    final check = _check(small, [_place(_small)]);
    expect(check.measureAdvice, isNull);
    expect(check.mapAmount, isNull);
  });

  test('S13-1: a place changed from a later date, or taken down, is as it was '
      "on the entry's day", () {
    for (final later in [_large, null]) {
      final place = _place(
        later ?? _small,
        was: [(null, _small), (june, later)],
      );
      expect(_check(small, [place]).measureAdvice, isNull);
    }
  });

  test('S13-1: deleted places are counted, and an area with one is not '
      'measured again', () {
    final one = _check(small, [_place(_large, deleted: true)]);
    expect(one.deletedAdvice!.text, '1 place was deleted from the map.');
    expect(one.measureAdvice, isNull);
    final two = _check(small + large, [
      _place(_large, deleted: true),
      _place(_large, id: 'South', deleted: true),
      _place(_large, id: 'East'),
    ]);
    expect(two.deletedAdvice!.text, '2 places were deleted from the map.');
    expect(two.measureAdvice, isNull);
  });

  test('S13-1: boxes are counted, a deleted one among them, so only one that '
      'is no longer a box changes the count', () {
    NamedFeature box(int n, {bool deleted = false}) => _place(
      PointGeometry(GeoPoint(30, -98)),
      id: 'Box $n',
      type: MapFeatureType.nestBox,
      deleted: deleted,
    );
    final same = _check(
      3,
      [box(1), box(2), box(3, deleted: true)],
      picks: _boxes,
      unit: PracticeUnit.each,
    );
    expect(same.measureAdvice, isNull);
    expect(same.deletedAdvice, isNotNull);
    final retyped = _check(
      3,
      [
        box(1),
        box(2),
        _place(
          PointGeometry(GeoPoint(30, -98)),
          id: 'Box 3',
          type: MapFeatureType.feeder,
        ),
      ],
      picks: _boxes,
      unit: PracticeUnit.each,
    );
    expect(retyped.measureAdvice!.text, 'The map now counts 2 boxes.');
    expect(retyped.mapAmount, 2);
  });

  test("S13-1: with no place left, or a practice this version can't measure, "
      'there is no advice', () {
    expect(_check(2, const []).measureAdvice, isNull);
    expect(_check(2, const []).deletedAdvice, isNull);
    final unknown = entryMapCheck(
      EntryInfo(
        id: 'e',
        activity: Activity.supplementalFood,
        startDate: june,
        amount: 9,
        unit: PracticeUnit.acres,
      ),
      PickedPlaces([_place(_small)]),
    );
    expect(unknown.measureAdvice, isNull);
  });
}
