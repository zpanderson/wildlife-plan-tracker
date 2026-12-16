// S07-4 AC7, AC11, AC12: census surveys: the tiles' one query, the
// survey's blocking rules run again, and its history (LOG-9).
import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

void main() {
  late CensusData c;
  late CensusSurveyRepository repo;
  late String ranch;
  late _SelectLog log;

  setUp(() async {
    log = _SelectLog();
    c = CensusData(AppDatabase(NativeDatabase.memory().interceptWith(log)));
    repo = c.entryService.surveys;
    ranch = await c.property();
  });
  tearDown(() => c.close());

  Map<String, Map<String, int>> totalsOf(SurveyTotals totals) => {
    for (final species in totals.speciesKeys)
      species: Map.of(totals.classesOf(species)),
  };

  group('S07-4 AC7: one query for a list\'s tiles', () {
    test('S07-4 AC7: every census total and harvest summary of a list of entries, from live rows only', () async {
      final count = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 3, does: 5, hogs: 2},
      );
      c.tick();
      await c.census.addTap(count.detailId, bucks);
      c.tick();
      final undone = await c.census.addTap(count.detailId, fawns);
      await c.census.undoTap(undone);
      final observation = await c.census.add(
        c.countEntry(ranch),
        const SurveyFields(method: CensusMethods.incidental),
      );
      final harvest = await c.census.add(c.countEntry(ranch), buck);
      final plain = await c.data.entries.add(
        c.countEntry(ranch, activity: Activity.supplementalFood),
      );
      final deleted = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 40},
      );
      await c.entryService.softDelete(deleted.entry.id);

      final summaries = await repo.getSummaries([
        count.entry.id,
        observation.entry.id,
        harvest.entry.id,
        plain.id,
        deleted.entry.id,
      ]);
      expect(summaries.keys.toSet(), {
        count.entry.id,
        observation.entry.id,
        harvest.entry.id,
      });
      final run = summaries[count.entry.id]! as SurveySummary;
      expect(run.method, CensusMethods.spotlight);
      expect(totalsOf(run.totals), {
        'white_tailed_deer': {'adultMale': 4, 'adultFemale': 5},
        'feral_hog': {'unidentified': 2},
      });
      final seen = summaries[observation.entry.id]! as SurveySummary;
      expect(seen.method, CensusMethods.incidental);
      expect(seen.totals.total, 0);
      final taken = summaries[harvest.entry.id]! as HarvestSummary;
      expect(taken.speciesKey, 'white_tailed_deer');
      expect(taken.quantity, 1);
      expect(taken.sex, HarvestSexes.male);
      expect(taken.ageYears, 3.5);
      expect(taken.weightLb, 142);
      expect(await repo.getSummaries(const []), isEmpty);
    });

    test('S07-4 AC7: one statement reads them all, and its stream runs again when a line is added', () async {
      final count = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 1},
      );
      final harvest = await c.census.add(c.countEntry(ranch), buck);
      log.selects.clear();
      await repo.getSummaries([count.entry.id, harvest.entry.id]);
      expect(log.selects, hasLength(1));

      final emitted = <int>[];
      final done = Completer<void>();
      final subscription = repo
          .watchSummaries([count.entry.id, harvest.entry.id])
          .listen((map) {
            emitted.add((map[count.entry.id]! as SurveySummary).totals.total);
            if (emitted.length == 2 && !done.isCompleted) done.complete();
          });
      await pumpEventQueue();
      await c.census.addTap(count.detailId, bucks);
      await done.future.timeout(const Duration(seconds: 5));
      await subscription.cancel();
      expect(emitted, [1, 2]);
    });
  });

  group("S07-8: a property's spotlight counts", () {
    test('S07-8 AC2, AC6: each live spotlight count with its date, '
        'observers, when its survey was made and its live links; other '
        'methods, other properties and deleted rows are left out', () async {
      final north = await c.route(ranch);
      final feeder = await c.feeder(ranch);
      final other = await c.property('Hilltop');
      final first = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 8, 12)),
        spotlight,
        featureIds: {north, feeder},
      );
      c.tick();
      final second = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 8, 20), performedBy: null),
        spotlight,
      );
      c.tick();
      await c.census.add(
        c.countEntry(ranch),
        const SurveyFields(method: CensusMethods.incidental),
      );
      await c.census.add(c.countEntry(other), spotlight);
      final deleted = await c.census.add(c.countEntry(ranch), spotlight);
      await c.entryService.softDelete(deleted.entry.id);

      final runs = await repo.watchSpotlightRuns(ranch).first;
      final byEntry = {for (final run in runs) run.entryId: run};
      expect(byEntry.keys.toSet(), {first.entry.id, second.entry.id});
      final one = byEntry[first.entry.id]!;
      expect(one.date, DateTime.utc(2026, 8, 12));
      expect(one.observers, 'Ana');
      expect(one.featureIds, {north, feeder});
      final two = byEntry[second.entry.id]!;
      expect(two.observers, null);
      expect(two.featureIds, isEmpty);
      expect(two.createdAt.isAfter(one.createdAt), isTrue);
    });

    test('S07-8 AC3: an unlinked feature is left out, and the stream emits '
        'again when a link changes', () async {
      final north = await c.route(ranch);
      final creek = await c.route(ranch, 'Creek Road');
      final count = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        featureIds: {north},
      );
      final seen = <Set<String>>[];
      final done = Completer<void>();
      final subscription = repo.watchSpotlightRuns(ranch).listen((runs) {
        seen.add(runs.single.featureIds);
        if (seen.length == 2 && !done.isCompleted) done.complete();
      });
      await pumpEventQueue();
      c.tick();
      await c.links.setFeatures(count.entry.id, {creek});
      await done.future.timeout(const Duration(seconds: 5));
      await subscription.cancel();
      expect(seen.first, {north});
      expect(seen.last, {creek});
    });
  });

  group("S07-12: a property's census records by year", () {
    test("S07-12 AC2: the years' live surveys with their totals and "
        "harvest records, each with its entry's date; another year, "
        'another property and deleted rows are left out', () async {
      // Today is in 2027, so Jan 1, 2027 can be logged.
      c.stamps.now = DateTime.utc(2027, 3, 1, 12);
      final other = await c.property('Hilltop');
      final dec31 = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 12, 31)),
        spotlight,
        counts: {bucks: 3, does: 5},
      );
      final jan1Last = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2025, 1, 1)),
        const SurveyFields(method: CensusMethods.incidental),
        counts: {does: 2},
      );
      final harvest = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 11, 14)),
        buck,
      );
      // Out of the years, on another property, or deleted.
      await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2024, 12, 31)),
        spotlight,
        counts: {bucks: 9},
      );
      await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2027, 1, 1)),
        spotlight,
      );
      await c.census.add(c.countEntry(other), spotlight, counts: {bucks: 1});
      final deleted = await c.census.add(
        c.countEntry(ranch),
        spotlight,
        counts: {bucks: 40},
      );
      await c.entryService.softDelete(deleted.entry.id);

      final records = await repo
          .watchSummariesInYears(ranch, fromYear: 2025, toYear: 2026)
          .first;
      final byEntry = {
        for (final (:date, :summary) in records)
          summary.entryId: (date: date, summary: summary),
      };
      expect(byEntry.keys.toSet(), {
        dec31.entry.id,
        jan1Last.entry.id,
        harvest.entry.id,
      });
      final count = byEntry[dec31.entry.id]!;
      expect(count.date, DateTime.utc(2026, 12, 31));
      final run = count.summary as SurveySummary;
      expect(run.method, CensusMethods.spotlight);
      expect(totalsOf(run.totals), {
        'white_tailed_deer': {'adultMale': 3, 'adultFemale': 5},
      });
      final seen = byEntry[jan1Last.entry.id]!;
      expect(seen.date, DateTime.utc(2025, 1, 1));
      expect((seen.summary as SurveySummary).method, CensusMethods.incidental);
      final taken = byEntry[harvest.entry.id]!;
      expect(taken.date, DateTime.utc(2026, 11, 14));
      expect((taken.summary as HarvestSummary).speciesKey, 'white_tailed_deer');
    });

    test('S07-12 AC2: one statement, run again when a line is added or an '
        "entry's date moves to another year", () async {
      c.stamps.now = DateTime.utc(2027, 9, 1, 12);
      final count = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 8, 12)),
        spotlight,
        counts: {bucks: 1},
      );
      log.selects.clear();
      final seen = <int?>[];
      final done = Completer<void>();
      final subscription = repo
          .watchSummariesInYears(ranch, fromYear: 2026, toYear: 2026)
          .listen((records) {
            seen.add(
              records.isEmpty
                  ? null
                  : (records.single.summary as SurveySummary).totals.total,
            );
            if (seen.length == 3 && !done.isCompleted) done.complete();
          });
      await pumpEventQueue();
      expect(log.selects, hasLength(1));
      await c.census.addTap(count.detailId, bucks);
      await pumpEventQueue();
      c.tick();
      await c.data.entries.update(
        count.entry.id,
        c.countEntry(ranch, date: DateTime.utc(2027, 8, 12)),
      );
      await done.future.timeout(const Duration(seconds: 5));
      await subscription.cancel();
      expect(seen, [1, 2, null]);
    });
  });

  group('S07-4 AC11: the survey\'s rules run again', () {
    test('S07-4 AC11: a survey out of shape is refused (invalid) on add and on update, writing nothing', () async {
      final entry = await c.data.entries.add(c.countEntry(ranch));
      for (final fields in [
        const SurveyFields(method: CensusMethods.custom),
        SurveyFields(method: CensusMethods.custom, methodName: 'x' * 101),
        const SurveyFields(method: ' '),
        const SurveyFields(method: 'spotlight', startMinute: 1440),
        const SurveyFields(method: 'spotlight', endMinute: -1),
        const SurveyFields(method: 'spotlight', temperatureF: -61),
        const SurveyFields(method: 'spotlight', temperatureF: 141),
        const SurveyFields(method: 'spotlight', windMph: 201),
        const SurveyFields(method: 'spotlight', cloudCoverPct: 101),
        SurveyFields(method: 'spotlight', weatherNotes: 'x' * 201),
      ]) {
        await expectLater(
          repo.addForEntry(entry.id, fields),
          throwsRefused(WriteRefusalReason.invalid),
          reason: '${fields.errors()}',
        );
      }
      expect(await c.rawCount('census_surveys'), 0);
      final saved = await repo.addForEntry(
        entry.id,
        const SurveyFields(
          method: CensusMethods.custom,
          methodName: 'Bird point count',
          temperatureF: -60,
          startMinute: 1439,
          endMinute: 0,
        ),
      );
      await expectLater(
        repo.update(
          saved.id,
          opened: const SurveyFields(method: CensusMethods.custom),
          now: const SurveyFields(method: CensusMethods.custom, methodName: ''),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect((await repo.getSurvey(saved.id))!.methodName, 'Bird point count');
    });
  });

  test(
    'S07-4 AC12: every changed shared field of the survey is kept in changes',
    () async {
      final saved = await c.census.add(c.countEntry(ranch), spotlight);
      c.tick();
      await repo.update(
        saved.detailId,
        opened: spotlight,
        now: const SurveyFields(
          method: CensusMethods.spotlight,
          startMinute: 21 * 60 + 10,
          endMinute: 23 * 60,
          observedFrom: 'vehicle',
          temperatureF: 75,
          windMph: 6,
          windDirection: 'SE',
          cloudCoverPct: 20,
          weatherNotes: 'Humid',
        ),
      );
      expect(await c.history('census_surveys', saved.detailId), [
        'end_minute: null -> 1380',
        'observed_from: null -> "vehicle"',
        'temperature_f: 78 -> 75',
        'wind_direction: "S" -> "SE"',
        'weather_notes: null -> "Humid"',
      ]);
    },
  );
}

/// Records the SQL of each select it passes on.
class _SelectLog extends QueryInterceptor {
  final selects = <String>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    selects.add(statement);
    return super.runSelect(executor, statement, args);
  }
}
