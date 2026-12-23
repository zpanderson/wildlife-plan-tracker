import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/census_providers.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/data/year_work.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/details/entry_marks.dart';
import '../../core/domain/details/last_time.dart';
import '../../core/domain/entry_detail.dart';
import '../../core/domain/map/entry_map_check.dart';
import '../../core/domain/map/feature_details.dart';

/// The log entry with this id; null when there is none or it is deleted
/// (S02-14 AC12). Emits again whenever it changes.
final entryProvider = StreamProvider.autoDispose.family<LogEntry?, String>(
  (ref, id) => ref.watch(logEntryRepositoryProvider).watchEntry(id),
  retry: noRetry,
);

/// This install's user id, for "You" and "Another user" (USR-6).
final currentUserProvider = FutureProvider<String>(
  (ref) => ref.watch(currentUserIdProvider)(),
  retry: noRetry,
);

/// The parts of [entry] the Entry screen shows.
EntryRecord entryRecordOf(LogEntry entry) => EntryRecord(
  entry: entry.toInfo(),
  createdBy: entry.createdBy,
  updatedAt: entry.updatedAt,
  updatedBy: entry.updatedBy,
  planVersionId: entry.planVersionId,
  hours: entry.hours,
  costCents: entry.costCents,
  performedBy: entry.performedBy,
  notes: entry.notes,
);

/// An entry as the Entry screen shows it, with its row (S02-14 AC1, AC2).
typedef EntryView = ({LogEntry entry, EntryDetail detail});

/// The Entry screen's view of the entry with this id; null when there is
/// none or it is deleted.
final entryViewProvider = Provider.autoDispose
    .family<AsyncValue<EntryView?>, String>((ref, id) {
      final entry = ref.watch(entryProvider(id));
      if (entry case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!entry.hasValue) return const AsyncLoading();
      final row = entry.requireValue;
      if (row == null) return const AsyncData(null);
      final plans = ref.watch(propertyPlansProvider(row.propertyId));
      final user = ref.watch(currentUserProvider);
      for (final value in [plans, user]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!plans.hasValue || !user.hasValue) return const AsyncLoading();
      // S07-31 AC2: a census entry's kind names its amount ("1 count");
      // until its record reads, the unit's own word shows.
      final censusKind = row.activity == Activity.census
          ? ref.watch(entryCensusProvider(id)).value?.kind
          : null;
      return AsyncData((
        entry: row,
        detail: entryDetail(
          entryRecordOf(row),
          plans: plans.requireValue,
          today: ref.watch(todayProvider),
          currentUserId: user.requireValue,
          localTime: (time) => time.toLocal(),
          censusKind: censusKind,
        ),
      ));
    });

/// Every map feature of the property with this id, deleted ones included,
/// so the entry form can name a deleted feature an entry is linked to
/// (S03-10 AC8).
final propertyMapFeaturesProvider = StreamProvider.autoDispose
    .family<List<StoredMapFeature>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId, includeDeleted: true),
      retry: noRetry,
    );

/// The map features the entry with this id is linked to, deleted ones
/// included (S03-10 AC8, AC9).
final entryLinkedFeaturesProvider = StreamProvider.autoDispose
    .family<List<StoredMapFeature>, String>(
      (ref, entryId) => ref
          .watch(entryFeatureRepositoryProvider)
          .watchFeaturesForEntry(entryId),
      retry: noRetry,
    );

/// [feature] with whether it is deleted, for the advice on an entry that
/// names it (S05-7 AC3, AC6).
NamedFeature namedFeatureOf(StoredMapFeature feature) =>
    (info: feature.info, deleted: feature.deletedAt != null);

/// [feature] as an entry names it: "Feeder 4", or "Feeder 4 (deleted)".
LinkedFeature linkedFeatureOf(StoredMapFeature feature) => LinkedFeature(
  id: feature.id,
  name: feature.info.name,
  deleted: feature.deletedAt != null,
);

/// What was said about the job of the entry with this id, as stored, by
/// detail key (S10-4, S10-5); empty for none.
final entryAnswersProvider = StreamProvider.autoDispose
    .family<Map<String, String>, String>(
      (ref, entryId) =>
          ref.watch(entryDetailRepositoryProvider).watchForEntry(entryId),
      retry: noRetry,
    );

/// The entry with this id against the map as it is now (S13-1); null while
/// something loads, and for an entry whose amount isn't its places.
final entryMapCheckProvider = Provider.autoDispose
    .family<EntryMapCheck?, String>((ref, id) {
      final mark = ref.watch(entryAnswersProvider(id)).value?[amountFromKey];
      if (mark != amountFromPlaces) return null;
      final entry = ref.watch(entryProvider(id)).value;
      final places = ref.watch(entryLinkedFeaturesProvider(id)).value;
      final catalog = ref.watch(catalogProvider).value;
      if (entry == null || places == null || catalog == null) return null;
      final plans = ref.watch(propertyPlansProvider(entry.propertyId)).value;
      if (plans == null) return null;
      final key = entry.practiceKey;
      final picked = pickedPlacesIn(
        (entries: [entry], places: {id: places}),
        plans: plans,
        catalog: catalog,
      );
      return entryMapCheck(
        entry.toInfo(),
        picked[id]!,
        countWord: key == null ? null : plans.latestPractice(key)?.countWord,
      );
    });

/// The entries of a practice with something said about the job (S11-2): what
/// "Same as last time?" chooses from.
final answeredWorkProvider = StreamProvider.autoDispose
    .family<List<AnsweredWork>, ({String propertyId, String practiceKey})>(
      (ref, key) => ref
          .watch(entryDetailRepositoryProvider)
          .watchAnsweredWork(key.propertyId, key.practiceKey),
      retry: noRetry,
    );

/// The entries of a practice that name a map feature (S12-2): what "Same 12
/// as Aug 9, 2025?" and "Worked Jan 3" read.
final placedWorkProvider = StreamProvider.autoDispose
    .family<List<PlacedWork>, ({String propertyId, String practiceKey})>(
      (ref, key) => ref
          .watch(entryFeatureRepositoryProvider)
          .watchPlacedWork(key.propertyId, key.practiceKey),
      retry: noRetry,
    );
