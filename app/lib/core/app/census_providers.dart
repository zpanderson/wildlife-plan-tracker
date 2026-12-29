import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/species_provider.dart';
import '../data/census_mappers.dart';
import '../data/database.dart' show LogEntry;
import '../data/providers.dart';
import '../data/repositories/census_survey_repository.dart';
import '../data/repositories/local_settings_repository.dart' show SettingKeys;
import '../data/repositories/map_feature_repository.dart' show StoredMapFeature;
import '../data/watch_providers.dart';
import '../domain/activity.dart';
import '../domain/census/census_kinds.dart';
import '../domain/census/census_line.dart';
import '../domain/census/census_records.dart';
import '../domain/census/census_season.dart';
import '../domain/census/count_lines.dart';
import '../domain/census/count_runs.dart' show LoggedRun, linkedShapes;
import '../domain/census/herd_figures.dart'
    show IncidentalObservation, censusYearOf;
import '../domain/census/nest_box_check.dart' show BoxCheck;
import '../domain/census/nest_box_rules.dart';
import '../domain/census/nest_box_texts.dart' show nestBoxRoundLine;
import '../domain/census/route_rules.dart' show OneRoute, runRouteOf;
import '../domain/census/species.dart';
import '../domain/census/species_list.dart';
import '../domain/entry_rules.dart';
import '../domain/map/feature_details.dart' show NamedFeature;
import '../platform/screen_awake.dart';
import 'route_visibility.dart';
import 'year_providers.dart' show propertyPlansProvider;

/// Property [propertyId]'s `property_species` rows (S07-4 AC10) as the
/// species rules read them, emitted again on each change.
final propertySpeciesRowsProvider = StreamProvider.autoDispose
    .family<List<PropertySpeciesChoice>, String>(
      (ref, propertyId) => ref
          .watch(propertySpeciesRepositoryProvider)
          .watchSpeciesFor(propertyId)
          .map(
            (rows) => [for (final row in rows) row.toPropertySpeciesChoice()],
          ),
      retry: noRetry,
    );

/// Property [propertyId]'s species list (S07-5; CEN-7, D59): the species
/// file with the property's rows applied. The one place the listed set is
/// worked out: a species with no row is listed when the file says so,
/// else as its row says (`listedSpecies`). Property details' "Species"
/// row, the "Species" screen and the forms' species picker read it.
///
/// An error when the species file or the rows can't be read; the screens
/// say "The species list couldn't be loaded." for either.
final propertySpeciesListProvider = Provider.autoDispose
    .family<AsyncValue<PropertySpeciesList>, String>((ref, propertyId) {
      final catalog = ref.watch(speciesCatalogProvider);
      final rows = ref.watch(propertySpeciesRowsProvider(propertyId));
      if (catalog case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (rows case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!catalog.hasValue || !rows.hasValue) return const AsyncLoading();
      return AsyncData(
        PropertySpeciesList.of(catalog.requireValue, rows.requireValue),
      );
    });

// ---------------------------------------------------------------------------
// The entry tiles' census lines (S07-7 AC10; S07-4 AC7)

/// A list's census entries: the property and the entry ids, in one key
/// that compares by value, so a list read again with the same entries
/// shares its query.
final class CensusLinesKey {
  CensusLinesKey(this.propertyId, Iterable<String> entryIds)
    : entryIds = List.unmodifiable({...entryIds}.toList()..sort());

  final String propertyId;

  /// Sorted, each once.
  final List<String> entryIds;

  @override
  bool operator ==(Object other) =>
      other is CensusLinesKey &&
      other.propertyId == propertyId &&
      _sameIds(other.entryIds, entryIds);

  @override
  int get hashCode => Object.hash(propertyId, Object.hashAll(entryIds));

  static bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The census summaries of a list's entries, from S07-4 AC7's one query
/// for the whole list, emitted again when an entry, a survey, a line or a
/// harvest record changes.
final censusSummariesProvider = StreamProvider.autoDispose
    .family<Map<String, EntryCensusSummary>, CensusLinesKey>(
      (ref, key) =>
          ref.watch(censusServiceProvider).surveys.watchSummaries(key.entryIds),
      retry: noRetry,
    );

/// Each census entry's tile line by entry id (S07-7 AC10; S07-3 AC16): a
/// survey's counts or a harvest record's parts, named by the species file
/// and the property's own species; a round's boxes (S17-5). A list with no
/// census entry reads nothing. An error when the summaries, the checks, the
/// species file or the property's species can't be read.
final censusLinesProvider = Provider.autoDispose
    .family<AsyncValue<Map<String, String>>, CensusLinesKey>((ref, key) {
      if (key.entryIds.isEmpty) return const AsyncData({});
      final summaries = ref.watch(censusSummariesProvider(key));
      if (summaries case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      final checks = ref.watch(boxChecksProvider(key.propertyId));
      if (checks case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!summaries.hasValue || !checks.hasValue) return const AsyncLoading();
      final found = summaries.requireValue;
      final rounds = _byRound(checks.requireValue, key.entryIds.toSet());
      if (found.isEmpty && rounds.isEmpty) return const AsyncData({});
      final species = ref.watch(propertySpeciesListProvider(key.propertyId));
      if (species case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!species.hasValue) return const AsyncLoading();
      final list = species.requireValue;
      return AsyncData({
        for (final summary in found.values)
          summary.entryId: switch (summary) {
            SurveySummary(:final totals) => surveyCensusLine(
              totals,
              list.catalog,
              custom: list.rows,
            ),
            HarvestSummary() => harvestCensusLine(
              speciesKey: summary.speciesKey,
              quantity: summary.quantity,
              sex: summary.sex,
              ageYears: summary.ageYears,
              weightLb: summary.weightLb,
              catalog: list.catalog,
              custom: list.rows,
            ),
          },
        for (final MapEntry(key: entryId, value: checks) in rounds.entries)
          entryId: nestBoxRoundLine(checks, list),
      });
    });

/// The checks of the entries [entryIds], by entry.
Map<String, List<BoxCheck>> _byRound(
  Iterable<BoxCheck> checks,
  Set<String> entryIds,
) {
  final rounds = <String, List<BoxCheck>>{};
  for (final check in checks) {
    if (entryIds.contains(check.entryId)) {
      (rounds[check.entryId] ??= []).add(check);
    }
  }
  return rounds;
}

/// The entries of [entries] whose practice in the plan is "Nest box checks"
/// (S17-5): a round before its first box, when they have nothing else.
Set<String> _roundsByPractice(
  Ref ref,
  String propertyId,
  Iterable<EntryInfo> entries,
) {
  final planned = [
    for (final entry in entries)
      if (entry.activity == Activity.census &&
          !entry.isDeleted &&
          entry.practiceKey != null)
        entry,
  ];
  if (planned.isEmpty) return const {};
  final plans = ref.watch(propertyPlansProvider(propertyId)).value;
  if (plans == null) return const {};
  return {
    for (final entry in planned)
      if (plans.latestPractice(entry.practiceKey!)?.catalogKey ==
          CensusPracticeKeys.nestBoxChecks)
        entry.id,
  };
}

/// The census lines of [entries], a list of property [propertyId]'s
/// entries, for its tiles (S07-7 AC10): only its census entries are read,
/// in one query. Loading while they load. When they can't be read, no line
/// shows and the list still does: a list of work isn't hidden for want of
/// its counts.
AsyncValue<Map<String, String>> watchCensusLines(
  Ref ref,
  String propertyId,
  Iterable<EntryInfo> entries,
) {
  final ids = _censusIds(entries);
  if (ids.isEmpty) return const AsyncData({});
  final lines = ref.watch(censusLinesProvider(CensusLinesKey(propertyId, ids)));
  if (lines.hasError) return const AsyncData({});
  final read = lines.value;
  if (read == null) return lines;
  final unchecked = _roundsByPractice(
    ref,
    propertyId,
    entries,
  ).where((id) => !read.containsKey(id));
  if (unchecked.isEmpty) return lines;
  final species = ref.watch(propertySpeciesListProvider(propertyId)).value;
  if (species == null) return lines;
  final line = nestBoxRoundLine(const [], species);
  return AsyncData({...read, for (final id in unchecked) id: line});
}

/// The census kinds of [entries] by entry id, for their amounts' words
/// ("1 count", S07-31 AC2), from the same query as [watchCensusLines]'s.
/// Empty while they load or when they can't be read: the amount then
/// reads with its unit's own word.
Map<String, CensusKind> watchCensusKinds(
  Ref ref,
  String propertyId,
  Iterable<EntryInfo> entries,
) {
  final ids = _censusIds(entries);
  if (ids.isEmpty) return const {};
  final summaries = ref
      .watch(censusSummariesProvider(CensusLinesKey(propertyId, ids)))
      .value;
  if (summaries == null) return const {};
  final checks = ref.watch(boxChecksProvider(propertyId)).value ?? const [];
  return {
    for (final id in _roundsByPractice(ref, propertyId, entries))
      id: CensusKind.nestBoxCheck,
    for (final summary in summaries.values)
      summary.entryId: switch (summary) {
        SurveySummary(:final method) => surveyKindOf(method),
        HarvestSummary() => CensusKind.harvest,
      },
    for (final id in _byRound(checks, ids.toSet()).keys)
      id: CensusKind.nestBoxCheck,
  };
}

List<String> _censusIds(Iterable<EntryInfo> entries) => [
  for (final entry in entries)
    if (entry.activity == Activity.census && !entry.isDeleted) entry.id,
];

// ---------------------------------------------------------------------------
// One entry's census record (S07-7 AC1, AC3, AC8, AC9)

/// An entry's census record as the Entry screen and "Edit entry" read it
/// (D57): its live survey with the sums of its live lines, its live
/// harvest record, or its live nest box checks (S17-5); none for a plain
/// entry.
final class EntryCensus {
  EntryCensus({
    this.survey,
    this.harvest,
    SurveyTotals? totals,
    this.checks = const [],
    this.catalogKey,
  }) : totals = totals ?? SurveyTotals.empty;

  final CensusSurveyInfo? survey;
  final HarvestInfo? harvest;

  /// The survey's counts; empty without a survey or lines.
  final SurveyTotals totals;

  /// What was found in each box, in the order checked.
  final List<BoxCheck> checks;

  /// The catalog key of the entry's practice in the plan, read only for an
  /// entry with none of the above.
  final String? catalogKey;

  /// What the entry has (S07-3 AC13, S17-5): the survey's kind, the
  /// harvest, a round of the boxes, or null for a plain entry.
  CensusKind? get kind => censusKindOf(
    survey: survey?.toDetail(),
    harvest: harvest?.toDetail(),
    hasBoxChecks: checks.isNotEmpty,
    catalogKey: catalogKey,
  );
}

/// Entry [entryId]'s live survey, emitted again when it changes.
final entrySurveyProvider = StreamProvider.autoDispose
    .family<CensusSurveyInfo?, String>(
      (ref, entryId) =>
          ref.watch(censusServiceProvider).surveys.watchSurveyFor(entryId),
      retry: noRetry,
    );

/// Entry [entryId]'s live harvest record, emitted again when it changes.
final entryHarvestProvider = StreamProvider.autoDispose
    .family<HarvestInfo?, String>(
      (ref, entryId) =>
          ref.watch(censusServiceProvider).harvests.watchRecordFor(entryId),
      retry: noRetry,
    );

/// Entry [entryId]'s live nest box checks, emitted again when one changes
/// (S17-5).
final entryBoxChecksProvider = StreamProvider.autoDispose
    .family<List<BoxCheck>, String>(
      (ref, entryId) =>
          ref.watch(nestBoxCheckRepositoryProvider).watchForEntry(entryId),
      retry: noRetry,
    );

/// The property's nest box check of a day, to go on with (S17-6; D83): its
/// latest entry that day with a box checked, or null.
final roundOfDayProvider = StreamProvider.autoDispose
    .family<LogEntry?, ({String propertyId, DateTime day})>(
      (ref, key) => ref
          .watch(nestBoxCheckRepositoryProvider)
          .watchRoundOn(key.propertyId, key.day),
      retry: noRetry,
    );

/// Survey [surveyId]'s live lines, emitted again when one changes.
final surveyLinesProvider = StreamProvider.autoDispose
    .family<List<CensusCountLine>, String>(
      (ref, surveyId) =>
          ref.watch(censusServiceProvider).counts.watchLines(surveyId),
      retry: noRetry,
    );

/// Entry [entryId]'s census record ([EntryCensus]), following its rows.
final entryCensusProvider = Provider.autoDispose
    .family<AsyncValue<EntryCensus>, String>((ref, entryId) {
      final survey = ref.watch(entrySurveyProvider(entryId));
      final harvest = ref.watch(entryHarvestProvider(entryId));
      final checks = ref.watch(entryBoxChecksProvider(entryId));
      for (final value in <AsyncValue<Object?>>[survey, harvest, checks]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!survey.hasValue || !harvest.hasValue || !checks.hasValue) {
        return const AsyncLoading();
      }
      final row = survey.requireValue;
      if (row == null) {
        final record = harvest.requireValue;
        final found = checks.requireValue;
        if (record != null || found.isNotEmpty) {
          return AsyncData(EntryCensus(harvest: record, checks: found));
        }
        final practice = _entryCatalogKey(ref, entryId);
        return practice.whenData((key) => EntryCensus(catalogKey: key));
      }
      final lines = ref.watch(surveyLinesProvider(row.id));
      if (lines case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!lines.hasValue) return const AsyncLoading();
      return AsyncData(
        EntryCensus(
          survey: row,
          harvest: harvest.requireValue,
          checks: checks.requireValue,
          totals: countTotals([
            for (final line in lines.requireValue) line.toCountLine(),
          ]),
        ),
      );
    });

/// The catalog key of census entry [entryId]'s practice as the plan has it
/// now (S17-5). Null for other work, and when the entry or the plan can't be
/// read: the screens that show them say so.
AsyncValue<String?> _entryCatalogKey(Ref ref, String entryId) {
  final entry = ref.watch(_liveEntryProvider(entryId));
  if (entry.hasError) return const AsyncData(null);
  if (!entry.hasValue) return const AsyncLoading();
  final row = entry.requireValue;
  final key = row?.practiceKey;
  if (row == null || key == null || row.activity != Activity.census) {
    return const AsyncData(null);
  }
  final plans = ref.watch(propertyPlansProvider(row.propertyId));
  if (plans.hasError) return const AsyncData(null);
  if (!plans.hasValue) return const AsyncLoading();
  return AsyncData(plans.requireValue.latestPractice(key)?.catalogKey);
}

// ---------------------------------------------------------------------------
// A property's spotlight counts (S07-8)

/// Property [propertyId]'s live spotlight counts with their dates,
/// observers and linked features, as they change (S07-8): the last count a
/// new count's form proposes from, and the counts the advice on two counts
/// of one route on one date compares.
final spotlightRunsProvider = StreamProvider.autoDispose
    .family<List<LoggedRun>, String>(
      (ref, propertyId) => ref
          .watch(censusServiceProvider)
          .surveys
          .watchSpotlightRuns(propertyId),
      retry: noRetry,
    );

// ---------------------------------------------------------------------------
// The count in progress on this phone (S07-9; D62; design 6.1 and 6.10)

/// The phone's screen, kept on while the tally shows (S07-9 AC2, AC15;
/// O76). Widget tests give a fake.
final screenAwakeProvider = Provider<ScreenAwake>(
  (ref) => const ChannelScreenAwake(),
);

/// `census.activeRun`: the entry of the count this phone is tallying, or
/// null; emitted again when it changes (S07-9).
final activeRunSettingProvider = StreamProvider.autoDispose<String?>(
  (ref) => ref
      .watch(localSettingsRepositoryProvider)
      .watchValue(SettingKeys.censusActiveRun),
  retry: noRetry,
);

/// Entry [entryId], live, or null once deleted or when there is none.
final _liveEntryProvider = StreamProvider.autoDispose.family<LogEntry?, String>(
  (ref, entryId) => ref.watch(logEntryRepositoryProvider).watchEntry(entryId),
  retry: noRetry,
);

/// The features entry [entryId] is linked to (deleted ones included).
final _entryFeaturesProvider = StreamProvider.autoDispose
    .family<List<StoredMapFeature>, String>(
      (ref, entryId) => ref
          .watch(entryFeatureRepositoryProvider)
          .watchFeaturesForEntry(entryId),
      retry: noRetry,
    );

/// The name of count [entryId]'s route (S07-9 AC7, AC11): its one live
/// linked line (D61, rule 1); null with no line or several.
final countRouteNameProvider = Provider.autoDispose
    .family<AsyncValue<String?>, String>((ref, entryId) {
      final features = ref.watch(_entryFeaturesProvider(entryId));
      return features.whenData((list) {
        final live = {
          for (final feature in list)
            if (feature.deletedAt == null) feature.id: feature.info,
        };
        return switch (runRouteOf(
          linkedShapes(live.keys, {
            for (final MapEntry(:key, :value) in live.entries) key: value.kind,
          }),
        )) {
          OneRoute(:final featureId) => live[featureId]?.name,
          _ => null,
        };
      });
    });

/// A spotlight count in progress on this phone (S07-9 AC11): what the
/// banner says of it, and which entry the tile's chip and the Entry
/// screen's "Continue counting" name.
final class CountInProgress {
  const CountInProgress({
    required this.entryId,
    required this.surveyId,
    required this.propertyId,
    required this.date,
    this.startMinute,
    this.routeName,
  });

  final String entryId;
  final String surveyId;
  final String propertyId;

  /// The entry's date: the night the count started (O78).
  final DateTime date;

  /// The start time, in minutes after midnight; null when it has none.
  final int? startMinute;

  /// Its route's name; null with no route, or several.
  final String? routeName;
}

/// The count in progress on this phone (S07-9 AC11, AC14; S07-3 AC14):
/// `census.activeRun` when it names a live entry with a live spotlight
/// survey and no end time; else null. A value that names anything else
/// (a count since deleted, finished in its form, or no live entry) is
/// cleared, only while it still holds that value, so a count started
/// meanwhile keeps its own. A setting or a record that can't be read shows
/// no count and clears nothing. Nothing opens the tally by itself.
final countInProgressProvider =
    Provider.autoDispose<AsyncValue<CountInProgress?>>((ref) {
      final setting = ref.watch(activeRunSettingProvider);
      if (setting.hasError) return const AsyncData(null);
      if (!setting.hasValue) return const AsyncLoading();
      final entryId = setting.requireValue;
      if (entryId == null || entryId.isEmpty) return const AsyncData(null);
      final entry = ref.watch(_liveEntryProvider(entryId));
      final survey = ref.watch(entrySurveyProvider(entryId));
      if (entry.hasError || survey.hasError) return const AsyncData(null);
      if (!entry.hasValue || !survey.hasValue) return const AsyncLoading();
      final row = entry.requireValue;
      final run = survey.requireValue;
      final state = activeRunState(
        entryId,
        row == null
            ? null
            : ActiveRunEntry(
                survey: run == null
                    ? null
                    : SurveyDetail(
                        method: run.method,
                        endMinute: run.endMinute,
                      ),
              ),
      );
      if (row == null || run == null || state != ActiveRunState.inProgress) {
        final settings = ref.read(localSettingsRepositoryProvider);
        unawaited(
          Future(() async {
            try {
              await settings.removeValue(SettingKeys.censusActiveRun, entryId);
            } on Exception {
              // Read again next time: the value still names nothing in
              // progress, and shows nothing meanwhile.
            }
          }),
        );
        return const AsyncData(null);
      }
      final route = ref.watch(countRouteNameProvider(entryId));
      return AsyncData(
        CountInProgress(
          entryId: entryId,
          surveyId: run.id,
          propertyId: row.propertyId,
          date: row.startDate,
          startMinute: run.startMinute,
          routeName: route.value,
        ),
      );
    });

// ---------------------------------------------------------------------------
// The herd figures' season (S07-12; CEN-4, D60, O77)

/// A census season: a property and a calendar year (O77).
typedef CensusSeasonKey = ({String propertyId, int year});

/// Property [propertyId]'s map features, deleted ones included, as they
/// change: a count's route may since have been deleted (rule 1).
final _seasonFeaturesProvider = StreamProvider.autoDispose
    .family<List<StoredMapFeature>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId, includeDeleted: true),
      retry: noRetry,
    );

/// The season's and last year's census records with their dates, as they
/// change.
final _seasonSummariesProvider = StreamProvider.autoDispose
    .family<List<DatedCensusSummary>, CensusSeasonKey>(
      (ref, key) => ref
          .watch(censusServiceProvider)
          .surveys
          .watchSummariesInYears(
            key.propertyId,
            fromYear: key.year - 1,
            toYear: key.year,
          ),
      retry: noRetry,
    );

/// Property `propertyId`'s census season `year` (S07-12 AC1 to AC3; design
/// 6.1, "The herd figures"): the year's spotlight counts, each read with
/// its route and the measurement in effect on its date, each deer
/// species' pooled figures, last year's, and the season's advice
/// ([CensusSeason]). Both blocks of a count's Entry screen read it (the
/// count's own figures by its entry id, and the season's); only that
/// screen reads it, so Home and Entries never build it (NFR-3).
///
/// It reads the rows and hands them to S07-3's rules through
/// `seasonRunOf` and `censusSeason`; it works nothing out itself. An error
/// when the counts, the map, the records, a route's measurements or the
/// species list can't be read; loading until each has been read.
final censusSeasonProvider = Provider.autoDispose
    .family<AsyncValue<CensusSeason>, CensusSeasonKey>((ref, key) {
      final runs = ref.watch(spotlightRunsProvider(key.propertyId));
      final features = ref.watch(_seasonFeaturesProvider(key.propertyId));
      final summaries = ref.watch(_seasonSummariesProvider(key));
      final species = ref.watch(propertySpeciesListProvider(key.propertyId));
      for (final value in <AsyncValue<Object>>[
        runs,
        features,
        summaries,
        species,
      ]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!runs.hasValue ||
          !features.hasValue ||
          !summaries.hasValue ||
          !species.hasValue) {
        return const AsyncLoading();
      }
      final named = <String, NamedFeature>{
        for (final feature in features.requireValue)
          feature.id: (info: feature.info, deleted: feature.deletedAt != null),
      };
      final logged = [
        for (final run in runs.requireValue)
          if (censusYearOf(run.date) >= key.year - 1 &&
              censusYearOf(run.date) <= key.year)
            run,
      ];
      final rows = {
        for (final id in seasonLineIds(
          logged,
          named,
          fromYear: key.year - 1,
          toYear: key.year,
        ))
          id: ref.watch(routeMeasurementsProvider(id)),
      };
      for (final value in rows.values) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (rows.values.any((value) => !value.hasValue)) {
        return const AsyncLoading();
      }
      final measurements = {
        for (final MapEntry(:key, :value) in rows.entries)
          key: routeRuleMeasurements(value.requireValue),
      };
      final dated = summaries.requireValue;
      final totals = {
        for (final (date: _, :summary) in dated)
          if (summary is SurveySummary) summary.entryId: summary.totals,
      };
      return AsyncData(
        censusSeason(
          year: key.year,
          runs: [
            for (final run in logged)
              seasonRunOf(
                run,
                totals: totals[run.entryId] ?? SurveyTotals.empty,
                features: named,
                measurements: measurements,
              ),
          ],
          observations: [
            for (final (:date, :summary) in dated)
              if (summary case SurveySummary(:final method, :final totals)
                  when method == CensusMethods.incidental)
                IncidentalObservation(date: date, totals: totals),
          ],
          harvests: [
            for (final (:date, :summary) in dated)
              if (summary case HarvestSummary(:final speciesKey))
                (date: date, speciesKey: speciesKey),
          ],
          species: species.requireValue,
        ),
      );
    });

/// The property's nest boxes in a year (S17-7; D81): what `nestBoxSeason`
/// makes of its checks, the boxes on the year's map and what each is for.
/// Null until each has been read, and when one can't be.
final nestBoxSeasonProvider = Provider.autoDispose
    .family<NestBoxSeason?, ({String propertyId, int year})>((ref, key) {
      final id = key.propertyId;
      final checks = ref.watch(boxChecksProvider(id)).value;
      final places = ref.watch(livePlacesProvider(id)).value;
      final targets = ref.watch(targetSpeciesProvider(id)).value;
      final species = ref.watch(propertySpeciesListProvider(id)).value;
      if (checks == null ||
          places == null ||
          targets == null ||
          species == null) {
        return null;
      }
      return nestBoxSeason(
        year: key.year,
        boxes: boxesInYear(places, key.year, targets: targets),
        checks: checks,
        species: species,
      );
    });
