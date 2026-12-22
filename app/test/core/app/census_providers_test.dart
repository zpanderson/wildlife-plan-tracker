// S07-5 (notes): the one provider of a property's listed species: the
// file's `listed` for a species with no row, else the row's, following
// the rows as they change. S07-7 AC10: the entry tiles' census lines.
// S07-10 AC6: a year of 500 observations.
// S07-9 AC14: the count in progress on this phone, and `census.activeRun`
// cleared once it names nothing in progress.
// S07-12 AC3: the season the herd figures read, from S07-3's functions.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/report_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_season.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart';
import '../../support/forms/form_fonts.dart' show bundledForm;
import '../../support/species_helpers.dart';
import '../../support/test_app.dart';

void main() {
  Future<PropertySpeciesList> listOf(
    ProviderContainer container,
    String propertyId,
  ) async {
    for (var i = 0; i < 100; i++) {
      final value = container.read(propertySpeciesListProvider(propertyId));
      if (value.hasError) fail('${value.error}');
      if (value.hasValue) return value.requireValue;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('the list never loaded');
  }

  test("S07-5 notes: the listed set is the file's for a species with no "
      "row, else the row's, and follows the rows", () async {
    final app = TestApp();
    final repository = TestSpeciesRepository(app);
    final ranch = (await app.addProperty('Home Ranch')).id;
    final other = (await app.addProperty('Hilltop Ranch')).id;
    final container = ProviderContainer(
      overrides: [...app.overrides, ...speciesOverrides(repository)],
    );
    addTearDown(container.dispose);
    for (final id in [ranch, other]) {
      final keep = container.listen(propertySpeciesListProvider(id), (_, _) {});
      addTearDown(keep.close);
    }

    expect((await listOf(container, ranch)).listedCount, 6);
    await repository.setListed(ranch, 'mule_deer', listed: true);
    await repository.setListed(ranch, 'coyote', listed: false);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final list = await listOf(container, ranch);
    expect(list.shown.any((s) => s.key == 'mule_deer'), isTrue);
    expect(list.shown.any((s) => s.key == 'coyote'), isFalse);
    expect(list.listedCount, 6);
    // Another property's list is its own.
    final otherList = await listOf(container, other);
    expect(otherList.shown.any((s) => s.key == 'coyote'), isTrue);
    expect(otherList.shown.any((s) => s.key == 'mule_deer'), isFalse);
  });

  test("S07-5 AC9: the species file that can't be read makes the list an "
      'error', () async {
    final app = TestApp(speciesCatalog: () => throw const FormatException());
    final ranch = (await app.addProperty('Home Ranch')).id;
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(container.dispose);
    final keep = container.listen(
      propertySpeciesListProvider(ranch),
      (_, _) {},
    );
    addTearDown(keep.close);
    for (var i = 0; i < 100; i++) {
      if (container.read(propertySpeciesListProvider(ranch)).hasError) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('the list never failed');
  });

  group('S07-7 AC10: the tiles\' census lines', () {
    Future<T> valueOf<T>(
      ProviderContainer container,
      ProviderListenable<AsyncValue<T>> provider,
    ) async {
      final keep = container.listen(provider, (_, _) {});
      addTearDown(keep.close);
      for (var i = 0; i < 200; i++) {
        final value = container.read(provider);
        if (value.hasError) fail('${value.error}');
        if (value.hasValue) return value.requireValue;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      fail('never loaded');
    }

    test('S07-7 AC10: a year\'s rows carry each census entry\'s line, a '
        "custom species named as typed, from one query for the list's census "
        'entries', () async {
      final (app, property, practices) = await censusApp();
      final surveys = CountingSurveyRepository(app);
      final census = censusServiceWith(app, surveys);
      final stag = await PropertySpeciesRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      ).addCustom(property.id, name: 'Red stag', group: 'hoofed');
      final counted = await logOtherSurvey(
        app,
        property.id,
        date: DateTime.utc(2026, 8, 3),
        counts: {
          (speciesKey: stag.speciesKey, classKey: 'unidentified'): 3,
          deerDoes: 1,
        },
      );
      final plain = await app.logWork(
        propertyId: property.id,
        practice: practices[2],
        date: DateTime.utc(2026, 8, 4),
        amount: 5,
      );
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          censusServiceProvider.overrideWithValue(census),
        ],
      );
      addTearDown(container.dispose);

      final rows = await valueOf(
        container,
        entryRowsProvider((propertyId: property.id, year: 2026)),
      );
      final byId = {for (final row in rows) row.entry.id: row};
      expect(
        byId[counted.entry.id]!.censusLine,
        '3 Red stag: 3 unidentified; 1 white-tailed deer',
      );
      expect(byId[plain.id]!.censusLine, isNull);
      expect(surveys.watched, [
        [counted.entry.id],
      ]);
      expect(surveys.reads, 0);
    });

    test('S07-7 AC10: a list with no census entry reads nothing', () async {
      final (app, property, practices) = await censusApp();
      final surveys = CountingSurveyRepository(app);
      await app.logWork(
        propertyId: property.id,
        practice: practices[2],
        date: DateTime.utc(2026, 8, 4),
        amount: 5,
      );
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          censusServiceProvider.overrideWithValue(
            censusServiceWith(app, surveys),
          ),
        ],
      );
      addTearDown(container.dispose);
      final rows = await valueOf(
        container,
        entryRowsProvider((propertyId: property.id, year: 2026)),
      );
      expect(rows, hasLength(1));
      expect(rows.single.censusLine, isNull);
      expect(surveys.watched, isEmpty);
    });

    test("S07-7 AC10: when the lines can't be read, the list still shows, "
        'with no line', () async {
      final (app, property, _) = await censusApp();
      final surveys = _FailingSurveys(app);
      final counted = await logOtherSurvey(
        app,
        property.id,
        date: DateTime.utc(2026, 8, 3),
        counts: {deerDoes: 1},
      );
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          censusServiceProvider.overrideWithValue(
            censusServiceWith(app, surveys),
          ),
        ],
      );
      addTearDown(container.dispose);
      final rows = await valueOf(
        container,
        entryRowsProvider((propertyId: property.id, year: 2026)),
      );
      expect(rows.single.entry.id, counted.entry.id);
      expect(rows.single.censusLine, isNull);
      expect(surveys.watched, hasLength(1));
    });
  });

  test('S07-10 AC6: a year of 500 observations: every row carries its line, '
      'from one query for the whole list', () async {
    final (app, property, _) = await censusApp();
    final surveys = CountingSurveyRepository(app);
    final census = censusServiceWith(app, surveys);
    final ids = await logObservations(
      app,
      property.id,
      count: 500,
      census: census,
    );
    final container = ProviderContainer(
      overrides: [
        ...app.overrides,
        censusServiceProvider.overrideWithValue(census),
      ],
    );
    addTearDown(container.dispose);
    final provider = entryRowsProvider((propertyId: property.id, year: 2026));
    final keep = container.listen(provider, (_, _) {});
    addTearDown(keep.close);
    // The rows show at once; the lines join them when the one query answers.
    for (var i = 0; i < 400; i++) {
      final rows = container.read(provider).value;
      if (rows != null &&
          rows.length == 500 &&
          rows.every((row) => row.censusLine != null)) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final rows = container.read(provider).requireValue;
    expect({for (final row in rows) row.entry.id}, ids.toSet());
    expect(rows.map((row) => row.censusLine).toSet(), {observationTileLine});
    expect(surveys.watched, hasLength(1));
    expect(surveys.watched.single.toSet(), ids.toSet());
    expect(surveys.reads, 0);
  }, timeout: const Timeout(Duration(minutes: 3)));

  group('S07-9 AC14: the count in progress on this phone', () {
    late TestApp app;
    late CensusService census;
    late String ranch;
    late ProviderContainer container;

    setUp(() async {
      app = TestApp();
      census = censusServiceOf(app);
      ranch = (await app.addProperty('Home Ranch')).id;
      container = ProviderContainer(overrides: app.overrides);
      final keep = container.listen(countInProgressProvider, (_, _) {});
      addTearDown(() {
        keep.close();
        container.dispose();
      });
    });

    EntryFields entry() => EntryFields(
      propertyId: ranch,
      activity: Activity.census,
      startDate: DateTime.utc(2026, 11, 28),
      description: 'Spotlight count',
    );

    Future<CensusRecord> started() => census.start(
      entry(),
      const SurveyFields(
        method: CensusMethods.spotlight,
        startMinute: 21 * 60 + 42,
      ),
    );

    /// The provider once loaded, after the rows and the setting settle.
    Future<CountInProgress?> inProgress() async {
      AsyncValue<CountInProgress?> value = const AsyncLoading();
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        value = container.read(countInProgressProvider);
        if (value.hasValue) break;
      }
      // A clear in flight settles too.
      await Future<void>.delayed(const Duration(milliseconds: 30));
      return container.read(countInProgressProvider).requireValue;
    }

    Future<String?> setting() =>
        app.settings.getValue(SettingKeys.censusActiveRun);

    test('S07-9 AC14: no value, no count in progress', () async {
      expect(await inProgress(), isNull);
      expect(await setting(), isNull);
    });

    test('S07-9 AC14 (S07-3 AC14): a value naming a live spotlight count with '
        'no end time is the count in progress, with its property, date and '
        'start', () async {
      final count = await started();
      await app.settings.setValue(SettingKeys.censusActiveRun, count.entry.id);
      final run = await inProgress();
      expect(run, isNotNull);
      expect(run!.entryId, count.entry.id);
      expect(run.surveyId, count.detailId);
      expect(run.propertyId, ranch);
      expect(run.date, DateTime.utc(2026, 11, 28));
      expect(run.startMinute, 21 * 60 + 42);
      expect(run.routeName, isNull);
      expect(await setting(), count.entry.id);
    });

    test(
      'S07-9 AC14: a value naming a count since deleted is cleared',
      () async {
        final count = await started();
        await app.settings.setValue(
          SettingKeys.censusActiveRun,
          count.entry.id,
        );
        expect(await inProgress(), isNotNull);
        await entryServiceOf(census).softDelete(count.entry.id);
        expect(await inProgress(), isNull);
        expect(await setting(), isNull);
      },
    );

    test('S07-9 AC14: a value naming a count finished in its form (an end '
        'time saved) is cleared', () async {
      final count = await started();
      await app.settings.setValue(SettingKeys.censusActiveRun, count.entry.id);
      expect(await inProgress(), isNotNull);
      await census.finish(count.detailId, 23 * 60 + 52);
      expect(await inProgress(), isNull);
      expect(await setting(), isNull);
    });

    test('S07-9 AC14: a value naming nothing live, a plain entry or another '
        'kind of survey is cleared', () async {
      await app.settings.setValue(SettingKeys.censusActiveRun, 'no-such-entry');
      expect(await inProgress(), isNull);
      expect(await setting(), isNull);

      final plain = await entryServiceOf(census).add(entry());
      await app.settings.setValue(SettingKeys.censusActiveRun, plain.id);
      expect(await inProgress(), isNull);
      expect(await setting(), isNull);

      final observation = await census.add(
        entry(),
        const SurveyFields(method: CensusMethods.incidental),
      );
      await app.settings.setValue(
        SettingKeys.censusActiveRun,
        observation.entry.id,
      );
      expect(await inProgress(), isNull);
      expect(await setting(), isNull);
    });

    test('S07-9 AC14: a restore clears it with the settings that describe '
        'the phone', () {
      expect(
        SettingKeys.clearedByRestore,
        contains(SettingKeys.censusActiveRun),
      );
    });
  });

  group('S07-12 AC3: the season the herd figures read', () {
    /// The season's value once read, failing on an error.
    Future<CensusSeason> seasonOf(
      ProviderContainer container,
      CensusSeasonKey key,
    ) async {
      final keep = container.listen(censusSeasonProvider(key), (_, _) {});
      addTearDown(keep.close);
      for (var i = 0; i < 200; i++) {
        final value = container.read(censusSeasonProvider(key));
        if (value.hasError) fail('${value.error}');
        if (value.hasValue) return value.requireValue;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      fail('the season never loaded');
    }

    test("S07-12 AC3: for the same rows it gives what S07-3's functions "
        'give: the runs with their routes and acres, the pooled figures, '
        "the ratios with daylight observations and last year's", () async {
      final ranch = await CountRanch.make();
      final app = ranch.app;
      final container = ProviderContainer(overrides: ranch.overrides());
      addTearDown(container.dispose);
      final ids = <String>[];
      for (final (date, counts) in [
        (
          DateTime.utc(2026, 8, 12),
          {deerBucks: 5, deerDoes: 12, deerFawns: 8, deerUnknown: 3},
        ),
        (
          DateTime.utc(2026, 8, 26),
          {deerBucks: 5, deerDoes: 14, deerFawns: 8, deerUnknown: 8},
        ),
        (
          DateTime.utc(2026, 9, 9),
          {deerBucks: 4, deerDoes: 10, deerFawns: 6, deerUnknown: 7},
        ),
      ]) {
        final record = await ranch.logCount(
          date: date,
          featureIds: {ranch.northLoop.id},
          counts: counts,
        );
        ids.add(record.entry.id);
      }
      await ranch.logCount(
        date: DateTime.utc(2025, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 30},
      );
      await logObservations(app, ranch.property.id, count: 1);

      final season = await seasonOf(container, (
        propertyId: ranch.property.id,
        year: 2026,
      ));
      expect([for (final run in season.runs) run.entryId], ids);
      for (final run in season.runs) {
        expect(run.routeName, 'North Loop');
        expect(run.acres.visibleAcres, 420);
        expect(run.acres.miles, 7.7);
      }
      // The same numbers from S07-3's functions over plain values.
      SpotlightRun plain(DateTime date, int b, int d, int f, int u) =>
          SpotlightRun(
            date: date,
            hasRoute: true,
            visibleAcres: 420,
            miles: 7.7,
            totals: SurveyTotals({
              'white_tailed_deer': {
                'adultMale': b,
                'adultFemale': d,
                'young': f,
                'unidentified': u,
              },
            }),
          );
      final runs = [
        plain(DateTime.utc(2026, 8, 12), 5, 12, 8, 3),
        plain(DateTime.utc(2026, 8, 26), 5, 14, 8, 8),
        plain(DateTime.utc(2026, 9, 9), 4, 10, 6, 7),
      ];
      final expected = seasonFigures(
        runs: runs,
        observations: [
          IncidentalObservation(
            date: DateTime.utc(2026, 11, 28),
            totals: SurveyTotals({
              'white_tailed_deer': {
                'adultMale': 2,
                'adultFemale': 5,
                'young': 3,
              },
            }),
          ),
        ],
        speciesKey: 'white_tailed_deer',
        year: 2026,
      );
      final shown = season.species.single;
      final figures = shown.figures.spotlight;
      expect(figures.acresPerDeer.acres, expected.spotlight.acresPerDeer.acres);
      expect(figures.acresPerDeer.deer, expected.spotlight.acresPerDeer.deer);
      expect(figures.acresPerDeer.text, '14.00');
      expect(figures.ratios.bucksToDoesText, '1 : 2.57');
      expect(figures.ratios.fawnsPerDoe?.text, '0.61');
      expect(
        shown.figures.withDaylight?.bucksToDoesText,
        expected.withDaylight?.bucksToDoesText,
      );
      expect(
        shown.figures.withDaylight?.fawnsPerDoe?.text,
        expected.withDaylight?.fawnsPerDoe?.text,
      );
      expect(twoDecimalsText(season.miles!), '23.10');
      for (final (i, id) in ids.indexed) {
        expect(
          season.runFigures(id).single.figures.acresPerDeer.text,
          herdFigures([runs[i]], 'white_tailed_deer').acresPerDeer.text,
        );
      }
      expect(season.lastYearRuns, 1);
      expect(shown.lastYear?.acresPerDeer.text, '14.00');
    });

    test('S07-12 AC3: it follows the rows: a count added, and a count whose '
        'date moves to another year', () async {
      final ranch = await CountRanch.make();
      final container = ProviderContainer(overrides: ranch.overrides());
      addTearDown(container.dispose);
      final key = (propertyId: ranch.property.id, year: 2026);
      final first = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 28},
      );
      expect((await seasonOf(container, key)).runs, hasLength(1));
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 26),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 35},
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final two = await seasonOf(container, key);
      expect(two.runs, hasLength(2));
      expect(two.species.single.figures.spotlight.acresPerDeer.text, '13.33');
      final row = await ranch.app.entries.getEntry(first.entry.id);
      await ranch.app.entries.update(
        first.entry.id,
        EntryFields(
          propertyId: row!.propertyId,
          practiceKey: row.practiceKey,
          activity: Activity.census,
          startDate: DateTime.utc(2025, 8, 12),
          amount: row.amount,
          unit: row.unit,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final moved = await seasonOf(container, key);
      expect(moved.runs, hasLength(1));
      expect(moved.lastYearRuns, 1);
      final last = await seasonOf(container, (
        propertyId: ranch.property.id,
        year: 2025,
      ));
      expect([for (final run in last.runs) run.entryId], [first.entry.id]);
    });

    test("S07-12 AC3: records that can't be read make it an error (an "
        'Exception, v0.6.0 observation 27)', () async {
      final ranch = await CountRanch.make();
      final container = ProviderContainer(
        overrides: [
          ...ranch.overrides(),
          censusServiceProvider.overrideWithValue(
            censusServiceWith(ranch.app, _FailingYears(ranch.app)),
          ),
        ],
      );
      addTearDown(container.dispose);
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
      );
      final key = (propertyId: ranch.property.id, year: 2026);
      final keep = container.listen(censusSeasonProvider(key), (_, _) {});
      addTearDown(keep.close);
      AsyncValue<CensusSeason> value = const AsyncLoading();
      for (var i = 0; i < 200 && !value.hasError; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        value = container.read(censusSeasonProvider(key));
      }
      expect(value.error, isA<Exception>());
    });
  });

  // S07-13 AC5 (added at the merge of S07-12, 2026-12-16): the report's
  // Census section and the count's Entry screen read one season.
  group("S07-13 AC5: the report and a count's Entry screen give the same "
      'figures', () {
    Future<CensusSeason> seasonOf(
      ProviderContainer container,
      CensusSeasonKey key,
    ) async {
      final keep = container.listen(censusSeasonProvider(key), (_, _) {});
      addTearDown(keep.close);
      for (var i = 0; i < 200; i++) {
        final value = container.read(censusSeasonProvider(key));
        if (value.hasError) fail('${value.error}');
        if (value.hasValue) return value.requireValue;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      fail('the season never loaded');
    }

    /// What a season says, as plain values to compare: each count with its
    /// route and acres, each species' figures, the miles, last year's and
    /// the advice.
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
      ],
      season.miles,
      season.lastYearRuns,
      for (final species in season.species) ...[
        species.species.key,
        for (final figures in [
          species.figures.spotlight,
          ?species.lastYear,
        ]) ...[
          figures.runCount,
          figures.runsWithAcres,
          figures.deer,
          figures.acresPerDeer.text,
          figures.acresPerDeer.absence,
          figures.ratios.bucks,
          figures.ratios.does,
          figures.ratios.fawns,
          figures.ratios.bucksToDoesText,
          figures.ratios.fawnsPerDoe?.text,
        ],
        species.figures.withDaylight?.bucksToDoesText,
        species.figures.withDaylight?.fawnsPerDoe?.text,
        species.identified,
      ],
      ...season.advice,
    ];

    test('S07-13 AC5: on one database, counts on two routes (North Loop '
        'measured, Creek Road with no visible acres), a count with no '
        "route, last year's counts, an observation and a harvest record: "
        "`censusSeasonProvider` and the report's section give the same "
        'counts, acres, figures and advice for 2026 and for 2025', () async {
      final ranch = await CountRanch.make();
      final app = ranch.app;
      final container = ProviderContainer(overrides: ranch.overrides());
      addTearDown(container.dispose);
      final north = {ranch.northLoop.id};
      final creek = {ranch.creekRoad.id};
      for (final (date, route, counts) in [
        (
          DateTime.utc(2026, 8, 12),
          north,
          {deerBucks: 5, deerDoes: 12, deerFawns: 8, deerUnknown: 3},
        ),
        (DateTime.utc(2026, 8, 12), north, {deerBucks: 1, deerDoes: 2}),
        (
          DateTime.utc(2026, 8, 26),
          creek,
          {deerBucks: 4, deerDoes: 9, deerFawns: 5, deerUnknown: 2},
        ),
        (
          DateTime.utc(2026, 9, 9),
          const <String>{},
          {deerBucks: 2, deerDoes: 6, deerFawns: 3},
        ),
        (DateTime.utc(2025, 8, 20), north, {deerUnknown: 30}),
        (
          DateTime.utc(2025, 9, 3),
          const <String>{},
          {deerBucks: 3, deerDoes: 4},
        ),
      ]) {
        await ranch.logCount(date: date, featureIds: route, counts: counts);
      }
      await logObservations(app, ranch.property.id, count: 1);
      app.now = app.now.add(const Duration(seconds: 1));
      await censusServiceOf(app).add(
        EntryFields(
          propertyId: ranch.property.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 1, 10),
          description: 'Harvest record',
        ),
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.female,
        ),
      );

      final reports = ReportService(
        db: ranch.db,
        answers: ReportAnswerRepository(
          ranch.db,
          clock: app.clock,
          currentUserId: () async => 'local:test-user',
        ),
      );
      for (final year in [2026, 2025]) {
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
        final census = buildYearReport(
          inputs!,
          year: year,
          today: DateTime.utc(2026, 11, 28),
        ).census!;
        expect(said(census.season), said(screen), reason: '$year');
        // The section's tables and lines read the same season.
        expect(
          [for (final run in census.runs) run.record.entryId],
          [for (final run in screen.runs) run.entryId],
        );
        expect(
          [for (final figures in census.deer) figures.speciesKey],
          [for (final species in screen.species) species.species.key],
        );
        expect(census.seasonMiles, screen.miles);
        expect(census.advice.take(screen.advice.length), screen.advice);
      }

      // The year with two routes and a count whose acres are missing.
      final season = await seasonOf(container, (
        propertyId: ranch.property.id,
        year: 2026,
      ));
      expect(
        [
          for (final run in season.runs)
            (run.routeName, run.acres.visibleAcres),
        ],
        [
          ('North Loop', 420.0),
          ('North Loop', 420.0),
          ('Creek Road', null),
          (null, null),
        ],
      );
      final deer = season.species.single.figures.spotlight;
      expect(deer.runCount, 4);
      expect(deer.runsWithAcres, 2);
      // (420 + 420) / (28 + 3), from the two counts with acres.
      expect(deer.acresPerDeer.text, '27.10');
      expect(
        season.advice.map((a) => a.text),
        contains(startsWith('Two counts of North Loop on Aug 12.')),
      );
    });
  });
}

/// Census surveys whose tiles' query fails, with an [Exception] (v0.6.0
/// observation 27).
class _FailingSurveys extends CountingSurveyRepository {
  _FailingSurveys(super.app);

  @override
  Stream<Map<String, EntryCensusSummary>> watchSummaries(
    Iterable<String> entryIds,
  ) {
    watched.add([...entryIds]);
    return Stream.error(Exception('the summaries failed'));
  }
}

/// The entry write path [census] saves through.
EntryService entryServiceOf(CensusService census) => census.entryService;

/// Census surveys whose census records by year fail, with an [Exception]
/// (v0.6.0 observation 27).
class _FailingYears extends CountingSurveyRepository {
  _FailingYears(super.app);

  @override
  Stream<List<DatedCensusSummary>> watchSummariesInYears(
    String propertyId, {
    required int fromYear,
    required int toYear,
  }) => Stream.error(Exception('the records failed'));
}
