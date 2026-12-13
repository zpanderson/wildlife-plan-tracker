// S07-4 AC3, AC11, AC12: harvest records: their blocking rules run again,
// an update writes only what changed (the merge groups whole, the measures
// as the stored object with its changed keys), and their history.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/harvest_record_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

void main() {
  late CensusData c;
  late HarvestRecordRepository repo;
  late String ranch;

  setUp(() async {
    c = CensusData();
    repo = c.entryService.harvests;
    ranch = await c.property();
  });
  tearDown(() => c.close());

  test('S07-4 AC11: a harvest record out of shape is refused (invalid), writing nothing', () async {
    final entry = await c.data.entries.add(c.countEntry(ranch));
    const deer = 'white_tailed_deer';
    for (final fields in [
      const HarvestFields(speciesKey: ''),
      const HarvestFields(speciesKey: '  '),
      const HarvestFields(speciesKey: deer, quantity: 0),
      const HarvestFields(speciesKey: deer, quantity: 1000),
      const HarvestFields(speciesKey: deer, sex: 'unknown'),
      const HarvestFields(speciesKey: deer, ageYears: 40.5),
      const HarvestFields(speciesKey: deer, ageYears: 3.25),
      const HarvestFields(speciesKey: deer, weightLb: 0),
      const HarvestFields(speciesKey: deer, weightLb: 3000.5),
      const HarvestFields(speciesKey: deer, weightLb: 142.25),
      const HarvestFields(
        speciesKey: deer,
        measurements: {HarvestMeasureKeys.pointsLeft: 51},
      ),
      const HarvestFields(
        speciesKey: deer,
        measurements: {HarvestMeasureKeys.pointsRight: 4.5},
      ),
      const HarvestFields(
        speciesKey: deer,
        measurements: {HarvestMeasureKeys.insideSpreadIn: 100},
      ),
      const HarvestFields(
        speciesKey: deer,
        measurements: {HarvestMeasureKeys.baseLeftIn: 4.0625},
      ),
      const HarvestFields(
        speciesKey: deer,
        measurements: {HarvestMeasureKeys.grossScoreIn: 500.125},
      ),
      const HarvestFields(
        speciesKey: deer,
        measurements: {'beard_in': double.nan},
      ),
    ]) {
      await expectLater(
        repo.addForEntry(entry.id, fields),
        throwsRefused(WriteRefusalReason.invalid),
        reason: '${fields.errors()}',
      );
    }
    expect(await c.rawCount('harvest_records'), 0);
    final saved = await repo.addForEntry(
      entry.id,
      const HarvestFields(
        speciesKey: deer,
        quantity: 999,
        ageYears: 40,
        weightLb: 3000,
        measurements: {
          HarvestMeasureKeys.pointsLeft: 50,
          HarvestMeasureKeys.insideSpreadIn: 99.875,
          HarvestMeasureKeys.grossScoreIn: 500,
          'beard_in': 9.5,
        },
      ),
    );
    expect(saved.quantity, 999);
  });

  test('S07-4 AC3: an update writes only the fields the form changed; the age and the weight merge whole with their kinds; the measures change on the stored object, keeping keys this build doesn\'t know', () async {
    final saved = await c.census.add(c.countEntry(ranch), buck);
    // Another writer: the age class, the lactating flag and a measure this
    // build doesn't know.
    await c.data.writer.update(
      c.db.harvestRecords,
      saved.detailId,
      const HarvestRecordsCompanion(
        ageClass: Value('adult'),
        lactating: Value(0),
        measurements: Value(
          '{"points_left":5,"inside_spread_in":16.25,"beard_in":"long"}',
        ),
      ),
      c.stamps.stamp,
    );
    c.tick();
    final updated = await repo.update(
      saved.detailId,
      opened: buck,
      now: const HarvestFields(
        speciesKey: 'white_tailed_deer',
        sex: HarvestSexes.male,
        ageYears: 3.5,
        weightLb: 150,
        weightKind: 'fieldDressed',
        measurements: {
          HarvestMeasureKeys.pointsLeft: 6,
          HarvestMeasureKeys.pointsRight: 5,
        },
      ),
    );
    expect(updated.ageClass, 'adult');
    expect(updated.lactating, isFalse);
    expect(updated.weightLb, 150);
    expect(updated.weightKind, 'fieldDressed');
    expect(
      updated.measurements.text,
      '{"points_left":6,"beard_in":"long","points_right":5}',
    );
  });

  test('S07-4 AC12: every changed shared field of the harvest record is kept in changes', () async {
    final saved = await c.census.add(c.countEntry(ranch), buck);
    c.tick();
    await repo.update(
      saved.detailId,
      opened: buck,
      now: const HarvestFields(
        speciesKey: 'mule_deer',
        quantity: 2,
        sex: HarvestSexes.male,
        ageYears: 4.5,
        weightLb: 142,
        lactating: false,
        measurements: {HarvestMeasureKeys.pointsLeft: 5},
      ),
    );
    expect(await c.history('harvest_records', saved.detailId), [
      'species_key: "white_tailed_deer" -> "mule_deer"',
      'quantity: 1 -> 2',
      'age_years: 3.5 -> 4.5',
      'lactating: null -> 0',
      'measurements: "{\\"points_left\\":5,\\"inside_spread_in\\":16.25}" '
          '-> "{\\"points_left\\":5}"',
    ]);
  });
}
