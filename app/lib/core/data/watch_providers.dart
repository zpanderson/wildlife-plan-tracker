import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/census/nest_box_check.dart' show BoxCheck;
import '../domain/map/map_feature.dart' show MapFeatureInfo;
import '../domain/map/place_uses.dart';
import '../domain/map/plan_amount.dart' show PropertyPlaces;
import 'database.dart';
import 'providers.dart';
import 'repositories/feature_fact_repository.dart' show FeatureFactKeys;
import 'repositories/local_settings_repository.dart';
import 'year_work.dart';

/// Retry policy for watched database rows: none. Reading the same database
/// again doesn't fix a failed query, and Riverpod's default retry would keep
/// a screen loading for half a minute (see D01-1).
Duration? noRetry(int retryCount, Object error) => null;

/// All properties, in case-insensitive name order.
final propertiesProvider = StreamProvider<List<Property>>(
  (ref) => ref.watch(propertyRepositoryProvider).watchAll(),
  retry: noRetry,
);

/// The property with this id, or null when there is none.
final propertyProvider = StreamProvider.autoDispose.family<Property?, String>(
  (ref, id) => ref.watch(propertyRepositoryProvider).watchById(id),
  retry: noRetry,
);

/// The live owners of the property with this id, in order (S03-29).
final propertyOwnersProvider = StreamProvider.autoDispose
    .family<List<PropertyOwner>, String>(
      (ref, propertyId) => ref
          .watch(propertyOwnerRepositoryProvider)
          .watchForProperty(propertyId),
      retry: noRetry,
    );

/// The live appraisal accounts of the property with this id, in order
/// (S03-29).
final appraisalAccountsProvider = StreamProvider.autoDispose
    .family<List<AppraisalAccount>, String>(
      (ref, propertyId) => ref
          .watch(appraisalAccountRepositoryProvider)
          .watchForProperty(propertyId),
      retry: noRetry,
    );

/// The stored `lastPropertyId` (S01-7), or null.
final lastPropertyIdProvider = StreamProvider<String?>(
  (ref) => ref
      .watch(localSettingsRepositoryProvider)
      .watchValue(SettingKeys.lastPropertyId),
  retry: noRetry,
);

/// The import draft of the property with this id, or null.
final draftProvider = StreamProvider.autoDispose.family<PlanVersion?, String>(
  (ref, propertyId) => ref.watch(planRepositoryProvider).watchDraft(propertyId),
  retry: noRetry,
);

/// The "Edit plan" draft of the property with this id, or null (S02-12,
/// S02-13).
final editDraftProvider = StreamProvider.autoDispose
    .family<PlanVersion?, String>(
      (ref, propertyId) =>
          ref.watch(planRepositoryProvider).watchEditDraft(propertyId),
      retry: noRetry,
    );

/// The saved plan versions (no drafts) of the property with this id.
final planVersionsProvider = StreamProvider.autoDispose
    .family<List<PlanVersion>, String>(
      (ref, propertyId) =>
          ref.watch(planRepositoryProvider).watchVersions(propertyId),
      retry: noRetry,
    );

/// The practices of the plan version with this id, in plan order.
final practicesProvider = StreamProvider.autoDispose
    .family<List<PlannedPractice>, String>(
      (ref, versionId) =>
          ref.watch(planRepositoryProvider).watchPractices(versionId),
      retry: noRetry,
    );

/// A property and a year: the key of the per-year providers.
typedef PropertyYear = ({String propertyId, int year});

/// The practices of all saved versions (no drafts) of the property with
/// this id, by version number, then plan order.
final savedPracticesProvider = StreamProvider.autoDispose
    .family<List<PlannedPractice>, String>(
      (ref, propertyId) =>
          ref.watch(planRepositoryProvider).watchSavedPractices(propertyId),
      retry: noRetry,
    );

/// The property's entries that start in the year, newest first (S01-6
/// AC12), with the places of those whose amount is their places (S13-1).
/// Only that year is queried (NFR-3). Home and Entries share it, so each
/// keeps the other up to date.
final yearWorkProvider = StreamProvider.autoDispose
    .family<YearWork, PropertyYear>(
      (ref, key) => ref
          .watch(logEntryRepositoryProvider)
          .watchYearWork(key.propertyId, key.year),
      retry: noRetry,
    );

/// The property's active manual done marks for the year.
final completionsForYearProvider = StreamProvider.autoDispose
    .family<List<PracticeCompletion>, PropertyYear>(
      (ref, key) => ref
          .watch(completionRepositoryProvider)
          .watchCompletions(key.propertyId, key.year),
      retry: noRetry,
    );

/// The keys of the practices the property has entries for, newest entry
/// first (the picker's "Recent").
final recentPracticeKeysProvider = StreamProvider.autoDispose
    .family<List<String>, String>(
      (ref, propertyId) => ref
          .watch(logEntryRepositoryProvider)
          .watchRecentPracticeKeys(propertyId),
      retry: noRetry,
    );

/// What the places of the property with this id are used for: a practice's
/// places and a place's practices (S15-4, D102).
final placeUsesProvider = StreamProvider.autoDispose.family<PlaceUses, String>(
  (ref, propertyId) =>
      ref.watch(featurePracticeRepositoryProvider).watchForProperty(propertyId),
  retry: noRetry,
);

/// What each box on the property with this id is for: a species key by map
/// feature id, only where it was chosen (S17-2, D109). `boxTargetSpecies`
/// says what a bat house with none is for.
final targetSpeciesProvider = StreamProvider.autoDispose
    .family<Map<String, String>, String>(
      (ref, propertyId) => ref
          .watch(featureFactRepositoryProvider)
          .watchForProperty(propertyId, FeatureFactKeys.targetSpecies),
      retry: noRetry,
    );

/// The live nest box checks of the property with this id, by the round's
/// date, then in the order they were made (S17-5 to S17-7).
final boxChecksProvider = StreamProvider.autoDispose
    .family<List<BoxCheck>, String>(
      (ref, propertyId) => ref
          .watch(nestBoxCheckRepositoryProvider)
          .watchForProperty(propertyId),
      retry: noRetry,
    );

/// The live places of the property with this id, to measure and to name
/// (S15-8).
final livePlacesProvider = StreamProvider.autoDispose
    .family<List<MapFeatureInfo>, String>(
      (ref, propertyId) => ref
          .watch(mapFeatureRepositoryProvider)
          .watchForProperty(propertyId)
          .map((places) => [for (final place in places) place.info]),
      retry: noRetry,
    );

/// [livePlacesProvider] and [placeUsesProvider] together, for the plan's
/// amount that a practice's places may stand for (S16-1). Null while either
/// loads, and when one can't be read.
final propertyPlacesProvider = Provider.autoDispose
    .family<PropertyPlaces?, String>((ref, propertyId) {
      final uses = ref.watch(placeUsesProvider(propertyId)).value;
      final live = ref.watch(livePlacesProvider(propertyId)).value;
      return uses == null || live == null ? null : (uses: uses, live: live);
    });

/// Whether the overview draws the county lines and the counties' names on
/// this phone (S04-45 AC2): off while it is read, when no row is stored,
/// and when it can't be read (the overview reads `.value ?? false`).
final countyLinesProvider = StreamProvider<bool>(
  (ref) => ref.watch(mapLayersStoreProvider).watchCountyLines(),
  retry: noRetry,
);

/// Whether the maps show their "+" and "−" buttons on this phone (S08-12,
/// Q285): off while it is read, when no row is stored, and when it can't
/// be read (the maps read `.value ?? false`).
final zoomButtonsProvider = StreamProvider<bool>(
  (ref) => ref.watch(mapLayersStoreProvider).watchZoomButtons(),
  retry: noRetry,
);

/// The files linked to the plan version with this id, by position
/// (S02-5).
final planDocumentsProvider = StreamProvider.autoDispose
    .family<List<Document>, String>(
      (ref, versionId) => ref
          .watch(planDocumentRepositoryProvider)
          .watchDocumentsFor(versionId),
      retry: noRetry,
    );

/// How many photos each of the property's entries has (S09-5), by entry
/// id.
final entryPhotoCountsProvider = StreamProvider.autoDispose
    .family<Map<String, int>, String>(
      (ref, propertyId) =>
          ref.watch(photoRepositoryProvider).watchCountsByEntry(propertyId),
      retry: noRetry,
    );

/// How many receipts and documents each of the property's entries has
/// (S09-5), by entry id.
final entryDocumentCountsProvider = StreamProvider.autoDispose
    .family<Map<String, int>, String>(
      (ref, propertyId) =>
          ref.watch(documentRepositoryProvider).watchCountsByEntry(propertyId),
      retry: noRetry,
    );
