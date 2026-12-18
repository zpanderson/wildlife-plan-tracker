// S07-15 AC1, AC3, AC4, AC5: "Census counts, version 1"
// (core/domain/report/census_columns.dart; RPT-4, D54, D65; census design
// 6.8): its 27 headers, order and types pinned whole; one row per survey,
// species and class from the report's model (S07-13), in order; a survey
// with no counts; each fixed list's own words, a stored word this build
// doesn't know as stored; "Last changed at (UTC)" the latest of the
// entry's, the survey's and its lines' changes; the writer's formula guard
// on the new text cells.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

/// [row]'s cells as the CSV writes them, before quoting.
List<String> cells(ExportedCensusCount row) => [
  for (final column in censusCountColumns) csvCell(column, column.value(row)),
];

/// The census of S07-15's tests: two counts of North Loop on Aug 12, an
/// observation from a place this build doesn't know, another survey with
/// no counts, and a survey of a method this build doesn't know.
YearReport census() {
  final entries = [
    censusEntry('o1', _d(8, 3), observers: 'Lee'),
    censusEntry('x1', _d(8, 5)),
    censusEntry('x2', _d(8, 6)),
    censusEntry(
      'c1',
      _d(8, 12),
      observers: 'Ana, Pat',
      notes: '=SUM(A1)',
      featureIds: const ['nl'],
      updatedAt: DateTime.utc(2026, 9, 1, 10),
    ),
    censusEntry(
      'c2',
      _d(8, 12),
      featureIds: const ['nl'],
      updatedAt: DateTime.utc(2026, 9, 5, 10),
    ),
  ];
  return censusReportOf(
    entries: entries,
    surveys: [
      surveyOf(
        'o1',
        _d(8, 3),
        method: CensusMethods.incidental,
        observedFrom: 'treeStand',
        counts: deer(2, 4, 3),
      ),
      surveyOf(
        'x1',
        _d(8, 5),
        method: CensusMethods.custom,
        methodName: '+Stand count at the north feeder',
      ),
      surveyOf(
        'x2',
        _d(8, 6),
        method: 'cameraSurvey',
        counts: {(coyote, CensusClassKeys.unidentified): 1},
      ),
      surveyOf(
        'c1',
        _d(8, 12),
        featureIds: const ['nl'],
        startMinute: 21 * 60 + 42,
        endMinute: 50,
        temperatureF: 72,
        windMph: 8,
        windDirection: 'S',
        cloudCoverPct: 20,
        weatherNotes: '-light breeze',
        counts: {
          ...deer(4, 10, 6, 8),
          (feralHog, CensusClassKeys.unidentified): 2,
          (whitetail, 'yearling'): 1,
        },
        updatedAt: DateTime.utc(2026, 9, 2, 10),
        linesChangedAt: DateTime.utc(2026, 9, 3, 10),
      ),
      surveyOf(
        'c2',
        _d(8, 12),
        featureIds: const ['nl'],
        windDirection: 'calm',
        counts: deer(1, 0, 0),
        updatedAt: DateTime.utc(2026, 9, 2, 10),
        linesChangedAt: DateTime.utc(2026, 9, 1, 10),
      ),
    ],
    features: [routeFeature('nl')],
    measurements: {
      'nl': [measurementOf('m1', acres: 420, miles: 7.7)],
    },
    photos: [
      ReportPhoto(
        id: 'p1',
        entryId: 'c1',
        position: 1,
        origin: PhotoOrigin.camera,
        includeInReport: true,
        addedOn: _d(8, 12),
        isOnPhone: true,
      ),
    ],
  );
}

void main() {
  group('S07-15 AC1: the columns and the rows', () {
    test("S07-15 AC1: 27 headers, order and types, design 6.8's letter for "
        'letter', () {
      expect(
        [for (final c in censusCountColumns) (c.header, c.type)],
        [
          ('Date', ColumnType.date),
          ('Survey', ColumnType.text),
          ('Survey name', ColumnType.text),
          ('Practice', ColumnType.text),
          ('Plan status', ColumnType.text),
          ('Map features', ColumnType.text),
          ('Start time', ColumnType.text),
          ('End time', ColumnType.text),
          ('Observers', ColumnType.text),
          ('Observed from', ColumnType.text),
          ('Temperature (F)', ColumnType.number),
          ('Wind (mph)', ColumnType.number),
          ('Wind direction', ColumnType.text),
          ('Cloud cover (%)', ColumnType.number),
          ('Weather notes', ColumnType.text),
          ('Route miles', ColumnType.number),
          ('Visible acres', ColumnType.number),
          ('Species', ColumnType.text),
          ('Species key', ColumnType.text),
          ('Class', ColumnType.text),
          ('Class label', ColumnType.text),
          ('Count', ColumnType.number),
          ('Notes', ColumnType.text),
          ('Photos', ColumnType.number),
          ('Logged at (UTC)', ColumnType.instant),
          ('Last changed at (UTC)', ColumnType.instant),
          ('Entry ID', ColumnType.text),
        ],
      );
      expect(
        csvText(censusCountColumns, const <ExportedCensusCount>[]),
        '\uFEFFDate,Survey,Survey name,Practice,Plan status,Map features,'
        'Start time,End time,Observers,Observed from,Temperature (F),Wind '
        '(mph),Wind direction,Cloud cover (%),Weather notes,Route miles,'
        'Visible acres,Species,Species key,Class,Class label,Count,Notes,'
        'Photos,Logged at (UTC),Last changed at (UTC),Entry ID\r\n',
      );
    });

    test('S07-15 AC1: one row per survey, species and class (the sum of the '
        'live lines), by date, then when logged, then species; a survey with '
        'no counts has one row with no species and a count of 0', () {
      final rows = exportedCensusCounts(census());
      expect(
        [
          for (final row in rows)
            (row.record.entryId, row.speciesName, row.classKey, row.count),
        ],
        [
          ('o1', 'White-tailed deer', 'adultMale', 2),
          ('o1', 'White-tailed deer', 'adultFemale', 4),
          ('o1', 'White-tailed deer', 'young', 3),
          ('x1', null, null, 0),
          ('x2', 'Coyote', 'unidentified', 1),
          ('c1', 'Feral hog', 'unidentified', 2),
          ('c1', 'White-tailed deer', 'adultMale', 4),
          ('c1', 'White-tailed deer', 'adultFemale', 10),
          ('c1', 'White-tailed deer', 'young', 6),
          ('c1', 'White-tailed deer', 'unidentified', 8),
          ('c1', 'White-tailed deer', 'yearling', 1),
          ('c2', 'White-tailed deer', 'adultMale', 1),
        ],
      );
      // A count's row, written: its route's miles and acres (two decimals),
      // its times in 24 hours, its entry's columns as the entries' file has
      // them.
      expect(cells(rows[6]), [
        '2026-08-12',
        'Spotlight count',
        '',
        'Census c1',
        'Unplanned',
        'North Loop',
        '21:42',
        '00:50',
        'Ana, Pat',
        '',
        '72',
        '8',
        'S',
        '20',
        "'-light breeze",
        '7.70',
        '420.00',
        'White-tailed deer',
        'white_tailed_deer',
        'Adult male',
        'Buck',
        '4',
        "'=SUM(A1)",
        '1',
        rows[6].work.entry.createdAt.toUtc().toIso8601String(),
        '2026-09-03T10:00:00.000Z',
        'c1',
      ]);
      // The survey with no counts, and an observation: no route columns.
      expect(cells(rows[3]).sublist(15, 22), ['', '', '', '', '', '', '0']);
      expect(cells(rows[0]).sublist(15, 17), ['', '']);
      // No Census section, no rows.
      expect(exportedCensusCounts(censusReportOf()), isEmpty);
    });
  });

  group('S07-15 AC3: the fixed lists', () {
    test("S07-15 AC3: each column writes its own list's words; a stored word "
        "this build doesn't know writes as stored", () {
      final rows = exportedCensusCounts(census());
      String cell(int row, String header) {
        final i = censusCountColumns.indexWhere((c) => c.header == header);
        return cells(rows[row])[i];
      }

      expect(cell(0, 'Survey'), 'Incidental observation');
      expect(cell(0, 'Observed from'), 'treeStand');
      expect(cell(3, 'Survey'), 'Other survey');
      expect(cell(4, 'Survey'), 'cameraSurvey');
      expect(cell(4, 'Class'), 'Unidentified');
      expect(cell(4, 'Class label'), 'Count');
      expect(cell(10, 'Class'), 'yearling');
      expect(cell(10, 'Class label'), 'Other');
      expect(cell(11, 'Wind direction'), 'Calm');
      expect(cell(5, 'Class label'), 'Unidentified');
      for (final (word, text) in [
        ('feeder', 'Feeder'),
        ('foodPlot', 'Food plot'),
        ('blind', 'Blind'),
        ('vehicle', 'Vehicle'),
        ('other', 'Other'),
      ]) {
        expect(exportObservedFromText(word), text);
      }
      for (final word in WindDirections.all) {
        expect(exportWindDirectionText(word), switch (word) {
          'calm' => 'Calm',
          'variable' => 'Variable',
          _ => word,
        });
      }
      expect(
        [for (final key in CensusClassKeys.all) exportClassText(key)],
        ['Adult male', 'Adult female', 'Young', 'Adult', 'Unidentified'],
      );
      expect(exportSurveyText('custom'), 'Other survey');
      expect(fixedWord(null, exportSurveyText), isNull);
    });
  });

  group('S07-15 AC4: "Last changed at (UTC)"', () {
    test("S07-15 AC4: the latest of the entry's, the survey's and its lines' "
        'changes (deleted lines included, as read), the same on every row of '
        'the survey', () {
      final rows = exportedCensusCounts(census());
      final c1 = [
        for (final row in rows)
          if (row.record.entryId == 'c1') cells(row)[25],
      ];
      expect(c1, hasLength(6));
      expect(c1.toSet(), {'2026-09-03T10:00:00.000Z'}, reason: 'the lines');
      final c2 = rows.singleWhere((row) => row.record.entryId == 'c2');
      expect(cells(c2)[25], '2026-09-05T10:00:00.000Z', reason: 'the entry');
      // With no line, the survey's and the entry's.
      final x1 = rows.singleWhere((row) => row.record.entryId == 'x1');
      expect(x1.lastChangedAt, x1.work.entry.updatedAt);
    });
  });

  group("S07-15 AC5: the report's model and the formula guard", () {
    test("S07-15 AC5: the rows are the report's Census section's surveys "
        'with their "Work by activity" entries, and every new text cell '
        'starting with =, +, - or @ is guarded', () {
      final report = census();
      final rows = exportedCensusCounts(report);
      final surveys = {
        for (final run in report.census!.runs) run.record,
        ...report.census!.observations,
        ...report.census!.otherSurveys,
      };
      for (final row in rows) {
        expect(surveys, contains(row.record));
        expect(report.workEntries, contains(row.work));
      }
      final text = csvText(censusCountColumns, rows);
      expect(text, contains(",'=SUM(A1),"));
      expect(text, contains(",'-light breeze,"));
      expect(text, contains(",'+Stand count at the north feeder,"));
      expect(text, isNot(contains(',=SUM')));
    });
  });
}
