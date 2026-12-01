import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/display_copy_maker.dart';
import '../platform/exif_reader.dart';
import '../platform/gallery_saver.dart';
import '../platform/image_size_reader.dart';
import '../platform/location_service.dart';
import 'photo_intake.dart';
import 'providers.dart';
import 'repositories/photo_repository.dart';

/// The photos on entries and map features (S03-15 AC8).
final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => PhotoRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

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
