import 'dart:io';
import 'dart:isolate';

import '../domain/map/geo_point.dart';
import '../domain/photos/display_copy.dart';
import '../domain/photos/gallery_name.dart';
import '../domain/photos/photo_labels.dart';
import '../domain/photos/photo_metadata.dart';
import '../domain/photos/photo_screening.dart';
import '../domain/photos/photo_type.dart';
import '../domain/photos/prepared_photo.dart';
import '../platform/display_copy_maker.dart';
import '../platform/exif_reader.dart';
import '../platform/file_store.dart';
import '../platform/gallery_saver.dart';
import '../platform/image_size_reader.dart';
import '../platform/location_service.dart';
import '../platform/photo_source.dart';
import '../platform/plan_file_picker.dart' show PickedFile;
import 'repositories/stamped_repository.dart' show Clock, newId;

/// What photos are being added to (S03-15 AC5): an entry or a map feature
/// on [propertyId], with the photos it already has, deleted or not
/// (S03-14 AC9), including any added in the open form and not yet saved.
final class PhotoIntakeTarget {
  const PhotoIntakeTarget({
    required this.kind,
    required this.propertyId,
    this.existing = const [],
    this.limit = maxPhotosPerTarget,
    this.reserved = 0,
  });

  final PhotoTarget kind;
  final String propertyId;
  final List<ExistingPhoto> existing;
  final int limit;

  /// Photos from an earlier pick still being prepared for the target: they
  /// count toward [limit] (D03-172).
  final int reserved;

  /// How many more photos fit: [limit] less the live [existing] photos and
  /// the [reserved] ones; never below 0.
  int get remaining {
    final live = existing.where((photo) => !photo.isDeleted).length;
    final left = limit - live - reserved;
    return left < 0 ? 0 : left;
  }
}

/// What [PhotoIntake.prepare] gave: the photos stored and read, in the
/// order picked, and what to tell the user.
final class PhotoIntakeResult {
  const PhotoIntakeResult({
    this.photos = const [],
    this.messages = const [],
    this.locationOff = false,
    this.galleryRefused = false,
    this.galleryFailed = false,
  });

  final List<PreparedPhoto> photos;

  /// S03-14 AC9's message for the photos skipped, then "IMG_0001.jpg
  /// couldn't be added." for each that couldn't be stored (AC6).
  final List<String> messages;

  /// A camera photo had no EXIF position and the phone's location was off
  /// or refused (AC7).
  final bool locationOff;

  /// A camera photo's gallery copy was refused (storage access off) or
  /// failed (AC16).
  final bool galleryRefused;
  final bool galleryFailed;
}

/// Stores and reads picked photos before their rows are saved (S03-15
/// AC5 to AC7, AC15, AC16).
///
/// For each photo S03-14 AC9 accepts, in order: the original is copied
/// through the [FileStore]; its EXIF is read and mapped; its size is read;
/// a display copy is made; a camera photo's position is asked for when it
/// has none, and a copy is saved to the gallery. Every picked file's
/// temporary copy is deleted at the end.
class PhotoIntake {
  PhotoIntake({
    required this.store,
    required this.exif,
    required this.sizes,
    required this.displayCopies,
    required this.gallery,
    required this.location,
    required this.clock,
  });

  final FileStore store;
  final ExifReader exif;
  final ImageSizeReader sizes;
  final DisplayCopyMaker displayCopies;
  final GallerySaver gallery;
  final LocationService location;
  final Clock clock;

  /// The gallery names this intake has used, so two photos never ask for
  /// the same one (AC15, Q73). The gallery's own files can't be listed
  /// without a permission, so a name already there from before is left to
  /// Android to make unique.
  final _galleryNames = <String>{};

  /// Prepares [picked], which came from the camera ([PhotoOrigin.camera])
  /// or the gallery, for [target].
  Future<PhotoIntakeResult> prepare(
    List<PickedPhoto> picked,
    PhotoIntakeTarget target, {
    required PhotoOrigin origin,
  }) async {
    // When the camera returned: a camera photo with no EXIF date takes it.
    final returnedAt = clock().toUtc();
    final messages = <String>[];
    try {
      final candidates = <_Candidate>[];
      for (final photo in picked) {
        final candidate = await _read(photo);
        if (candidate == null) {
          messages.add(couldNotAddMessage(photo.name));
        } else {
          candidates.add(candidate);
        }
      }
      final screening = screenPhotos(
        candidates,
        existing: target.existing,
        limit: target.limit,
        reserved: target.reserved,
        target: target.kind,
      );
      if (screening.message case final message?) messages.insert(0, message);
      final prepared = <PreparedPhoto>[];
      var locationOff = false;
      var galleryRefused = false;
      var galleryFailed = false;
      for (final candidate in screening.accepted) {
        final outcome = await _prepareOne(
          candidate,
          target,
          origin: origin,
          returnedAt: returnedAt,
        );
        if (outcome == null) {
          messages.add(couldNotAddMessage(candidate.name));
          continue;
        }
        prepared.add(outcome.photo);
        locationOff |= outcome.locationOff;
        galleryRefused |= outcome.gallery == GallerySaveResult.refused;
        galleryFailed |= outcome.gallery == GallerySaveResult.failed;
      }
      return PhotoIntakeResult(
        photos: prepared,
        messages: messages,
        locationOff: locationOff,
        galleryRefused: galleryRefused,
        galleryFailed: galleryFailed,
      );
    } finally {
      for (final photo in picked) {
        await photo.delete();
      }
    }
  }

  /// [photo]'s size, type (from its first bytes) and hash, read once; null
  /// when it can't be read.
  Future<_Candidate?> _read(PickedPhoto photo) async {
    final path = photo.path;
    try {
      final (head, size, hash) = await Isolate.run(() {
        final file = File(path);
        final raf = file.openSync();
        try {
          final head = raf.readSync(photoSniffLength);
          return (head, raf.lengthSync(), fileSha256(path));
        } finally {
          raf.closeSync();
        }
      });
      return _Candidate(
        photo,
        sizeBytes: size,
        type: sniffPhotoType(head),
        contentHash: hash,
      );
    } on Object {
      return null;
    }
  }

  Future<_Outcome?> _prepareOne(
    _Candidate candidate,
    PhotoIntakeTarget target, {
    required PhotoOrigin origin,
    required DateTime returnedAt,
  }) async {
    final type = candidate.type!;
    final id = newId();
    final originalKey = FileKey(
      kind: FileKind.photoOriginal,
      propertyId: target.propertyId,
      rowId: id,
      extension: type.extension,
    );
    final displayKey = FileKey(
      kind: FileKind.photoDisplay,
      propertyId: target.propertyId,
      rowId: id,
      extension: 'jpg',
    );
    final int sizeBytes;
    try {
      final source = File(candidate.photo.path);
      sizeBytes = await store.save(
        originalKey,
        PickedFile(name: candidate.name, openRead: source.openRead),
      );
    } on Object {
      // The store leaves no partial copy; nothing else was made yet.
      await _deleteQuietly(originalKey);
      return null;
    }
    final originalPath = (await store.open(originalKey)).path;

    final metadata = photoMetadataFromExif(await exif.read(originalPath));

    // When it was taken (AC5, AC7).
    DateTime? takenAt;
    PhotoValueSource? takenAtSource;
    if (metadata.takenAt case final exifTime?) {
      takenAt = exifTime.isInstant
          ? exifTime.value
          : DateTime(
              exifTime.value.year,
              exifTime.value.month,
              exifTime.value.day,
              exifTime.value.hour,
              exifTime.value.minute,
              exifTime.value.second,
            ).toUtc();
      takenAtSource = PhotoValueSource.exif;
    } else if (origin == PhotoOrigin.camera) {
      takenAt = returnedAt;
      takenAtSource = PhotoValueSource.device;
    }

    // Where (AC7, NFR-8): the phone is asked only for a camera photo with
    // no EXIF position, once.
    GeoPoint? location = metadata.location;
    PhotoValueSource? locationSource = location == null
        ? null
        : PhotoValueSource.exif;
    double? accuracy;
    var locationOff = false;
    if (location == null && origin == PhotoOrigin.camera) {
      switch (await _askPosition(this.location)) {
        case LocationFound(
          :final latitude,
          :final longitude,
          :final accuracyMeters,
        ):
          try {
            location = GeoPoint(latitude, longitude);
            locationSource = PhotoValueSource.device;
            accuracy = accuracyMeters;
          } on ArgumentError {
            location = null;
          }
        case LocationPermissionDenied() ||
            LocationPermissionDeniedForever() ||
            LocationOff():
          locationOff = true;
        case LocationTimedOut():
          break;
      }
    }

    // Its size, from the header, or from EXIF when that can't be read.
    // Its stored size, from its header, or from EXIF when that can't be
    // read; and its upright size where the reader knows it (D03-150).
    final size = await sizes.read(originalPath) ?? metadata.size;
    final upright = await sizes.readUpright(originalPath);

    // The display copy (AC5, AC6): upright, from the upright size when it
    // is known, else from the stored size and the EXIF orientation.
    int? displaySize;
    final copySize = upright != null
        ? displayCopySize(upright.width, upright.height, 1)
        : size == null
        ? null
        : displayCopySize(size.width, size.height, metadata.orientation);
    if (size != null && copySize != null) {
      final displayPath = (await store.open(displayKey)).path;
      displaySize = await displayCopies.make(
        sourcePath: originalPath,
        targetPath: displayPath,
        size: copySize,
        quality: displayCopyJpegQuality,
      );
      if (displaySize == null) await _deleteQuietly(displayKey);
    }

    // The gallery copy (AC15, AC16), as soon as the camera returns.
    GallerySaveResult? galleryResult;
    if (origin == PhotoOrigin.camera) {
      final name = galleryFileName(
        (takenAt ?? returnedAt).toLocal(),
        type.extension,
        taken: _galleryNames,
      );
      _galleryNames.add(name);
      galleryResult = await gallery.save(originalPath, name);
    }

    return _Outcome(
      PreparedPhoto(
        id: id,
        propertyId: target.propertyId,
        origin: origin,
        fileName: candidate.name,
        type: type,
        sizeBytes: sizeBytes,
        contentHash: candidate.contentHash,
        size: size,
        orientation: metadata.orientation,
        displaySizeBytes: displaySize,
        takenAt: takenAt,
        takenAtSource: takenAtSource,
        location: location,
        locationSource: location == null ? null : locationSource,
        locationAccuracyMeters: location == null ? null : accuracy,
        galleryCopy: switch (galleryResult) {
          null => null,
          GallerySaveResult.saved => GalleryCopyState.saved,
          GallerySaveResult.refused ||
          GallerySaveResult.failed => GalleryCopyState.failed,
        },
      ),
      locationOff: locationOff,
      gallery: galleryResult,
    );
  }

  /// Deletes the app's files of [photos], prepared and never saved: the
  /// original and the display copy (S03-16 AC5). Gallery copies stay
  /// (S03-15 AC17). Never throws; what is left is swept at a later start.
  Future<void> discard(Iterable<PreparedPhoto> photos) async {
    for (final photo in photos) {
      for (final (kind, extension) in [
        (FileKind.photoOriginal, photo.type.extension),
        (FileKind.photoDisplay, 'jpg'),
      ]) {
        try {
          await _deleteQuietly(
            FileKey(
              kind: kind,
              propertyId: photo.propertyId,
              rowId: photo.id,
              extension: extension,
            ),
          );
        } on ArgumentError {
          // Not a path the store would build: nothing there.
        }
      }
    }
  }

  /// One position, never throwing, within [locationTimeout] (AC7).
  static Future<LocationResult> _askPosition(LocationService service) async {
    try {
      return await service.currentPosition(timeout: locationTimeout);
    } on Object {
      return const LocationTimedOut();
    }
  }

  Future<void> _deleteQuietly(FileKey key) async {
    try {
      await store.delete(key);
    } on Object {
      // Swept at the next start (AC10).
    }
  }
}

/// AC6's message for a photo that couldn't be stored.
String couldNotAddMessage(String name) => "$name couldn't be added.";

final class _Candidate implements PhotoCandidate {
  _Candidate(
    this.photo, {
    required this.sizeBytes,
    required this.type,
    required this.contentHash,
  });

  final PickedPhoto photo;

  @override
  String get name => photo.name;
  @override
  final int sizeBytes;
  @override
  final PhotoType? type;
  @override
  final String contentHash;
}

final class _Outcome {
  _Outcome(this.photo, {required this.locationOff, required this.gallery});

  final PreparedPhoto photo;
  final bool locationOff;
  final GallerySaveResult? gallery;
}
