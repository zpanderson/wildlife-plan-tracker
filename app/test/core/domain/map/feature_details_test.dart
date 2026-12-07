// S03-10: what the feature sheet says, and how an entry names its features
// (section 1's "Linked features").
// S05-7: the picker's groups and the advice by the entry's date, and how a
// deleted feature or one with no rows reads (AC2, AC3, AC6).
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
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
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
        // Every feature here is one place from the beginning (S05-7 AC2).
        date: DateTime.utc(2026, 3, 14),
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
      expect(groups.notThere, isEmpty);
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

  group('S05-7: an entry reads its features on its date', () {
    final here = PointGeometry(p(30.75, -98.67));
    final there = PointGeometry(p(30.76, -98.66));

    Placement row(String id, {String? from, Geometry? shape}) => Placement(
      id: id,
      effectiveFrom: from == null ? null : DateTime.parse('${from}T00:00:00Z'),
      geometry: shape,
    );

    /// A feeder with [rows] as its live placements; `geometry` is today's
    /// shape (or where it last stood), as the repository derives it.
    MapFeatureInfo feeder(
      String id,
      String name,
      List<Placement> rows, {
      Activity? activity = Activity.supplementalFood,
      Geometry? geometry,
    }) => MapFeatureInfo(
      id: id,
      type: MapFeatureType.feeder,
      name: name,
      geometry: geometry ?? here,
      activity: activity,
      placements: rows,
    );

    // Feeder 1 moved on Jun 14, 2024; Feeder 2 taken down on Mar 1, 2024;
    // Feeder 3 put in on May 1, 2025; Gate always there, no activity.
    final feeder1 = feeder('f1', 'Feeder 1', [
      row('a', shape: here),
      row('b', from: '2024-06-14', shape: there),
    ], geometry: there);
    final f2 = feeder('f2', 'Feeder 2', [
      row('c', shape: here),
      row('d', from: '2024-03-01'),
    ]);
    final f3 = feeder('f3', 'feeder 3', [
      row('e', from: '2025-05-01', shape: here),
    ]);
    final gate = feeder('g', 'Gate', [row('h', shape: here)], activity: null);

    test('S05-7 AC2: the features there on the date come first, by '
        'activity, and the others under "Not there on that date", sorted by '
        'name; deleted ones stay under "Deleted"', () {
      final live = [f3, gate, f2, feeder1];
      final groups = pickerGroups(
        activity: Activity.supplementalFood,
        date: DateTime.utc(2023, 7, 1),
        live: live,
        deletedLinked: [f3],
      );
      expect(groups.under.map((x) => x.name), ['Feeder 1', 'Feeder 2']);
      expect(groups.other.map((x) => x.name), ['Gate']);
      expect(groups.notThere.map((x) => x.name), ['feeder 3']);
      expect(groups.deleted.map((x) => x.name), ['feeder 3']);
    });

    test('S05-7 AC2: another date regroups them: the day of a move, the day '
        'it was taken down and the day it was put in', () {
      List<String> notThere(DateTime date) => [
        for (final f in pickerGroups(
          activity: Activity.supplementalFood,
          date: date,
          live: [feeder1, f2, f3, gate],
        ).notThere)
          f.name,
      ];
      expect(notThere(DateTime.utc(2024, 2, 29)), ['feeder 3']);
      expect(notThere(DateTime.utc(2024, 3, 1)), ['Feeder 2', 'feeder 3']);
      expect(notThere(DateTime.utc(2025, 4, 30)), ['Feeder 2', 'feeder 3']);
      expect(notThere(DateTime.utc(2025, 5, 1)), ['Feeder 2']);
      // Every one is listed once, in one group.
      final groups = pickerGroups(
        activity: Activity.supplementalFood,
        date: DateTime.utc(2025, 5, 1),
        live: [feeder1, f2, f3, gate],
      );
      expect(
        [
          ...groups.under,
          ...groups.other,
          ...groups.notThere,
        ].map((x) => x.id).toSet(),
        {'f1', 'f2', 'f3', 'g'},
      );
      expect(groups.under.map((x) => x.name), ['Feeder 1', 'feeder 3']);
    });

    test('S05-7 AC3: "Feeder 2 wasn\'t on the map on Mar 3, 2025. The entry '
        'keeps it." for each feature not there, by name; a note that never '
        'blocks', () {
      final advice = entryFeaturesAdvice([
        (info: f3, deleted: false),
        (info: f2, deleted: false),
        (info: feeder1, deleted: false),
      ], date: DateTime.utc(2025, 3, 3));
      expect(advice.map((a) => a.text), [
        "Feeder 2 wasn't on the map on Mar 3, 2025. The entry keeps it.",
        "feeder 3 wasn't on the map on Mar 3, 2025. The entry keeps it.",
      ]);
      expect(advice.every((a) => a.kind == AdviceKind.note), isTrue);
      expect(
        entryFeaturesAdvice([
          (info: f2, deleted: false),
        ], date: DateTime.utc(2024, 2, 29)),
        isEmpty,
      );
      expect(
        entryFeaturesAdvice([
          (info: f3, deleted: false),
        ], date: DateTime.utc(2025, 5, 1)),
        isEmpty,
      );
    });

    test('S05-7 AC6: a deleted feature reads as one place from the '
        'beginning holding its stored shape, whatever rows it has: there '
        'on every date, with no advice', () {
      // Put in on May 1, 2025 and taken down later, then deleted; its
      // rows are handed out as they were.
      final deleted = feeder('f9', 'Feeder 4', [
        row('x', from: '2025-05-01', shape: there),
        row('y', from: '2026-01-01'),
      ], geometry: there);
      final history = linkedFeatureHistory(deleted, deleted: true);
      expect(history.rows.single.isFromTheBeginning, isTrue);
      expect(history.rows.single.geometry, there);
      for (final date in [
        DateTime.utc(2021, 3, 3),
        DateTime.utc(2025, 6, 1),
        DateTime.utc(2026, 3, 3),
      ]) {
        expect(history.onDate(date)?.shape, there);
        expect(
          entryFeaturesAdvice([(info: deleted, deleted: true)], date: date),
          isEmpty,
        );
      }
      // Live, the same rows read as they are.
      expect(
        entryFeaturesAdvice([
          (info: deleted, deleted: false),
        ], date: DateTime.utc(2021, 3, 3)).single.text,
        "Feeder 4 wasn't on the map on Mar 3, 2021. The entry keeps it.",
      );
    });

    test('S05-7 AC6: a live feature with no placement rows reads as one place '
        'from the beginning holding its stored shape: never under "Not '
        'there on that date", and no advice', () {
      final bare = feeder('f8', 'Feeder 8', const [], geometry: there);
      final history = linkedFeatureHistory(bare, deleted: false);
      expect(history.rows.single.isFromTheBeginning, isTrue);
      expect(history.rows.single.geometry, there);
      for (final date in [DateTime.utc(1990), DateTime.utc(2026, 11, 28)]) {
        expect(
          pickerGroups(
            activity: Activity.supplementalFood,
            date: date,
            live: [bare],
          ).under.single.id,
          'f8',
        );
        expect(
          entryFeaturesAdvice([(info: bare, deleted: false)], date: date),
          isEmpty,
        );
      }
    });

    test('S05-7 AC6: a feature with nothing stored at all (no rows and no '
        'shape) says nothing about the date: listed as there, no advice', () {
      final empty = MapFeatureInfo(
        id: 'e',
        type: MapFeatureType.feeder,
        name: 'Feeder 0',
        geometry: null,
        placements: const [],
      );
      expect(linkedFeatureHistory(empty, deleted: false).isEmpty, isTrue);
      expect(
        pickerGroups(
          activity: Activity.supplementalFood,
          date: DateTime.utc(2024),
          live: [empty],
        ).notThere,
        isEmpty,
      );
      expect(
        entryFeaturesAdvice([
          (info: empty, deleted: false),
        ], date: DateTime.utc(2024)),
        isEmpty,
      );
    });

    test('S05-7 AC6: a feature whose stored shape this version can\'t read '
        '(D16) is still there', () {
      const odd = MapFeatureInfo(
        id: 'u',
        type: MapFeatureType.feeder,
        name: 'Feeder 7',
        geometry: null,
        unreadableReason: 'A newer shape',
        placements: [],
      );
      for (final deleted in [false, true]) {
        expect(
          entryFeaturesAdvice([
            (info: odd, deleted: deleted),
          ], date: DateTime.utc(2021, 3, 3)),
          isEmpty,
        );
      }
      final groups = pickerGroups(
        activity: Activity.supplementalFood,
        date: DateTime.utc(2021, 3, 3),
        live: [odd],
      );
      // No activity: under "Other features".
      expect(groups.other.single.id, 'u');
      expect(groups.notThere, isEmpty);
    });
  });

  group('QA S05-7 (round 7): the groups and the advice at the edges', () {
    final here = PointGeometry(p(30.75, -98.67));
    final there = PointGeometry(p(30.76, -98.66));

    Placement row(String id, {String? from, Geometry? shape}) => Placement(
      id: id,
      effectiveFrom: from == null ? null : DateTime.parse('${from}T00:00:00Z'),
      geometry: shape,
    );

    MapFeatureInfo feeder(String id, String name, List<Placement> rows) =>
        MapFeatureInfo(
          id: id,
          type: MapFeatureType.feeder,
          name: name,
          geometry: here,
          activity: Activity.supplementalFood,
          placements: rows,
        );

    // Put in on Jan 1, 2025 and taken down on Jan 1, 2026: the year's
    // ends.
    final yearOnly = feeder('y', 'Feeder Y', [
      row('y1', from: '2025-01-01', shape: here),
      row('y2', from: '2026-01-01'),
    ]);
    // Moved on Mar 1, 2024 (the day after a leap day).
    final moved = feeder('m', 'Feeder M', [
      row('m1', shape: here),
      row('m2', from: '2024-03-01', shape: there),
    ]);

    List<String> notThere(DateTime date, List<MapFeatureInfo> live) => [
      for (final f in pickerGroups(
        activity: Activity.supplementalFood,
        date: date,
        live: live,
      ).notThere)
        f.id,
    ];

    test('QA S05-7 AC2, AC3 (round 7): the year\'s ends: Dec 31 before a '
        'Jan 1 put-in is "not there" with the advice, Jan 1 is there; Dec 31 '
        'before a Jan 1 removal is there, Jan 1 isn\'t', () {
      for (final (date, expected) in [
        (DateTime.utc(2024, 12, 31), ['y']),
        (DateTime.utc(2025), <String>[]),
        (DateTime.utc(2025, 12, 31), <String>[]),
        (DateTime.utc(2026), ['y']),
      ]) {
        expect(notThere(date, [yearOnly]), expected, reason: '$date');
        final advice = entryFeaturesAdvice([
          (info: yearOnly, deleted: false),
        ], date: date);
        expect(advice.length, expected.length, reason: '$date');
      }
      expect(
        entryFeaturesAdvice([
          (info: yearOnly, deleted: false),
        ], date: DateTime.utc(2024, 12, 31)).single.text,
        "Feeder Y wasn't on the map on Dec 31, 2024. The entry keeps it.",
      );
    });

    test('QA S05-7 AC2, AC3 (round 7): a local date, as the form\'s date '
        'picker gives it, is read by its own fields at midnight and at 23:59 '
        '(D2), in any time zone', () {
      for (final date in [
        DateTime(2024, 12, 31),
        DateTime(2024, 12, 31, 23, 59),
      ]) {
        expect(notThere(date, [yearOnly]), ['y'], reason: '$date');
      }
      for (final date in [DateTime(2025), DateTime(2025, 1, 1, 23, 59)]) {
        expect(notThere(date, [yearOnly]), isEmpty, reason: '$date');
        expect(
          entryFeaturesAdvice([(info: yearOnly, deleted: false)], date: date),
          isEmpty,
          reason: '$date',
        );
      }
    });

    test('QA S05-7 AC2 (round 7): a move is never "not there": on a leap '
        'day, the day of the move and either side, the feature is listed '
        'as there, with no advice', () {
      for (final date in [
        DateTime.utc(2024, 2, 28),
        DateTime.utc(2024, 2, 29),
        DateTime.utc(2024, 3, 1),
        DateTime.utc(2024, 3, 2),
      ]) {
        final groups = pickerGroups(
          activity: Activity.supplementalFood,
          date: date,
          live: [moved],
        );
        expect(groups.under.single.id, 'm', reason: '$date');
        expect(groups.notThere, isEmpty, reason: '$date');
        expect(
          entryFeaturesAdvice([(info: moved, deleted: false)], date: date),
          isEmpty,
          reason: '$date',
        );
      }
    });

    test('QA S05-7 AC2, AC3 (round 7): "Not there on that date" and the '
        'advice share one order, by name ignoring case, and a very long name '
        'is kept whole in the advice', () {
      final long = 'Feeder ${'very long name ' * 12}end';
      final named = [
        feeder('b', 'b feeder', [row('b1', from: '2025-05-01', shape: here)]),
        feeder('a', 'A feeder', [row('a1', from: '2025-05-01', shape: here)]),
        feeder('l', long, [row('l1', from: '2025-05-01', shape: here)]),
        feeder('c', 'C feeder', [row('c1', from: '2025-05-01', shape: here)]),
      ];
      final date = DateTime.utc(2025, 4, 30);
      final ids = notThere(date, named);
      expect(ids, ['a', 'b', 'c', 'l']);
      final advice = entryFeaturesAdvice([
        for (final f in named) (info: f, deleted: false),
      ], date: date);
      expect(advice.map((a) => a.text), [
        for (final name in ['A feeder', 'b feeder', 'C feeder', long])
          "$name wasn't on the map on Apr 30, 2025. The entry keeps it.",
      ]);
      // A note: advice, never a block (O18, NFR-15).
      expect(advice.map((a) => a.kind).toSet(), {AdviceKind.note});
    });
  });

  group('S05-5: the texts of "Remove" and "It\'s back"', () {
    final today = DateTime.utc(2026, 12, 5);

    test('S05-5 AC1: "Remove", "Remove Feeder 4?" and its answers\' lines, '
        'as "Texts and labels" gives them', () {
      expect(RemoveTexts.remove, 'Remove');
      expect(RemoveTexts.title('Feeder 4'), 'Remove Feeder 4?');
      expect(RemoveTexts.noLongerThere, 'No longer there');
      expect(
        RemoveTexts.noLongerThereLine(today, today: today),
        "From today. It stays on earlier years' maps with its entries and "
        'photos.',
      );
      // After "Change date", "today" reads as the date chosen.
      expect(
        RemoveTexts.noLongerThereLine(DateTime.utc(2026, 11, 20), today: today),
        "From Nov 20, 2026. It stays on earlier years' maps with its entries "
        'and photos.',
      );
      // A local midnight today is today (D2).
      expect(
        RemoveTexts.noLongerThereLine(DateTime(2026, 12, 5), today: today),
        startsWith('From today.'),
      );
      expect(RemoveTexts.delete, 'Delete');
      expect(
        RemoveTexts.deleteLine,
        'It was a mistake. It goes from every year.',
      );
      // "Delete" then opens today's dialog, unchanged (AC3).
      expect(deleteFeatureTitle('Feeder 4'), 'Delete Feeder 4?');
      expect(deleteFeatureMessage(0), 'It will be removed from the map.');
    });

    test('S05-5 AC5: "It\'s back" and its box', () {
      expect(RemoveTexts.itsBack, "It's back");
      expect(
        RemoveTexts.backTitle('Feeder 4'),
        'Put Feeder 4 back on the map?',
      );
      expect(
        RemoveTexts.backLine(today, today: today),
        "From today. Earlier dates don't change.",
      );
      expect(
        RemoveTexts.backLine(DateTime.utc(2026, 9, 1), today: today),
        "From Sep 1, 2026. Earlier dates don't change.",
      );
      expect(RemoveTexts.putItBack, 'Put it back');
    });

    test('S05-14 AC1: a past year\'s answers and lines, as "Texts and '
        'labels" gives them, with the date chosen', () {
      expect(RemoveTexts.notThereYet, "It wasn't there yet");
      expect(
        RemoveTexts.notThereYetLine(DateTime.utc(2024)),
        'It was put in on Jan 1, 2024.',
      );
      expect(
        RemoveTexts.takenDownLine(DateTime.utc(2023)),
        'It was taken down on Jan 1, 2023.',
      );
      // A local midnight is that day (D2).
      expect(
        RemoveTexts.takenDownLine(DateTime(2023, 6, 2)),
        'It was taken down on Jun 2, 2023.',
      );
    });

    test('S05-14 AC2: the message after "It wasn\'t there yet"', () {
      expect(
        RemoveTexts.onTheMapFrom('Feeder 4', DateTime.utc(2024)),
        'Feeder 4 is on the map from Jan 1, 2024.',
      );
    });

    test('S05-5 AC2, AC5: the messages after a change, with the date '
        'chosen', () {
      expect(
        RemoveTexts.offTheMap('Feeder 4', DateTime.utc(2023)),
        'Feeder 4 is off the map from Jan 1, 2023.',
      );
      expect(
        RemoveTexts.isBack('Feeder 4', today),
        'Feeder 4 is back from Dec 5, 2026.',
      );
    });
  });
}
