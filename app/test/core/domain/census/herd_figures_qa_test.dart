// QA for S07-3's herd figures (`herd_figures.dart`): the year's edges as
// local times, absent figures, TPWD's own printed ratios, rounding at the
// half, and two deer species kept apart (D60, O77, Q252).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';

const _deer = 'white_tailed_deer';
const _mule = 'mule_deer';

SurveyTotals _deerCounts({
  int bucks = 0,
  int does = 0,
  int fawns = 0,
  int unidentified = 0,
  String species = _deer,
}) => SurveyTotals({
  species: {
    'adultMale': bucks,
    'adultFemale': does,
    'young': fawns,
    'unidentified': unidentified,
  },
});

SpotlightRun _run(
  DateTime date,
  SurveyTotals totals, {
  double? acres = 420,
  bool hasRoute = true,
}) => SpotlightRun(
  date: date,
  hasRoute: hasRoute,
  visibleAcres: acres,
  totals: totals,
);

void main() {
  group('QA S07-3 AC5 (round 1): the census year at its edges (O77)', () {
    test('QA S07-3 AC5 (round 1): a run started at 11:40 PM on Dec 31, as a '
        'local time, is that year\'s; one at 12:30 AM on Jan 1 and a record '
        'on Jan 3 are the next year\'s, in any time zone', () {
      final dec31 = _run(
        DateTime(2026, 12, 31, 23, 40),
        _deerCounts(unidentified: 10),
      );
      final jan1 = _run(DateTime(2027, 1, 1, 0, 30), _deerCounts(does: 4));
      final jan3 = _run(DateTime(2027, 1, 3), _deerCounts(bucks: 2));
      expect(censusYearOf(DateTime(2026, 12, 31, 23, 40)), 2026);
      expect(censusYearOf(DateTime(2027, 1, 1, 0, 30)), 2027);
      expect(censusYearOf(DateTime(2027, 1, 3)), 2027);
      expect(seasonRuns([dec31, jan1, jan3], 2026), [dec31]);
      expect(seasonRuns([dec31, jan1, jan3], 2027), [jan1, jan3]);
      final season2026 = seasonFigures(
        runs: [dec31, jan1, jan3],
        speciesKey: _deer,
        year: 2026,
      );
      expect(season2026.spotlight.deer, 10);
      expect(season2026.spotlight.runCount, 1);
      final season2027 = seasonFigures(
        runs: [dec31, jan1, jan3],
        observations: [
          IncidentalObservation(
            date: DateTime(2026, 12, 31, 23, 59),
            totals: _deerCounts(bucks: 9, does: 9),
          ),
        ],
        speciesKey: _deer,
        year: 2027,
      );
      expect(season2027.spotlight.deer, 6);
      // The Dec 31 observation is 2026's, so 2027 has no daylight line.
      expect(season2027.withDaylight, isNull);
    });
  });

  group('QA S07-3 AC5 (round 1): absent figures', () {
    test('QA S07-3 AC5 (round 1): zero deer on every run: "No deer counted", '
        'no ratio, and the deer and acres kept', () {
      final figures = herdFigures([
        _run(DateTime.utc(2026, 8, 12), SurveyTotals.empty),
        _run(DateTime.utc(2026, 8, 26), _deerCounts()),
      ], _deer);
      expect(figures.deer, 0);
      expect(figures.acresPerDeer.absence, AcresPerDeerAbsence.noDeerCounted);
      expect(figures.acresPerDeer.acres, 840);
      expect(figures.acresPerDeer.text, isNull);
      expect(figures.ratios.bucksToDoes, isNull);
      expect(figures.ratios.fawnsPerDoe, isNull);
      expect(figures.ratios.identified, 0);
    });

    test('QA S07-3 AC5 (round 1): only unidentified deer: acres per deer '
        'from all of them, and neither ratio', () {
      final figures = herdFigures([
        _run(DateTime.utc(2026, 8, 12), _deerCounts(unidentified: 30)),
      ], _deer);
      expect(figures.acresPerDeer.text, '14.00');
      expect(figures.ratios.identified, 0);
      expect(figures.ratios.bucksToDoesText, isNull);
      expect(figures.ratios.fawnsPerDoe, isNull);
    });

    test('QA S07-3 AC5 (round 1): zero does with fawns: "No does identified" '
        '(no fawns per doe); zero bucks with does: no bucks to does, but '
        'fawns per doe', () {
      final noDoes = herdFigures([
        _run(DateTime.utc(2026, 8, 12), _deerCounts(bucks: 3, fawns: 2)),
      ], _deer).ratios;
      expect(noDoes.fawnsPerDoe, isNull);
      final noBucks = herdFigures([
        _run(DateTime.utc(2026, 8, 12), _deerCounts(does: 8, fawns: 5)),
      ], _deer).ratios;
      expect(noBucks.bucksToDoes, isNull);
      expect(noBucks.fawnsPerDoe!.text, '0.63');
    });

    test('QA S07-3 AC5 (round 1): no route on any run is "No route"; a route '
        'without acres beside a run with no route is "No visible acres for '
        'this route"', () {
      expect(
        herdFigures([
          _run(
            DateTime.utc(2026, 8, 12),
            _deerCounts(unidentified: 5),
            acres: null,
            hasRoute: false,
          ),
        ], _deer).acresPerDeer.absence,
        AcresPerDeerAbsence.noRoute,
      );
      expect(
        herdFigures([
          _run(
            DateTime.utc(2026, 8, 12),
            _deerCounts(unidentified: 5),
            acres: null,
            hasRoute: false,
          ),
          _run(
            DateTime.utc(2026, 8, 26),
            _deerCounts(unidentified: 5),
            acres: null,
          ),
        ], _deer).acresPerDeer.absence,
        AcresPerDeerAbsence.noVisibleAcres,
      );
    });

    test('QA S07-3 AC5 (round 1): a run with acres and no deer still adds '
        'its acres beside a run without acres (Examples D and E together)', () {
      final figures = herdFigures([
        _run(DateTime.utc(2026, 8, 12), _deerCounts(unidentified: 21)),
        _run(DateTime.utc(2026, 8, 26), SurveyTotals.empty),
        _run(
          DateTime.utc(2026, 9, 9),
          _deerCounts(unidentified: 50),
          acres: null,
          hasRoute: false,
        ),
      ], _deer);
      // (420 + 420) / 21; the 50 deer without acres are in no density.
      expect(figures.acresPerDeer.text, '40.00');
      expect((figures.runsWithAcres, figures.runCount), (2, 3));
      expect(figures.acresFromSomeRuns, isTrue);
      expect(figures.deer, 71);
    });
  });

  group('QA S07-3 AC6 (round 1): TPWD\'s printed ratios and the half', () {
    test('QA S07-3 AC6 (round 1): Appendix M\'s 50 / 20 = 2.50 and 30 / 50 = '
        '0.60; Appendix L\'s 179 / 71 = 2.52, and 107 / 179 rounds to 0.60 '
        '(TPWD cuts it to 0.59, design 5)', () {
      final appendixM = HerdRatios(bucks: 20, does: 50, fawns: 30);
      expect(appendixM.bucksToDoesText, '1 : 2.50');
      expect(appendixM.fawnsPerDoe!.text, '0.60');
      final appendixL = HerdRatios(bucks: 71, does: 179, fawns: 107);
      expect(appendixL.bucksToDoesText, '1 : 2.52');
      expect(appendixL.fawnsPerDoe!.text, '0.60');
    });

    test('QA S07-3 AC6 (round 1): a ratio exactly at a half rounds up, just '
        'under it rounds down', () {
      expect(ratioHundredths(1, 200), 1); // 0.005
      expect(ratioHundredths(1, 201), 0); // 0.004975...
      expect(ratioHundredths(1, 8), 13); // 0.125
      expect(ratioHundredths(5, 8), 63); // 0.625
      expect(ratioHundredths(3, 400), 1); // 0.0075
      expect(ratioHundredths(9999, 1), 999900);
      // Halves whose quotient as a double sits just under them, and
      // hundredths whose double times 100 sits just under a whole number:
      // only whole-number arithmetic gets every one.
      expect(ratioHundredths(57, 200), 29); // 0.285
      expect(ratioHundredths(29, 200), 15); // 0.145
      expect(ratioHundredths(29, 100), 29); // 0.29
      expect(ratioHundredths(1, 3), 33);
      expect(ratioHundredths(2, 3), 67);
      expect(() => ratioHundredths(1, 0), throwsArgumentError);
    });

    test('QA S07-3 AC6 (round 1): acres per deer of 1 / 8 and 5 / 8 acres '
        'show "0.13" and "0.63"; values whose binary form sits under a half '
        'still round up', () {
      String acresPerDeer(double acres, int deer) => herdFigures([
        _run(
          DateTime.utc(2026, 8, 12),
          _deerCounts(unidentified: deer),
          acres: acres,
        ),
      ], _deer).acresPerDeer.text!;
      expect(acresPerDeer(1, 8), '0.13');
      expect(acresPerDeer(5, 8), '0.63');
      expect(acresPerDeer(10.7, 4), '2.68');
      for (final (value, hundredths) in [
        (0.005, 1),
        (0.015, 2),
        (1.115, 112),
        (8.345, 835),
        (10.075, 1008),
        (2.6749999, 267),
        (2.665, 267),
        (14.994999, 1499),
        (14.995, 1500),
        (99999.995, 10000000),
      ]) {
        expect(hundredthsHalfUp(value), hundredths, reason: '$value');
      }
      expect(twoDecimalsText(9999999.995), '10,000,000.00');
    });
  });

  group('QA S07-3 AC5 (round 1): two deer species are never added together '
      '(D60, Q252)', () {
    test('QA S07-3 AC5 (round 1): white-tailed and mule deer on one run each '
        'have their own deer, ratios and acres per deer over the same '
        'acres', () {
      final totals = SurveyTotals({
        _deer: {'adultMale': 4, 'adultFemale': 10, 'young': 6},
        _mule: {'adultMale': 1, 'adultFemale': 2, 'unidentified': 1},
      });
      final run = _run(DateTime.utc(2026, 8, 12), totals);
      final whiteTailed = herdFigures([run], _deer);
      final mule = herdFigures([run], _mule);
      expect(whiteTailed.deer, 20);
      expect(whiteTailed.acresPerDeer.text, '21.00');
      expect(whiteTailed.ratios.bucksToDoesText, '1 : 2.50');
      expect(mule.deer, 4);
      expect(mule.acresPerDeer.text, '105.00');
      expect(mule.ratios.bucksToDoesText, '1 : 2.00');
      expect(mule.ratios.fawnsPerDoe!.text, '0.00');
      // A species not counted on the run: its acres count, no deer.
      expect(
        herdFigures([run], 'axis_deer').acresPerDeer.absence,
        AcresPerDeerAbsence.noDeerCounted,
      );
    });
  });
}
