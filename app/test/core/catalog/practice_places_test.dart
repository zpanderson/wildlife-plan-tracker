// S12-1 (A1; D89): what each catalog practice picks on the map, against
// the design's table (docs/design/map-work.md 3), and `placesFor`, which
// says it for a practice as the plan counts it.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

/// The groups of section 3's table: a group's practices, what they pick and
/// what the map gives. Written out here, so the test and the file can't
/// change together by mistake. Nest boxes' two new types come in Sprint 13.
const _groups = [
  (
    keys: ['food_plots_warm_season', 'food_plots_cool_season'],
    picked: 'Food plot',
    gives: 'Acres',
  ),
  (keys: ['prescribed_burning'], picked: 'Burn unit', gives: 'Acres'),
  (keys: ['brush_management'], picked: 'Brush treatment', gives: 'Acres'),
  (
    keys: [
      'grazing_management',
      'tame_pasture_old_fields_cropland',
      'forage_grazing_burning_reseeding',
      'tame_grass_transition',
      'hay_meadow_pasture_cover',
    ],
    picked: 'Pasture, then any area',
    gives: 'Acres',
  ),
  (
    keys: [
      'range_reseeding',
      'forest_management',
      'riparian_wetland_management',
      'species_of_concern_habitat',
      'exotic_invasive_control',
      'wildlife_restoration',
      'gully_shaping',
      'bank_revegetation',
      'critical_area_planting',
      'fire_ant_control',
      'marsh_wetland_development',
      'half_cutting',
      'woody_cover_planting',
    ],
    picked: 'Any area',
    gives: 'Acres',
  ),
  (
    keys: ['fence_line_management', 'fence_modification'],
    picked: 'Fence',
    gives: 'Miles',
  ),
  (
    keys: ['nest_boxes'],
    picked: 'Nest box, bat house, raptor pole',
    gives: 'A count',
  ),
  (keys: ['feeders_and_minerals'], picked: 'Feeder', gives: 'A count'),
  (
    keys: [
      'troughs_and_drinkers',
      'well_windmill_overflow',
      'spring_development',
      'pond_tank_improvements',
    ],
    picked: 'Water source',
    gives: 'A count',
  ),
  (
    keys: ['pond_construction', 'dike_levee_management', 'water_diversion'],
    picked: 'Erosion structure',
    gives: 'A count',
  ),
  (
    keys: ['brush_piles_slash', 'snags'],
    picked: 'Other point',
    gives: 'A count',
  ),
  (keys: ['water_source_checks'], picked: 'Water source', gives: 'Nothing'),
  (
    keys: [
      'predator_management',
      'predator_control_pre_fawning',
      'feral_hog_control',
      'cowbird_control',
      'grackle_starling_sparrow_control',
    ],
    picked: 'Trap',
    gives: 'Nothing',
  ),
  (keys: ['spotlight_counts'], picked: 'Spotlight route', gives: 'Miles'),
  (
    keys: [
      'stand_counts',
      'incidental_observations',
      'daylight_herd_composition',
    ],
    picked: 'Blind or stand',
    gives: 'Nothing',
  ),
  (keys: ['camera_survey'], picked: 'Game camera', gives: 'Nothing'),
  // S17-4: a round is one check, however many boxes.
  (keys: ['nest_box_checks'], picked: 'Nest box, bat house', gives: 'Nothing'),
  (
    keys: [
      'aerial_counts',
      'track_scent_stations',
      'harvest_records',
      'browse_surveys',
      'nongame_species_surveys',
    ],
    picked: 'No type of their own',
    gives: 'Nothing',
  ),
];

Set<MapFeatureType> _all(GeometryKind kind) => {
  for (final type in MapFeatureType.values)
    if (type.kind == kind) type,
};

/// The types the design's "Picked from" [text] names; null for none.
Set<MapFeatureType>? _typesOf(String text) => switch (text) {
  'Food plot' => {MapFeatureType.foodPlot},
  'Burn unit' => {MapFeatureType.burnUnit},
  'Brush treatment' => {MapFeatureType.brushTreatment},
  'Pasture, then any area' || 'Any area' => _all(GeometryKind.area),
  'Other point' => {MapFeatureType.otherPoint},
  'Fence' => {MapFeatureType.fence},
  'Nest box, bat house, raptor pole' => {
    MapFeatureType.nestBox,
    MapFeatureType.batHouse,
    MapFeatureType.raptorPole,
  },
  'Nest box, bat house' => {MapFeatureType.nestBox, MapFeatureType.batHouse},
  'Feeder' => {MapFeatureType.feeder},
  'Water source' => {MapFeatureType.waterSource},
  'Erosion structure' => {MapFeatureType.erosionStructure},
  'Trap' => {MapFeatureType.trap},
  'Spotlight route' => {MapFeatureType.spotlightRoute},
  'Blind or stand' => {MapFeatureType.blindOrStand},
  'Game camera' => {MapFeatureType.gameCamera},
  'No type of their own' => null,
  _ => fail('"$text" is not known here'),
};

PlaceMeasure? _measureOf(String text) => switch (text) {
  'Acres' => PlaceMeasure.acres,
  'Miles' => PlaceMeasure.miles,
  'A count' => PlaceMeasure.count,
  'Nothing' => null,
  _ => fail('"$text" is not known here'),
};

/// The one practice of a catalog whose `places` is [places].
PracticePlaces? _read(Object? places) => parseCatalog(
  jsonEncode({
    'format': 1,
    'version': 1,
    'updated': '2026-12-23',
    'source': 'Test catalog',
    'practices': [
      {
        'key': 'nest_boxes',
        'activity': 'supplementalShelter',
        'name': 'Nest boxes',
        'defaultUnit': 'each',
        'places': ?places,
        'defaultWindow': {'startMonth': 1, 'endMonth': 2},
        'defaultFrequency': {'kind': 'once'},
      },
    ],
  }),
).practices.single.places;

void main() {
  final catalog = parseCatalog(
    File('assets/catalog/practices.json').readAsStringSync(),
  );

  group("S12-1: the bundled file, against the design's groups", () {
    test('S12-1: the groups name each of the 52 practices once', () {
      final keys = [for (final group in _groups) ...group.keys];
      expect(keys, hasLength(52));
      expect(keys.toSet(), {for (final p in catalog.practices) p.key});
    });

    test('S12-1: each practice picks the types and has the measure of its '
        'group', () {
      for (final (:keys, :picked, :gives) in _groups) {
        final types = _typesOf(picked);
        for (final key in keys) {
          final places = catalog.byKey(key)!.places;
          expect(places?.types.toSet(), types, reason: key);
          expect(places?.measure, _measureOf(gives), reason: key);
        }
      }
    });

    test('S12-1: "any area" lists pastures first where the group says so, '
        "then the areas of the practice's activity, then the rest", () {
      for (final practice in catalog.practices) {
        final types = practice.places?.types ?? const [];
        if (types.length < 2 || types.first.kind != GeometryKind.area) continue;
        final pastureFirst = _groups.any(
          (g) =>
              g.keys.contains(practice.key) &&
              g.picked == 'Pasture, then any area',
        );
        if (pastureFirst) expect(types.first, MapFeatureType.pasture);
        final own = [
          for (final type in types.skip(pastureFirst ? 1 : 0))
            type.suggestedActivity == practice.activity,
        ];
        expect(
          own.skipWhile((isOwn) => isOwn),
          everyElement(isFalse),
          reason: practice.key,
        );
      }
      expect(
        catalog.byKey('gully_shaping')!.places!.types.first,
        MapFeatureType.otherArea,
      );
    });

    test('S12-1: a measure is one the picked types can give', () {
      for (final practice in catalog.practices) {
        final places = practice.places;
        if (places == null) continue;
        final kind = switch (places.measure) {
          PlaceMeasure.count => GeometryKind.point,
          PlaceMeasure.acres => GeometryKind.area,
          PlaceMeasure.miles => GeometryKind.line,
          null => places.types.first.kind,
        };
        expect(
          places.types.map((t) => t.kind),
          everyElement(kind),
          reason: practice.key,
        );
      }
    });
  });

  group('S12-1: reading `places`', () {
    test('S12-1: the types keep their order and the measure is optional', () {
      final places = _read({
        'types': ['waterSource', 'nestBox', 'waterSource'],
        'measure': 'count',
      })!;
      expect(places.types, [
        MapFeatureType.waterSource,
        MapFeatureType.nestBox,
      ]);
      expect(places.measure, PlaceMeasure.count);
      expect(
        _read({
          'types': ['trap'],
        })!.measure,
        isNull,
      );
    });

    test('S12-1 (D16): an unknown type, measure or property is left out', () {
      final places = _read({
        'types': ['windmill', 'nestBox', 3],
        'measure': 'gallons',
        'later': true,
      })!;
      expect(places.types, [MapFeatureType.nestBox]);
      expect(places.measure, isNull);
    });

    test('S12-1: absent, with no type this build knows, or of another shape, '
        'it reads as none and the file still loads', () {
      for (final bad in <Object?>[
        null,
        'nestBox',
        ['nestBox'],
        <String, Object?>{},
        <String, Object?>{'measure': 'count'},
        <String, Object?>{'types': 'nestBox'},
        <String, Object?>{'types': <Object?>[]},
        <String, Object?>{
          'types': ['windmill'],
        },
      ]) {
        expect(_read(bad), isNull, reason: '$bad');
      }
    });
  });

  group('S12-1: placesFor', () {
    PracticePlaces? of(String key, PracticeUnit? unit) =>
        placesFor(catalog.byKey(key), unit);

    test('S12-1: the map measures when the plan counts in its unit', () {
      expect(of('nest_boxes', PracticeUnit.each)!.measure, PlaceMeasure.count);
      expect(
        of('food_plots_warm_season', PracticeUnit.acres)!.measure,
        PlaceMeasure.acres,
      );
      expect(
        of('fence_modification', PracticeUnit.miles)!.measure,
        PlaceMeasure.miles,
      );
      expect(
        of('spotlight_counts', PracticeUnit.miles)!.measure,
        PlaceMeasure.miles,
      );
    });

    test('S12-1: in another unit, or none, the places only say where', () {
      for (final (key, unit) in [
        ('nest_boxes', PracticeUnit.acres),
        ('nest_boxes', null),
        ('food_plots_warm_season', PracticeUnit.each),
        ('spotlight_counts', PracticeUnit.each),
      ]) {
        final places = of(key, unit)!;
        expect(places.measure, isNull, reason: '$key in $unit');
        expect(places.types, catalog.byKey(key)!.places!.types);
      }
    });

    test('S12-1: visits and animals are never measured, and a practice with '
        'nothing on the map picks nothing', () {
      for (final unit in PracticeUnit.values) {
        expect(of('water_source_checks', unit)!.measure, isNull);
        expect(of('feral_hog_control', unit)!.measure, isNull);
        expect(of('aerial_counts', unit), isNull);
      }
    });

    test("S12-1: a practice in the plan's own words picks areas for acres, "
        'lines for miles and nothing otherwise', () {
      final acres = placesFor(null, PracticeUnit.acres)!;
      expect(acres.types.toSet(), _all(GeometryKind.area));
      expect(acres.types.first, MapFeatureType.otherArea);
      expect(acres.measure, PlaceMeasure.acres);
      final miles = placesFor(null, PracticeUnit.miles)!;
      expect(miles.types.toSet(), _all(GeometryKind.line));
      expect(miles.measure, PlaceMeasure.miles);
      for (final unit in [
        PracticeUnit.each,
        PracticeUnit.head,
        PracticeUnit.gallons,
        PracticeUnit.hours,
        null,
      ]) {
        expect(placesFor(null, unit), isNull, reason: '$unit');
      }
    });
  });
}
