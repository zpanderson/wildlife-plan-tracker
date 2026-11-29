import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';
import 'providers.dart';
import 'repositories/local_settings_repository.dart';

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

/// The document with this id, or null when there is none or it is deleted.
final documentProvider = StreamProvider.autoDispose.family<Document?, String>(
  (ref, id) => ref.watch(documentRepositoryProvider).watchById(id),
  retry: noRetry,
);
