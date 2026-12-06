import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/map/boundary.dart';
import '../domain/map/feature_details.dart' show linkedFeatureHistory;
import '../domain/map/geo_point.dart';
import '../domain/map/logged_site.dart' show loggedSiteBoundary;
import '../domain/map/placements.dart' show Placement;
import '../domain/photos/photo_item.dart';
import '../domain/photos/photo_location.dart';
import '../platform/display_copy_maker.dart';
import '../platform/exif_reader.dart';
import '../platform/gallery_saver.dart';
import '../platform/image_size_reader.dart';
import 'database.dart';
import 'location_service_provider.dart';
import 'photo_intake.dart';
import 'providers.dart';
import 'repositories/map_feature_repository.dart';
import 'repositories/photo_repository.dart';

export 'providers.dart' show photoRepositoryProvider;

/// Stores and reads picked photos (S03-15 AC5). One for the app's life,
/// so gallery names are never handed out twice.
final photoIntakeProvider = Provider<PhotoIntake>(
  (ref) => PhotoIntake(
    store: ref.watch(fileStoreProvider),
    exif: ref.watch(exifReaderProvider),
    sizes: ref.watch(imageSizeReaderProvider),
    displayCopies: ref.watch(displayCopyMakerProvider),
    gallery: ref.watch(gallerySaverProvider),
    location: ref.watch(locationServiceProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// A property's photos on this phone (S03-15 AC9, AC11).
final photoStorageProvider = StreamProvider.autoDispose
    .family<PhotoStorage, String>(
      (ref, propertyId) =>
          ref.watch(photoRepositoryProvider).watchPhotoStorage(propertyId),
    );

/// An entry's saved photos, by position (S03-16 AC12).
final entryPhotosProvider = StreamProvider.autoDispose
    .family<List<PhotoItem>, String>(
      (ref, entryId) =>
          ref.watch(photoRepositoryProvider).watchItemsForEntry(entryId),
      retry: (_, _) => null,
    );

final _entryRowProvider = StreamProvider.autoDispose.family<LogEntry?, String>(
  (ref, entryId) => ref.watch(logEntryRepositoryProvider).watchEntry(entryId),
  retry: (_, _) => null,
);

final _entryFeaturesProvider = StreamProvider.autoDispose
    .family<List<StoredMapFeature>, String>(
      (ref, entryId) => ref
          .watch(entryFeatureRepositoryProvider)
          .watchFeaturesForEntry(entryId),
      retry: (_, _) => null,
    );

final propertyBoundaryProvider = StreamProvider.autoDispose
    .family<BoundaryReading, String>(
      (ref, propertyId) =>
          ref.watch(propertyRepositoryProvider).watchBoundary(propertyId),
      retry: (_, _) => null,
    );

/// A property's live boundary rows (S05-1 AC8), for its boundary on a date
/// (S05-8 AC3).
final propertyBoundaryRowsProvider = StreamProvider.autoDispose
    .family<List<Placement>, String>(
      (ref, propertyId) =>
          ref.watch(propertyRepositoryProvider).watchBoundaryRows(propertyId),
      retry: (_, _) => null,
    );

/// A property and an entry's start date: the key of
/// [loggedSiteBoundaryProvider].
typedef LoggedSiteBoundaryKey = ({String propertyId, DateTime? date});

/// The boundary "Logged on site" judges an entry of [LoggedSiteBoundaryKey]'s
/// property against: the boundary on its start date (S05-8 AC3,
/// `loggedSiteBoundary`), following the boundary's rows as they change. An
/// error while either loads is an error here, which the callers read as no
/// boundary (S04-29 AC2's "a boundary that failed to load is treated as
/// none").
final loggedSiteBoundaryProvider = Provider.autoDispose
    .family<AsyncValue<BoundaryReading>, LoggedSiteBoundaryKey>((ref, key) {
      final today = ref.watch(propertyBoundaryProvider(key.propertyId));
      final rows = ref.watch(propertyBoundaryRowsProvider(key.propertyId));
      if (today case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (rows case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (!today.hasValue || !rows.hasValue) return const AsyncLoading();
      return AsyncData(
        loggedSiteBoundary(
          propertyId: key.propertyId,
          today: today.requireValue,
          rows: rows.requireValue,
          date: key.date,
        ),
      );
    });

/// Feature [featureId], deleted or not, as it changes.
final photoFeatureProvider = StreamProvider.autoDispose
    .family<StoredMapFeature?, String>(
      (ref, featureId) =>
          ref.watch(mapFeatureRepositoryProvider).watchFeature(featureId),
      retry: (_, _) => null,
    );

/// [feature] as a photo's fallback: its name and where it was over time,
/// read on the photo's date (S05-7 AC4). A deleted feature is one place
/// from the beginning holding its stored shape (AC6).
PhotoFeature photoFeatureOf(StoredMapFeature feature) => PhotoFeature(
  feature.info.name,
  linkedFeatureHistory(feature.info, deleted: feature.deletedAt != null),
);

/// What a saved entry's photos fall back to (S03-16 AC11): its one linked
/// feature, read on each photo's date (S05-7 AC4), and where it was logged;
/// [noPhotoPlace] while loading.
final entryPhotoPlaceProvider = Provider.autoDispose.family<PhotoPlace, String>(
  (ref, entryId) {
    final entry = ref.watch(_entryRowProvider(entryId)).value;
    final linked = ref.watch(_entryFeaturesProvider(entryId)).value;
    if (entry == null || linked == null) return noPhotoPlace;
    // The boundary on the entry's start date (S05-8 AC3).
    final boundary = ref
        .watch(
          loggedSiteBoundaryProvider((
            propertyId: entry.propertyId,
            date: entry.startDate,
          )),
        )
        .value;
    return entryPhotoPlace(
      linked: [for (final feature in linked) photoFeatureOf(feature)],
      entryDate: entry.startDate,
      loggedAt: loggedPointOf(entry),
      loggedAccuracyMeters: entry.loggedAccuracyM,
      boundary: boundary?.area,
    );
  },
);

/// What a feature's photos fall back to (S03-17 AC4): the feature itself,
/// read on each photo's date, when it was taken, else the day it was added
/// (S05-7 AC4).
final featurePhotoPlaceProvider = Provider.autoDispose
    .family<PhotoPlace, String>((ref, featureId) {
      final feature = ref.watch(photoFeatureProvider(featureId)).value;
      return feature == null
          ? noPhotoPlace
          : (feature: photoFeatureOf(feature), logged: null, entryDate: null);
    });

/// Where [entry] was logged (LOG-14), or null.
GeoPoint? loggedPointOf(LogEntry entry) {
  final latitude = entry.loggedLatitude;
  final longitude = entry.loggedLongitude;
  if (latitude == null || longitude == null) return null;
  try {
    return GeoPoint(latitude, longitude);
  } on ArgumentError {
    return null;
  }
}

/// A map feature's saved photos, by position (S03-17 AC1).
final featurePhotosProvider = StreamProvider.autoDispose
    .family<List<PhotoItem>, String>(
      (ref, featureId) =>
          ref.watch(photoRepositoryProvider).watchItemsForFeature(featureId),
      retry: (_, _) => null,
    );
