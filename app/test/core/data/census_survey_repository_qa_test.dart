// QA for CensusSurveyRepository's one query (S07-4 AC7): what is and isn't
// read, a list longer than SQLite's variable limit, and an empty list.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/census_helpers.dart';

/// Counts the SELECTs run.
final class _Selects extends QueryInterceptor {
  int count = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    count++;
    return super.runSelect(executor, statement, args);
  }
}

void main() {
  late CensusData c;
  late _Selects selects;
  late String ranch;

  setUp(() async {
    selects = _Selects();
    c = CensusData(AppDatabase(NativeDatabase.memory().interceptWith(selects)));
    ranch = await c.property();
  });
  tearDown(() => c.close());

  group('QA S07-4 (round 2)', () {
    test('QA S07-4 AC7 (round 2): a deleted entry, a survey deleted apart '
        'from its live entry, a deleted harvest record and a plain entry are '
        'absent; a survey whose lines were all undone has empty totals; '
        'unknown keys are summed as stored', () async {
      final deletedEntry = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3},
      );
      await c.entryService.softDelete(deletedEntry.entry.id);
      final lonely = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 4},
      );
      await c.db.customStatement(
        'UPDATE census_surveys SET deleted_at = ? WHERE id = ?',
        ['2026-09-01T12:00:00.000Z', lonely.detailId],
      );
      final harvest = await c.census.add(c.countEntry(ranch), buck);
      await c.db.customStatement(
        'UPDATE harvest_records SET deleted_at = ? WHERE id = ?',
        ['2026-09-01T12:00:00.000Z', harvest.detailId],
      );
      final plain = await c.data.entries.add(
        c.countEntry(ranch, activity: Activity.habitatControl),
      );
      final undone = await c.census.add(c.countEntry(ranch), spotlight);
      final tap = await c.census.addTap(undone.detailId, does);
      c.tick();
      await c.census.undoTap(tap);
      final odd = await c.census.add(c.countEntry(ranch), spotlight);
      for (final n in [2, 5]) {
        await c.otherPhonesLine(odd.detailId, (
          speciesKey: 'elk',
          classKey: 'yearling',
        ), n);
      }

      final summaries = await c.entryService.surveys.getSummaries([
        deletedEntry.entry.id,
        lonely.entry.id,
        harvest.entry.id,
        plain.id,
        undone.entry.id,
        odd.entry.id,
        'no-such-entry',
      ]);
      expect(summaries.keys.toSet(), {undone.entry.id, odd.entry.id});
      final empty = summaries[undone.entry.id]! as SurveySummary;
      expect(empty.totals.speciesKeys, isEmpty);
      final elk = summaries[odd.entry.id]! as SurveySummary;
      expect(elk.totals.count('elk', 'yearling'), 7);
    });

    test('QA S07-4 AC7 (round 2): a live survey or harvest record whose '
        "entry is deleted (another phone's delete arriving before its rows, "
        'design 6.2) is not there', () async {
      final count = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3},
      );
      final harvest = await c.census.add(c.countEntry(ranch), buck);
      for (final id in [count.entry.id, harvest.entry.id]) {
        await c.db.customStatement(
          'UPDATE log_entries SET deleted_at = ? WHERE id = ?',
          ['2026-09-01T12:00:00.000Z', id],
        );
      }
      expect(await c.rawCount('census_surveys', 'deleted_at IS NULL'), 1);
      expect(await c.rawCount('harvest_records', 'deleted_at IS NULL'), 1);
      expect(
        await c.entryService.surveys.getSummaries([
          count.entry.id,
          harvest.entry.id,
        ]),
        isEmpty,
      );
    });

    test('QA S07-4 AC7 (round 2): 1,500 entries are read in one SELECT '
        "(past SQLite's 999 variables), and no entry reads nothing", () async {
      final ids = <String>[];
      for (var i = 0; i < 1500; i++) {
        ids.add(
          (await c.census.add(
            c.countEntry(ranch),
            spotlight,
            counts: {bucks: 1 + i % 3},
          )).entry.id,
        );
      }
      selects.count = 0;
      final summaries = await c.entryService.surveys.getSummaries(ids);
      expect(selects.count, 1);
      expect(summaries, hasLength(1500));
      var bucksCounted = 0;
      for (final s in summaries.values) {
        bucksCounted += (s as SurveySummary).totals.count(
          bucks.speciesKey,
          bucks.classKey,
        );
      }
      expect(bucksCounted, 500 * (1 + 2 + 3));
      expect(await c.entryService.surveys.getSummaries(const []), isEmpty);
    });
  });
}
