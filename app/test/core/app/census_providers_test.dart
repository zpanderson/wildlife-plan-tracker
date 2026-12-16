// S07-5 (notes): the one provider of a property's listed species: the
// file's `listed` for a species with no row, else the row's, following
// the rows as they change. S07-7 AC10: the entry tiles' census lines.
// S07-10 AC6: a year of 500 observations.
// S07-9 AC14: the count in progress on this phone, and `census.activeRun`
// cleared once it names nothing in progress.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';

import '../../support/census_form_helpers.dart';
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
    expect(list.isListed('mule_deer'), isTrue);
    expect(list.isListed('coyote'), isFalse);
    expect(list.listedCount, 6);
    // Another property's list is its own.
    final otherList = await listOf(container, other);
    expect(otherList.isListed('coyote'), isTrue);
    expect(otherList.isListed('mule_deer'), isFalse);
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
