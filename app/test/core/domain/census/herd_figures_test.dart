// S07-3 AC5 to AC9: CEN-4's herd figures by TPWD's pooled method (D60),
// with design 6.3's worked examples B to H, each number as printed.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';

const _deer = 'white_tailed_deer';

DateTime _day(int year, int month, int day) => DateTime.utc(year, month, day);

/// A survey of white-tailed deer: bucks, does, fawns, unidentified, and
/// [other] classes by key.
SurveyTotals _deerCounts({
  int bucks = 0,
  int does = 0,
  int fawns = 0,
  int unidentified = 0,
  Map<String, int> other = const {},
  Map<String, Map<String, int>> species = const {},
}) => SurveyTotals({
  _deer: {
    'adultMale': bucks,
    'adultFemale': does,
    'young': fawns,
    'unidentified': unidentified,
    ...other,
  },
  ...species,
});

SpotlightRun _run(
  DateTime date,
  SurveyTotals totals, {
  double? acres = 420,
  bool hasRoute = true,
  double? miles,
}) => SpotlightRun(
  date: date,
  hasRoute: hasRoute,
  visibleAcres: acres,
  miles: miles,
  totals: totals,
);

void main() {
  group('S07-3 AC5: design 6.3\'s worked examples', () {
    test('S07-3 AC5: Example B: three runs of 420 acres, 28, 35 and 27 deer: '
        '15.00, 12.00, 15.56; the season 1,260 / 90 = 14.00', () {
      final runs = [
        _run(_day(2026, 8, 12), _deerCounts(unidentified: 28)),
        _run(_day(2026, 8, 26), _deerCounts(unidentified: 35)),
        _run(_day(2026, 9, 9), _deerCounts(unidentified: 27)),
      ];
      expect(
        [
          for (final run in runs) herdFigures([run], _deer).acresPerDeer.text,
        ],
        ['15.00', '12.00', '15.56'],
      );
      final season = herdFigures(runs, _deer);
      expect(season.acresPerDeer.acres, 1260);
      expect(season.acresPerDeer.deer, 90);
      expect(season.acresPerDeer.text, '14.00');
      expect(
        hundredthsText(hundredthsHalfUp(season.acresPerDeer.acres)),
        '1,260.00',
      );
      // Not the average of the runs' own figures (14.19).
      expect(season.acresPerDeer.text, isNot('14.19'));
    });

    test('S07-3 AC5: Example C: 14 bucks, 36 does, 22 fawns, 18 unidentified '
        'give "1 : 2.57" and "0.61"; the 18 are in the 90 and in neither '
        'ratio', () {
      final season = herdFigures([
        _run(
          _day(2026, 8, 12),
          _deerCounts(bucks: 14, does: 36, fawns: 22, unidentified: 18),
          acres: 1260,
        ),
      ], _deer);
      expect(season.deer, 90);
      expect(season.acresPerDeer.text, '14.00');
      expect(season.ratios.bucksToDoesText, '1 : 2.57');
      expect(season.ratios.fawnsPerDoe!.text, '0.61');
      expect(season.ratios.identified, 72);
      expect((season.ratios.bucks, season.ratios.does), (14, 36));
    });

    test('S07-3 AC5: Example D: runs counting 12, 0 and 9: the empty run reads '
        '"No deer counted" and the season is 1,260 / 21 = 60.00', () {
      final runs = [
        _run(_day(2026, 8, 12), _deerCounts(unidentified: 12)),
        _run(_day(2026, 8, 26), SurveyTotals.empty),
        _run(_day(2026, 9, 9), _deerCounts(unidentified: 9)),
      ];
      final empty = herdFigures([runs[1]], _deer).acresPerDeer;
      expect(empty.isPresent, isFalse);
      expect(empty.absence, AcresPerDeerAbsence.noDeerCounted);
      expect(empty.text, isNull);
      expect(empty.value, isNull);
      final season = herdFigures(runs, _deer);
      expect(season.acresPerDeer.text, '60.00');
      expect(season.acresFromSomeRuns, isFalse);
    });

    test('S07-3 AC5: Example E: a run without visible acres: 420 / 30 = 14.00 '
        '"from 1 of 2 counts", with the ratios over both runs', () {
      final runs = [
        _run(
          _day(2026, 8, 12),
          _deerCounts(bucks: 8, does: 15, fawns: 5, unidentified: 2),
        ),
        _run(
          _day(2026, 8, 26),
          _deerCounts(bucks: 4, does: 10, fawns: 6, unidentified: 5),
          acres: null,
          hasRoute: false,
        ),
      ];
      final season = herdFigures(runs, _deer);
      expect(season.acresPerDeer.text, '14.00');
      expect((season.runsWithAcres, season.runCount), (1, 2));
      expect(season.acresFromSomeRuns, isTrue);
      expect(season.deer, 55);
      expect((season.ratios.bucks, season.ratios.does), (12, 25));
      expect(season.ratios.bucksToDoesText, '1 : 2.08');
      expect(season.ratios.fawnsPerDoe!.text, '0.44');
      // The run without a route has no figure of its own.
      expect(
        herdFigures([runs[1]], _deer).acresPerDeer.absence,
        AcresPerDeerAbsence.noRoute,
      );
    });

    test('S07-3 AC5: Example F: measured again from Sep 1: (420 + 420 + 380) '
        '/ (30 + 28 + 25) = 1,220 / 83 = 14.70; next year reads 380', () {
      const measurements = [
        VisibilityMeasurement(id: 'first', visibleAcres: 420),
        VisibilityMeasurement(
          id: 'again',
          effectiveFrom: '2026-09-01',
          visibleAcres: 380,
        ),
      ];
      SpotlightRun run(DateTime date, int deer) => _run(
        date,
        _deerCounts(unidentified: deer),
        acres: runAcres(measurementInEffect(measurements, date)).visibleAcres,
      );
      final runs = [
        run(_day(2026, 8, 10), 30),
        run(_day(2026, 8, 24), 28),
        run(_day(2026, 9, 12), 25),
      ];
      expect([for (final r in runs) r.visibleAcres], [420, 420, 380]);
      final season = herdFigures(runs, _deer);
      expect(season.acresPerDeer.acres, 1220);
      expect(season.acresPerDeer.deer, 83);
      expect(season.acresPerDeer.text, '14.70');
      expect(run(_day(2027, 8, 10), 20).visibleAcres, 380);
    });

    test('S07-3 AC5: Example G: 3 bucks, 0 does, 2 fawns: no bucks-to-does '
        'ratio, both counts kept, and no fawns per doe', () {
      final figures = herdFigures([
        _run(_day(2026, 8, 12), _deerCounts(bucks: 3, fawns: 2)),
      ], _deer);
      expect(figures.ratios.bucksToDoes, isNull);
      expect(figures.ratios.bucksToDoesText, isNull);
      expect((figures.ratios.bucks, figures.ratios.does), (3, 0));
      expect(figures.ratios.fawnsPerDoe, isNull);
      // No bucks either way.
      expect(HerdRatios(bucks: 0, does: 5, fawns: 0).bucksToDoes, isNull);
      // Zero fawns is a finding, 0.00.
      expect(HerdRatios(bucks: 1, does: 5, fawns: 0).fawnsPerDoe!.text, '0.00');
    });

    test('S07-3 AC5: Example H: the season is the one run', () {
      final run = _run(
        _day(2026, 8, 12),
        _deerCounts(bucks: 5, does: 11, fawns: 7, unidentified: 5),
      );
      final season = seasonFigures(runs: [run], speciesKey: _deer, year: 2026);
      final own = herdFigures([run], _deer);
      expect(season.spotlight.acresPerDeer.text, own.acresPerDeer.text);
      expect(season.spotlight.acresPerDeer.text, '15.00');
      expect(
        season.spotlight.ratios.bucksToDoesText,
        own.ratios.bucksToDoesText,
      );
      expect(season.spotlight.runCount, 1);
    });

    test('S07-3 AC5 (O77): the season is the calendar year of the entry\'s '
        'start date: a run on Dec 31 is that year\'s, a harvest on Jan 3 the '
        'next', () {
      final dec31 = _run(_day(2026, 12, 31), _deerCounts(unidentified: 10));
      final jan3 = _run(_day(2027, 1, 3), _deerCounts(unidentified: 7));
      expect(seasonRuns([dec31, jan3], 2026), [dec31]);
      expect(seasonRuns([dec31, jan3], 2027), [jan3]);
      expect(
        seasonFigures(
          runs: [dec31, jan3],
          speciesKey: _deer,
          year: 2026,
        ).spotlight.deer,
        10,
      );
      expect(censusYearOf(_day(2027, 1, 3)), 2027);
      expect(censusYearOf(_day(2026, 12, 31)), 2026);
    });
  });

  group('S07-3 AC6: rounding once, when shown, to two decimals, half up', () {
    test('S07-3 AC6: a ratio of two whole counts in whole-number arithmetic: '
        '1 / 8 gives "0.13", 5 / 8 gives "0.63"', () {
      expect(const CountRatio(1, 8).text, '0.13');
      expect(const CountRatio(5, 8).text, '0.63');
      expect(ratioHundredths(36, 14), 257);
      expect(ratioHundredths(22, 36), 61);
      expect(ratioHundredths(3, 8), 38);
      expect(ratioHundredths(0, 7), 0);
    });

    test('S07-3 AC6: acres per deer rounds its hundredths half up, and a '
        'value just under a half in binary (2.675) still rounds up', () {
      expect(hundredthsHalfUp(2.675), 268);
      expect(twoDecimalsText(2.675), '2.68');
      // 10.70 acres over 4 deer is 2.675.
      final figures = herdFigures([
        _run(_day(2026, 8, 12), _deerCounts(unidentified: 4), acres: 10.7),
      ], _deer);
      expect(figures.acresPerDeer.text, '2.68');
      expect(hundredthsHalfUp(1.005), 101);
      expect(hundredthsHalfUp(14.0), 1400);
      expect(hundredthsHalfUp(1220 / 83), 1470);
      expect(hundredthsHalfUp(0), 0);
      expect(hundredthsHalfUp(1e-7), 0);
      expect(twoDecimalsText(1234567.891), '1,234,567.89');
      expect(() => hundredthsHalfUp(-1), throwsArgumentError);
      expect(() => hundredthsHalfUp(double.infinity), throwsArgumentError);
    });

    test('S07-3 AC6: per-run figures are never averaged: the season is from '
        'the unrounded sums', () {
      // 100 / 3 and 100 / 6 round to 33.33 and 16.67; the season is
      // 200 / 9 = 22.22, not their average 25.00.
      final season = herdFigures([
        _run(_day(2026, 8, 12), _deerCounts(unidentified: 3), acres: 100),
        _run(_day(2026, 8, 26), _deerCounts(unidentified: 6), acres: 100),
      ], _deer);
      expect(season.acresPerDeer.text, '22.22');
    });
  });

  group('S07-3 AC7: a class or species this build doesn\'t know', () {
    test('S07-3 AC7: an unknown class counts in its species\' total, so in '
        'acres per deer, and in no ratio', () {
      final figures = herdFigures([
        _run(
          _day(2026, 8, 12),
          _deerCounts(
            bucks: 2,
            does: 4,
            fawns: 2,
            unidentified: 2,
            other: {'yearling': 4, 'adult': 1},
          ),
          acres: 150,
        ),
      ], _deer);
      expect(figures.deer, 15);
      expect(figures.acresPerDeer.text, '10.00');
      expect(figures.ratios.identified, 8);
      expect(figures.ratios.bucksToDoesText, '1 : 2.00');
      expect(figures.ratios.fawnsPerDoe!.text, '0.50');
    });

    test('S07-3 AC7: an unknown species is in no species\' figures', () {
      final totals = _deerCounts(
        bucks: 1,
        does: 2,
        species: {
          'beaver': {'adultMale': 9, 'adultFemale': 9},
        },
      );
      final figures = herdFigures([
        _run(_day(2026, 8, 12), totals, acres: 30),
      ], _deer);
      expect(figures.deer, 3);
      expect(figures.acresPerDeer.text, '10.00');
      expect((figures.ratios.bucks, figures.ratios.does), (1, 2));
      // The survey's own total still has it.
      expect(totals.total, 21);
    });
  });

  group('S07-3 AC8: the ratios with daylight observations', () {
    final runs = [
      _run(
        _day(2026, 8, 12),
        _deerCounts(bucks: 14, does: 36, fawns: 22, unidentified: 18),
        acres: 1260,
      ),
    ];

    test('S07-3 AC8: over the runs and the year\'s observations together; '
        'density never uses them', () {
      final season = seasonFigures(
        runs: runs,
        observations: [
          IncidentalObservation(
            date: _day(2026, 9, 1),
            totals: _deerCounts(bucks: 6, does: 12, fawns: 4),
          ),
          // Another year's: not in 2026.
          IncidentalObservation(
            date: _day(2027, 1, 2),
            totals: _deerCounts(bucks: 50),
          ),
        ],
        speciesKey: _deer,
        year: 2026,
      );
      expect(season.spotlight.acresPerDeer.text, '14.00');
      expect(season.spotlight.ratios.bucksToDoesText, '1 : 2.57');
      final daylight = season.withDaylight!;
      expect((daylight.bucks, daylight.does, daylight.fawns), (20, 48, 26));
      expect(daylight.bucksToDoesText, '1 : 2.40');
      expect(daylight.fawnsPerDoe!.text, '0.54');
    });

    test('S07-3 AC8: absent when the year has no observation', () {
      expect(
        seasonFigures(runs: runs, speciesKey: _deer, year: 2026).withDaylight,
        isNull,
      );
      expect(
        seasonFigures(
          runs: runs,
          observations: [
            IncidentalObservation(
              date: _day(2025, 9, 1),
              totals: _deerCounts(does: 3),
            ),
          ],
          speciesKey: _deer,
          year: 2026,
        ).withDaylight,
        isNull,
      );
    });
  });

  group('S07-3 AC9: a season\'s miles', () {
    test('S07-3 AC9: its runs\' miles added up, runs without miles adding '
        'nothing', () {
      expect(
        seasonMiles([
          _run(_day(2026, 8, 12), SurveyTotals.empty, miles: 7.7),
          _run(_day(2026, 8, 26), SurveyTotals.empty),
          _run(_day(2026, 9, 9), SurveyTotals.empty, miles: 7.7),
          _run(_day(2026, 9, 23), SurveyTotals.empty, miles: 7.7),
        ]),
        closeTo(23.1, 1e-9),
      );
      expect(twoDecimalsText(7.7 + 7.7 + 7.7), '23.10');
      expect(
        seasonMiles([_run(_day(2026, 8, 12), SurveyTotals.empty)]),
        isNull,
      );
      expect(seasonMiles(const []), isNull);
    });
  });

  test('S07-3 AC5: with no run at all, acres per deer is absent, no route', () {
    final figures = herdFigures(const [], _deer);
    expect(figures.runCount, 0);
    expect(figures.acresPerDeer.absence, AcresPerDeerAbsence.noRoute);
    final noAcres = herdFigures([
      _run(_day(2026, 8, 12), _deerCounts(unidentified: 5), acres: null),
    ], _deer);
    expect(noAcres.acresPerDeer.absence, AcresPerDeerAbsence.noVisibleAcres);
  });
}
