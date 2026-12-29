// S17-8: the year's nest boxes in the report (nest_box_section.dart; nest
// box design 5.7, 5.8): the model, and the section as it is laid out.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/forms/form_fonts.dart';
import '../../../support/nest_box_report_fixtures.dart';

ReportLayout _laid(YearReport report) {
  final fonts = bundledFormFonts();
  return layoutReport(
    report,
    form: layoutForm(report.form, report.filledForm.printedValues, fonts),
    fonts: fonts,
    appVersion: '0.13.0+1',
  );
}

List<ReportBlock> _blocks(ReportLayout layout) => layout.sections
    .singleWhere((s) => s.section == ReportSection.nestBoxes)
    .blocks;

/// Each block's text, a row's cells with " | " between them.
List<String> _lines(Iterable<ReportBlock> blocks) => [
  for (final block in blocks)
    switch (block) {
      ReportRow(:final cells) => cells.join(' | '),
      ReportParagraph(:final text) || ReportHeading(:final text) => text,
      _ => '',
    },
].where((line) => line.isNotEmpty).toList();

void main() {
  test('S17-8: the section follows Work by activity, and is absent when the '
      'year has no check, a box on the map or a round with nothing recorded '
      'notwithstanding (D52)', () {
    expect(nestBoxReport().sections, [
      ReportSection.form,
      ReportSection.cover,
      ReportSection.summary,
      ReportSection.work,
      ReportSection.nestBoxes,
      ReportSection.map,
    ]);
    final none = censusReportOf(
      practices: [boxPractice],
      entries: [
        censusEntry('r1', DateTime.utc(2026, 3, 3), practice: boxPractice),
      ],
      features: [boxFeature('Box 1')],
      boxChecks: [
        boxCheck('old', DateTime.utc(2025, 3, 3), 'Box 1', BoxStatuses.nest),
      ],
    );
    expect(none.nestBoxes, isNull);
    expect(none.sections, isNot(contains(ReportSection.nestBoxes)));
  });

  test("S17-8: the season's figures, what each species did, a row for each "
      'box on the map and the rounds by date; a deleted box is in its round '
      'and in no figure', () {
    final layout = _laid(nestBoxReport());
    expect(layout.index, contains(ReportSection.nestBoxes));
    expect(_lines(_blocks(layout)), [
      'Nest boxes',
      'Boxes | 4',
      'Boxes checked | 4',
      'Rounds | 5',
      'Checks | 8',
      'Boxes used | 3',
      'Boxes used by the species they are for | 2 of 3',
      'Boxes with house sparrows or starlings | 1',
      'Nests removed | 1',
      'Species | Boxes | Nests | Eggs | Young | Fledged | Failed',
      'Bats | 1 | 0 |  |  |  | 0',
      'Eastern bluebird | 1 | 1 | 4 | 3 | about 3 | 0',
      'House sparrow | 1 | 1 |  |  |  | 0',
      'Not known | 1 | 0 |  |  |  | 0',
      'Box by box',
      'Box | For | Checks | Species | Nests | Eggs | Young | Fledged | Failed',
      'Bat house 1 | Bats | 1 | Bats | 0 |  |  |  | 0',
      'Box 1 | Eastern bluebird | 4 | Eastern bluebird | 1 | 4 | 3 | about 3 '
          '| 0',
      'Box 2 |  | 1 |  | 0 |  |  |  | 0',
      'Box 10 | Eastern bluebird | 2 | House sparrow | 1 |  |  |  | 0',
      'Eggs and young are the most seen at one check of each nest. Young '
          'fledged are an estimate: the last count before they left.',
      'Rounds',
      'Mar 3, 2026 · Nest box check · 4 boxes · 3 in use · 1 house sparrow',
      'Observers: Pat Smith',
      'Box 1: Eastern bluebird · Nest',
      'Box 9 (deleted): 5 eggs',
      'Box 10: House sparrow · Nest · Removed nest',
      'Took the nest out.',
      'Empty: Box 2',
      'Cold morning.',
      'Mar 17, 2026 · Nest box check · 2 boxes · 1 in use',
      'Box 1: Eastern bluebird · 4 eggs',
      'Empty: Box 10',
      'Apr 2, 2026 · Nest box check · 1 box · 1 in use',
      'Box 1: 3 young',
      'Apr 20, 2026 · Nest box check · 1 box · 1 in use',
      'Box 1: Fledged',
      'May 5, 2026 · Nest box check · 1 box · 1 in use',
      'Bat house 1: Bats · Roosting · 40 adults',
    ]);
  });

  test("S17-8: a round's line in Work by activity points to the section, and "
      'names and notes are paragraphs, never cells (D53)', () {
    final report = nestBoxReport();
    expect([
      for (final entry in report.workEntries) entryLineText(entry),
    ], everyElement(endsWith('See Nest boxes.')));
    final cells = [for (final block in _blocks(_laid(report))) ...block.cells];
    for (final typed in ['Pat Smith', 'Took the nest', 'Cold morning']) {
      expect(cells.where((cell) => cell.contains(typed)), isEmpty);
    }
  });

  test(
    'S17-8: a box nobody checked has its name, its species and 0 checks; '
    'one taken down during the year is there; young that left uncounted '
    'say only that they did; without the species file no species is named',
    () {
      final date = DateTime.utc(2026, 3, 3);
      YearReport report({bool noSpeciesFile = false}) => censusReportOf(
        noSpeciesFile: noSpeciesFile,
        entries: [censusEntry('r1', date)],
        features: [
          boxFeature('Box 1'),
          boxFeature('Box 2'),
          boxFeature('Box 3', removedOn: DateTime.utc(2026, 6, 10)),
          boxFeature('Box 4', removedOn: DateTime.utc(2025, 6, 10)),
        ],
        boxTargets: const {'Box 2': bluebird},
        boxChecks: [
          boxCheck('r1', date, 'Box 1', BoxStatuses.fledged),
          boxCheck('r1', date, 'Box 3', 'incubating', species: bluebird),
        ],
      );
      final lines = _lines(_blocks(_laid(report())));
      expect(
        lines,
        containsAllInOrder([
          'Box 1 |  | 1 |  | 1 |  |  | Yes | 0',
          'Box 2 | Eastern bluebird | 0 |  |  |  |  |  | ',
          'Box 3 |  | 1 | Eastern bluebird | 0 |  |  |  | 0',
          'Rounds',
          'Box 3: Eastern bluebird · incubating',
        ]),
      );
      expect(lines.where((line) => line.contains('Box 4')), isEmpty);
      expect(
        _lines(_blocks(_laid(report(noSpeciesFile: true)))),
        contains('Box 3: Unknown species · incubating'),
      );
    },
  );
}
