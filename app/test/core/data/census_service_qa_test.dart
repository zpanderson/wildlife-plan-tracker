// QA for CensusService (S07-4 AC1, AC3, AC5): one transaction when a later
// write is refused, and the caller's mistakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

void main() {
  late CensusData c;
  late String ranch;

  setUp(() async {
    c = CensusData();
    ranch = await c.property();
  });
  tearDown(() => c.close());

  Future<Map<String, int>> rows() async => {
    for (final table in [
      'log_entries',
      'census_surveys',
      'census_counts',
      'harvest_records',
      'entry_features',
      'changes',
    ])
      table: await c.rawCount(table),
  };

  group('QA S07-4 (round 2)', () {
    test('QA S07-4 AC1 (round 2): a count over 9,999 in add is refused '
        '(invalid) after the entry and the survey are written, and neither '
        'stays', () async {
      final route = await c.route(ranch);
      final before = await rows();
      await expectLater(
        c.census.add(
          c.countEntry(ranch),
          spotlight,
          featureIds: [route],
          counts: {bucks: 3, does: 10000},
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await rows(), before);
    });

    test('QA S07-4 AC3 (round 2): an update whose survey was deleted '
        'elsewhere is gone, and the entry fields and links it changed first '
        'are rolled back', () async {
      final route = await c.route(ranch);
      final saved = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3},
      );
      await c.db.customStatement(
        'UPDATE census_surveys SET deleted_at = ? WHERE id = ?',
        ['2026-09-01T12:00:00.000Z', saved.detailId],
      );
      final before = await rows();
      final entryBefore = await c.entryRow(saved.entry.id);
      c.tick();
      await expectLater(
        c.census.update(
          saved.entry.id,
          opened: CensusFormValues(
            entry: c.countEntry(ranch),
            detail: spotlight,
            counts: {bucks: 3},
          ),
          now: CensusFormValues(
            entry: c.countEntry(ranch, notes: 'Changed'),
            detail: spotlight,
            featureIds: {route},
            counts: {bucks: 5},
          ),
        ),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await rows(), before);
      expect(await c.entryRow(saved.entry.id), entryBefore);
    });

    test('QA S07-4 AC3, AC11 (round 2): an entry field stored out of shape '
        '(observers over 100 characters, from before the rule) never stops '
        'a Save that changes another entry field or the survey', () async {
      final saved = await c.census.add(c.countEntry(ranch), spotlight);
      final long = 'A' * 150;
      await c.db.customStatement(
        'UPDATE log_entries SET performed_by = ? WHERE id = ?',
        [long, saved.entry.id],
      );
      c.tick();
      final result = await c.census.update(
        saved.entry.id,
        opened: CensusFormValues(
          entry: c.countEntry(ranch, performedBy: long),
          detail: spotlight,
        ),
        now: CensusFormValues(
          entry: c.countEntry(ranch, performedBy: long, notes: 'Clear night'),
          detail: const SurveyFields(
            method: CensusMethods.spotlight,
            startMinute: 21 * 60 + 10,
            temperatureF: 70,
            windMph: 6,
            windDirection: 'S',
            cloudCoverPct: 20,
          ),
        ),
      );
      expect(result.changed, isTrue);
      expect(result.entry.notes, 'Clear night');
      expect(result.entry.performedBy, long);
      expect(
        (await c.entryService.surveys.surveyFor(saved.entry.id))!.temperatureF,
        70,
      );
    });

    test('QA S07-4 AC5 (round 2): start without a start minute, counts on a '
        'harvest record and a changed method are caller mistakes '
        '(ArgumentError), writing nothing', () async {
      final before = await rows();
      await expectLater(
        c.census.start(
          c.countEntry(ranch),
          const SurveyFields(method: CensusMethods.spotlight),
        ),
        throwsArgumentError,
      );
      await expectLater(
        c.census.add(c.countEntry(ranch), buck, counts: {bucks: 1}),
        throwsArgumentError,
      );
      expect(await rows(), before);
      final saved = await c.census.add(c.countEntry(ranch), spotlight);
      final after = await rows();
      await expectLater(
        c.census.update(
          saved.entry.id,
          opened: CensusFormValues(
            entry: c.countEntry(ranch),
            detail: spotlight,
          ),
          now: CensusFormValues(
            entry: c.countEntry(ranch),
            detail: const SurveyFields(method: CensusMethods.incidental),
          ),
        ),
        throwsArgumentError,
      );
      expect(await rows(), after);
    });
  });
}
