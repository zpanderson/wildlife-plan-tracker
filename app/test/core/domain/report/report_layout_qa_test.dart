// QA for the report's blocks (core/domain/report/report_layout.dart),
// filed by unit (T1); helpers only from test/support/ (T2).
//
// QA Sprint 7 round 7 (2026-12-17), S07-13 AC6 (D53): the worst case's
// census fields all share one observers' text (`longest(100)`), so a cut
// "Hunter" cell still found its text in a count's "Observers" line (QA's
// probe R11 passed every test). Here each typed census field at its
// longest has its own text, and each is found whole where it prints.
//
// QA round 8 (2026-12-17), S07-28 AC5 (D53): the worst case gives every
// inch measure the same "99.999", so a block that lost one beam or base
// still found its text in another. Here each measure, the unknown age
// class, weight type and key (100 characters, no spaces) and a value
// stored as long text have their own text; the block is found whole as one
// paragraph between its record's line and its notes, and no cell holds any
// of it.
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_section.dart'
    show CensusReportTexts;
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/forms/form_fonts.dart';

DateTime _d(int year, int month, int day) => DateTime.utc(year, month, day);

/// [head] made [length] user-perceived characters long with [fill].
String _long(String head, int length, [String fill = 'x']) =>
    head + fill * (length - head.characters.length);

void main() {
  group('QA S07-13 AC6 (round 7): every census field found whole (D53)', () {
    test('QA S07-13 AC6 (round 7): a route name, observers, a hunter and a '
        'survey name of 100 characters, a species name of 60, weather notes '
        'of 200 with a line break, notes, and a stored place of 150, each '
        'its own text: every table cell is 100 characters or fewer, the '
        'hunter is its cell whole, and every other text is found whole', () {
      final route = _long('Route ', 100, 'r');
      final observers = _long('Observers ', 100, 'o');
      final watcher = _long('Watcher ', 100, 'w');
      final hunter = _long('Hunter ', 100, 'h');
      final survey = _long('Survey ', 100, 's');
      final species = _long('Species ', 60, 'p');
      final notesA = _long('Weather ', 120, 'a');
      final notesB = _long('Second ', 79, 'b');
      final weather = '$notesA\n$notesB';
      final place = _long('treeStand', 150, 't');
      final countNotes = _long('Count notes ', 500, 'c');
      final harvestNotes = _long('Harvest notes ', 300, 'n');
      expect(weather.characters.length, 200);

      final report = censusReportOf(
        entries: [
          censusEntry(
            'e1',
            _d(2026, 8, 12),
            observers: observers,
            notes: countNotes,
            featureIds: ['r1'],
          ),
          censusEntry('o1', _d(2026, 8, 3), observers: watcher),
          censusEntry('x1', _d(2026, 8, 5)),
          censusEntry('h1', _d(2026, 1, 10), observers: hunter),
          censusEntry('h2', _d(2026, 1, 11), notes: harvestNotes),
        ],
        surveys: [
          surveyOf(
            'e1',
            _d(2026, 8, 12),
            featureIds: ['r1'],
            counts: {
              ...deer(9999, 9999, 9999, 9999),
              ('custom.1', CensusClassKeys.unidentified): 9999,
            },
            startMinute: 22 * 60 + 40,
            endMinute: 50,
            temperatureF: -60,
            windMph: 200,
            windDirection: 'NNW-ish',
            cloudCoverPct: 100,
            weatherNotes: weather,
          ),
          surveyOf(
            'o1',
            _d(2026, 8, 3),
            method: CensusMethods.incidental,
            observedFrom: place,
            counts: {('custom.1', CensusClassKeys.unidentified): 3},
          ),
          surveyOf(
            'x1',
            _d(2026, 8, 5),
            method: CensusMethods.custom,
            methodName: survey,
            counts: deer(1, 2, 3),
          ),
        ],
        harvests: [
          harvestOf(
            'h1',
            _d(2026, 1, 10),
            quantity: 999,
            sex: HarvestSexes.male,
            ageYears: 40,
            weightLb: 3000,
            measures: {
              HarvestMeasureKeys.pointsLeft: 50,
              HarvestMeasureKeys.pointsRight: 50,
              HarvestMeasureKeys.insideSpreadIn: 99.875,
            },
          ),
          harvestOf('h2', _d(2026, 1, 11)),
        ],
        features: [routeFeature('r1', name: route)],
        propertySpecies: [
          PropertySpeciesChoice(key: 'custom.1', name: species, group: 'other'),
        ],
      );
      final layout = layoutReport(
        report,
        form: layoutForm(
          report.form,
          report.filledForm.printedValues,
          bundledFormFonts(),
        ),
        fonts: bundledFormFonts(),
        appVersion: '0.7.0+8',
      );
      final blocks = layout.sections
          .singleWhere((s) => s.section == ReportSection.census)
          .blocks;
      final cells = [
        for (final row in blocks.whereType<ReportRow>()) ...row.cells,
      ];
      for (final cell in cells) {
        expect(cell.characters.length, lessThanOrEqualTo(100), reason: cell);
      }
      // The hunter is the harvest table's "Hunter" cell, whole.
      expect(cells, contains(hunter));
      final paragraphs = [
        for (final b in blocks.whereType<ReportParagraph>()) b.text,
      ];
      final all = [...paragraphs, ...cells].join('\n');
      for (final (name, text) in [
        ('route', route),
        ('observers', 'Observers: $observers'),
        ('watcher', 'Observers: $watcher'),
        ('survey', survey),
        ('species', species),
        ('weather notes', 'Weather notes: $notesA'),
        ('weather notes, second line', notesB),
        ('stored place', 'Observed from: $place'),
        ('count notes', countNotes),
        ('harvest notes', harvestNotes),
      ]) {
        expect(all.contains(text), isTrue, reason: name);
      }
      // The place of 150 characters is a paragraph after its row, not a
      // cell (S07-13 AC6, reading 10).
      expect(paragraphs, contains('Observed from: $place'));
      expect(cells, isNot(contains(place)));
    });
  });

  group("QA S07-28 AC5 (round 8): what a harvest row doesn't hold, each its "
      'own text (D53)', () {
    test('QA S07-28 AC5 (round 8): two beams, two bases and a gross score '
        'each with its own longest value, "Lactating: No", an age class, a '
        "weight type and a key this build doesn't know at 100 characters and "
        'a value stored as 300 characters of text: one paragraph, whole, '
        "between the record's line and its notes; no cell holds any of it; "
        'the headers are unchanged', () {
      final ageWord = _long('ageClass', 100, 'a');
      final weightWord = _long('weightKind', 100, 'w');
      final key = _long('measure_', 100, 'k');
      final stored = _long('stored ', 300, 's');
      final notes = _long('Harvest notes ', 120, 'n');
      expect(key.contains(' '), isFalse);

      final report = censusReportOf(
        entries: [
          censusEntry('h1', _d(2026, 1, 10), notes: notes),
          censusEntry('h2', _d(2026, 1, 10)),
        ],
        harvests: [
          harvestOf(
            'h1',
            _d(2026, 1, 10),
            sex: HarvestSexes.female,
            ageYears: 40,
            ageClass: ageWord,
            weightLb: 3000,
            weightKind: weightWord,
            lactating: false,
            measuresJson:
                '{"inside_spread_in": 99.875, "main_beam_left_in": 99.991, '
                '"main_beam_right_in": 99.992, "base_left_in": 99.993, '
                '"base_right_in": 99.994, "gross_score_in": 499.999, '
                '"$key": 10.5, "unknown_text": "$stored"}',
          ),
          harvestOf(
            'h2',
            _d(2026, 1, 10),
            sex: HarvestSexes.male,
            lactating: true,
          ),
        ],
      );
      final block =
          'Age: 40 years · $ageWord · Weight: 3,000 lb, $weightWord · Main '
          'beam left: 99.991 in · Main beam right: 99.992 in · Base '
          'circumference left: 99.993 in · Base circumference right: 99.994 '
          'in · Gross score: 499.999 in · Lactating: No · $key: 10.5 · '
          'unknown_text: "$stored"';
      final layout = layoutReport(
        report,
        form: layoutForm(
          report.form,
          report.filledForm.printedValues,
          bundledFormFonts(),
        ),
        fonts: bundledFormFonts(),
        appVersion: '0.7.0+8',
      );
      final blocks = layout.sections
          .singleWhere((s) => s.section == ReportSection.census)
          .blocks;
      final rows = blocks.whereType<ReportRow>().toList();
      expect(rows.first.cells, CensusReportTexts.harvestHeaders);
      final cells = [for (final row in rows) ...row.cells];
      for (final cell in cells) {
        expect(cell.characters.length, lessThanOrEqualTo(100), reason: cell);
        for (final part in [ageWord, weightWord, key, stored, 'Main beam']) {
          expect(cell.contains(part), isFalse, reason: cell);
        }
      }
      final paragraphs = [
        for (final b in blocks.whereType<ReportParagraph>()) b.text,
      ];
      final line = 'Jan 10, 2026 · White-tailed deer';
      final first = paragraphs.indexOf(line);
      expect(first, greaterThanOrEqualTo(0));
      // The order of the two records of one day is the section's; each
      // record's line is followed by its block, then its notes.
      final at = paragraphs.indexOf(block);
      expect(at, greaterThan(first), reason: 'the block whole');
      expect(paragraphs[at - 1], line);
      expect(paragraphs[at + 1], notes);
      final doe = paragraphs.indexOf('Lactating: Yes');
      expect(doe, greaterThan(first));
      expect(paragraphs[doe - 1], line);
      expect(paragraphs.where((p) => p == line), hasLength(2));
    });
  });
}
