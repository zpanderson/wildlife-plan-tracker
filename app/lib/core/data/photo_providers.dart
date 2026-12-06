import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/map/boundary.dart';
import '../domain/map/feature_details.dart' show linkedFeatureHistory;
import '../domain/map/geo_point.dart';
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
    final boundary = ref
        .watch(propertyBoundaryProvider(entry.propertyId))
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
