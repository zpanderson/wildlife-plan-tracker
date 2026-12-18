// S07-12: a spotlight count's season (census_season.dart): the year's counts
// read with their routes and the measurement in effect on each date
// (S07-3 rules 1 to 5), each deer species' pooled figures and last year's,
// a count's own figures, and the season's advice, with design 6.3's
// Examples B to H read through it (AC1, AC2, AC4).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_season.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_runs.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../../support/route_visibility_helpers.dart' show routeLine;

const _deer = 'white_tailed_deer';
const _axis = 'axis_deer';
const _hog = 'feral_hog';

final _catalog = parseSpeciesCatalog(
  File('assets/catalog/species.json').readAsStringSync(),
);
final _list = PropertySpeciesList.of(_catalog, const []);

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

/// White-tailed deer by class, and [species] beside them.
SurveyTotals _deerCounts({
  int bucks = 0,
  int does = 0,
  int fawns = 0,
  int unidentified = 0,
  Map<String, Map<String, int>> species = const {},
}) => SurveyTotals({
  _deer: {
    'adultMale': bucks,
    'adultFemale': does,
    'young': fawns,
    'unidentified': unidentified,
  },
  ...species,
});

MapFeatureInfo _route(String id, String name, double miles) => MapFeatureInfo(
  id: id,
  type: MapFeatureType.spotlightRoute,
  name: name,
  geometry: routeLine(miles),
);

/// "North Loop" (7.42 miles on the map), "Creek Road" (4.1), a feeder.
final Map<String, NamedFeature> _features = {
  'nl': (info: _route('nl', 'North Loop', 7.42), deleted: false),
  'cr': (info: _route('cr', 'Creek Road', 4.1), deleted: false),
  'feeder': (
    info: MapFeatureInfo(
      id: 'feeder',
      type: MapFeatureType.feeder,
      name: 'North feeder',
      geometry: PointGeometry(GeoPoint(30.05, -98.5)),
    ),
    deleted: false,
  ),
};

VisibilityMeasurement _measured(
  String id, {
  String? from,
  double? acres,
  double? miles,
  String? readings,
}) => VisibilityMeasurement(
  id: id,
  effectiveFrom: from,
  visibleAcres: acres,
  routeMiles: miles,
  readingsText: readings,
  createdAt: _day(2026, 1, 1),
);

/// North Loop: 420 visible acres over 7.70 miles from the beginning.
final _northLoop420 = {
  'nl': [_measured('m-nl', acres: 420, miles: 7.7)],
};

SeasonRun _run(
  String entryId,
  DateTime date,
  SurveyTotals totals, {
  Set<String> featureIds = const {'nl'},
  Map<String, List<VisibilityMeasurement>>? measurements,
  Map<String, NamedFeature>? features,
}) => seasonRunOf(
  LoggedRun(
    entryId: entryId,
    date: date,
    createdAt: date,
    featureIds: featureIds,
  ),
  totals: totals,
  features: features ?? _features,
  measurements: measurements ?? _northLoop420,
);

CensusSeason _season(
  int year,
  List<SeasonRun> runs, {
  List<IncidentalObservation> observations = const [],
  List<SeasonHarvest> harvests = const [],
  PropertySpeciesList? species,
}) => censusSeason(
  year: year,
  runs: runs,
  observations: observations,
  harvests: harvests,
  species: species ?? _list,
);

/// The texts of [advice].
List<String> _texts(Iterable<Advice> advice) => [
  for (final a in advice) a.text,
];

const _methods =
    'For deer, TPWD asks for spotlight counts, daylight or incidental '
    'observations, and harvest data together.';

void main() {
  group('S07-12: a count read with its route (S07-3 rules 1 to 5)', () {
    test('S07-12 AC1: a count on North Loop reads its name, 7.70 miles and '
        '420 visible acres from the measurement in effect', () {
      final run = _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 28));
      expect(run.route, const OneRoute('nl'));
      expect(run.routeName, 'North Loop');
      expect(run.acres.miles, 7.7);
      expect(run.acres.visibleAcres, 420);
      expect(run.acres.measurement?.id, 'm-nl');
      expect(run.run.hasRoute, isTrue);
      expect(run.run.visibleAcres, 420);
      expect(run.run.miles, 7.7);
      expect(run.date, _day(2026, 8, 12));
    });

    test('S07-12 AC1: Example A: 78 readings totaling 4,744 yards over 7.70 '
        'miles give 170.2974... acres', () {
      final readings = jsonEncode([
        for (var i = 0; i < 77; i++) [30, 31],
        [23, 24],
      ]);
      final run = _run(
        'a',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        measurements: {
          'nl': [
            _measured('m', from: '2026-07-20', miles: 7.7, readings: readings),
          ],
        },
      );
      expect(twoDecimalsText(run.acres.visibleAcres!), '170.30');
    });

    test('S07-12 AC4: no route, several routes, and a route without a '
        'measurement: no acres; the map gives the miles of an unmeasured '
        'route; a point is never a route', () {
      final none = _run(
        'a',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        featureIds: {'feeder'},
      );
      expect(none.route, const NoRoute());
      expect(none.routeName, isNull);
      expect(none.run.hasRoute, isFalse);
      expect(none.acres.visibleAcres, isNull);

      final several = _run(
        'b',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        featureIds: {'nl', 'cr'},
      );
      expect(several.route, isA<SeveralRoutes>());
      expect(several.run.hasRoute, isFalse);
      expect(several.acres.visibleAcres, isNull);

      final creek = _run(
        'c',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        featureIds: {'cr'},
      );
      expect(creek.run.hasRoute, isTrue);
      expect(creek.acres.visibleAcres, isNull);
      expect(twoDecimalsText(creek.acres.miles!), '4.10');
    });

    test('S07-12 AC1: a route since deleted is still the route, named '
        '"North Loop (deleted)"', () {
      final run = _run(
        'a',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        features: {
          ..._features,
          'nl': (info: _features['nl']!.info, deleted: true),
        },
      );
      expect(run.routeName, 'North Loop (deleted)');
      expect(run.acres.visibleAcres, 420);
    });

    test("S07-12 AC1: the season reads the lines of the year's and last "
        "year's counts only", () {
      final runs = [
        LoggedRun(
          entryId: 'a',
          date: _day(2026, 8, 12),
          createdAt: _day(2026, 8, 12),
          featureIds: const {'nl', 'feeder'},
        ),
        LoggedRun(
          entryId: 'b',
          date: _day(2025, 8, 12),
          createdAt: _day(2025, 8, 12),
          featureIds: const {'cr'},
        ),
        LoggedRun(
          entryId: 'c',
          date: _day(2024, 8, 12),
          createdAt: _day(2024, 8, 12),
          featureIds: const {'gone'},
        ),
      ];
      expect(seasonLineIds(runs, _features, fromYear: 2025, toYear: 2026), {
        'nl',
        'cr',
      });
      expect(seasonLineIds(runs, _features, fromYear: 2026, toYear: 2026), {
        'nl',
      });
    });
  });

  group("S07-12 AC4: design 6.3's examples through the season", () {
    test('S07-12 AC4: Examples B and C: three counts of 420 acres, 28, 35 '
        'and 27 deer (14 bucks, 36 does, 22 fawns, 18 unidentified): each '
        'its own figure, the season 14.00, 1 : 2.57, 0.61, 23.10 miles', () {
      final season = _season(2026, [
        _run(
          'a',
          _day(2026, 8, 12),
          _deerCounts(bucks: 5, does: 12, fawns: 8, unidentified: 3),
        ),
        _run(
          'b',
          _day(2026, 8, 26),
          _deerCounts(bucks: 5, does: 14, fawns: 8, unidentified: 8),
        ),
        _run(
          'c',
          _day(2026, 9, 9),
          _deerCounts(bucks: 4, does: 10, fawns: 6, unidentified: 7),
        ),
      ]);
      expect([for (final run in season.runs) run.entryId], ['a', 'b', 'c']);
      expect(twoDecimalsText(season.miles!), '23.10');
      expect(
        [
          for (final id in ['a', 'b', 'c'])
            season.runFigures(id).single.figures.acresPerDeer.text,
        ],
        ['15.00', '12.00', '15.56'],
      );
      final shown = season.species.single;
      expect(shown.species.key, _deer);
      final figures = shown.figures.spotlight;
      expect(figures.acresPerDeer.acres, 1260);
      expect(figures.acresPerDeer.deer, 90);
      expect(figures.acresPerDeer.text, '14.00');
      expect(figures.acresFromSomeRuns, isFalse);
      expect(figures.ratios.bucksToDoesText, '1 : 2.57');
      expect(figures.ratios.fawnsPerDoe?.text, '0.61');
      expect(shown.figures.withDaylight, isNull);
      expect(shown.lastYear, isNull);
      expect(season.lastYearRuns, 0);
      // 72 identified; three counts: no "of 3 counts".
      expect(shown.identified, 72);
      expect(_texts(season.advice), [
        '72 white-tailed deer identified. TPWD recommends at least 100 for '
            'the ratios.',
        _methods,
      ]);
    });

    test('S07-12 AC4: Example D: 12, 0 and 9 deer: the empty count has no '
        'figure of its own, and the season is 1,260 / 21 = 60.00', () {
      final season = _season(2026, [
        _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 12)),
        _run('b', _day(2026, 8, 26), SurveyTotals.empty),
        _run('c', _day(2026, 9, 9), _deerCounts(unidentified: 9)),
      ]);
      final empty = season.runFigures('b').single;
      expect(empty.species.key, _deer);
      expect(
        empty.figures.acresPerDeer.absence,
        AcresPerDeerAbsence.noDeerCounted,
      );
      expect(
        season.species.single.figures.spotlight.acresPerDeer.text,
        '60.00',
      );
    });

    test('S07-12 AC4: Example E: a count with no route: 420 / 30 = 14.00 '
        '"from 1 of 2 counts", the ratios over both; the count of its own '
        'reads "No route"', () {
      final season = _season(2026, [
        _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 30)),
        _run(
          'b',
          _day(2026, 8, 26),
          _deerCounts(bucks: 4, does: 10, unidentified: 11),
          featureIds: const {},
        ),
      ]);
      final figures = season.species.single.figures.spotlight;
      expect(figures.acresPerDeer.text, '14.00');
      expect(figures.acresFromSomeRuns, isTrue);
      expect(figures.runsWithAcres, 1);
      expect(figures.runCount, 2);
      expect(figures.ratios.bucks, 4);
      expect(figures.ratios.does, 10);
      expect(
        season.runFigures('b').single.figures.acresPerDeer.absence,
        AcresPerDeerAbsence.noRoute,
      );
    });

    test('S07-12 AC4: Example F: measured again from Sep 1 (380): '
        '(420 + 420 + 380) / 83 = 14.70; the Sep 12 count reads 380', () {
      final measurements = {
        'nl': [
          _measured('m1', acres: 420, miles: 7.7),
          _measured('m2', from: '2026-09-01', acres: 380, miles: 7.7),
        ],
      };
      final season = _season(2026, [
        _run(
          'a',
          _day(2026, 8, 10),
          _deerCounts(unidentified: 30),
          measurements: measurements,
        ),
        _run(
          'b',
          _day(2026, 8, 24),
          _deerCounts(unidentified: 28),
          measurements: measurements,
        ),
        _run(
          'c',
          _day(2026, 9, 12),
          _deerCounts(unidentified: 25),
          measurements: measurements,
        ),
      ]);
      expect(season.run('a')!.acres.visibleAcres, 420);
      expect(season.run('c')!.acres.visibleAcres, 380);
      expect(season.run('c')!.acres.measurement?.id, 'm2');
      final figures = season.species.single.figures.spotlight;
      expect(figures.acresPerDeer.acres, 1220);
      expect(figures.acresPerDeer.deer, 83);
      expect(figures.acresPerDeer.text, '14.70');
    });

    test('S07-12 AC4: Example G: 3 bucks, 0 does, 2 fawns: no ratio, no '
        'fawns per doe', () {
      final season = _season(2026, [
        _run('a', _day(2026, 8, 12), _deerCounts(bucks: 3, fawns: 2)),
      ]);
      final ratios = season.runFigures('a').single.figures.ratios;
      expect(ratios.bucks, 3);
      expect(ratios.does, 0);
      expect(ratios.bucksToDoes, isNull);
      expect(ratios.fawnsPerDoe, isNull);
    });

    test('S07-12 AC4: Example H: a single count: the season is that count, '
        'and "1 of 3 counts" advises', () {
      final season = _season(2026, [
        _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 28)),
      ]);
      final own = season.runFigures('a').single.figures;
      final pooled = season.species.single.figures.spotlight;
      expect(pooled.acresPerDeer.text, own.acresPerDeer.text);
      expect(pooled.acresPerDeer.text, '15.00');
      expect(pooled.runCount, 1);
      expect(
        season.advice.first.text,
        '1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
        'miles, each year.',
      );
    });

    test('S07-12 AC4: a year with counts on two routes pools both: (420 + '
        '200) / 40 = 15.50 over 11.80 miles; "2 of 3 counts"', () {
      final measurements = {
        ..._northLoop420,
        'cr': [_measured('m-cr', acres: 200, miles: 4.1)],
      };
      final season = _season(2026, [
        _run(
          'a',
          _day(2026, 8, 12),
          _deerCounts(unidentified: 30),
          measurements: measurements,
        ),
        _run(
          'b',
          _day(2026, 8, 13),
          _deerCounts(unidentified: 10),
          featureIds: const {'cr'},
          measurements: measurements,
        ),
      ]);
      expect(season.run('b')!.routeName, 'Creek Road');
      expect(twoDecimalsText(season.miles!), '11.80');
      expect(
        season.species.single.figures.spotlight.acresPerDeer.text,
        '15.50',
      );
      expect(
        season.advice.first.text,
        startsWith('2 of 3 counts. TPWD: a minimum of three counts'),
      );
    });
  });

  group("S07-12 AC1, AC2: which species, the year's and last year's", () {
    test("S07-12 AC1: a count's own figures are each deer species it "
        'counted, most first; with none, the main species; never a hog', () {
      final season = _season(2026, [
        _run(
          'a',
          _day(2026, 8, 12),
          _deerCounts(
            unidentified: 10,
            species: {
              _axis: {'adultMale': 12},
              _hog: {'unidentified': 40},
            },
          ),
        ),
        _run(
          'b',
          _day(2026, 8, 13),
          SurveyTotals({
            _hog: {'unidentified': 5},
          }),
        ),
      ]);
      expect(
        [for (final herd in season.runFigures('a')) herd.species.key],
        [_axis, _deer],
      );
      expect(
        [for (final herd in season.runFigures('b')) herd.species.key],
        [_deer],
      );
      expect(season.runFigures('b').single.figures.deer, 0);
      // The season: each deer species counted that year, most first.
      expect(
        [for (final shown in season.species) shown.species.key],
        [_axis, _deer],
      );
      expect(season.runFigures('nothing'), isEmpty);
      expect(season.run('nothing'), isNull);
    });

    test("S07-12 AC1: the main species is the property's: a property that "
        'lists mule deer first and not white-tailed deer shows mule deer', () {
      final list = PropertySpeciesList.of(_catalog, const [
        PropertySpeciesChoice(key: _deer, listed: false),
        PropertySpeciesChoice(key: 'mule_deer', listed: true),
      ]);
      final season = _season(2026, [
        _run('a', _day(2026, 8, 12), SurveyTotals.empty),
      ], species: list);
      expect(season.runFigures('a').single.species.key, 'mule_deer');
      expect(season.species.single.species.key, 'mule_deer');
    });

    test('S07-12 AC2: the season is the calendar year of each date (O77): '
        "Dec 31 is the year's, Jan 1 the next; last year's counts give "
        "last year's figures", () {
      final season = _season(2026, [
        _run('dec31', _day(2026, 12, 31), _deerCounts(unidentified: 20)),
        _run('jan1', _day(2027, 1, 1), _deerCounts(unidentified: 50)),
        _run(
          'last1',
          _day(2025, 8, 12),
          _deerCounts(bucks: 5, does: 14, fawns: 8, unidentified: 3),
        ),
        _run('last2', _day(2025, 9, 1), _deerCounts(unidentified: 26)),
        _run('older', _day(2024, 8, 1), _deerCounts(unidentified: 99)),
      ]);
      expect([for (final run in season.runs) run.entryId], ['dec31']);
      expect(season.lastYearRuns, 2);
      final shown = season.species.single;
      expect(shown.figures.spotlight.acresPerDeer.text, '21.00');
      final last = shown.lastYear!;
      expect(last.runCount, 2);
      expect(last.acresPerDeer.text, '15.00');
      expect(last.ratios.bucksToDoesText, '1 : 2.80');
      expect(last.ratios.fawnsPerDoe?.text, '0.57');
    });

    test('S07-12 AC2: the ratios with daylight observations take the '
        "year's observations; the 100 identified counts them too", () {
      final season = _season(
        2026,
        [
          _run(
            'a',
            _day(2026, 8, 12),
            _deerCounts(bucks: 14, does: 36, fawns: 22, unidentified: 18),
          ),
        ],
        observations: [
          IncidentalObservation(
            date: _day(2026, 10, 1),
            totals: _deerCounts(bucks: 2, does: 5, fawns: 3),
          ),
          // Last year's: not this season's.
          IncidentalObservation(
            date: _day(2025, 10, 1),
            totals: _deerCounts(bucks: 50, does: 50),
          ),
        ],
      );
      final shown = season.species.single;
      final daylight = shown.figures.withDaylight!;
      expect(daylight.bucksToDoesText, '1 : 2.56');
      expect(daylight.fawnsPerDoe?.text, '0.61');
      expect(shown.identified, 82);
      expect(
        _texts(season.advice),
        contains(
          '82 white-tailed deer identified. TPWD recommends at least 100 for '
          'the ratios.',
        ),
      );
    });
  });

  group("S07-12 AC2: the season's advice", () {
    test('S07-12 AC2: in order: the counts, the deer identified for each '
        'species, the methods, then two counts of one route on one date', () {
      // Two counts of 5.00 miles: 10.00 miles, under 15.
      final short = {
        'nl': [_measured('m', acres: 420, miles: 5)],
      };
      final season = _season(2026, [
        _run(
          'a',
          _day(2026, 8, 12),
          _deerCounts(bucks: 1, does: 1),
          measurements: short,
        ),
        _run(
          'b',
          _day(2026, 8, 12),
          _deerCounts(
            species: {
              _axis: {'adultFemale': 1},
            },
          ),
          measurements: short,
        ),
      ]);
      expect(_texts(season.advice), [
        '2 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
            'miles, each year.',
        '2 white-tailed deer identified. TPWD recommends at least 100 for '
            'the ratios.',
        '1 axis deer identified. TPWD recommends at least 100 for the '
            'ratios.',
        _methods,
        'Two counts of North Loop on Aug 12. If they are one count, delete '
            'one: each adds its acres.',
      ]);
      // Beside a count it names, the count's own part already says it.
      expect(
        _texts(season.adviceBeside('a')),
        isNot(contains(startsWith('Two counts of'))),
      );
      expect(season.adviceBeside('a'), hasLength(4));
      expect(season.adviceBeside('other'), season.advice);
    });

    test(
      'S07-12 AC2: the methods for deer: a deer observation and a deer '
      "harvest in the year complete them; a hog's, or last year's, don't",
      () {
        List<String> advice({
          List<IncidentalObservation> observations = const [],
          List<SeasonHarvest> harvests = const [],
        }) => _texts(
          _season(
            2026,
            [
              for (final (i, day) in [12, 13, 14, 15].indexed)
                _run(
                  'r$i',
                  _day(2026, 8, day),
                  _deerCounts(bucks: 50, does: 50),
                ),
            ],
            observations: observations,
            harvests: harvests,
          ).advice,
        );
        final deerSeen = IncidentalObservation(
          date: _day(2026, 10, 1),
          totals: _deerCounts(does: 1),
        );
        final hogSeen = IncidentalObservation(
          date: _day(2026, 10, 1),
          totals: SurveyTotals({
            _hog: {'unidentified': 3},
          }),
        );
        final buck = (date: _day(2026, 11, 14), speciesKey: _deer);
        expect(advice(), [_methods]);
        expect(advice(observations: [deerSeen]), [_methods]);
        expect(advice(harvests: [buck]), [_methods]);
        expect(advice(observations: [deerSeen], harvests: [buck]), isEmpty);
        expect(
          advice(
            observations: [hogSeen],
            harvests: [(date: _day(2026, 11, 14), speciesKey: _hog)],
          ),
          [_methods],
        );
        expect(
          advice(
            observations: [deerSeen],
            harvests: [(date: _day(2025, 11, 14), speciesKey: _deer)],
          ),
          [_methods],
        );
      },
    );

    test('S07-12 AC2: a season with no count shows no species and no advice '
        'of counts', () {
      final season = _season(2026, [
        _run('old', _day(2025, 8, 12), _deerCounts(unidentified: 20)),
      ]);
      expect(season.runs, isEmpty);
      expect(season.species, isEmpty);
      expect(season.miles, isNull);
      expect(season.advice, isEmpty);
    });
  });
}
