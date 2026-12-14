// QA for HarvestRecordRepository (S07-4): its refusals beyond the
// criteria's examples (AC3, AC11).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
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

  group('QA S07-4 (round 2)', () {
    HarvestFields withPoints(num points) => HarvestFields(
      speciesKey: buck.speciesKey,
      sex: buck.sex,
      ageYears: buck.ageYears,
      weightLb: buck.weightLb,
      measurements: {
        ...buck.measurements,
        HarvestMeasureKeys.pointsLeft: points,
      },
    );

    test('QA S07-4 AC11 (round 2): a measure that is not a finite number is '
        'refused as invalid on an add, writing nothing', () async {
      for (final bad in [
        double.infinity,
        double.negativeInfinity,
        double.nan,
      ]) {
        final entry = await c.data.entries.add(c.countEntry(ranch));
        await expectLater(
          repo.addForEntry(entry.id, withPoints(bad)),
          throwsRefused(WriteRefusalReason.invalid),
          reason: 'add $bad',
        );
        expect(await repo.recordFor(entry.id), isNull, reason: 'add $bad');
      }
    });

    test(
      'QA S07-4 AC11 (round 2, D07-2): a measure that is not a finite '
      'number is refused as invalid on an update, writing nothing',
      () async {
        final saved = await c.census.add(c.countEntry(ranch), buck);
        final stored = (await repo.getRecord(saved.detailId))!;
        for (final bad in [
          double.infinity,
          double.negativeInfinity,
          double.nan,
        ]) {
          await expectLater(
            repo.update(saved.detailId, opened: buck, now: withPoints(bad)),
            throwsRefused(WriteRefusalReason.invalid),
            reason: 'update $bad',
          );
          final after = (await repo.getRecord(saved.detailId))!;
          expect(after.measurements.text, stored.measurements.text);
          expect(after.stamps.updatedAt, stored.stamps.updatedAt);
        }
      },
      skip:
          'D07-2: HarvestRecordRepository.update builds the measurements '
          'JSON (jsonEncode) before it runs the rules, so it throws a '
          'JsonUnsupportedObjectError, not WriteRefused invalid',
    );

    test(
      'QA S07-4 AC3 (round 2): a Save that changes only the age class or '
      'only the weight kind writes its whole group, as the form shows it, '
      "over another writer's age or weight (design 6.2's merge groups)",
      () async {
        final saved = await c.census.add(c.countEntry(ranch), buck);
        await c.db.customStatement(
          'UPDATE harvest_records SET age_years = 4.5, weight_lb = 150.0 '
          'WHERE id = ?',
          [saved.detailId],
        );
        c.tick();
        final updated = await repo.update(
          saved.detailId,
          opened: buck,
          now: HarvestFields(
            speciesKey: buck.speciesKey,
            sex: buck.sex,
            ageYears: buck.ageYears,
            ageClass: 'adult',
            weightLb: buck.weightLb,
            weightKind: 'live',
            measurements: buck.measurements,
          ),
        );
        expect(updated.ageYears, 3.5);
        expect(updated.ageClass, 'adult');
        expect(updated.weightLb, 142);
        expect(updated.weightKind, 'live');
      },
    );

    test('QA S07-4 AC11 (round 2): an age or a weight that is not a finite '
        'number is refused as invalid, never stored as NULL', () async {
      final saved = await c.census.add(c.countEntry(ranch), buck);
      for (final bad in [double.nan, double.infinity]) {
        await expectLater(
          repo.update(
            saved.detailId,
            opened: buck,
            now: HarvestFields(
              speciesKey: buck.speciesKey,
              sex: buck.sex,
              ageYears: bad,
              weightLb: buck.weightLb,
              measurements: buck.measurements,
            ),
          ),
          throwsRefused(WriteRefusalReason.invalid),
          reason: 'age $bad',
        );
        await expectLater(
          repo.update(
            saved.detailId,
            opened: buck,
            now: HarvestFields(
              speciesKey: buck.speciesKey,
              sex: buck.sex,
              ageYears: buck.ageYears,
              weightLb: bad,
              measurements: buck.measurements,
            ),
          ),
          throwsRefused(WriteRefusalReason.invalid),
          reason: 'weight $bad',
        );
      }
      final after = (await repo.getRecord(saved.detailId))!;
      expect(after.ageYears, 3.5);
      expect(after.weightLb, 142);
    });
  });
}
