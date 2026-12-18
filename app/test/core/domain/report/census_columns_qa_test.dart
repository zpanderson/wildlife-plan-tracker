// QA's tests for "Census counts, version 1" and "Harvest records, version
// 1" (core/domain/report/census_columns.dart, harvest_columns.dart;
// S07-15; census design 6.8), by round in each test's name (T1).
//
// Imports only `lib/` and test/support/ (T2).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/report/census_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/harvest_columns.dart';

import '../../../support/census_report_fixtures.dart';

DateTime _d(int month, int day) => DateTime.utc(2026, month, day);

void main() {
  test('QA S07-15 AC1 (round 9): on one date, the survey logged first comes '
      'first whatever its id; a survey whose lines all add up to 0 (every '
      'tap undone) has the one row with no species and a count of 0; with '
      'no lines changed, "Last changed at" is the later of entry and '
      'survey', () {
    // "z1" is logged before "a1" on the same day (the fixture's createdAt
    // follows the order of the calls).
    final entries = [
      censusEntry('z1', _d(12, 31), updatedAt: DateTime.utc(2027, 1, 2)),
      censusEntry('a1', _d(12, 31)),
    ];
    final report = censusReportOf(
      entries: entries,
      surveys: [
        surveyOf(
          'z1',
          _d(12, 31),
          counts: deer(0, 0, 0),
          updatedAt: DateTime.utc(2027, 1, 1),
        ),
        surveyOf('a1', _d(12, 31), counts: deer(1, 0, 0)),
      ],
    );
    final rows = exportedCensusCounts(report);
    expect(
      [
        for (final row in rows)
          (row.record.entryId, row.speciesKey, row.classKey, row.count),
      ],
      [('z1', null, null, 0), ('a1', whitetail, CensusClassKeys.adultMale, 1)],
    );
    expect(rows.first.lastChangedAt, DateTime.utc(2027, 1, 2));
  });

  test('QA S07-15 AC2 (round 9): harvests on one date come by when logged, '
      'not by id', () {
    final entries = [
      censusEntry('z1', _d(11, 20)),
      censusEntry('a1', _d(11, 20)),
      censusEntry('m1', _d(11, 19)),
    ];
    final report = censusReportOf(
      entries: entries,
      harvests: [
        harvestOf('a1', _d(11, 20)),
        harvestOf('z1', _d(11, 20)),
        harvestOf('m1', _d(11, 19)),
      ],
    );
    expect(
      [for (final row in exportedHarvests(report)) row.work.entry.id],
      ['m1', 'z1', 'a1'],
    );
  });
}
