import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// A photo the camera or the gallery handed over, before it is stored: the
/// picker's own temporary copy (S03-15).
///
/// Its name is untrusted, only shown and never used as a path; the file
/// store builds the stored path from checked ids (D12).
final class PickedPhoto {
  const PickedPhoto({
    required this.name,
    required this.path,
    required this.delete,
  });

  /// The name the picker gave, e.g. "IMG_0001.jpg".
  final String name;

  /// The picker's temporary copy, read once for its hash and copied into
  /// the store.
  final String path;

  /// Deletes the picker's temporary copy. Never throws.
  final Future<void> Function() delete;
}

/// Why taking or picking photos gave none (S03-15 AC2, AC4).
enum PhotoSourceFailure {
  /// `camera_access_denied`.
  cameraDenied,

  /// `photo_access_denied`.
  galleryDenied,

  /// `no_available_camera`.
  noCamera,

  /// Anything else.
  failed,
}

/// What a [PhotoSource] call gave: the photos in the order picked, none
/// when the user backed out, or a [failure].
final class PhotoSourceResult {
  const PhotoSourceResult.picked(this.photos) : failure = null;
  const PhotoSourceResult.failed(PhotoSourceFailure this.failure)
    : photos = const [];

  /// None and no failure: the user backed out.
  static const cancelled = PhotoSourceResult.picked([]);

  final List<PickedPhoto> photos;
  final PhotoSourceFailure? failure;

  bool get isCancelled => failure == null && photos.isEmpty;
}

/// Takes a photo with the camera or picks photos from the gallery (PHO-1,
/// S03-15 AC2). The permission, where Android needs one, is asked by the
/// camera or the picker when the user taps, never at start-up (AC4).
abstract interface class PhotoSource {
  /// Opens the camera for one photo.
  Future<PhotoSourceResult> takePhoto();

  /// Opens the gallery for up to [limit] photos. A [limit] under 1 picks
  /// none.
  Future<PhotoSourceResult> pickPhotos(int limit);
}

/// [PhotoSource] on `image_picker` (S03-15). The originals are untouched:
/// no `maxWidth`, `maxHeight` or `imageQuality` is passed. On Android the
/// gallery is the system photo picker, which needs no permission.
class ImagePickerPhotoSource implements PhotoSource {
  ImagePickerPhotoSource([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PhotoSourceResult> takePhoto() => _run(() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
    );
    return [?file];
  });

  @override
  Future<PhotoSourceResult> pickPhotos(int limit) async {
    if (limit < 1) return PhotoSourceResult.cancelled;
    // image_picker 1.2.4 turns a limit of 1 into a single gallery pick
    // itself (its options need at least 2).
    return _run(() => _picker.pickMultiImage(limit: limit));
  }

  static Future<PhotoSourceResult> _run(
    Future<List<XFile>> Function() pick,
  ) async {
    try {
      final files = await pick();
      return PhotoSourceResult.picked([
        for (final file in files)
          PickedPhoto(
            name: file.name,
            path: file.path,
            delete: () => _deleteQuietly(file.path),
          ),
      ]);
    } on PlatformException catch (e) {
      return PhotoSourceResult.failed(failureOf(e.code));
    } on Object {
      return const PhotoSourceResult.failed(PhotoSourceFailure.failed);
    }
  }

  /// The failure for image_picker's error [code] (S03-15 AC2).
  static PhotoSourceFailure failureOf(String code) => switch (code) {
    'camera_access_denied' => PhotoSourceFailure.cameraDenied,
    'photo_access_denied' => PhotoSourceFailure.galleryDenied,
    'no_available_camera' => PhotoSourceFailure.noCamera,
    _ => PhotoSourceFailure.failed,
  };

  static Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on Object {
      // The picker's cache is the system's to clear.
    }
  }
}

/// The phone's camera and gallery. Widget tests override it with a fake.
final photoSourceProvider = Provider<PhotoSource>(
  (ref) => ImagePickerPhotoSource(),
);
