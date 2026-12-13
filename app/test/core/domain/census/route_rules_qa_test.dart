// QA for S07-3's route rules (`route_rules.dart`): TPWD's formula as
// Appendix L prints it, the measurement in effect on a local date, and
// readings that add up to no yards at all.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';

void main() {
  group('QA S07-3 AC4 (round 1): TPWD\'s formula', () {
    test('QA S07-3 AC4 (round 1): "Total yards of visibilities / number of '
        '1/10 mile stops + 1 x miles x 1,760 / 4,840": 77 stops are 78 '
        'readings, not 77', () {
      // Appendix L's example: 4,744 yards on a 7.7-mile line.
      final readings = [
        for (var i = 0; i < 78; i++) (left: i < 64 ? 61 : 60, right: 0),
      ];
      final acres = visibleAcresFromReadings(readings, 7.7);
      expect(acres, closeTo(4744 / 78 * 7.7 * 1760 / 4840, 1e-9));
      expect(twoDecimalsText(acres), '170.30');
      // Dividing by the 77 stops alone would give 172.51.
      expect(twoDecimalsText(4744 / 77 * 7.7 * 1760 / 4840), '172.51');
      // Left and right are both in each reading's width.
      expect(
        visibleAcresFromReadings(const [
          (left: 150, right: 50),
          (left: 50, right: 150),
        ], 1),
        closeTo(200 * 1760 / 4840, 1e-9),
      );
    });

    test('QA S07-3 AC4 (round 1): with readings, the measurement\'s '
        'route_miles win over the mapped length; with neither miles, the '
        'entered acres', () {
      const measurement = VisibilityMeasurement(
        id: 'm',
        readingsText: '[[100, 100], [100, 100]]',
        routeMiles: 2,
        visibleAcres: 999,
      );
      final withMiles = runAcres(measurement, mappedLengthMeters: 1609.344);
      expect(withMiles.miles, 2);
      expect(withMiles.visibleAcres, closeTo(200 * 2 * 1760 / 4840, 1e-9));
      const noMiles = VisibilityMeasurement(
        id: 'n',
        readingsText: '[[100, 100]]',
        visibleAcres: 420,
      );
      expect(runAcres(noMiles).visibleAcres, 420);
      expect(runAcres(noMiles).miles, isNull);
      expect(runAcres(null).visibleAcres, isNull);
    });
  });

  group('QA S07-3 AC3 (round 1): the measurement in effect on a local '
      'date', () {
    test('QA S07-3 AC3 (round 1): a run started at 12:30 AM local on the day '
        'a measurement starts uses it; one at 11:40 PM the day before does '
        'not', () {
      const rows = [
        VisibilityMeasurement(id: 'first', visibleAcres: 420),
        VisibilityMeasurement(
          id: 'again',
          effectiveFrom: '2026-09-01',
          visibleAcres: 380,
        ),
      ];
      expect(
        measurementInEffect(rows, DateTime(2026, 9, 1, 0, 30))!.id,
        'again',
      );
      expect(
        measurementInEffect(rows, DateTime(2026, 8, 31, 23, 40))!.id,
        'first',
      );
    });
  });

  group('QA S07-3 AC4 (round 1): readings of no yards', () {
    test('QA S07-3 AC4 (round 1, as built, observation 2): readings that are '
        'all 0 yards give 0 visible acres, and acres per deer "0.00", not an '
        'absent figure', () {
      const measurement = VisibilityMeasurement(
        id: 'm',
        readingsText: '[[0, 0], [0, 0]]',
        routeMiles: 7.7,
      );
      expect(measurement.saysNothing, isFalse);
      final acres = runAcres(measurement).visibleAcres;
      expect(acres, 0);
      final figures = herdFigures([
        SpotlightRun(
          date: DateTime.utc(2026, 8, 12),
          hasRoute: true,
          visibleAcres: acres,
          totals: SurveyTotals({
            'white_tailed_deer': {'unidentified': 12},
          }),
        ),
      ], 'white_tailed_deer');
      expect(figures.acresPerDeer.isPresent, isTrue);
      expect(figures.acresPerDeer.text, '0.00');
    });
  });
}
