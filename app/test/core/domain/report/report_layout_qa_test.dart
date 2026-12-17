// QA for the report's blocks (core/domain/report/report_layout.dart),
// filed by unit (T1); helpers only from test/support/ (T2).
//
// QA Sprint 7 round 7 (2026-12-17), S07-13 AC6 (D53): the worst case's
// census fields all share one observers' text (`longest(100)`), so a cut
// "Hunter" cell still found its text in a count's "Observers" line (QA's
// probe R11 passed every test). Here each typed census field at its
// longest has its own text, and each is found whole where it prints.
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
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
}
