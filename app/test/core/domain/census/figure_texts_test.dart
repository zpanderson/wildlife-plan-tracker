// S07-13 AC3, AC8: the herd figures' words as the report prints them (and
// S07-12's Entry screen, from the same functions): each figure with its
// label or the reason it is absent, a season's heading, last year's line,
// the ratios with daylight observations, and where a route's visible
// acres come from (design 6.3, 6.7; the backlog's "Texts and labels",
// "The herd figures").
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/figure_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';

import '../../../support/census_report_fixtures.dart';

/// A run on [day] of Aug 2026 with [acres] and white-tailed deer by class.
SpotlightRun _run(
  int day,
  double? acres,
  int bucks,
  int does,
  int fawns, [
  int unidentified = 0,
  bool hasRoute = true,
]) => SpotlightRun(
  date: DateTime.utc(2026, 8, day),
  hasRoute: hasRoute,
  visibleAcres: acres,
  miles: acres == null ? null : 7.7,
  totals: SurveyTotals({
    whitetail: {
      CensusClassKeys.adultMale: bucks,
      CensusClassKeys.adultFemale: does,
      CensusClassKeys.young: fawns,
      CensusClassKeys.unidentified: unidentified,
    },
  }),
);

void main() {
  final species = resolveSpecies(whitetail, bundledSpecies);

  group('S07-13 AC3: the figures\' lines', () {
    test('S07-13 AC3: Example B and C: "Acres per deer: 14.00", "Bucks to '
        'does: 1 : 2.57 (14 bucks, 36 does)", "Fawns per doe: 0.61"', () {
      final season = herdFigures([
        _run(12, 420, 4, 10, 6, 8),
        _run(26, 420, 5, 14, 8, 8),
        _run(30, 420, 5, 12, 8, 2),
      ], whitetail);
      expect(acresPerDeerLine(season), 'Acres per deer: 14.00');
      expect(
        bucksToDoesLine(species, season.ratios),
        'Bucks to does: 1 : 2.57 (14 bucks, 36 does)',
      );
      expect(fawnsPerDoeLine(season.ratios), 'Fawns per doe: 0.61');
    });

    test('S07-13 AC3: an absent figure says why: "No deer counted", "No '
        'visible acres for this route", "No route"; "Bucks to does: 3 '
        'bucks, 0 does" and "Fawns per doe: No does identified" (Example '
        'G); "1 buck, 1 doe"', () {
      expect(
        acresPerDeerLine(herdFigures([_run(12, 420, 0, 0, 0)], whitetail)),
        'Acres per deer: No deer counted',
      );
      expect(
        acresPerDeerLine(herdFigures([_run(12, null, 1, 1, 0)], whitetail)),
        'Acres per deer: No visible acres for this route',
      );
      expect(
        acresPerDeerLine(
          herdFigures([_run(12, null, 1, 1, 0, 0, false)], whitetail),
        ),
        'Acres per deer: No route',
      );
      final g = herdFigures([_run(12, 420, 3, 0, 2)], whitetail);
      expect(
        bucksToDoesLine(species, g.ratios),
        'Bucks to does: 3 bucks, 0 does',
      );
      expect(fawnsPerDoeLine(g.ratios), 'Fawns per doe: No does identified');
      final one = herdFigures([_run(12, 420, 1, 1, 0)], whitetail);
      expect(
        bucksToDoesLine(species, one.ratios),
        'Bucks to does: 1 : 1.00 (1 buck, 1 doe)',
      );
      expect(fawnsPerDoeLine(one.ratios), 'Fawns per doe: 0.00');
    });

    test('S07-13 AC3: Example E: "Acres per deer: 14.00 (from 1 of 2 '
        'counts)"', () {
      final e = herdFigures([
        _run(12, 420, 0, 0, 0, 30),
        _run(26, null, 4, 10, 0, 11, false),
      ], whitetail);
      expect(acresPerDeerValue(e), '14.00 (from 1 of 2 counts)');
      expect(acresPerDeerLine(e), 'Acres per deer: 14.00 (from 1 of 2 counts)');
    });

    test('S07-13 AC3: a species with no "deer" labels counts males and '
        'females', () {
      final hog = resolveSpecies(feralHog, bundledSpecies);
      final custom = resolveSpecies(
        'custom.1',
        bundledSpecies,
        custom: const {
          'custom.1': PropertySpeciesChoice(
            key: 'custom.1',
            name: 'Red stag',
            group: 'other',
          ),
        },
      );
      const ratios = HerdRatios(bucks: 2, does: 1, fawns: 0);
      expect(
        bucksToDoesLine(hog, ratios),
        'Bucks to does: 1 : 0.50 (2 boars, 1 sow)',
      );
      expect(
        bucksToDoesLine(custom, ratios),
        'Bucks to does: 1 : 0.50 (2 males, 1 female)',
      );
    });
  });

  group("S07-13 AC3, AC8: the season's heading and last year's line", () {
    test('S07-13 AC3: "2026 season · 3 counts · 23.10 miles"; "1 count"; '
        'no miles left out', () {
      expect(
        seasonHeading(2026, 3, 23.1),
        '2026 season · 3 counts · 23.10 miles',
      );
      expect(seasonHeading(2026, 1, null), '2026 season · 1 count');
    });

    test('S07-13 AC8: "2025 season · 2 counts: 14.48 acres per deer; bucks '
        'to does 1 : 2.80; 0.57 fawns per doe"; an absent figure left out '
        'with its "; "; every one absent, the counts alone', () {
      final last = herdFigures([
        _run(20, 420, 5, 14, 8, 3),
        _run(27, 420, 5, 14, 8, 1),
      ], whitetail);
      expect(
        lastYearLine(2025, last),
        '2025 season · 2 counts: 14.48 acres per deer; bucks to does 1 : '
        '2.80; 0.57 fawns per doe',
      );
      expect(
        lastYearLine(2025, herdFigures([_run(20, 420, 3, 0, 2)], whitetail)),
        '2025 season · 1 count: 84.00 acres per deer',
      );
      expect(
        lastYearLine(
          2025,
          herdFigures([_run(20, null, 3, 0, 2, 0, false)], whitetail),
        ),
        '2025 season · 1 count',
      );
    });
  });

  group('S07-13 AC3: the ratios with daylight observations', () {
    test('S07-13 AC3: "With daylight observations: bucks to does 1 : 2.50; '
        '0.63 fawns per doe"; one ratio absent, left out; both absent, the '
        'bucks and does counted', () {
      expect(
        withDaylightLine(
          species,
          const HerdRatios(bucks: 16, does: 40, fawns: 25),
        ),
        'With daylight observations: bucks to does 1 : 2.50; 0.63 fawns per '
        'doe',
      );
      expect(
        withDaylightLine(
          species,
          const HerdRatios(bucks: 0, does: 4, fawns: 1),
        ),
        'With daylight observations: 0.25 fawns per doe',
      );
      expect(
        withDaylightLine(
          species,
          const HerdRatios(bucks: 3, does: 0, fawns: 0),
        ),
        'With daylight observations: 3 bucks, 0 does',
      );
    });
  });

  group("S07-13 AC3: where a route's visible acres come from", () {
    test('S07-13 AC3: "Entered, in effect from the beginning", "Entered, in '
        'effect from Sep 1, 2026", "From 78 visibility readings, measured '
        'Jul 20, 2026"; a stored date that isn\'t a real date, as stored; '
        'none without acres', () {
      expect(
        acresSourceLine(runAcres(measurementOf('m1', acres: 420))),
        'Entered, in effect from the beginning',
      );
      expect(
        acresSourceLine(
          runAcres(measurementOf('m2', from: '2026-09-01', acres: 380)),
        ),
        'Entered, in effect from Sep 1, 2026',
      );
      expect(
        acresSourceLine(
          runAcres(measurementOf('m3', from: '2026-02-30', acres: 400)),
        ),
        'Entered, in effect from 2026-02-30',
      );
      final readings =
          '[${List.filled(78, '[30, 31]').join(', ')}]'; // 78 readings
      expect(
        acresSourceLine(
          runAcres(
            measurementOf('m4', from: '2026-07-20', readings: readings),
            mappedLengthMeters: 12000,
          ),
        ),
        'From 78 visibility readings, measured Jul 20, 2026',
      );
      expect(
        acresSourceLine(
          runAcres(measurementOf('m5', readings: '[[30, 31]]', miles: 7.7)),
        ),
        'From 1 visibility reading, in effect from the beginning',
      );
      // Readings without miles: the entered acres apply (rule 5).
      expect(
        acresSourceLine(
          runAcres(measurementOf('m6', readings: '[[30, 31]]', acres: 400)),
        ),
        'Entered, in effect from the beginning',
      );
      expect(acresSourceLine(runAcres(null)), isNull);
      expect(acresSourceLine(runAcres(measurementOf('m7'))), isNull);
    });
  });
}
