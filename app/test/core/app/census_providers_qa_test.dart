// QA for core/app/census_providers.dart. S07-9 AC14, round 6: a stale
// `census.activeRun` is cleared only while it still names that entry,
// even when another count is started between the read and the clear; a
// restore (DeviceIdentity.renew, the app's afterRestore) clears a count in
// progress that the restored database names.
//
// Round 7 (2026-12-17), S07-13 AC5 with S07-12's provider: on one database
// with the edges the two reads could take apart (an undone tap, a custom
// species of kind "Deer", a measurement deleted, a route deleted, an entry
// deleted, a count from 11:40 PM on Dec 31 to 12:50 AM, two counts of one
// route on one date), the provider and the report's section give the same
// season for 2025, 2026 and 2027, and each count's own figures in the
// report's tables are the Entry screen's.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/data/report_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_season.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart'
    show OneRoute;
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart';
import '../../support/forms/form_fonts.dart' show bundledForm;
import '../../support/route_visibility_helpers.dart' show routeLine;
import '../../support/test_app.dart';
import '../../support/test_dates.dart' show localMoment;

/// Settings whose first [removeValue] of `census.activeRun` finds another
/// count started just before it runs: [startedMeanwhile] is set first.
class _StartedMeanwhile extends LocalSettingsRepository {
  _StartedMeanwhile(TestApp app, this.startedMeanwhile)
    : super(app.db, clock: app.clock);

  final String startedMeanwhile;
  final removals = <(String, String, bool)>[];
  var _raced = false;

  @override
  Future<bool> removeValue(String key, String value) async {
    if (!_raced && key == SettingKeys.censusActiveRun) {
      _raced = true;
      await setValue(key, startedMeanwhile);
    }
    final removed = await super.removeValue(key, value);
    removals.add((key, value, removed));
    return removed;
  }
}

void main() {
  group('QA S07-9 AC14 (round 6): census.activeRun', () {
    late TestApp app;
    late CensusService census;
    late String ranch;

    setUp(() async {
      app = TestApp();
      census = censusServiceOf(app);
      ranch = (await app.addProperty('Home Ranch')).id;
    });

    Future<CensusRecord> started(int startMinute) {
      app.now = app.now.add(const Duration(seconds: 1));
      return census.start(
        EntryFields(
          propertyId: ranch,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 28),
          description: 'Spotlight count',
        ),
        SurveyFields(method: CensusMethods.spotlight, startMinute: startMinute),
      );
    }

    /// [container]'s count in progress, once loaded and any clear settled.
    ///
    /// Round 7 (2026-12-17): it waits up to 5 s for a value or an error
    /// (`requireValue` then throws the error), before and after the settle,
    /// in place of about 1 s before it only: with other files loading
    /// beside it (a focused run, a probe, a developer's shard 2) the first
    /// read took longer and `requireValue` met the loading state. What it
    /// checks is unchanged.
    Future<CountInProgress?> inProgress(ProviderContainer container) async {
      Future<void> loaded() async {
        for (var i = 0; i < 500; i++) {
          final now = container.read(countInProgressProvider);
          if (now.hasValue || now.hasError) return;
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }

      await Future<void>.delayed(const Duration(milliseconds: 10));
      await loaded();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await loaded();
      return container.read(countInProgressProvider).requireValue;
    }

    ProviderContainer containerWith(List<Override> extra) {
      final container = ProviderContainer(
        overrides: [...app.overrides, ...extra],
      );
      final keep = container.listen(countInProgressProvider, (_, _) {});
      addTearDown(() {
        keep.close();
        container.dispose();
      });
      return container;
    }

    test('QA S07-9 AC14 (round 6): a value naming a deleted count, read just '
        'as another count is started, leaves the new count named; the new '
        'count is the one in progress', () async {
      final deleted = await started(21 * 60);
      final fresh = await started(22 * 60);
      await census.entryService.softDelete(deleted.entry.id);
      await app.settings.setValue(
        SettingKeys.censusActiveRun,
        deleted.entry.id,
      );
      final settings = _StartedMeanwhile(app, fresh.entry.id);
      final container = containerWith([
        localSettingsRepositoryProvider.overrideWithValue(settings),
      ]);

      final run = await inProgress(container);
      // The stale value's clear ran, and found the new count's value.
      expect(settings.removals, [
        (SettingKeys.censusActiveRun, deleted.entry.id, false),
      ]);
      expect(
        await app.settings.getValue(SettingKeys.censusActiveRun),
        fresh.entry.id,
      );
      expect(run?.entryId, fresh.entry.id);
      expect(run?.startMinute, 22 * 60);
    });

    test('QA S07-9 AC14 (round 6): a restore (the app\'s afterRestore, '
        'DeviceIdentity.renew) clears a count in progress that the restored '
        'database names, and leaves the count itself as it was', () async {
      final count = await started(21 * 60 + 42);
      await app.settings.setValue(SettingKeys.censusActiveRun, count.entry.id);
      final container = containerWith(const []);
      expect((await inProgress(container))?.entryId, count.entry.id);

      await DeviceIdentity(
        store: app.deviceIds,
        settings: app.settings,
      ).renew();

      expect(await inProgress(container), isNull);
      expect(await app.settings.getValue(SettingKeys.censusActiveRun), isNull);
      // The count is untouched: no end time was written for it.
      final survey = await census.surveys.surveyFor(count.entry.id);
      expect(survey?.endMinute, isNull);
      expect(survey?.startMinute, 21 * 60 + 42);
    });
  });
  group("QA S07-13 AC5 (round 7): the report and a count's Entry screen, at "
      'the edges', () {
    Future<CensusSeason> seasonOf(
      ProviderContainer container,
      CensusSeasonKey key,
    ) async {
      final keep = container.listen(censusSeasonProvider(key), (_, _) {});
      addTearDown(keep.close);
      for (var i = 0; i < 300; i++) {
        final value = container.read(censusSeasonProvider(key));
        if (value.hasError) fail('${value.error}');
        if (value.hasValue) return value.requireValue;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      fail('the season never loaded');
    }

    List<Object?> figuresSaid(HerdFigures f) => [
      f.runCount,
      f.runsWithAcres,
      f.deer,
      f.acresPerDeer.text,
      f.acresPerDeer.absence,
      f.ratios.bucks,
      f.ratios.does,
      f.ratios.fawns,
      f.ratios.bucksToDoesText,
      f.ratios.fawnsPerDoe?.text,
    ];

    List<Object?> said(CensusSeason season) => [
      season.year,
      for (final run in season.runs) ...[
        run.entryId,
        run.date,
        run.route,
        run.routeName,
        run.acres.miles,
        run.acres.visibleAcres,
        run.acres.measurement?.id,
        run.run.totals.total,
        for (final (:species, :figures) in season.runFigures(run.entryId)) ...[
          species.key,
          ...figuresSaid(figures),
        ],
      ],
      season.miles,
      season.lastYearRuns,
      for (final species in season.species) ...[
        species.species.key,
        species.species.name,
        ...figuresSaid(species.figures.spotlight),
        if (species.lastYear case final last?) ...figuresSaid(last),
        species.figures.withDaylight?.bucksToDoesText,
        species.figures.withDaylight?.fawnsPerDoe?.text,
        species.identified,
      ],
      ...season.advice,
    ];

    test('QA S07-13 AC5 (round 7): an undone tap, a custom deer species, a '
        'deleted measurement, a deleted route, a deleted entry, a count from '
        '11:40 PM on Dec 31 to 12:50 AM and two counts of one route on one '
        'date: the same season from the provider and the report for 2025, '
        "2026 and 2027, and each count's own figures in the report's tables "
        "are its Entry screen's", () async {
      final ranch = await CountRanch.make(now: localMoment(2027, 1, 5));
      final app = ranch.app;
      final container = ProviderContainer(overrides: ranch.overrides());
      addTearDown(container.dispose);
      final census = censusServiceOf(app);
      final sika = await PropertySpeciesRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      ).addCustom(ranch.property.id, name: 'Sika deer', group: 'deer');
      final sikaUnknown = (
        speciesKey: sika.speciesKey,
        classKey: 'unidentified',
      );
      final visibility = RouteVisibilityRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );
      final oldRoad = await ranch.map.add(
        ranch.property.id,
        'Old Road',
        routeLine(3, longitude: -98.6),
      );
      await ranch.measure(150, featureId: oldRoad.id, miles: 3);
      final creekMeasured = await ranch.measure(
        300,
        featureId: ranch.creekRoad.id,
        miles: 4.1,
      );

      final north = {ranch.northLoop.id};
      final first = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: north,
        counts: {
          deerBucks: 5,
          deerDoes: 12,
          deerFawns: 8,
          deerUnknown: 3,
          sikaUnknown: 4,
        },
      );
      // A tap undone: its line is deleted and adds nothing.
      final tap = await census.addTap(first.detailId, deerFawns);
      await census.undoTap(tap);
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: north,
        counts: {deerBucks: 1, deerDoes: 2},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 9, 9),
        featureIds: {ranch.creekRoad.id},
        counts: {deerBucks: 2, deerDoes: 6, deerFawns: 3},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {oldRoad.id, ranch.feeder.id},
        counts: {deerDoes: 7, sikaUnknown: 9},
      );
      final night = await ranch.logCount(
        date: DateTime.utc(2026, 12, 31),
        featureIds: north,
        startMinute: 23 * 60 + 40,
        endMinute: 50,
        counts: {deerBucks: 2, deerDoes: 3},
      );
      final gone = await ranch.logCount(
        date: DateTime.utc(2026, 10, 1),
        featureIds: north,
        counts: {deerUnknown: 50},
      );
      await ranch.logCount(
        date: DateTime.utc(2025, 8, 20),
        featureIds: north,
        counts: {deerUnknown: 30},
      );
      await ranch.logCount(
        date: DateTime.utc(2027, 1, 1),
        featureIds: north,
        counts: {deerBucks: 1, deerDoes: 1},
      );
      await logObservations(app, ranch.property.id, count: 1);
      app.now = app.now.add(const Duration(seconds: 1));
      await census.add(
        EntryFields(
          propertyId: ranch.property.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 1, 10),
          description: 'Harvest record',
        ),
        const HarvestFields(speciesKey: 'white_tailed_deer', sex: 'female'),
      );
      // Deleted after logging: Creek Road's measurement, Old Road itself,
      // and one count's entry.
      await visibility.softDelete(creekMeasured.id);
      // As FeatureService deletes a feature: its placements, then its
      // measurements with the same time (D38); its links stay.
      await ranch.map.features.softDelete(oldRoad.id);
      await visibility.softDeleteForFeature(
        oldRoad.id,
        (await ranch.map.features.getFeature(oldRoad.id))!.deletedAt!,
      );
      await census.entryService.softDelete(gone.entry.id);

      final reports = ReportService(
        db: ranch.db,
        answers: ReportAnswerRepository(
          ranch.db,
          clock: app.clock,
          currentUserId: () async => 'local:test-user',
        ),
      );
      for (final year in [2025, 2026, 2027]) {
        final screen = await seasonOf(container, (
          propertyId: ranch.property.id,
          year: year,
        ));
        final inputs = await reports.readInputs(
          ranch.property.id,
          year,
          form: bundledForm(),
          species: diskSpeciesCatalog(),
          references: diskReferences(),
        );
        final section = buildYearReport(
          inputs!,
          year: year,
          today: DateTime.utc(2027, 1, 5),
        ).census!;
        expect(said(section.season), said(screen), reason: '$year');
        // Each count's own figures in the report's tables (one table for
        // each of the season's deer species) are the Entry screen's.
        for (final (i, run) in section.runs.indexed) {
          final own = screen.runFigures(run.record.entryId);
          for (final (:species, :figures) in own) {
            final table = section.deer.singleWhere(
              (d) => d.speciesKey == species.key,
            );
            expect(
              figuresSaid(table.runs[i]),
              figuresSaid(figures),
              reason: '$year ${run.record.entryId} ${species.key}',
            );
          }
        }
        expect(section.advice.take(screen.advice.length), screen.advice);
      }

      final y2026 = await seasonOf(container, (
        propertyId: ranch.property.id,
        year: 2026,
      ));
      // The deleted entry is in neither; the night of Dec 31 is 2026's.
      expect(y2026.run(gone.entry.id), isNull);
      expect(y2026.runs.last.entryId, night.entry.id);
      expect(y2026.runs.last.date, DateTime.utc(2026, 12, 31));
      // The undone tap adds nothing: 28 + 4 sika on the first count.
      expect(y2026.run(first.entry.id)!.run.totals.total, 32);
      // Creek Road's measurement deleted: its map length, no acres.
      final creek = y2026.runs.singleWhere(
        (r) => r.route == OneRoute(ranch.creekRoad.id),
      );
      expect(creek.acres.visibleAcres, isNull);
      expect(creek.acres.measurement, isNull);
      // Both deer species have figures, most counted first.
      expect(
        [for (final s in y2026.species) s.species.name],
        ['White-tailed deer', 'Sika deer'],
      );
      final y2027 = await seasonOf(container, (
        propertyId: ranch.property.id,
        year: 2027,
      ));
      expect(y2027.runs, hasLength(1));
      expect(y2027.lastYearRuns, y2026.runs.length);
    });
  });
}
