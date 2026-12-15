import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/species_provider.dart';
import '../data/census_mappers.dart';
import '../data/providers.dart';
import '../data/repositories/census_survey_repository.dart';
import '../data/watch_providers.dart';
import '../domain/activity.dart';
import '../domain/census/census_kinds.dart';
import '../domain/census/census_line.dart';
import '../domain/census/census_records.dart';
import '../domain/census/count_lines.dart';
import '../domain/census/count_runs.dart' show LoggedRun;
import '../domain/census/species.dart';
import '../domain/census/species_list.dart';
import '../domain/entry_rules.dart';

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
/// and the property's own species. A list with no census entry reads
/// nothing. An error when the summaries, the species file or the
/// property's species can't be read.
final censusLinesProvider = Provider.autoDispose
    .family<AsyncValue<Map<String, String>>, CensusLinesKey>((ref, key) {
      if (key.entryIds.isEmpty) return const AsyncData({});
      final summaries = ref.watch(censusSummariesProvider(key));
      if (summaries case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!summaries.hasValue) return const AsyncLoading();
      final found = summaries.requireValue;
      if (found.isEmpty) return const AsyncData({});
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
      });
    });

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
  final ids = [
    for (final entry in entries)
      if (entry.activity == Activity.census && !entry.isDeleted) entry.id,
  ];
  if (ids.isEmpty) return const AsyncData({});
  final lines = ref.watch(censusLinesProvider(CensusLinesKey(propertyId, ids)));
  if (lines.hasError) return const AsyncData({});
  return lines;
}

// ---------------------------------------------------------------------------
// One entry's census record (S07-7 AC1, AC3, AC8, AC9)

/// An entry's census record as the Entry screen and "Edit entry" read it
/// (D57): its live survey with the sums of its live lines, or its live
/// harvest record; neither for a plain entry.
final class EntryCensus {
  EntryCensus({this.survey, this.harvest, SurveyTotals? totals})
    : totals = totals ?? SurveyTotals.empty;

  final CensusSurveyInfo? survey;
  final HarvestInfo? harvest;

  /// The survey's counts; empty without a survey or lines.
  final SurveyTotals totals;

  /// What the entry has (S07-3 AC13): the survey's kind, the harvest, or
  /// null for a plain entry.
  CensusKind? get kind =>
      censusKindOf(survey: survey?.toDetail(), harvest: harvest?.toDetail());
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
      for (final value in [survey, harvest]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!survey.hasValue || !harvest.hasValue) return const AsyncLoading();
      final row = survey.requireValue;
      if (row == null) {
        return AsyncData(EntryCensus(harvest: harvest.requireValue));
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
          totals: countTotals([
            for (final line in lines.requireValue) line.toCountLine(),
          ]),
        ),
      );
    });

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
