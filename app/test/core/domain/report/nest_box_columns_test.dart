// S17-8: "Nest box checks, version 1" (nest_box_columns.dart; RPT-4, D54;
// nest box design 5.7): its headers, order and types pinned whole, and its
// rows.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/nest_box_columns.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/nest_box_report_fixtures.dart';

List<String> _cells(ExportedBoxCheck row) => [
  for (final column in nestBoxCheckColumns) csvCell(column, column.value(row)),
];

void main() {
  test(
    "S17-8: 17 headers, order and types, design 5.7's letter for letter",
    () {
      expect(
        [for (final c in nestBoxCheckColumns) (c.header, c.type)],
        [
          ('Date', ColumnType.date),
          ('Practice', ColumnType.text),
          ('Activity', ColumnType.text),
          ('Box', ColumnType.text),
          ('Box ID', ColumnType.text),
          ('For', ColumnType.text),
          ('Status', ColumnType.text),
          ('Species', ColumnType.text),
          ('Species key', ColumnType.text),
          ('Adults', ColumnType.number),
          ('Eggs', ColumnType.number),
          ('Young', ColumnType.number),
          ('Actions', ColumnType.text),
          ('Notes', ColumnType.text),
          ('Observers', ColumnType.text),
          ('Logged at (UTC)', ColumnType.instant),
          ('Last changed at (UTC)', ColumnType.instant),
        ],
      );
    },
  );

  test("S17-8: one row per check of the year, a deleted box's too, by round "
      "and then in the boxes' order; none without a check", () {
    final rows = exportedBoxChecks(nestBoxReport());
    expect(
      [for (final row in rows) (row.work.entry.id, row.row.box.name)],
      [
        ('r1', 'Box 1'),
        ('r1', 'Box 2'),
        ('r1', 'Box 9'),
        ('r1', 'Box 10'),
        ('r2', 'Box 1'),
        ('r2', 'Box 10'),
        ('r3', 'Box 1'),
        ('r4', 'Box 1'),
        ('r5', 'Bat house 1'),
      ],
    );
    expect(exportedBoxChecks(censusReportOf()), isEmpty);
  });

  test('S17-8: a whole row; a word this version doesn\'t know as stored; the '
      "later of the entry's and the check's changes", () {
    final date = DateTime.utc(2026, 3, 3);
    final report = censusReportOf(
      practices: [boxPractice],
      entries: [
        censusEntry(
          'r1',
          date,
          practice: boxPractice,
          observers: 'Pat Smith',
          updatedAt: DateTime.utc(2026, 3, 5, 8),
        ),
      ],
      features: [boxFeature('Box 1'), boxFeature('Box 2')],
      boxTargets: const {'Box 1': bluebird},
      boxChecks: [
        boxCheck(
          'r1',
          date,
          'Box 1',
          BoxStatuses.eggs,
          species: houseSparrow,
          adults: 1,
          eggs: 4,
          actions: const [BoxActions.removedPests, BoxActions.cleaned, 'oiled'],
          notes: '=Wasps',
          updatedAt: DateTime.utc(2026, 3, 6, 8),
        ),
        boxCheck('r1', date, 'Box 2', 'incubating'),
      ],
    );
    final [first, second] = exportedBoxChecks(report);
    expect(_cells(first), [
      '2026-03-03',
      'Nest box checks',
      'Census counts',
      'Box 1',
      'Box 1',
      'Eastern bluebird',
      'Eggs',
      'House sparrow',
      'house_sparrow',
      '1',
      '4',
      '',
      'Cleaned out; oiled; Removed wasps or ants',
      "'=Wasps",
      'Pat Smith',
      '2026-03-03T15:00:00.000Z',
      '2026-03-06T08:00:00.000Z',
    ]);
    expect(_cells(second).sublist(5, 9), ['', 'incubating', '', '']);
    expect(_cells(second).last, '2026-03-05T08:00:00.000Z');
  });
}
