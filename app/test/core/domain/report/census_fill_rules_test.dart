// S07-14: the PWD-888's census items filled from the year's records
// (core/domain/report/census_fill_rules.dart, through form_values.dart's
// rules; RPT-9, D50, O64; census design 6.7, "The form's part 7"; the
// backlog's "Texts and labels"): the six rules from "the item's records"
// (AC1), version 2 read by v0.6.0's rules (AC3), `workSummary`'s sentence
// with no census record and an answer over the app's value (AC4), and
// design 6.7's examples (AC7). AC5's advice is in report_advice_test.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_fill_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/nest_box_report_fixtures.dart';
import '../../../support/report_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

final spotlight = planPractice(
  'spot',
  Activity.census,
  catalogKey: 'spotlight_counts',
  description: 'Spotlight counts',
);
final incidental = planPractice(
  'inc',
  Activity.census,
  catalogKey: 'incidental_observations',
  description: 'Incidental observations',
);
final harvest = planPractice(
  'harv',
  Activity.census,
  catalogKey: 'harvest_records',
  description: 'Harvest records',
);
final aerial = planPractice(
  'air',
  Activity.census,
  catalogKey: 'aerial_counts',
  description: 'Aerial counts',
);
final practices = [spotlight, incidental, harvest, aerial];

final northLoop = routeFeature('nl');
final creekRoad = routeFeature('cr', name: 'Creek Road', first: lineOf(5));
final Map<String, List<VisibilityMeasurement>> measured = {
  'nl': [measurementOf('m1', acres: 420, miles: 7.7)],
  'cr': [measurementOf('m2', acres: 180, miles: 4.1)],
};

/// A record's entry and survey under [practice] (null: unplanned).
(ReportEntry, ReportSurvey) survey(
  String id,
  DateTime date,
  Map<(String, String), int> counts, {
  PlannedPracticeInfo? practice,
  String method = CensusMethods.spotlight,
  List<String> featureIds = const [],
  String? observedFrom,
}) => (
  censusEntry(id, date, practice: practice, featureIds: featureIds),
  surveyOf(
    id,
    date,
    method: method,
    counts: counts,
    featureIds: featureIds,
    observedFrom: observedFrom,
  ),
);

/// Example B's three counts of North Loop under "Spotlight counts" (28,
/// 35 and 27 deer: 14 bucks, 36 does, 22 fawns, 18 unidentified), two feral
/// hogs on the first.
List<(ReportEntry, ReportSurvey)> exampleB() => [
  survey(
    'c1',
    _d(8, 12),
    {...deer(4, 10, 6, 8), (feralHog, CensusClassKeys.unidentified): 2},
    practice: spotlight,
    featureIds: ['nl'],
  ),
  survey(
    'c2',
    _d(8, 26),
    deer(5, 14, 8, 8),
    practice: spotlight,
    featureIds: ['nl'],
  ),
  survey(
    'c3',
    _d(9, 9),
    deer(5, 12, 8, 2),
    practice: spotlight,
    featureIds: ['nl'],
  ),
];

/// The year's report of [records] and [harvests] (entries given with
/// them), with the plan's four census practices.
YearReport reportWith(
  List<(ReportEntry, ReportSurvey)> records, {
  List<(ReportEntry, ReportHarvest)> harvests = const [],
  List<ReportEntry> entries = const [],
  Map<String, String?> answers = const {},
  Map<String, int> copiedFrom = const {},
  int year = 2026,
}) => censusReportOf(
  practices: practices,
  entries: [
    for (final (e, _) in records) e,
    for (final (e, _) in harvests) e,
    ...entries,
  ],
  surveys: [for (final (_, s) in records) s],
  harvests: [for (final (_, h) in harvests) h],
  features: [northLoop, creekRoad],
  measurements: measured,
  answers: answers,
  copiedFrom: copiedFrom,
  year: year,
);

/// Field [key] (without `pwd888.`) of [report]'s form, as it prints.
String value(YearReport report, String key) =>
    report.filledForm['pwd888.$key']!.value;

/// The five records of the harvest: a buck with its data, three does and
/// a bag of 12 mourning doves, under "Harvest records".
List<(ReportEntry, ReportHarvest)> harvestRecords() => [
  for (final (id, day, record) in [
    (
      'h1',
      10,
      (String id, DateTime date) => harvestOf(
        id,
        date,
        sex: HarvestSexes.male,
        ageYears: 3.5,
        weightLb: 142,
        measures: const {HarvestMeasureKeys.pointsLeft: 4},
      ),
    ),
    for (final (i, d) in [11, 12, 13].indexed)
      (
        'd$i',
        d,
        (String id, DateTime date) =>
            harvestOf(id, date, sex: HarvestSexes.female),
      ),
    (
      'b1',
      14,
      (String id, DateTime date) =>
          harvestOf(id, date, speciesKey: mourningDove, quantity: 12),
    ),
  ])
    (censusEntry(id, _d(1, day), practice: harvest), record(id, _d(1, day))),
];

void main() {
  group("S07-14 AC1, AC7: the spotlight counts' item", () {
    test('S07-14 AC7: Example B: "White-tailed deer, Feral hog"; "7.70 '
        'miles"; "420.00 visible acres"; "3 counts, 23.10 miles, 1,260.00 '
        'visible acres, 90 white-tailed deer: 14.00 acres per deer; bucks to '
        'does 1 : 2.57; 0.61 fawns per doe. See Census."; the dates as '
        'before', () {
      final report = reportWith(exampleB());
      expect(
        value(report, 'census.spotlight.species'),
        'White-tailed deer, Feral hog',
      );
      expect(value(report, 'census.spotlight.route_length'), '7.70 miles');
      expect(
        value(report, 'census.spotlight.visibility'),
        '420.00 visible acres',
      );
      expect(
        value(report, 'census.spotlight.additional'),
        '3 counts, 23.10 miles, 1,260.00 visible acres, 90 white-tailed '
        'deer: 14.00 acres per deer; bucks to does 1 : 2.57; 0.61 fawns per '
        'doe. See Census.',
      );
      expect(value(report, 'census.spotlight.date_a'), 'Aug 12, 2026');
      expect(value(report, 'census.spotlight.date_c'), 'Sep 9, 2026');
      expect(value(report, 'census.spotlight.checked'), 'yes');
      expect(
        report.filledForm['pwd888.census.spotlight.additional']!.source,
        FormValueSource.log,
      );
    });

    test('S07-14 AC7: several routes, each by name in the order first '
        'counted: "North Loop 7.70 miles; Creek Road 4.10 miles" and "North '
        'Loop 420.00 visible acres; Creek Road 180.00 visible acres"; a '
        'count with no acres from some counts', () {
      final report = reportWith([
        ...exampleB(),
        survey(
          'c4',
          _d(9, 20),
          deer(1, 2, 1),
          practice: spotlight,
          featureIds: ['cr'],
        ),
        survey('c5', _d(9, 21), deer(0, 0, 0, 10), practice: spotlight),
      ]);
      expect(
        value(report, 'census.spotlight.route_length'),
        'North Loop 7.70 miles; Creek Road 4.10 miles',
      );
      expect(
        value(report, 'census.spotlight.visibility'),
        'North Loop 420.00 visible acres; Creek Road 180.00 visible acres',
      );
      // (420 × 3 + 180) / (90 + 4), from 4 of 5 counts.
      expect(
        value(report, 'census.spotlight.additional'),
        '5 counts, 27.20 miles, 1,440.00 visible acres, 104 white-tailed '
        'deer: 15.32 acres per deer (from 4 of 5 counts); bucks to does 1 '
        ': 2.53; 0.61 fawns per doe. See Census.',
      );
    });

    test('S07-14 AC1 (Q252): a second deer species counted has its own '
        'sentence with its own figures, never added in', () {
      final report = reportWith([
        survey(
          'c1',
          _d(8, 12),
          {...deer(4, 10, 6), ...deer(1, 2, 0, 0, muleDeer)},
          practice: spotlight,
          featureIds: ['nl'],
        ),
      ]);
      expect(
        value(report, 'census.spotlight.additional'),
        '1 count, 7.70 miles, 420.00 visible acres, 20 white-tailed deer: '
        '21.00 acres per deer; bucks to does 1 : 2.50; 0.60 fawns per doe. '
        '3 mule deer: 140.00 acres per deer; bucks to does 1 : 2.00; 0.00 '
        'fawns per doe. See Census.',
      );
      expect(
        value(report, 'census.spotlight.species'),
        'White-tailed deer, Mule deer',
      );
    });

    test('S07-14 AC1 (O64): only the records whose entry counts toward the '
        "item's practices: unplanned census work, and another item's, fill "
        'nothing here', () {
      final report = reportWith([
        ...exampleB(),
        survey(
          'u1',
          _d(8, 13),
          deer(50, 50, 50, 0, muleDeer),
          featureIds: ['cr'],
        ),
        survey(
          'a1',
          _d(8, 14),
          {(coyote, CensusClassKeys.unidentified): 3},
          practice: aerial,
          method: CensusMethods.custom,
        ),
      ]);
      expect(
        value(report, 'census.spotlight.species'),
        'White-tailed deer, Feral hog',
      );
      expect(value(report, 'census.spotlight.route_length'), '7.70 miles');
      expect(
        value(report, 'census.spotlight.additional'),
        startsWith('3 counts, 23.10 miles, 1,260.00 visible acres, 90 '),
      );
      // Another survey under its own practice fills its item's species.
      expect(value(report, 'census.aerial.species'), 'Coyote');
      // Unplanned work alone fills nothing.
      final alone = reportWith([
        survey('u1', _d(8, 13), deer(5, 5, 5), featureIds: ['nl']),
      ]);
      expect(alone.census, isNotNull);
      for (final key in [
        'census.spotlight.species',
        'census.spotlight.route_length',
        'census.spotlight.visibility',
        'census.spotlight.additional',
        'census.spotlight.checked',
      ]) {
        expect(value(alone, key), '', reason: key);
      }
    });
  });

  group("S07-14 AC1, AC7: the incidental observations' item", () {
    test('S07-14 AC7: "2 observations, 96 white-tailed deer identified: '
        'bucks to does 1 : 2.40; 0.58 fawns per doe. See Census."; the '
        'places observed from checked, the others not', () {
      final report = reportWith([
        survey(
          'o1',
          _d(8, 3),
          deer(20, 48, 28),
          practice: incidental,
          method: CensusMethods.incidental,
          observedFrom: ObservedFromWords.feeder,
        ),
        survey(
          'o2',
          _d(8, 4),
          {(feralHog, CensusClassKeys.unidentified): 5},
          practice: incidental,
          method: CensusMethods.incidental,
          observedFrom: ObservedFromWords.vehicle,
        ),
      ]);
      expect(
        value(report, 'census.incidental.additional'),
        '2 observations, 96 white-tailed deer identified: bucks to does 1 : '
        '2.40; 0.58 fawns per doe. See Census.',
      );
      expect(
        value(report, 'census.incidental.species'),
        'White-tailed deer, Feral hog',
      );
      expect(value(report, 'census.incidental.feeders'), 'yes');
      expect(value(report, 'census.incidental.vehicle'), 'yes');
      expect(value(report, 'census.incidental.food_plots'), '');
      expect(value(report, 'census.incidental.blinds'), '');
      expect(value(report, 'census.incidental.other'), '');
      expect(
        value(report, 'census.incidental.dates'),
        'Aug 3, 2026; Aug 4, 2026',
      );
    });

    test('S07-14 AC1: an observation of no deer reads its number alone; one '
        'from a place this build doesn\'t know checks no box', () {
      final report = reportWith([
        survey(
          'o1',
          _d(8, 3),
          {(coyote, CensusClassKeys.unidentified): 1},
          practice: incidental,
          method: CensusMethods.incidental,
          observedFrom: 'treeStand',
        ),
      ]);
      expect(
        value(report, 'census.incidental.additional'),
        '1 observation. See Census.',
      );
      for (final box in [
        'feeders',
        'food_plots',
        'blinds',
        'vehicle',
        'other',
      ]) {
        expect(value(report, 'census.incidental.$box'), '', reason: box);
      }
    });
  });

  group("S07-14 AC1, AC7: the harvest data's item", () {
    test('S07-14 AC7: "5 records: 12 mourning doves, 4 white-tailed deer (1 '
        'buck, 3 does). See Census." (most first, as the section\'s '
        'totals); "Deer" and "Game birds" (by the '
        "groups' form boxes) and each datum recorded checked", () {
      final report = reportWith(const [], harvests: harvestRecords());
      expect(
        value(report, 'census.harvest_data.additional'),
        '5 records: 12 mourning doves, 4 white-tailed deer (1 buck, 3 does). '
        'See Census.',
      );
      for (final box in [
        'deer',
        'game_birds',
        'age',
        'weight',
        'sex',
        'antler_data',
        'harvest_date',
      ]) {
        expect(value(report, 'census.harvest_data.$box'), 'yes', reason: box);
      }
    });

    test('S07-14 AC7: a deer alone checks "Deer", not "Game birds"; a dove '
        'alone "Game birds", not "Deer"; a datum no record has stays '
        'unchecked; a feral hog checks neither box', () {
      final doe = reportWith(
        const [],
        harvests: [
          (
            censusEntry('d1', _d(1, 11), practice: harvest),
            harvestOf('d1', _d(1, 11), sex: HarvestSexes.female),
          ),
        ],
      );
      expect(value(doe, 'census.harvest_data.deer'), 'yes');
      expect(value(doe, 'census.harvest_data.game_birds'), '');
      expect(value(doe, 'census.harvest_data.sex'), 'yes');
      expect(value(doe, 'census.harvest_data.age'), '');
      expect(value(doe, 'census.harvest_data.weight'), '');
      expect(value(doe, 'census.harvest_data.antler_data'), '');
      expect(value(doe, 'census.harvest_data.harvest_date'), 'yes');
      final dove = reportWith(
        const [],
        harvests: [
          (
            censusEntry('b1', _d(1, 14), practice: harvest),
            harvestOf('b1', _d(1, 14), speciesKey: mourningDove, quantity: 12),
          ),
        ],
      );
      expect(value(dove, 'census.harvest_data.deer'), '');
      expect(value(dove, 'census.harvest_data.game_birds'), 'yes');
      expect(
        value(dove, 'census.harvest_data.additional'),
        '1 record: 12 mourning doves. See Census.',
      );
      final hog = reportWith(
        const [],
        harvests: [
          (
            censusEntry('g1', _d(1, 15), practice: harvest),
            harvestOf(
              'g1',
              _d(1, 15),
              speciesKey: feralHog,
              ageClass: AgeClasses.adult,
            ),
          ),
        ],
      );
      expect(value(hog, 'census.harvest_data.deer'), '');
      expect(value(hog, 'census.harvest_data.game_birds'), '');
      expect(value(hog, 'census.harvest_data.age'), 'yes');
    });
  });

  group('S07-14 AC3: version 2 read with v0.6.0\'s rules', () {
    test('S07-14 AC3: each census rule is kept and fills nothing: the '
        "fields an older build doesn't know print blank, whatever the "
        'records', () {
      final v060 = {
        for (final rule in FillRuleName.values)
          if (rule.index <= FillRuleName.attachments.index) rule,
      };
      final old = parseFormDefinition(
        File('assets/forms/pwd_888.json').readAsStringSync(),
        rules: v060,
      );
      final report = censusReportOf(
        practices: practices,
        entries: [for (final (e, _) in exampleB()) e],
        surveys: [for (final (_, s) in exampleB()) s],
        features: [northLoop],
        measurements: measured,
        form: old,
      );
      for (final key in [
        'census.spotlight.species',
        'census.spotlight.route_length',
        'census.spotlight.visibility',
        'census.spotlight.additional',
      ]) {
        final field = report.filledForm['pwd888.$key']!;
        expect(field.value, '', reason: key);
        expect(field.source, FormValueSource.none, reason: key);
      }
      // What it knows still fills.
      expect(value(report, 'census.spotlight.checked'), 'yes');
      expect(value(report, 'census.spotlight.date_a'), isNotEmpty);
    });
  });

  group("S07-14 AC4: no census record, and the year's answer", () {
    test("S07-14 AC4: an item with plain entries only gives `workSummary`'s "
        'sentence, as in v0.6.0; the other rules give nothing', () {
      final report = reportWith(
        const [],
        entries: [
          censusEntry('p1', _d(8, 12), practice: spotlight),
          censusEntry('p2', _d(8, 26), practice: spotlight),
        ],
      );
      expect(
        value(report, 'census.spotlight.additional'),
        '2 entries, Aug 12 to Aug 26, 2026. See Work by activity.',
      );
      expect(value(report, 'census.spotlight.species'), '');
      expect(value(report, 'census.spotlight.route_length'), '');
      expect(value(report, 'census.incidental.additional'), '');
      // With no census record in the year at all, the same.
      expect(report.census, isNull);
    });

    test('S07-14 AC4 (D50): the year\'s answer wins over the app\'s value, '
        'which stays beside it', () {
      final report = reportWith(
        exampleB(),
        answers: {
          'pwd888.census.spotlight.route_length': '7.7 miles',
          'pwd888.census.incidental.feeders': 'yes',
        },
      );
      final length = report.filledForm['pwd888.census.spotlight.route_length']!;
      expect(length.value, '7.7 miles');
      expect(length.source, FormValueSource.answer);
      expect(length.appValue, '7.70 miles');
      expect(value(report, 'census.incidental.feeders'), 'yes');
    });
  });

  group('S07-14: the records behind an item', () {
    test('S07-14 AC1: an empty set of records reads nothing', () {
      expect(CensusItemRecords.none.isEmpty, isTrue);
      expect(censusSpeciesText(CensusItemRecords.none), '');
      expect(routeLengthText(CensusItemRecords.none), '');
      expect(routeVisibilityText(CensusItemRecords.none), '');
      expect(censusSummaryText(CensusItemRecords.none), isNull);
      expect(observedFromChecked(CensusItemRecords.none, 'feeder'), isFalse);
      expect(harvestHasChecked(CensusItemRecords.none, 'deer'), isFalse);
      expect(harvestHasChecked(CensusItemRecords.none, 'harvestDate'), isFalse);
    });
  });

  // S17-8: nest box checks (nest box design 5.7, N5).
  group('S17-8: the form from nest boxes', () {
    const target = 'shelter.nest_boxes.target_species';
    const species = 'census.nongame.species';
    const method = 'census.nongame.method_dates';

    test("S17-8: Target Species has what the year's boxes are for, each once, "
        'from the map; a typed answer wins, and one copied from last year '
        'gives way', () {
      final field = nestBoxReport(box2For: bluebird)
          .filledForm['pwd888.$target']!;
      expect(field.value, 'Bats, Eastern bluebird');
      expect(field.source, FormValueSource.map);
      expect(
        value(
          nestBoxReport(
            box2For: bluebird,
            answers: const {'pwd888.$target': 'Wood duck'},
          ),
          target,
        ),
        'Wood duck',
      );
      expect(
        value(
          nestBoxReport(
            box2For: bluebird,
            answers: const {'pwd888.$target': 'Wood duck'},
            copiedFrom: const {'pwd888.$target': 2025},
          ),
          target,
        ),
        'Bats, Eastern bluebird',
      );
      final noneSaid = censusReportOf(
        features: [
          boxFeature('Box 1'),
          boxFeature('Box 2'),
          boxFeature('Box 3', removedOn: DateTime.utc(2025, 6, 1)),
        ],
        boxTargets: const {'Box 2': 'not_in_the_file', 'Box 3': bluebird},
      );
      expect(value(noneSaid, target), '');
    });

    test('S17-8: Target Species is left alone until every nest box says what '
        'it is for, and by bat houses alone', () {
      String copied(Map<String, String?> targets, {int boxes = 2}) => value(
        censusReportOf(
          answers: const {'pwd888.$target': 'Wood duck'},
          copiedFrom: const {'pwd888.$target': 2025},
          features: [
            for (var i = 1; i <= boxes; i++) boxFeature('Box $i'),
            boxFeature('Bat house 1', type: MapFeatureType.batHouse),
          ],
          boxTargets: targets,
        ),
        target,
      );
      expect(copied(const {}, boxes: 0), 'Wood duck');
      expect(copied(const {'Box 1': bluebird}), 'Wood duck');
      expect(
        copied(const {'Box 1': bluebird, 'Box 2': bluebird}),
        'Bats, Eastern bluebird',
      );
    });

    test("S17-8: nongame's Species has the rounds' species, most boxes first, "
        'and Method and dates their dates; unplanned rounds give nothing '
        '(O64)', () {
      final report = nestBoxReport();
      expect(value(report, species), 'Eastern bluebird, House sparrow');
      expect(
        value(report, method),
        'Nest box checks: Mar 3, Mar 17, Apr 2, '
        'Apr 20',
      );
      expect(report.filledForm['pwd888.$method']!.source, FormValueSource.log);

      final date = DateTime.utc(2026, 3, 3);
      final unplanned = censusReportOf(
        entries: [censusEntry('r1', date)],
        features: [boxFeature('Box 1')],
        boxChecks: [
          boxCheck('r1', date, 'Box 1', BoxStatuses.nest, species: bluebird),
        ],
      );
      expect(unplanned.nestBoxes, isNotNull);
      expect(value(unplanned, species), '');
      expect(value(unplanned, method), '');
    });

    test("S17-8: a survey's species and method come first, then the checks', "
        'each species once; the species in more boxes is first', () {
      final survey = planPractice(
        'survey',
        Activity.census,
        catalogKey: 'nongame_species_surveys',
        description: 'Songbird survey',
      );
      final date = DateTime.utc(2026, 4, 12);
      final report = censusReportOf(
        practices: [survey, boxPractice],
        entries: [
          censusEntry('s1', date, practice: survey),
          censusEntry('r1', date, practice: boxPractice),
          censusEntry('r2', date, practice: boxPractice),
        ],
        surveys: [
          surveyOf(
            's1',
            date,
            method: CensusMethods.custom,
            counts: {(bluebird, CensusClassKeys.unidentified): 2},
          ),
        ],
        details: const {
          's1': {
            'nongame.kind': '["nongame"]',
            'nongame.method': 'Walked a route',
          },
        },
        features: [for (var i = 1; i <= 3; i++) boxFeature('Box $i')],
        boxChecks: [
          boxCheck('r1', date, 'Box 1', BoxStatuses.nest, species: bluebird),
          boxCheck('r1', date, 'Box 2', BoxStatuses.nest, species: 'bats'),
          boxCheck(
            'r1',
            date,
            'Box 3',
            BoxStatuses.nest,
            species: houseSparrow,
          ),
          boxCheck(
            'r2',
            date,
            'Box 2',
            BoxStatuses.nest,
            species: houseSparrow,
          ),
        ],
      );
      expect(value(report, species), 'Eastern bluebird, House sparrow, Bats');
      expect(
        value(report, method),
        'Walked a route (Apr 12); Nest box checks: Apr 12',
      );
    });

    test(
      'S17-8: after ten dates, "and 2 more", as the other dates have it',
      () {
        final dates = [
          for (var day = 1; day <= 12; day++) DateTime.utc(2026, 5, day),
        ];
        final report = censusReportOf(
          practices: [boxPractice],
          entries: [
            for (final date in dates)
              censusEntry('r${date.day}', date, practice: boxPractice),
          ],
          features: [boxFeature('Box 1')],
          boxChecks: [
            for (final date in dates)
              boxCheck('r${date.day}', date, 'Box 1', BoxStatuses.empty),
          ],
        );
        expect(value(report, method), endsWith('May 9, May 10 and 2 more'));
        expect(value(report, species), '');
      },
    );
  });
}
