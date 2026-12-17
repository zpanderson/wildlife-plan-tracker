// S07-12 AC1, AC2: the herd figures' words (herd_texts.dart; the backlog's
// "Texts and labels", "The herd figures"): the route line, where the acres
// come from, the three figures and each absence's reason, the season's
// heading, the ratios with daylight observations and last year's line.
// S07-13 AC3: the same words in the report, and the value its tables
// print (unified at the merge of S07-12: S07-13's figure_texts.dart was
// removed, its tests not already here kept below).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_season.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_runs.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';

import '../../../support/route_visibility_helpers.dart' show routeLine;

const _deer = 'white_tailed_deer';

final _catalog = parseSpeciesCatalog(
  File('assets/catalog/species.json').readAsStringSync(),
);
final _list = PropertySpeciesList.of(_catalog, const []);
final SpeciesInfo _whiteTail = _list.info(_deer);

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

SurveyTotals _deerCounts({
  int bucks = 0,
  int does = 0,
  int fawns = 0,
  int unidentified = 0,
}) => SurveyTotals({
  _deer: {
    'adultMale': bucks,
    'adultFemale': does,
    'young': fawns,
    'unidentified': unidentified,
  },
});

final Map<String, NamedFeature> _features = {
  'nl': (
    info: MapFeatureInfo(
      id: 'nl',
      type: MapFeatureType.spotlightRoute,
      name: 'North Loop',
      geometry: routeLine(7.42),
    ),
    deleted: false,
  ),
};

SeasonRun _run(
  String id,
  DateTime date,
  SurveyTotals totals, {
  List<VisibilityMeasurement>? measurements,
  Set<String> featureIds = const {'nl'},
}) => seasonRunOf(
  LoggedRun(entryId: id, date: date, createdAt: date, featureIds: featureIds),
  totals: totals,
  features: _features,
  measurements: {
    'nl':
        measurements ??
        const [
          VisibilityMeasurement(id: 'm', visibleAcres: 420, routeMiles: 7.7),
        ],
  },
);

HerdRatios _ratios(int bucks, int does, int fawns) =>
    HerdRatios(bucks: bucks, does: does, fawns: fawns);

void main() {
  group("S07-12 AC1: the count's route and where its acres come from", () {
    test('S07-12 AC1: "North Loop · 7.70 miles · 420.00 visible acres", '
        '"Entered, in effect from the beginning"', () {
      final run = _run('a', _day(2026, 8, 12), SurveyTotals.empty);
      expect(
        herdRouteLine(run),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(
        acresSourceLine(run.acres),
        'Entered, in effect from the beginning',
      );
    });

    test('S07-12 AC1: "Entered, in effect from Sep 1, 2026"; a stored date '
        "that isn't a real date, as stored", () {
      final dated = _run(
        'a',
        _day(2026, 9, 12),
        SurveyTotals.empty,
        measurements: const [
          VisibilityMeasurement(
            id: 'm',
            effectiveFrom: '2026-09-01',
            visibleAcres: 380,
          ),
        ],
      );
      expect(
        acresSourceLine(dated.acres),
        'Entered, in effect from Sep 1, 2026',
      );
      final unreadable = _run(
        'b',
        _day(2026, 9, 12),
        SurveyTotals.empty,
        measurements: const [
          VisibilityMeasurement(
            id: 'm',
            effectiveFrom: '2026-02-30',
            visibleAcres: 400,
          ),
        ],
      );
      expect(
        acresSourceLine(unreadable.acres),
        'Entered, in effect from 2026-02-30',
      );
    });

    test('S07-12 AC1: "From 78 visibility readings, measured Jul 20, 2026"; '
        'from the beginning, "…, in effect from the beginning"', () {
      final readings = jsonEncode([
        for (var i = 0; i < 77; i++) [30, 31],
        [23, 24],
      ]);
      final measured = _run(
        'a',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        measurements: [
          VisibilityMeasurement(
            id: 'm',
            effectiveFrom: '2026-07-20',
            routeMiles: 7.7,
            readingsText: readings,
          ),
        ],
      );
      expect(
        herdRouteLine(measured),
        'North Loop · 7.70 miles · 170.30 visible acres',
      );
      expect(
        acresSourceLine(measured.acres),
        'From 78 visibility readings, measured Jul 20, 2026',
      );
      final always = _run(
        'b',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        measurements: [
          VisibilityMeasurement(
            id: 'm',
            routeMiles: 7.7,
            readingsText: jsonEncode([
              [30, 31],
            ]),
          ),
        ],
      );
      expect(
        acresSourceLine(always.acres),
        'From 1 visibility reading, in effect from the beginning',
      );
    });

    test('S07-12 AC1: no visible acres: "· No visible acres" and no source; '
        'no route, or several, "No route"', () {
      final unmeasured = _run(
        'a',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        measurements: const [],
      );
      expect(
        herdRouteLine(unmeasured),
        'North Loop · 7.42 miles · No visible acres',
      );
      expect(acresSourceLine(unmeasured.acres), isNull);
      final none = _run(
        'b',
        _day(2026, 8, 12),
        SurveyTotals.empty,
        featureIds: const {},
      );
      expect(herdRouteLine(none), 'No route');
      expect(acresSourceLine(none.acres), isNull);
    });
  });

  group('S07-12 AC1: the three figures, and why each is absent', () {
    test('S07-12 AC1: "Acres per deer: 15.00", "Bucks to does: 1 : 2.57 (14 '
        'bucks, 36 does)", "Fawns per doe: 0.61"', () {
      final figures = herdFigures([
        _run(
          'a',
          _day(2026, 8, 12),
          _deerCounts(bucks: 14, does: 36, fawns: 22, unidentified: 18),
          measurements: const [
            VisibilityMeasurement(id: 'm', visibleAcres: 1350),
          ],
        ).run,
      ], _deer);
      expect(acresPerDeerLine(figures), 'Acres per deer: 15.00');
      expect(
        bucksToDoesLine(figures.ratios, _whiteTail),
        'Bucks to does: 1 : 2.57 (14 bucks, 36 does)',
      );
      expect(fawnsPerDoeLine(figures.ratios), 'Fawns per doe: 0.61');
    });

    test('S07-12 AC1: absent figures say why: "No deer counted", "No visible '
        'acres for this route", "No route", "3 bucks, 0 does", "No does '
        'identified"; one buck reads "1 buck"', () {
      HerdFigures figures(SeasonRun run) => herdFigures([run.run], _deer);
      expect(
        acresPerDeerLine(
          figures(_run('a', _day(2026, 8, 12), SurveyTotals.empty)),
        ),
        'Acres per deer: No deer counted',
      );
      expect(
        acresPerDeerLine(
          figures(
            _run(
              'b',
              _day(2026, 8, 12),
              _deerCounts(unidentified: 3),
              measurements: const [],
            ),
          ),
        ),
        'Acres per deer: No visible acres for this route',
      );
      expect(
        acresPerDeerLine(
          figures(
            _run(
              'c',
              _day(2026, 8, 12),
              _deerCounts(unidentified: 3),
              featureIds: const {},
            ),
          ),
        ),
        'Acres per deer: No route',
      );
      expect(
        bucksToDoesLine(_ratios(3, 0, 2), _whiteTail),
        'Bucks to does: 3 bucks, 0 does',
      );
      expect(
        fawnsPerDoeLine(_ratios(3, 0, 2)),
        'Fawns per doe: No does identified',
      );
      expect(
        bucksToDoesLine(_ratios(1, 3, 0), _whiteTail),
        'Bucks to does: 1 : 3.00 (1 buck, 3 does)',
      );
      // Zero fawns is a finding.
      expect(fawnsPerDoeLine(_ratios(1, 3, 0)), 'Fawns per doe: 0.00');
    });

    test('S07-12 AC2: acres per deer from some of the counts: "Acres per '
        'deer: 14.00 (from 1 of 2 counts)"', () {
      final figures = herdFigures([
        _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 30)).run,
        _run(
          'b',
          _day(2026, 8, 26),
          _deerCounts(unidentified: 25),
          featureIds: const {},
        ).run,
      ], _deer);
      expect(
        acresPerDeerLine(figures),
        'Acres per deer: 14.00 (from 1 of 2 counts)',
      );
    });
  });

  group("S07-12 AC2: the season's lines", () {
    test('S07-12 AC2: "2026 season · 3 counts · 23.10 miles"; one count, '
        '"1 count"; no miles, left out', () {
      CensusSeason season(List<SeasonRun> runs) =>
          censusSeason(year: 2026, runs: runs, species: _list);
      expect(
        seasonHeading(
          season([
            for (final day in [12, 13, 14])
              _run('r$day', _day(2026, 8, day), SurveyTotals.empty),
          ]),
        ),
        '2026 season · 3 counts · 23.10 miles',
      );
      expect(
        seasonHeading(
          season([_run('a', _day(2026, 8, 12), SurveyTotals.empty)]),
        ),
        '2026 season · 1 count · 7.70 miles',
      );
      expect(
        seasonHeading(
          season([
            _run(
              'a',
              _day(2026, 8, 12),
              SurveyTotals.empty,
              featureIds: const {},
            ),
          ]),
        ),
        '2026 season · 1 count',
      );
    });

    test('S07-12 AC2: "With daylight observations: bucks to does 1 : 2.40; '
        '0.58 fawns per doe"; without the ratio, its two counts; without '
        'does, no fawns per doe', () {
      expect(
        daylightLine(_ratios(40, 96, 56), _whiteTail),
        'With daylight observations: bucks to does 1 : 2.40; 0.58 fawns per '
        'doe',
      );
      expect(
        daylightLine(_ratios(3, 0, 2), _whiteTail),
        'With daylight observations: 3 bucks, 0 does',
      );
      expect(
        daylightLine(_ratios(0, 4, 2), _whiteTail),
        'With daylight observations: 0 bucks, 4 does; 0.50 fawns per doe',
      );
    });

    test('S07-12 AC2: "2025 season · 2 counts: 15.00 acres per deer; bucks '
        'to does 1 : 2.80; 0.57 fawns per doe"; an absent figure left out '
        'with its "; "', () {
      final runs = [
        _run(
          'a',
          _day(2025, 8, 12),
          _deerCounts(bucks: 5, does: 14, fawns: 8, unidentified: 3),
        ).run,
        _run('b', _day(2025, 9, 1), _deerCounts(unidentified: 26)).run,
      ];
      expect(
        lastYearLine(2025, 2, herdFigures(runs, _deer)),
        '2025 season · 2 counts: 15.00 acres per deer; bucks to does 1 : '
        '2.80; 0.57 fawns per doe',
      );
      final noRatios = [
        _run('a', _day(2025, 8, 12), _deerCounts(bucks: 3, fawns: 2)).run,
      ];
      expect(
        lastYearLine(2025, 1, herdFigures(noRatios, _deer)),
        '2025 season · 1 count: 84.00 acres per deer',
      );
      final nothing = [
        _run('a', _day(2025, 8, 12), SurveyTotals.empty, featureIds: {}).run,
      ];
      expect(
        lastYearLine(2025, 1, herdFigures(nothing, _deer)),
        '2025 season · 1 count',
      );
    });
  });

  group("S07-13 AC3: the report's words, from the same functions", () {
    test("S07-13 AC3: the tables' acres per deer value: \"15.00\", \"14.00 "
        '(from 1 of 2 counts)", or the reason it is absent', () {
      final one = herdFigures([
        _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 28)).run,
      ], _deer);
      expect(acresPerDeerValue(one), '15.00');
      final some = herdFigures([
        _run('a', _day(2026, 8, 12), _deerCounts(unidentified: 30)).run,
        _run(
          'b',
          _day(2026, 8, 26),
          _deerCounts(unidentified: 25),
          featureIds: const {},
        ).run,
      ], _deer);
      expect(acresPerDeerValue(some), '14.00 (from 1 of 2 counts)');
      expect(
        acresPerDeerValue(
          herdFigures([
            _run('c', _day(2026, 8, 12), SurveyTotals.empty).run,
          ], _deer),
        ),
        'No deer counted',
      );
      expect(
        acresPerDeerLine(some),
        'Acres per deer: ${acresPerDeerValue(some)}',
      );
    });

    test('S07-13 AC3: readings with no miles at all give the entered acres '
        '(rule 5), so the source says "Entered"; a hog\'s bucks and does '
        'are its boars and sows', () {
      final run = seasonRunOf(
        LoggedRun(
          entryId: 'a',
          date: _day(2026, 8, 12),
          createdAt: _day(2026, 8, 12),
          featureIds: const {'x'},
        ),
        totals: SurveyTotals.empty,
        features: {
          'x': (
            info: const MapFeatureInfo(
              id: 'x',
              type: MapFeatureType.spotlightRoute,
              name: 'No line',
              geometry: null,
            ),
            deleted: false,
          ),
        },
        measurements: {
          'x': [
            VisibilityMeasurement(
              id: 'm',
              visibleAcres: 400,
              readingsText: jsonEncode([
                [30, 31],
              ]),
            ),
          ],
        },
      );
      expect(run.acres.miles, isNull);
      expect(
        acresSourceLine(run.acres),
        'Entered, in effect from the beginning',
      );
      expect(
        bucksToDoesLine(_ratios(2, 1, 0), _list.info('feral_hog')),
        'Bucks to does: 1 : 0.50 (2 boars, 1 sow)',
      );
    });
  });
}
