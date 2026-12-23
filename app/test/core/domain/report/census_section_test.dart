// S07-13: the year's census in the report's model (core/domain/report/
// census_section.dart; RPT-2 section 5, CEN-4; D37, D51, D52, D60; census
// design 6.7): present with a live survey or harvest record and absent
// without (AC2), a past year read with that year's shapes and
// measurements (AC4), census entries marked "See Census." in the model
// (AC7), last year's spotlight figures (AC8), and the advice that applies
// (AC9). The blocks are tested in report_layout_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/harvest.dart'
    show harvestRecordLines;
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_section.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';

DateTime _d(int year, int month, int day) => DateTime.utc(year, month, day);

void main() {
  final route = routeFeature('r1');
  final entered = {
    'r1': [measurementOf('m1', acres: 420, miles: 7.7)],
  };

  /// A spotlight count [id] on [date] on route r1 with [counts].
  (ReportEntry, ReportSurvey) count(
    String id,
    DateTime date,
    Map<(String, String), int> counts, {
    List<String> featureIds = const ['r1'],
  }) => (
    censusEntry(id, date, featureIds: featureIds),
    surveyOf(id, date, counts: counts, featureIds: featureIds),
  );

  group('S07-13 AC2: the section is in the model when the year has a '
      'live survey or harvest record', () {
    test('S07-13 AC2: a count gives ReportSection.census after "Work by '
        'activity", in the model and the build\'s sections', () {
      final (entry, survey) = count('e1', _d(2026, 8, 12), deer(4, 10, 6, 8));
      final report = censusReportOf(
        entries: [entry],
        surveys: [survey],
        features: [route],
        measurements: entered,
      );
      expect(report.census, isNotNull);
      expect(report.sections, [
        ReportSection.form,
        ReportSection.cover,
        ReportSection.summary,
        ReportSection.work,
        ReportSection.census,
        // S13-3 (2026-12-23): the route is on the year's map.
        ReportSection.map,
      ]);
    });

    test('S07-13 AC2: a harvest record alone gives the section', () {
      final report = censusReportOf(
        entries: [censusEntry('h1', _d(2026, 1, 10))],
        harvests: [harvestOf('h1', _d(2026, 1, 10))],
      );
      expect(report.sections, contains(ReportSection.census));
      expect(report.census!.harvests, hasLength(1));
      expect(report.census!.runs, isEmpty);
    });

    test('S07-13 AC2: with none the section is absent (D52): a census entry '
        'with no record, a deleted survey, last year\'s count, and a record '
        'whose entry isn\'t among the year\'s live entries', () {
      final deleted = surveyOf('e2', _d(2026, 8, 12));
      final report = censusReportOf(
        entries: [
          censusEntry('e1', _d(2026, 8, 12)),
          censusEntry('e2', _d(2026, 8, 12)),
        ],
        surveys: [
          ReportSurvey(
            survey: CensusSurveyInfo(
              stamps: CensusRowStamps(
                id: deleted.survey.id,
                createdAt: deleted.survey.stamps.createdAt,
                createdBy: 'local:test-user',
                updatedAt: deleted.survey.stamps.updatedAt,
                updatedBy: 'local:test-user',
                deletedAt: _d(2026, 9, 1),
              ),
              propertyId: 'property-1',
              logEntryId: 'e2',
              method: CensusMethods.spotlight,
            ),
            date: _d(2026, 8, 12),
          ),
          surveyOf('last', _d(2025, 8, 12)),
          surveyOf('gone', _d(2026, 8, 13)),
        ],
        harvests: [harvestOf('gone-too', _d(2026, 1, 3))],
      );
      expect(report.census, isNull);
      expect(report.sections, isNot(contains(ReportSection.census)));
      expect(report.sections, contains(ReportSection.work));
    });

    test('S07-13 AC2: a count that crosses midnight is in the year it '
        'started: Dec 31, 2026 10:40 PM to 12:50 AM is 2026\'s, a deer taken '
        'on Jan 3, 2027 is 2027\'s (O77, O78)', () {
      final night = surveyOf(
        'e1',
        _d(2026, 12, 31),
        startMinute: 22 * 60 + 40,
        endMinute: 50,
        counts: deer(1, 2, 0),
      );
      final inputs = [censusEntry('e1', _d(2026, 12, 31))];
      final y2026 = censusReportOf(
        entries: inputs,
        surveys: [night],
        today: _d(2027, 1, 5),
      );
      expect(y2026.census!.runs.single.record.date, _d(2026, 12, 31));
      final y2027 = censusReportOf(
        entries: [censusEntry('h1', _d(2027, 1, 3))],
        surveys: [night],
        harvests: [harvestOf('h1', _d(2027, 1, 3))],
        year: 2027,
        today: _d(2027, 1, 5),
      );
      expect(y2027.census!.runs, isEmpty);
      expect(y2027.census!.lastYearRuns, hasLength(1));
      expect(y2027.census!.harvests, hasLength(1));
    });
  });

  group('S07-13 AC3: the parts of the model', () {
    test('S07-13 AC3: the year\'s surveys by kind and date: counts, '
        'observations, other surveys (a method this build doesn\'t know '
        'among them), harvest records', () {
      final report = censusReportOf(
        entries: [
          for (final (id, day) in [
            ('c2', 26),
            ('c1', 12),
            ('o1', 3),
            ('x1', 5),
            ('x2', 6),
            ('h1', 10),
          ])
            censusEntry(id, _d(2026, 8, day)),
        ],
        surveys: [
          surveyOf('c2', _d(2026, 8, 26)),
          surveyOf('c1', _d(2026, 8, 12)),
          surveyOf('o1', _d(2026, 8, 3), method: CensusMethods.incidental),
          surveyOf('x1', _d(2026, 8, 5), method: CensusMethods.custom),
          surveyOf('x2', _d(2026, 8, 6), method: 'cameraSurvey'),
        ],
        harvests: [harvestOf('h1', _d(2026, 8, 10))],
      );
      final census = report.census!;
      expect([for (final r in census.runs) r.record.entryId], ['c1', 'c2']);
      expect([for (final o in census.observations) o.entryId], ['o1']);
      expect([for (final o in census.otherSurveys) o.entryId], ['x1', 'x2']);
      expect([for (final h in census.harvests) h.harvest.entryId], ['h1']);
      expect(census.entryIds, {'c1', 'c2', 'o1', 'x1', 'x2', 'h1'});
    });

    test("S07-13 AC3: Example B's runs and season through S07-3's "
        'functions: 15.00, 12.00 and 15.56; the season 1,260 acres over 90 '
        'deer, 14.00; one route line, 7.70 miles and 420.00 acres', () {
      final runs = [
        count('e1', _d(2026, 8, 12), deer(4, 10, 6, 8)),
        count('e2', _d(2026, 8, 26), deer(5, 14, 8, 8)),
        count('e3', _d(2026, 9, 9), deer(5, 12, 8, 2)),
      ];
      final census = censusReportOf(
        entries: [for (final (e, _) in runs) e],
        surveys: [for (final (_, s) in runs) s],
        features: [route],
        measurements: entered,
      ).census!;
      final figures = census.deer.single;
      expect(figures.species.key, whitetail);
      expect(
        [for (final f in figures.runs) f.acresPerDeer.text],
        ['15.00', '12.00', '15.56'],
      );
      final season = figures.season.spotlight;
      expect(season.acresPerDeer.acres, 1260);
      expect(season.acresPerDeer.deer, 90);
      expect(season.acresPerDeer.text, '14.00');
      expect(season.ratios.bucksToDoesText, '1 : 2.57');
      expect(season.ratios.fawnsPerDoe?.text, '0.61');
      expect(census.seasonMiles, closeTo(23.1, 1e-9));
      expect(census.routes, hasLength(1));
      expect(census.routes.single.name, 'North Loop');
      expect(census.routes.single.acres.visibleAcres, 420);
      expect(census.routes.single.acres.miles, 7.7);
    });

    test('S07-13 AC3: each deer species counted has its own figures, most '
        'first (Q252); with none counted, the main species (white-tailed '
        'deer); other species have none', () {
      final mixed = count('e1', _d(2026, 8, 12), {
        ...deer(1, 2, 1, 0, muleDeer),
        ...deer(2, 3, 1, 4),
        (feralHog, CensusClassKeys.unidentified): 9,
      });
      final both = censusReportOf(
        entries: [mixed.$1],
        surveys: [mixed.$2],
        features: [route],
        measurements: entered,
      ).census!;
      expect([for (final f in both.deer) f.species.key], [whitetail, muleDeer]);
      final hogsOnly = count('e1', _d(2026, 8, 12), {
        (feralHog, CensusClassKeys.unidentified): 9,
      });
      final none = censusReportOf(
        entries: [hogsOnly.$1],
        surveys: [hogsOnly.$2],
        features: [route],
        measurements: entered,
      ).census!;
      expect([for (final f in none.deer) f.species.key], [whitetail]);
      expect(
        none.deer.single.season.spotlight.acresPerDeer.absence,
        AcresPerDeerAbsence.noDeerCounted,
      );
    });

    test('S07-13 AC3: routes: one line for each measurement the runs read, '
        'by name; a run with no route or several routes reads no acres', () {
      final creek = routeFeature('r2', name: 'Creek Road', first: lineOf(5));
      final runs = [
        count('e1', _d(2026, 8, 10), deer(1, 1, 0)),
        count('e2', _d(2026, 9, 12), deer(1, 1, 0)),
        count('e3', _d(2026, 8, 11), deer(1, 1, 0), featureIds: ['r2']),
        count('e4', _d(2026, 8, 13), deer(1, 1, 0), featureIds: []),
        count('e5', _d(2026, 8, 14), deer(1, 1, 0), featureIds: ['r1', 'r2']),
      ];
      final census = censusReportOf(
        entries: [for (final (e, _) in runs) e],
        surveys: [for (final (_, s) in runs) s],
        features: [route, creek],
        measurements: {
          'r1': [
            measurementOf('m1', acres: 420),
            measurementOf('m2', from: '2026-09-01', acres: 380, order: 1),
          ],
        },
      ).census!;
      expect(
        [
          for (final line in census.routes)
            (line.name, line.acres.visibleAcres),
        ],
        [('Creek Road', null), ('North Loop', 420.0), ('North Loop', 380.0)],
      );
      final byEntry = {for (final r in census.runs) r.record.entryId: r};
      expect(byEntry['e4']!.route, isA<NoRoute>());
      expect(byEntry['e4']!.acres.visibleAcres, isNull);
      expect(byEntry['e5']!.route, isA<SeveralRoutes>());
      // Several routes give no single route (rule 1): the herd figures say
      // "No route" (S07-12), the report's line names them (D07-6).
      expect(byEntry['e5']!.routeName, isNull);
      expect(byEntry['e5']!.routeNames, ['North Loop', 'Creek Road']);
      expect(
        runLineText(byEntry['e5']!),
        'Aug 14, 2026 · North Loop, Creek Road',
      );
      expect(byEntry['e5']!.acres.visibleAcres, isNull);
      // Example F's season: (420 + 380) / (2 + 2) over the runs with acres.
      expect(census.deer.single.season.spotlight.acresPerDeer.acres, 800);
    });

    test('S07-13 AC3: harvest records by date, and their totals by species '
        'and sex, most first', () {
      final census = censusReportOf(
        entries: [
          censusEntry('h1', _d(2026, 11, 2)),
          censusEntry('h2', _d(2026, 1, 10)),
          censusEntry('h3', _d(2026, 9, 1)),
        ],
        harvests: [
          harvestOf('h1', _d(2026, 11, 2), sex: HarvestSexes.female),
          harvestOf('h2', _d(2026, 1, 10), sex: HarvestSexes.male),
          harvestOf(
            'h3',
            _d(2026, 9, 1),
            speciesKey: mourningDove,
            quantity: 12,
          ),
        ],
      ).census!;
      expect(
        [for (final h in census.harvests) h.harvest.entryId],
        ['h2', 'h3', 'h1'],
      );
      expect(
        harvestTotalsText(census.harvestTotals),
        'Totals: 12 mourning doves; 2 white-tailed deer (1 buck, 1 doe)',
      );
    });

    test('S07-13 AC3: with the species file not loaded, every species '
        'reads "Unknown species" and no figure is worked out', () {
      final (entry, survey) = count('e1', _d(2026, 8, 12), deer(4, 10, 6));
      final census = censusReportOf(
        entries: [entry],
        surveys: [survey],
        features: [route],
        measurements: entered,
        noSpeciesFile: true,
      ).census!;
      expect(census.deer, isEmpty);
      expect(census.speciesOf(whitetail).name, unknownSpeciesLabel);
      expect(census.runs, hasLength(1));
    });
  });

  group('S07-13 AC4: a past year rebuilt today reads that year\'s shapes '
      'and measurements (D37, D51)', () {
    test('S07-13 AC4: the route redrawn and measured again on Jun 1, 2027: '
        'the 2026 report built on Sep 15, 2027 reads the 2026 line and 420 '
        'acres; 2027\'s reads the new line and 380', () {
      final before = lineOf(10);
      final after = lineOf(20, shape: 1);
      final redrawn = routeFeature(
        'r1',
        first: before,
        changes: [(_d(2027, 6, 1), after)],
      );
      final measurements = {
        'r1': [
          measurementOf('m1', acres: 420),
          measurementOf('m2', from: '2027-06-01', acres: 380, order: 1),
        ],
      };
      final y2026 = count('e1', _d(2026, 8, 12), deer(4, 10, 6));
      final y2027 = count('e2', _d(2027, 8, 12), deer(4, 10, 6));
      final today = _d(2027, 9, 15);
      final past = censusReportOf(
        entries: [y2026.$1],
        surveys: [y2026.$2, y2027.$2],
        features: [redrawn],
        measurements: measurements,
        today: today,
      ).census!;
      final run = past.runs.single;
      expect(run.acres.visibleAcres, 420);
      expect(run.acres.measurement?.id, 'm1');
      expect(
        run.acres.miles,
        closeTo(lengthMeters(before) / metersPerMile, 1e-9),
      );
      final current = censusReportOf(
        entries: [y2027.$1],
        surveys: [y2026.$2, y2027.$2],
        features: [redrawn],
        measurements: measurements,
        year: 2027,
        today: today,
      ).census!;
      final now = current.runs.single;
      expect(now.acres.visibleAcres, 380);
      expect(
        now.acres.miles,
        closeTo(lengthMeters(after) / metersPerMile, 1e-9),
      );
      // Last year's run beside 2027's still reads 2026's.
      expect(current.lastYearRuns.single.acres.visibleAcres, 420);
      expect(lengthMeters(before), isNot(closeTo(lengthMeters(after), 1)));
    });
  });

  group('S07-13 AC7: census entries in "Work by activity"', () {
    test('S07-13 AC7: an entry with a survey or a harvest record is marked '
        'to end "See Census."; a census entry with neither isn\'t; its '
        'photos stay its own in the work and the appendix', () {
      final report = censusReportOf(
        entries: [
          censusEntry('e1', _d(2026, 8, 12)),
          censusEntry('h1', _d(2026, 1, 10)),
          censusEntry('plain', _d(2026, 3, 3)),
        ],
        surveys: [surveyOf('e1', _d(2026, 8, 12), counts: deer(1, 2, 0))],
        harvests: [harvestOf('h1', _d(2026, 1, 10))],
        photos: [
          ReportPhoto(
            id: 'p1',
            entryId: 'h1',
            position: 1,
            origin: null,
            includeInReport: true,
            addedOn: _d(2026, 1, 10),
            isOnPhone: true,
          ),
        ],
      );
      final marks = {
        for (final entry in report.workEntries) entry.entry.id: entry.seeCensus,
      };
      expect(marks, {'e1': true, 'h1': true, 'plain': false});
      final harvest = report.workEntries.singleWhere((e) => e.entry.id == 'h1');
      expect([for (final p in harvest.photos) p.id], ['p1']);
      expect([for (final p in report.photos) p.id], ['p1']);
    });
  });

  group("S07-13 AC8: last year's spotlight figures", () {
    test('S07-13 AC8: with last year\'s counts, each deer species has last '
        'year\'s season (14.48, 1 : 2.80, 0.57); with none, no last year', () {
      final now = count('e1', _d(2026, 8, 12), deer(4, 10, 6, 8));
      final last = [
        count('f1', _d(2025, 8, 20), deer(5, 14, 8, 3)),
        count('f2', _d(2025, 9, 3), deer(5, 14, 8, 1)),
      ];
      final census = censusReportOf(
        entries: [now.$1],
        surveys: [now.$2, for (final (_, s) in last) s],
        features: [route],
        measurements: entered,
      ).census!;
      expect(census.lastYearRuns, hasLength(2));
      final lastYear = census.deer.single.lastYear!;
      expect(lastYear.runCount, 2);
      expect(lastYear.acresPerDeer.text, '14.48');
      expect(lastYear.ratios.bucksToDoesText, '1 : 2.80');
      expect(lastYear.ratios.fawnsPerDoe?.text, '0.57');
      expect(census.lastYearMiles, closeTo(15.4, 1e-9));
      final alone = censusReportOf(
        entries: [now.$1],
        surveys: [now.$2],
        features: [route],
        measurements: entered,
      ).census!;
      expect(alone.deer.single.lastYear, isNull);
    });
  });

  group('S07-13 AC9: the advice that applies to the year', () {
    test('S07-13 AC9: one count under 15 miles, 72 deer identified, the '
        'methods for deer, two counts of North Loop on Aug 12, and "3 deer '
        'harvested without age, weight or antler data.", in that order, '
        'each sourced or a Recommendation', () {
      final runs = [
        count('e1', _d(2026, 8, 12), deer(14, 36, 22, 18)),
        count('e2', _d(2026, 8, 12), deer(0, 0, 0)),
      ];
      final census = censusReportOf(
        entries: [
          for (final (e, _) in runs) e,
          censusEntry('h1', _d(2026, 1, 10)),
          censusEntry('h2', _d(2026, 1, 11)),
          censusEntry('h3', _d(2026, 1, 12)),
        ],
        surveys: [for (final (_, s) in runs) s],
        harvests: [
          // No age: counted.
          harvestOf(
            'h1',
            _d(2026, 1, 10),
            sex: HarvestSexes.female,
            weightLb: 90,
          ),
          // Every datum: not counted.
          harvestOf(
            'h2',
            _d(2026, 1, 11),
            sex: HarvestSexes.male,
            ageYears: 3.5,
            weightLb: 142,
            measures: const {HarvestMeasureKeys.pointsLeft: 4},
          ),
          // A buck without antler data, two of them: counted twice.
          harvestOf(
            'h3',
            _d(2026, 1, 12),
            sex: HarvestSexes.male,
            ageYears: 2.5,
            weightLb: 120,
            quantity: 2,
          ),
        ],
        features: [route],
        measurements: {
          'r1': [measurementOf('m1', acres: 420, miles: 3.5)],
        },
      ).census!;
      expect(
        [for (final a in census.advice) a.text],
        [
          // Unified at the merge of S07-12 (2026-12-16): the season's
          // advice in `censusSeason`'s order, then the report's count.
          '2 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
              'miles, each year.',
          '72 white-tailed deer identified. TPWD recommends at least 100 for '
              'the ratios.',
          'For deer, TPWD asks for spotlight counts, daylight or incidental '
              'observations, and harvest data together.',
          'Two counts of North Loop on Aug 12. If they are one count, delete '
              'one: each adds its acres.',
          '3 deer harvested without age, weight or antler data.',
        ],
      );
      expect(
        [for (final a in census.advice) a.kind],
        [
          AdviceKind.sourced,
          AdviceKind.sourced,
          AdviceKind.sourced,
          AdviceKind.recommendation,
          AdviceKind.sourced,
        ],
      );
      expect(
        adviceSourceText(census.advice.first, census.references),
        startsWith('Source: Appendix A: Census (Edwards Plateau'),
      );
      expect(adviceSourceText(census.advice[3], census.references), isNull);
      expect(adviceText(census.advice[3]), startsWith('Recommendation: Two '));
      // The season's advice is the Entry screen's (S07-12), as it is.
      expect(census.advice.take(4), census.season.advice);
    });

    test('S07-13 AC9: with three counts, 100 deer identified, all three '
        'methods and full harvest data, no advice applies', () {
      final runs = [
        for (final (i, day) in [12, 19, 26].indexed)
          count('e$i', _d(2026, 8, day), deer(10, 20, 4 + i)),
      ];
      final census = censusReportOf(
        entries: [
          for (final (e, _) in runs) e,
          censusEntry('o1', _d(2026, 8, 3)),
          censusEntry('h1', _d(2026, 1, 10)),
        ],
        surveys: [
          for (final (_, s) in runs) s,
          surveyOf(
            'o1',
            _d(2026, 8, 3),
            method: CensusMethods.incidental,
            counts: deer(0, 1, 0),
          ),
        ],
        harvests: [
          harvestOf(
            'h1',
            _d(2026, 1, 10),
            sex: HarvestSexes.female,
            ageYears: 4.5,
            weightLb: 95,
          ),
        ],
        features: [route],
        measurements: entered,
      ).census!;
      expect(census.deer.single.season.spotlight.ratios.identified, 105);
      expect(census.advice, isEmpty);
    });
  });

  group("S07-13: the section's texts", () {
    test('S07-13 AC3: a run\'s time, line, a harvest row and the other '
        'species', () {
      expect(runTimeText(21 * 60 + 42, 23 * 60 + 52), '9:42 PM to 11:52 PM');
      expect(runTimeText(22 * 60 + 40, 50), '10:40 PM to 12:50 AM');
      expect(runTimeText(21 * 60 + 42, null), '9:42 PM');
      expect(runTimeText(null, 50), 'to 12:50 AM');
      expect(runTimeText(null, null), '');
      final species = resolveSpecies(whitetail, bundledSpecies);
      final record = CensusHarvestRecord(
        harvest: harvestOf(
          'h1',
          _d(2026, 11, 14),
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
          weightKind: WeightKinds.fieldDressed,
          measures: const {
            HarvestMeasureKeys.pointsLeft: 4,
            HarvestMeasureKeys.pointsRight: 5,
            HarvestMeasureKeys.insideSpreadIn: 16.25,
          },
        ),
        entry: censusEntry('h1', _d(2026, 11, 14), observers: 'Pat Smith'),
        species: species,
      );
      expect(harvestRowCells(record), [
        'Nov 14, 2026',
        'White-tailed deer',
        '1',
        'Buck',
        '3.5 years',
        '142 lb, field dressed',
        '4 left, 5 right',
        '16.25 in',
        'Pat Smith',
      ]);
      final bare = CensusHarvestRecord(
        harvest: harvestOf(
          'h2',
          _d(2026, 11, 14),
          ageClass: AgeClasses.adult,
          weightKind: 'hanging',
        ),
        entry: censusEntry('h2', _d(2026, 11, 14)),
        species: species,
      );
      expect(harvestRowCells(bare), [
        'Nov 14, 2026',
        'White-tailed deer',
        '1',
        '',
        'Adult',
        '',
        '',
        '',
        '',
      ]);
      final (_, survey) = count('e1', _d(2026, 8, 12), {
        ...deer(1, 1, 0),
        (feralHog, CensusClassKeys.unidentified): 2,
        (coyote, CensusClassKeys.unidentified): 1,
      });
      SpeciesInfo of(String key) => resolveSpecies(key, bundledSpecies);
      expect(
        otherSpeciesText(survey.totals, {whitetail}, of),
        'Other species: 2 feral hogs; 1 coyote',
      );
      expect(
        otherSpeciesText(survey.totals, {whitetail, feralHog, coyote}, of),
        isNull,
      );
    });

    test('S07-13 AC9: a source line names the reference and its address; '
        'a note, or a reference the file lacks, has none', () {
      expect(
        adviceSourceText(
          const Advice.sourced(
            'x',
            referenceId: ReferenceIds.tpwdGuidelinesEpxtAppendixM,
          ),
          bundledReportReferences,
        ),
        allOf(
          startsWith('Source: Appendix M: Herd Composition'),
          endsWith('Central%20Texas%20.pdf)'),
        ),
      );
      expect(
        adviceSourceText(const Advice.note('x'), bundledReportReferences),
        isNull,
      );
      expect(
        adviceSourceText(
          const Advice.sourced('x', referenceId: 'no_such_reference'),
          bundledReportReferences,
        ),
        isNull,
      );
      expect(adviceText(const Advice.sourced('Text.')), 'Text.');
    });
  });

  group("S07-28: what a harvest record's row doesn't hold", () {
    final species = resolveSpecies(whitetail, bundledSpecies);
    CensusHarvestRecord record(ReportHarvest harvest) => CensusHarvestRecord(
      harvest: harvest,
      entry: censusEntry(harvest.entryId, harvest.date),
      species: resolveSpecies(harvest.harvest.speciesKey, bundledSpecies),
    );

    test("S07-28 AC1: a buck's main beams, base circumferences and gross "
        "score in one block, in the Entry screen's words and order, joined "
        'with " · "; the points and the spread stay in the row', () {
      final buck = record(
        harvestOf(
          'h1',
          _d(2026, 11, 14),
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
          weightKind: WeightKinds.fieldDressed,
          measures: const {
            HarvestMeasureKeys.pointsLeft: 4,
            HarvestMeasureKeys.pointsRight: 4,
            HarvestMeasureKeys.insideSpreadIn: 16.25,
            HarvestMeasureKeys.mainBeamLeftIn: 18.5,
            HarvestMeasureKeys.mainBeamRightIn: 18.25,
            HarvestMeasureKeys.baseLeftIn: 4.5,
            HarvestMeasureKeys.baseRightIn: 4.625,
            HarvestMeasureKeys.grossScoreIn: 142.625,
          },
        ),
      );
      expect(
        harvestOtherMeasuresText(buck),
        'Main beam left: 18.5 in · Main beam right: 18.25 in · Base '
        'circumference left: 4.5 in · Base circumference right: 4.625 in · '
        'Gross score: 142.625 in',
      );
      // Each part is a line of the Entry screen's, never worded again.
      final lines = harvestRecordLines(buck.row, species);
      for (final part in harvestOtherMeasuresText(buck)!.split(' · ')) {
        expect(lines, contains(part));
      }
    });

    test('S07-28 AC2: a doe\'s "Lactating: Yes" or "Lactating: No"', () {
      for (final (lactating, text) in [
        (true, 'Lactating: Yes'),
        (false, 'Lactating: No'),
      ]) {
        expect(
          harvestOtherMeasuresText(
            record(
              harvestOf(
                'h1',
                _d(2026, 11, 14),
                sex: HarvestSexes.female,
                ageYears: 2.5,
                weightLb: 98,
                lactating: lactating,
              ),
            ),
          ),
          text,
        );
      }
    });

    test('S07-28 AC3: an age class, a weight type or a measure key this '
        'build doesn\'t know, as the Entry screen shows them; an age class '
        'beside the years and a weight type with no weight too, which the '
        'row\'s cells leave out', () {
      expect(
        harvestOtherMeasuresText(
          record(
            harvestOf(
              'h1',
              _d(2026, 11, 14),
              ageClass: 'subadult',
              weightLb: 142,
              weightKind: 'hanging',
              measures: const {'beard_length_in': 10.5},
            ),
          ),
        ),
        'Age: subadult · Weight: 142 lb, hanging · beard_length_in: 10.5',
      );
      expect(
        harvestOtherMeasuresText(
          record(
            harvestOf(
              'h2',
              _d(2026, 11, 14),
              ageYears: 3.5,
              ageClass: AgeClasses.adult,
              weightKind: WeightKinds.live,
            ),
          ),
        ),
        'Age: 3.5 years · Adult · Weight: live',
      );
    });

    test('S07-28 AC4: a record with none of these has no block: the '
        "table's cells hold all of it", () {
      expect(
        harvestOtherMeasuresText(
          record(
            harvestOf(
              'h1',
              _d(2026, 11, 14),
              sex: HarvestSexes.male,
              ageYears: 3.5,
              weightLb: 142,
              weightKind: WeightKinds.fieldDressed,
              quantity: 2,
              measures: const {
                HarvestMeasureKeys.pointsLeft: 4,
                HarvestMeasureKeys.insideSpreadIn: 16.25,
              },
            ),
          ),
        ),
        isNull,
      );
      expect(
        harvestOtherMeasuresText(
          record(
            harvestOf(
              'h2',
              _d(2026, 11, 14),
              speciesKey: mourningDove,
              quantity: 12,
            ),
          ),
        ),
        isNull,
      );
      expect(
        harvestOtherMeasuresText(
          record(harvestOf('h3', _d(2026, 11, 14), ageClass: AgeClasses.adult)),
        ),
        isNull,
        reason: 'the row says "Adult"',
      );
    });
  });
}
