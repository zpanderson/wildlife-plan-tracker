// S07-15 AC2, AC3, AC4, AC5: "Harvest records, version 1"
// (core/domain/report/harvest_columns.dart; RPT-4, CEN-6, D54, D65; census
// design 6.8): its 28 headers, order and types pinned whole; one row a
// record of the report's model (S07-13), by date, then when logged; "Sex",
// "Age class" and "Weight type" in their own words, a stored word this
// build doesn't know as stored; "Last changed at (UTC)" the later of the
// entry's and the record's changes; the formula guard on its text cells.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/harvest_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../../support/census_report_fixtures.dart';
import '../../../support/report_fixtures.dart' show mapFeature;

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

/// [row]'s cells as the CSV writes them, before quoting.
List<String> cells(ExportedHarvest row) => [
  for (final column in harvestColumns) csvCell(column, column.value(row)),
];

/// A buck with every datum, a doe whose words this build doesn't know, and
/// a bag of doves logged on the buck's day, earlier.
YearReport harvests() => censusReportOf(
  entries: [
    censusEntry('dove', _d(11, 14)),
    censusEntry(
      'buck',
      _d(11, 14),
      observers: 'Pat Smith',
      notes: '@stand 3',
      featureIds: const ['stand'],
      updatedAt: DateTime.utc(2026, 11, 20, 8),
    ),
    censusEntry('doe', _d(1, 3), updatedAt: DateTime.utc(2026, 1, 3, 8)),
  ],
  harvests: [
    harvestOf(
      'buck',
      _d(11, 14),
      sex: HarvestSexes.male,
      ageYears: 3.5,
      ageClass: AgeClasses.adult,
      weightLb: 142.5,
      weightKind: WeightKinds.fieldDressed,
      measures: const {
        HarvestMeasureKeys.pointsLeft: 4,
        HarvestMeasureKeys.pointsRight: 5,
        HarvestMeasureKeys.insideSpreadIn: 16.25,
        HarvestMeasureKeys.mainBeamLeftIn: 18.5,
        HarvestMeasureKeys.mainBeamRightIn: 18.25,
        HarvestMeasureKeys.baseLeftIn: 4.5,
        HarvestMeasureKeys.baseRightIn: 4.625,
        HarvestMeasureKeys.grossScoreIn: 142.625,
        'beard_length_in': 10.5,
      },
      updatedAt: DateTime.utc(2026, 11, 21, 8),
    ),
    harvestOf(
      'doe',
      _d(1, 3),
      sex: HarvestSexes.female,
      ageClass: 'subadult',
      weightKind: 'hanging',
      lactating: false,
      updatedAt: DateTime.utc(2026, 1, 2, 8),
    ),
    harvestOf('dove', _d(11, 14), speciesKey: mourningDove, quantity: 12),
  ],
  features: [mapFeature('stand', MapFeatureType.blindOrStand, 1)],
);

void main() {
  group('S07-15 AC2: the columns and the rows', () {
    test("S07-15 AC2: 28 headers, order and types, design 6.8's letter for "
        'letter', () {
      expect(
        [for (final c in harvestColumns) (c.header, c.type)],
        [
          ('Date', ColumnType.date),
          ('Species', ColumnType.text),
          ('Species key', ColumnType.text),
          ('Number', ColumnType.number),
          ('Sex', ColumnType.text),
          ('Age (years)', ColumnType.number),
          ('Age class', ColumnType.text),
          ('Weight (lb)', ColumnType.number),
          ('Weight type', ColumnType.text),
          ('Antler points (left)', ColumnType.number),
          ('Antler points (right)', ColumnType.number),
          ('Inside spread (in)', ColumnType.number),
          ('Main beam left (in)', ColumnType.number),
          ('Main beam right (in)', ColumnType.number),
          ('Base circumference left (in)', ColumnType.number),
          ('Base circumference right (in)', ColumnType.number),
          ('Gross score (in)', ColumnType.number),
          ('Lactating', ColumnType.yesNo),
          ('Hunter', ColumnType.text),
          ('Map features', ColumnType.text),
          ('Practice', ColumnType.text),
          ('Plan status', ColumnType.text),
          ('Logged on site', ColumnType.yesNo),
          ('Notes', ColumnType.text),
          ('Photos', ColumnType.number),
          ('Logged at (UTC)', ColumnType.instant),
          ('Last changed at (UTC)', ColumnType.instant),
          ('Entry ID', ColumnType.text),
        ],
      );
      expect(harvestColumns, hasLength(28));
    });

    test('S07-15 AC2: one row a record, by date, then when logged; a buck '
        'with every datum written', () {
      final rows = exportedHarvests(harvests());
      expect(
        [for (final r in rows) r.record.harvest.entryId],
        ['doe', 'dove', 'buck'],
      );
      final buck = cells(rows[2]);
      expect(buck.sublist(0, 24), [
        '2026-11-14',
        'White-tailed deer',
        'white_tailed_deer',
        '1',
        'Male',
        '3.5',
        'Adult',
        '142.5',
        'Field dressed',
        '4',
        '5',
        '16.25',
        '18.5',
        '18.25',
        '4.5',
        '4.625',
        '142.625',
        '',
        'Pat Smith',
        'Feature stand',
        'Census buck',
        'Unplanned',
        '',
        "'@stand 3",
      ]);
      expect(buck.last, 'buck');
      expect(cells(rows[1]).sublist(1, 5), [
        'Mourning dove',
        'mourning_dove',
        '12',
        '',
      ]);
      expect(exportedHarvests(censusReportOf()), isEmpty);
    });
  });

  group('S07-15 AC3: the fixed lists', () {
    test('S07-15 AC3: "Sex", "Age class", "Weight type" and yes or no '
        "in their own words; a word this build doesn't know as stored", () {
      final doe = cells(exportedHarvests(harvests()).first);
      expect(doe[4], 'Female');
      expect(doe[6], 'subadult');
      expect(doe[8], 'hanging');
      expect(doe[17], 'No');
      expect(exportSexText('male'), 'Male');
      expect(exportAgeClassText('juvenile'), 'Juvenile');
      expect(exportWeightTypeText('live'), 'Live');
    });
  });

  group('S07-15 AC4: "Last changed at (UTC)"', () {
    test("S07-15 AC4: the later of the entry's and the record's changes", () {
      final rows = exportedHarvests(harvests());
      expect(cells(rows[0])[26], '2026-01-03T08:00:00.000Z', reason: 'entry');
      expect(cells(rows[2])[26], '2026-11-21T08:00:00.000Z', reason: 'record');
    });
  });

  group("S07-15 AC5: the report's model and the formula guard", () {
    test(
      "S07-15 AC5: the rows are the Census section's records with their "
      '"Work by activity" entries; a text cell starting with @ is guarded',
      () {
        final report = harvests();
        for (final row in exportedHarvests(report)) {
          expect(report.census!.harvests, contains(row.record));
          expect(report.workEntries, contains(row.work));
        }
        expect(
          csvText(harvestColumns, exportedHarvests(report)),
          contains(",'@stand 3,"),
        );
      },
    );
  });
}
