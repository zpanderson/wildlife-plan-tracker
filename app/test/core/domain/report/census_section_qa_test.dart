// QA for the year's census in the report's model and its texts
// (core/domain/report/census_section.dart), filed by unit (T1); helpers
// only from test/support/ (T2).
//
// QA Sprint 7 round 7 (2026-12-17), S07-13 after its merge with S07-12:
// D52's absence carried through to the laid-out index and the build's
// sections; a count naming two routes on its line (D07-6, AC3's "several,
// 'North Loop, Creek Road'"); and the counts of one night in the order
// the season gives them (observation 26); and last year's counts in a year
// with none of its own (AC8, reading 12).
//
// QA round 8 (2026-12-17), S07-28: what a harvest row doesn't hold at its
// edges: known measures stored as text, a measure of 0, the age and weight
// lines the row leaves part of out (reading 2), and the row's own parts
// (number, sex, points, spread, a known age class alone) never repeated.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_section.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/forms/form_fonts.dart';

DateTime _d(int year, int month, int day) => DateTime.utc(year, month, day);

/// [report] laid out after its form's pages.
ReportLayout _laid(YearReport report) => layoutReport(
  report,
  form: layoutForm(
    report.form,
    report.filledForm.printedValues,
    bundledFormFonts(),
  ),
  fonts: bundledFormFonts(),
  appVersion: '0.7.0+8',
);

/// Every paragraph's and cell's text of [layout], in order.
List<String> _texts(ReportLayout layout) => [
  for (final section in layout.sections)
    for (final block in section.blocks)
      if (block is ReportParagraph)
        block.text
      else if (block is ReportRow)
        ...block.cells
      else if (block is ReportHeading)
        block.text,
];

void main() {
  group('QA S07-13 AC2 (round 7): D52 in the layout', () {
    test('QA S07-13 AC2 (round 7): census entries with no live record (a '
        'plain census entry, a deleted survey, a deleted harvest record) '
        'give no section in the model, the build\'s sections, the laid-out '
        'sections or the index, no "Census" heading, and no "See Census." '
        'on their lines', () {
      final deletedSurvey = surveyOf('e2', _d(2026, 8, 12));
      final deletedHarvest = harvestOf('h1', _d(2026, 1, 10));
      CensusRowStamps deleted(CensusRowStamps s) => CensusRowStamps(
        id: s.id,
        createdAt: s.createdAt,
        createdBy: s.createdBy,
        updatedAt: s.updatedAt,
        updatedBy: s.updatedBy,
        deletedAt: _d(2026, 9, 1),
      );
      final report = censusReportOf(
        entries: [
          censusEntry('e1', _d(2026, 8, 11)),
          censusEntry('e2', _d(2026, 8, 12)),
          censusEntry('h1', _d(2026, 1, 10)),
        ],
        surveys: [
          ReportSurvey(
            survey: CensusSurveyInfo(
              stamps: deleted(deletedSurvey.survey.stamps),
              propertyId: 'property-1',
              logEntryId: 'e2',
              method: CensusMethods.spotlight,
            ),
            date: _d(2026, 8, 12),
          ),
        ],
        harvests: [
          ReportHarvest(
            harvest: HarvestInfo(
              stamps: deleted(deletedHarvest.harvest.stamps),
              propertyId: 'property-1',
              logEntryId: 'h1',
              speciesKey: whitetail,
              quantity: 1,
              measurements: deletedHarvest.harvest.measurements,
            ),
            date: _d(2026, 1, 10),
          ),
        ],
      );
      expect(report.census, isNull);
      expect(report.sections, isNot(contains(ReportSection.census)));
      expect(report.workEntries, hasLength(3));
      expect(report.workEntries.where((e) => e.seeCensus), isEmpty);
      final layout = _laid(report);
      expect(layout.index, isNot(contains(ReportSection.census)));
      expect([
        for (final s in layout.sections) s.section,
      ], isNot(contains(ReportSection.census)));
      final all = _texts(layout);
      expect(all, isNot(contains(CensusReportTexts.title)));
      expect(all.where((t) => t.endsWith('See Census.')), isEmpty);
      expect(all, contains('Aug 11, 2026 · Census e1'));
    });
  });

  group("QA S07-13 AC3 (round 7): a count's line under the tables", () {
    // D07-6: S07-13 AC3 (analyst, 2026-12-16, reading 2) has a count's line
    // read "Aug 12, 2026 · North Loop" ("No route"; several, "North Loop,
    // Creek Road"). At the merge of S07-12 (750487e) the report's line took
    // the Entry screen's "No route" for several routes too, and the
    // developer's test was changed to expect it. Skipped until D07-6 is
    // fixed, or until the analyst changes AC3 (then this test is deleted).
    test('QA S07-13 AC3 (round 7, D07-6): a count naming North Loop and Creek '
        'Road reads "Aug 11, 2026 · North Loop, Creek Road" on its line, as '
        'AC3 says; a count with none reads "No route"', () {
      final report = censusReportOf(
        entries: [
          censusEntry('e1', _d(2026, 8, 10)),
          censusEntry('e2', _d(2026, 8, 11)),
        ],
        surveys: [
          surveyOf('e1', _d(2026, 8, 10), counts: deer(1, 2, 0)),
          surveyOf(
            'e2',
            _d(2026, 8, 11),
            counts: deer(1, 2, 0),
            featureIds: ['r1', 'r2'],
          ),
        ],
        features: [
          routeFeature('r1'),
          routeFeature('r2', name: 'Creek Road', first: lineOf(5)),
        ],
      );
      final lines = [for (final run in report.census!.runs) runLineText(run)];
      expect(lines, [
        'Aug 10, 2026 · No route',
        'Aug 11, 2026 · North Loop, Creek Road',
      ]);
      expect(
        _texts(_laid(report)),
        contains('Aug 11, 2026 · North Loop, Creek Road'),
      );
    }, skip: 'D07-6: several routes read "No route" on the report\'s line');
  });
  group('QA S07-13 AC3 (round 7): the counts of one night', () {
    test('QA S07-13 AC3 (round 7, as built, observation 26): two counts on '
        'Aug 12, the one logged first starting at 9:00 PM, read in their '
        'entry ids\' order (the season\'s), so the later one comes first; '
        'the observations of one day read in the order logged', () {
      final report = censusReportOf(
        entries: [
          censusEntry('e2', _d(2026, 8, 12)),
          censusEntry('e1', _d(2026, 8, 12)),
          censusEntry('o2', _d(2026, 8, 3)),
          censusEntry('o1', _d(2026, 8, 3)),
        ],
        surveys: [
          surveyOf(
            'e2',
            _d(2026, 8, 12),
            startMinute: 21 * 60,
            counts: deer(1, 2, 0),
          ),
          surveyOf(
            'e1',
            _d(2026, 8, 12),
            startMinute: 23 * 60,
            counts: deer(1, 2, 0),
          ),
          surveyOf(
            'o2',
            _d(2026, 8, 3),
            method: CensusMethods.incidental,
            counts: deer(0, 1, 0),
          ),
          surveyOf(
            'o1',
            _d(2026, 8, 3),
            method: CensusMethods.incidental,
            counts: deer(0, 1, 0),
          ),
        ],
      );
      final census = report.census!;
      // As built: by entry id within a day (the season's order).
      expect([for (final run in census.runs) run.record.entryId], ['e1', 'e2']);
      expect(
        [
          for (final run in census.runs)
            runTimeText(run.record.row.startMinute, run.record.row.endMinute),
        ],
        ['11:00 PM', '9:00 PM'],
      );
      // The observations of one day: in the order logged.
      expect([for (final o in census.observations) o.entryId], ['o2', 'o1']);
    });
  });
  group("QA S07-13 AC8 (round 7): last year's counts without this year's", () {
    test("QA S07-13 AC8 (round 7, reading 12): a 2027 report with 2026's "
        'counts and a harvest record of its own has no spotlight part and '
        "no season line: last year's figures show only beside this year's "
        'counts', () {
      final report = censusReportOf(
        entries: [censusEntry('h1', _d(2027, 1, 3))],
        surveys: [
          surveyOf(
            'e1',
            _d(2026, 12, 31),
            startMinute: 23 * 60 + 40,
            endMinute: 50,
            counts: deer(2, 5, 1),
          ),
        ],
        harvests: [harvestOf('h1', _d(2027, 1, 3))],
        year: 2027,
        today: _d(2027, 1, 5),
      );
      final census = report.census!;
      expect(census.runs, isEmpty);
      expect(census.lastYearRuns, hasLength(1));
      expect(census.deer, isEmpty);
      final layout = _laid(report);
      final blocks = layout.sections
          .singleWhere((s) => s.section == ReportSection.census)
          .blocks;
      expect(
        [for (final b in blocks.whereType<ReportHeading>()) b.text],
        ['Census', 'Harvest records', 'Advice'],
      );
      final all = _texts(layout);
      expect(all.where((t) => t.contains('2026 season')), isEmpty);
      expect(all.where((t) => t.contains('Dec 31, 2026')), isEmpty);
    });
  });

  group("QA S07-28 (round 8): what a harvest row doesn't hold, at its edges", () {
    CensusHarvestRecord record(ReportHarvest harvest) {
      final report = censusReportOf(
        entries: [censusEntry(harvest.harvest.logEntryId, harvest.date)],
        harvests: [harvest],
      );
      return report.census!.harvests.single;
    }

    test('QA S07-28 AC1, AC3 (round 8, reading 3): known measures stored as '
        'text print as stored, in the Entry screen\'s order (the spread too, '
        'whose cell is then empty); a gross score of 0 prints', () {
      final r = record(
        harvestOf(
          'h1',
          _d(2026, 1, 10),
          sex: HarvestSexes.male,
          measuresJson:
              '{"inside_spread_in": "wide", "main_beam_left_in": "long", '
              '"main_beam_right_in": 18.25, "gross_score_in": 0}',
        ),
      );
      expect(
        harvestOtherMeasuresText(r),
        'Main beam right: 18.25 in · Gross score: 0 in · '
        'inside_spread_in: "wide" · main_beam_left_in: "long"',
      );
      expect(harvestRowCells(r)[7], '');
    });

    test('QA S07-28 AC3 (round 8, reading 2): the age line prints when the '
        'row leaves part of it out (a class beside the years, a class this '
        "build doesn't know); the weight line when the row leaves part out (a "
        "type with no weight, a type this build doesn't know); never "
        'otherwise', () {
      String? others(ReportHarvest h) => harvestOtherMeasuresText(record(h));
      expect(
        others(
          harvestOf('a', _d(2026, 1, 10), ageYears: 3.5, ageClass: 'adult'),
        ),
        'Age: 3.5 years · Adult',
      );
      expect(
        others(harvestOf('b', _d(2026, 1, 10), ageClass: 'subadult')),
        'Age: subadult',
      );
      expect(
        others(harvestOf('c', _d(2026, 1, 10), ageClass: 'adult')),
        isNull,
      );
      expect(others(harvestOf('d', _d(2026, 1, 10), ageYears: 2)), isNull);
      expect(
        others(harvestOf('e', _d(2026, 1, 10), weightKind: 'live')),
        'Weight: live',
      );
      expect(
        others(
          harvestOf('f', _d(2026, 1, 10), weightLb: 142, weightKind: 'Hanging'),
        ),
        'Weight: 142 lb, Hanging',
      );
      expect(
        others(
          harvestOf(
            'g',
            _d(2026, 1, 10),
            weightLb: 142,
            weightKind: 'fieldDressed',
          ),
        ),
        isNull,
      );
    });

    test('QA S07-28 AC4 (round 8): the row\'s own parts are never repeated '
        'under it: a bag of 12, the sex, the points and the spread print no '
        'block; "Lactating: No" alone prints', () {
      expect(
        harvestOtherMeasuresText(
          record(
            harvestOf(
              'h1',
              _d(2026, 1, 10),
              speciesKey: mourningDove,
              quantity: 12,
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
              _d(2026, 1, 10),
              sex: HarvestSexes.male,
              measures: const {
                HarvestMeasureKeys.pointsLeft: 4,
                HarvestMeasureKeys.pointsRight: 5,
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
              'h3',
              _d(2026, 1, 10),
              sex: HarvestSexes.female,
              lactating: false,
            ),
          ),
        ),
        'Lactating: No',
      );
    });
  });
}
