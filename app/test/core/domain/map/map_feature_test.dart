import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

final point = PointGeometry(p(30.005, -97.995));
final line = LineGeometry([p(30, -98), p(30.01, -98)]);
final area = AreaGeometry.ring([
  p(30, -98),
  p(30, -97.99),
  p(30.01, -97.99),
  p(30.01, -98),
]);

void main() {
  group('S03-6 AC8: MapFeatureType', () {
    // S04-8 AC1 added Trap and Erosion structure before "Other point":
    // 19 types. S13-2 added Bat house and Raptor pole after Nest box: 21.
    test('S03-6 AC8, S04-8 AC1: the 21 types of section 1\'s table and '
        "design 4.4's new types, with kind, label, default name and "
        'suggested activity', () {
      const point = GeometryKind.point;
      const line = GeometryKind.line;
      const area = GeometryKind.area;
      final expected =
          <MapFeatureType, (GeometryKind, String, String, Activity?)>{
            MapFeatureType.feeder: (
              point,
              'Feeder',
              'Feeder',
              Activity.supplementalFood,
            ),
            MapFeatureType.waterSource: (
              point,
              'Water source',
              'Water source',
              Activity.supplementalWater,
            ),
            MapFeatureType.nestBox: (
              point,
              'Nest box or bird house',
              'Nest box',
              Activity.supplementalShelter,
            ),
            MapFeatureType.batHouse: (
              point,
              'Bat house',
              'Bat house',
              Activity.supplementalShelter,
            ),
            MapFeatureType.raptorPole: (
              point,
              'Raptor pole',
              'Raptor pole',
              Activity.supplementalShelter,
            ),
            MapFeatureType.blindOrStand: (
              point,
              'Blind or stand',
              'Stand',
              Activity.census,
            ),
            MapFeatureType.gameCamera: (
              point,
              'Game camera',
              'Camera',
              Activity.census,
            ),
            MapFeatureType.photoPoint: (
              point,
              'Photo point',
              'Photo point',
              null,
            ),
            MapFeatureType.gate: (point, 'Gate', 'Gate', null),
            MapFeatureType.trap: (
              point,
              'Trap',
              'Trap',
              Activity.predatorControl,
            ),
            MapFeatureType.erosionStructure: (
              point,
              'Erosion structure',
              'Erosion structure',
              Activity.erosionControl,
            ),
            MapFeatureType.otherPoint: (point, 'Other point', 'Point', null),
            MapFeatureType.spotlightRoute: (
              line,
              'Spotlight route',
              'Spotlight route',
              Activity.census,
            ),
            MapFeatureType.fence: (line, 'Fence', 'Fence', null),
            MapFeatureType.road: (line, 'Road', 'Road', null),
            MapFeatureType.otherLine: (line, 'Other line', 'Line', null),
            MapFeatureType.foodPlot: (
              area,
              'Food plot',
              'Food plot',
              Activity.supplementalFood,
            ),
            MapFeatureType.brushTreatment: (
              area,
              'Brush treatment',
              'Brush treatment',
              Activity.habitatControl,
            ),
            MapFeatureType.burnUnit: (
              area,
              'Burn unit',
              'Burn unit',
              Activity.habitatControl,
            ),
            MapFeatureType.pasture: (
              area,
              'Pasture',
              'Pasture',
              Activity.habitatControl,
            ),
            MapFeatureType.otherArea: (area, 'Other area', 'Area', null),
          };
      expect(MapFeatureType.values, hasLength(21));
      expect(MapFeatureType.values, expected.keys.toList());
      for (final type in MapFeatureType.values) {
        expect(
          (type.kind, type.label, type.defaultName, type.suggestedActivity),
          expected[type],
          reason: type.name,
        );
      }
    });

    test('S03-6 AC8: fromName gives the type for a name it knows', () {
      for (final type in MapFeatureType.values) {
        expect(MapFeatureType.fromName(type.name, type.kind), type);
      }
    });

    test('S03-6 AC8: fromName gives the kind\'s "other" type for a name it doesn\'t know (D17)', () {
      expect(
        MapFeatureType.fromName('pond', GeometryKind.point),
        MapFeatureType.otherPoint,
      );
      expect(
        MapFeatureType.fromName('trail', GeometryKind.line),
        MapFeatureType.otherLine,
      );
      expect(
        MapFeatureType.fromName('brushPile', GeometryKind.area),
        MapFeatureType.otherArea,
      );
      expect(
        MapFeatureType.fromName('', GeometryKind.area),
        MapFeatureType.otherArea,
      );
      expect(
        MapFeatureType.fromName('Feeder', GeometryKind.point),
        MapFeatureType.otherPoint,
        reason: 'names are exact',
      );
    });

    test('S03-6 AC8: fromName never gives a type of another kind', () {
      expect(
        MapFeatureType.fromName('feeder', GeometryKind.area),
        MapFeatureType.otherArea,
      );
      expect(
        MapFeatureType.fromName('foodPlot', GeometryKind.line),
        MapFeatureType.otherLine,
      );
    });

    test('S03-6 AC8: a feature\'s kind is its geometry\'s', () {
      MapFeatureInfo feature(MapFeatureType type, Geometry? geometry) =>
          MapFeatureInfo(id: 'f', type: type, name: 'F', geometry: geometry);
      expect(feature(MapFeatureType.feeder, point).kind, GeometryKind.point);
      expect(feature(MapFeatureType.fence, line).kind, GeometryKind.line);
      expect(feature(MapFeatureType.foodPlot, area).kind, GeometryKind.area);
      expect(feature(MapFeatureType.otherArea, area).kind, area.kind);
      // With no readable shape, the type says it.
      expect(feature(MapFeatureType.fence, null).kind, GeometryKind.line);
    });

    test('S03-6 AC8: validateFeature throws when the type\'s kind doesn\'t match the geometry', () {
      expect(
        () => validateFeature(type: MapFeatureType.feeder, geometry: area),
        throwsArgumentError,
      );
      expect(
        () => validateFeature(type: MapFeatureType.fence, geometry: point),
        throwsArgumentError,
      );
      expect(
        () => validateFeature(type: MapFeatureType.pasture, geometry: line),
        throwsArgumentError,
      );
      validateFeature(type: MapFeatureType.feeder, geometry: point);
      validateFeature(type: MapFeatureType.otherLine, geometry: line);
      validateFeature(type: MapFeatureType.pasture, geometry: area);
    });
  });

  group('S03-6 AC9: defaultFeatureName', () {
    test('S03-6 AC9: with no features, a feeder gets "Feeder 1"', () {
      expect(defaultFeatureName(MapFeatureType.feeder, []), 'Feeder 1');
    });

    test('S03-6 AC9: with "Feeder 1" and "feeder 3", it gets "Feeder 4"', () {
      expect(
        defaultFeatureName(MapFeatureType.feeder, ['Feeder 1', 'feeder 3']),
        'Feeder 4',
      );
    });

    test('S03-6 AC9: "Feeder 2b" and "Old feeder 7" don\'t count', () {
      expect(
        defaultFeatureName(MapFeatureType.feeder, [
          'Feeder 1',
          'Feeder 2b',
          'Old feeder 7',
          'Feeder',
          'Feeder -5',
          'Feeder 9.5',
        ]),
        'Feeder 2',
      );
    });

    test('S03-6 AC9: each type counts only its own default name', () {
      expect(
        defaultFeatureName(MapFeatureType.gameCamera, ['Stand 2', 'Feeder 5']),
        'Camera 1',
      );
      expect(
        defaultFeatureName(MapFeatureType.blindOrStand, ['Stand 2']),
        'Stand 3',
      );
      expect(
        defaultFeatureName(MapFeatureType.waterSource, ['water source 6']),
        'Water source 7',
      );
      expect(defaultFeatureName(MapFeatureType.otherLine, []), 'Line 1');
    });

    test('S03-6 AC9: a number too large to hold is skipped, not thrown', () {
      expect(
        defaultFeatureName(MapFeatureType.feeder, [
          'Feeder 99999999999999999999999',
          'Feeder 2',
        ]),
        'Feeder 3',
      );
    });
  });

  group('S03-6 AC10: validateFeatureFields', () {
    MapFeatureFieldErrors check({
      MapFeatureType? type = MapFeatureType.feeder,
      String name = 'Feeder 1',
      Activity? activity = Activity.supplementalFood,
      String? practiceKey,
      String notes = '',
    }) => validateFeatureFields(
      type: type,
      name: name,
      activity: activity,
      practiceKey: practiceKey,
      notes: notes,
    );

    test('S03-6 AC10: a complete feature is valid', () {
      expect(check().isValid, isTrue);
      expect(check(practiceKey: 'supplemental_feeding').isValid, isTrue);
    });

    test('S03-6 AC10: no type gives "Choose a type"', () {
      expect(check(type: null).type, 'Choose a type');
    });

    test('S03-6 AC10: a blank name gives "Enter a name"', () {
      expect(check(name: '').name, 'Enter a name');
      expect(check(name: '   ').name, 'Enter a name');
    });

    test('S03-6 AC10: names of 100 characters are valid and 101 are not, counted as the user sees them', () {
      expect(check(name: 'a' * 100).name, isNull);
      expect(check(name: 'a' * 101).name, 'Use 100 characters or fewer');
      expect(check(name: '🦌' * 100).name, isNull);
      expect(check(name: '🦌' * 101).name, 'Use 100 characters or fewer');
      expect(check(name: 'é' * 100).name, isNull);
      expect(check(name: '  ${'a' * 100}  ').name, isNull);
    });

    test(
      'S03-6 AC10: notes of 2,000 characters are valid and 2,001 are not',
      () {
        expect(check(notes: 'n' * 2000).notes, isNull);
        expect(check(notes: 'n' * 2001).notes, 'Use 2,000 characters or fewer');
        expect(check(notes: '🦌' * 2000).notes, isNull);
      },
    );

    test('S03-6 AC10: a practice with no activity is an error', () {
      expect(
        check(activity: null, practiceKey: 'prescribed_burning').practice,
        'A practice needs an activity. Choose one, or no practice.',
      );
    });

    test('S03-6 AC10: no activity with no practice is valid (O10)', () {
      expect(
        check(
          type: MapFeatureType.gate,
          name: 'Gate 1',
          activity: null,
        ).isValid,
        isTrue,
      );
    });

    test(
      'S03-6 AC10: a practice under another activity is not an error (O18)',
      () {
        expect(
          check(
            activity: Activity.habitatControl,
            practiceKey: 'supplemental_feeding',
          ).isValid,
          isTrue,
        );
      },
    );

    test('S03-6 AC10: all errors are returned together', () {
      expect(
        check(
          type: null,
          name: '',
          activity: null,
          practiceKey: 'x',
          notes: 'n' * 2001,
        ),
        const MapFeatureFieldErrors(
          type: 'Choose a type',
          name: 'Enter a name',
          practice: 'A practice needs an activity. Choose one, or no practice.',
          notes: 'Use 2,000 characters or fewer',
        ),
      );
    });
  });

  group('S03-6 AC10: featurePracticeAdvice (O18)', () {
    Advice? advise({
      String? practiceKey,
      Activity? activity,
      Set<String>? choices,
    }) => featurePracticeAdvice(
      practiceKey: practiceKey,
      activity: activity,
      choices: choices ?? {'brush_management'},
      description: 'Prescribed burning',
      activityLabel: 'Habitat control',
    );

    test('S03-6 AC10: no practice gives no advice', () {
      expect(advise(activity: Activity.habitatControl), isNull);
    });

    test('S03-6 AC10: a practice among the choices gives no advice', () {
      expect(
        advise(
          practiceKey: 'prescribed_burning',
          activity: Activity.habitatControl,
          choices: {'brush_management', 'prescribed_burning'},
        ),
        isNull,
      );
    });

    test('S03-6 AC10: a practice not among the choices gives a caution Recommendation with no link', () {
      final advice = advise(
        practiceKey: 'prescribed_burning',
        activity: Activity.habitatControl,
      );
      expect(
        advice,
        const Advice.recommendation(
          "Prescribed burning isn't in this year's plan under Habitat "
          'control. The feature keeps it until you choose another practice, '
          'or none.',
        ),
      );
      expect(advice!.kind, AdviceKind.recommendation);
      expect(advice.level, AdviceLevel.caution);
      expect(advice.link, isNull);
      expect(advice.referenceId, isNull);
    });

    test('S03-6 AC10: the activity label defaults to the activity\'s own', () {
      expect(
        featurePracticeAdvice(
          practiceKey: 'prescribed_burning',
          activity: Activity.habitatControl,
          choices: const [],
          description: 'Prescribed burning',
        )!.text,
        "Prescribed burning isn't in this year's plan under Habitat control. "
        'The feature keeps it until you choose another practice, or none.',
      );
    });

    test('S03-6 AC10: with no activity, the field check speaks instead', () {
      expect(advise(practiceKey: 'prescribed_burning'), isNull);
    });
  });
}
