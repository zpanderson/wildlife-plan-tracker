// S03-10: what the feature sheet says, and how an entry names its features
// (section 1's "Linked features").
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

LinkedFeature f(String name, {bool deleted = false, String? id}) =>
    LinkedFeature(id: id ?? name, name: name, deleted: deleted);

MapFeatureInfo info(
  String id,
  String name, {
  Geometry? geometry,
  MapFeatureType type = MapFeatureType.feeder,
  Activity? activity,
  String? practiceKey,
}) => MapFeatureInfo(
  id: id,
  type: type,
  name: name,
  geometry: geometry,
  activity: activity,
  practiceKey: practiceKey,
);

PlanVersionInfo version(
  String id,
  int number, {
  required int startYear,
  int? effectiveFrom,
  int? effectiveToYear,
  PlanVersionStatus status = PlanVersionStatus.active,
}) => PlanVersionInfo(
  id: id,
  versionNumber: number,
  status: status,
  startYear: startYear,
  effectiveFrom: DateTime.utc(effectiveFrom ?? startYear),
  effectiveTo: effectiveToYear == null
      ? null
      : DateTime.utc(effectiveToYear, 12, 31),
);

PlannedPracticeInfo practice(
  String key,
  String description, {
  Activity activity = Activity.habitatControl,
  List<int> years = const [],
}) => PlannedPracticeInfo(
  practiceKey: key,
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  years: years,
);

void main() {
  group('S03-10 AC8/AC9: section 1\'s "Linked features"', () {
    test('S03-10 AC8: none gives null, which the form shows as "None"', () {
      expect(linkedFeaturesText(const []), isNull);
    });

    test('S03-10 AC9: one is its name', () {
      expect(linkedFeaturesText([f('Feeder 4')]), 'Feeder 4');
    });

    test('S03-10 AC9: two are joined with "and"', () {
      expect(
        linkedFeaturesText([f('Feeder 2'), f('Feeder 1')]),
        'Feeder 1 and Feeder 2',
      );
    });

    test('S03-10 AC9: three or more give the first two and "and N more"', () {
      expect(
        linkedFeaturesText([
          for (final n in [6, 3, 1, 5, 2, 4]) f('Feeder $n'),
        ]),
        'Feeder 1, Feeder 2 and 4 more',
      );
      expect(
        linkedFeaturesText([f('Feeder 1'), f('Feeder 2'), f('Feeder 3')]),
        'Feeder 1, Feeder 2 and 1 more',
      );
    });

    test('S03-10 AC9: sorted by name ignoring case', () {
      expect(
        linkedFeaturesText([f('feeder b'), f('Feeder A'), f('blind')]),
        'blind, Feeder A and 1 more',
      );
      expect(
        sortLinkedFeatures([f('b', id: '2'), f('B', id: '1'), f('a')])
            .map((x) => x.id),
        ['a', '1', '2'],
      );
    });

    test('S03-10 AC9: a deleted one adds " (deleted)"', () {
      expect(
        linkedFeaturesText([f('Feeder 4', deleted: true)]),
        'Feeder 4 (deleted)',
      );
      expect(
        linkedFeaturesText([f('Feeder 2', deleted: true), f('Feeder 1')]),
        'Feeder 1 and Feeder 2 (deleted)',
      );
    });
  });

  group('S03-10 AC1: the sheet\'s lines', () {
    test('S03-10 AC1: "<type label> · <activity label>", or "No activity" '
        '(O10)', () {
      expect(
        featureKindLine(MapFeatureType.feeder, Activity.supplementalFood),
        'Feeder · Supplemental food',
      );
      expect(featureKindLine(MapFeatureType.gate, null), 'Gate · No activity');
    });

    test('S03-10 AC1: an area shows its acreage', () {
      final area = AreaGeometry([
        AreaPart([
          p(30.00, -98.00),
          p(30.00, -97.99),
          p(30.01, -97.99),
          p(30.01, -98.00),
        ]),
      ]);
      final measure = featureMeasure(info('a', 'Plot', geometry: area));
      expect(measure.text, '264.3 acres');
      expect(measure.problem, isNull);
      expect(measure.advice, isNull);
    });

    test('S03-10 AC1: an area that fails areaProblem says "Can\'t be '
        'measured", with the message as advice (O12, M11)', () {
      final bowTie = geometryFromGeoJson(
        '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30.01],'
        '[-98,30.01],[-97.99,30],[-98,30]]]}',
      );
      final measure = featureMeasure(info('a', 'Plot', geometry: bowTie));
      expect(measure.text, "Can't be measured");
      expect(
        measure.problem,
        "The area's edges cross. Move a point so they don't.",
      );
      expect(measure.advice!.kind, AdviceKind.recommendation);
      expect(measure.advice!.level, AdviceLevel.caution);
      expect(measure.advice!.text, measure.problem);
    });

    test('S03-10 AC1: a line shows its length', () {
      final line = LineGeometry([
        p(30.00, -98.00),
        p(30.02, -98.00),
        p(30.02, -97.97),
      ]);
      expect(
        featureMeasure(info('l', 'Route', geometry: line)).text,
        '3.18 miles',
      );
    });

    test('S03-10 AC1: a point shows its coordinates', () {
      expect(
        featureMeasure(
          info(
            'p',
            'Feeder',
            geometry: PointGeometry(p(30.751024, -98.675413)),
          ),
        ).text,
        '30.75102, -98.67541',
      );
    });

    test('S03-10 AC1: a shape this version can\'t read says so (D16)', () {
      final measure = featureMeasure(info('x', 'From elsewhere'));
      expect(measure.text, "Shape can't be shown in this version");
      expect(measure.advice, isNull);
    });
  });

  group('S03-10 AC1/AC3: the practice line', () {
    final today = DateTime.utc(2026, 11, 28);

    test('S03-10 AC1: no practice gives null ("No practice")', () {
      expect(
        featurePracticeLine(
          practiceKey: null,
          plans: PropertyPlans(
            versions: const [],
            practicesByVersion: const {},
          ),
          today: today,
        ),
        isNull,
      );
      expect(noPracticeText, 'No practice');
    });

    test('S03-10 AC1: a practice of the current plan is its description', () {
      final plans = PropertyPlans(
        versions: [version('v1', 1, startYear: 2026)],
        practicesByVersion: {
          'v1': [practice('k1', 'Prescribed burning')],
        },
      );
      final line = featurePracticeLine(
        practiceKey: 'k1',
        plans: plans,
        today: today,
      )!;
      expect(line.description, 'Prescribed burning');
      expect(line.inCurrentPlan, isTrue);
    });

    test('S03-10 AC3: a practice v2 dropped is named from the latest version '
        'that has it, not in the current plan', () {
      final plans = PropertyPlans(
        versions: [
          version(
            'v1',
            1,
            startYear: 2024,
            effectiveToYear: 2025,
            status: PlanVersionStatus.superseded,
          ),
          version('v2', 2, startYear: 2024, effectiveFrom: 2026),
        ],
        practicesByVersion: {
          'v1': [
            practice('k1', 'Prescribed burning'),
            practice('k2', 'Brush sculpting'),
          ],
          'v2': [practice('k2', 'Brush sculpting')],
        },
      );
      final line = featurePracticeLine(
        practiceKey: 'k1',
        plans: plans,
        today: today,
      )!;
      expect(line.description, 'Prescribed burning');
      expect(line.inCurrentPlan, isFalse);
      expect(notInCurrentPlanText, 'Not in the current plan');
    });

    test('S03-10 AC3: a practice limited to other years is not in the '
        'current plan; one no version has gets a placeholder', () {
      final plans = PropertyPlans(
        versions: [version('v1', 1, startYear: 2025)],
        practicesByVersion: {
          'v1': [
            practice('k1', 'Prescribed burning', years: [2025]),
          ],
        },
      );
      expect(
        featurePracticeLine(
          practiceKey: 'k1',
          plans: plans,
          today: today,
        )!.inCurrentPlan,
        isFalse,
      );
      final unknown = featurePracticeLine(
        practiceKey: 'nowhere',
        plans: plans,
        today: today,
      )!;
      expect(unknown.description, unknownFeaturePracticeTitle);
      expect(unknown.inCurrentPlan, isFalse);
    });
  });

  group('S03-10 AC7: "Log work here"', () {
    final today = DateTime.utc(2026, 11, 28);
    final plans = PropertyPlans(
      versions: [version('v1', 1, startYear: 2025)],
      practicesByVersion: {
        'v1': [
          practice('k1', 'Feeders', activity: Activity.supplementalFood),
          practice('k2', 'Old burn', years: [2025]),
        ],
      },
    );

    test('S03-10 AC7: a practice in the plan for today\'s year opens its '
        'form', () {
      expect(
        logWorkPracticeKey(practiceKey: 'k1', plans: plans, today: today),
        'k1',
      );
    });

    test('S03-10 AC7: otherwise "Pick a practice" (null)', () {
      expect(
        logWorkPracticeKey(practiceKey: null, plans: plans, today: today),
        isNull,
      );
      expect(
        logWorkPracticeKey(practiceKey: 'k2', plans: plans, today: today),
        isNull,
      );
      expect(
        logWorkPracticeKey(practiceKey: 'gone', plans: plans, today: today),
        isNull,
      );
    });
  });

  group('S03-10 AC8: the picker\'s groups', () {
    test('S03-10 AC8: the entry\'s activity first, then the rest with no '
        'activity included, then deleted ones, each sorted by name ignoring '
        'case', () {
      final groups = pickerGroups(
        activity: Activity.supplementalFood,
        live: [
          info('1', 'feeder 2', activity: Activity.supplementalFood),
          info('2', 'Gate', type: MapFeatureType.gate),
          info('3', 'Feeder 1', activity: Activity.supplementalFood),
          info('4', 'Camera', activity: Activity.census),
        ],
        deletedLinked: [
          info('5', 'Feeder 9', activity: Activity.supplementalFood),
          info('6', 'Brush', activity: Activity.habitatControl),
        ],
      );
      expect(groups.under.map((x) => x.name), ['Feeder 1', 'feeder 2']);
      expect(groups.other.map((x) => x.name), ['Camera', 'Gate']);
      expect(groups.deleted.map((x) => x.name), ['Brush', 'Feeder 9']);
    });
  });

  group('S03-10 AC5/AC6: the dialogs', () {
    test('S03-10 AC6: "Delete Feeder 4?" and what is kept', () {
      expect(deleteFeatureTitle('Feeder 4'), 'Delete Feeder 4?');
      expect(deleteFeatureMessage(0), 'It will be removed from the map.');
      expect(
        deleteFeatureMessage(3),
        'It will be removed from the map. Its 3 log entries are kept.',
      );
      expect(
        deleteFeatureMessage(1),
        'It will be removed from the map. Its 1 log entry is kept.',
      );
    });

    test('S03-10 AC5: "Move Feeder 4 here?"', () {
      expect(moveFeatureTitle('Feeder 4'), 'Move Feeder 4 here?');
    });
  });
}
