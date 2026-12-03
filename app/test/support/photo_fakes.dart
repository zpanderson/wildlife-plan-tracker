// Fakes for S03-15's photo adapters: the source, EXIF reader, size reader,
// display copy maker, gallery saver and location service, plus picked
// photos written to a temporary folder.
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/platform/display_copy_maker.dart';
import 'package:wildlife_plan_tracker/core/platform/exif_reader.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/platform/image_size_reader.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';

/// The first bytes of a JPEG, then [length] bytes of [seed]'s pattern.
Uint8List jpegBytes({int seed = 1, int length = 4000}) => Uint8List.fromList([
  0xFF, 0xD8, 0xFF, 0xE1, //
  for (var i = 0; i < length; i++) (i * seed + seed) % 251,
]);

/// The PNG signature, then [length] bytes of [seed]'s pattern.
Uint8List pngBytes({int seed = 1, int length = 4000}) => Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  for (var i = 0; i < length; i++) (i * seed + 7) % 251,
]);

/// GIF bytes, which aren't a photo type.
Uint8List gifBytes() =>
    Uint8List.fromList([...'GIF89a'.codeUnits, for (var i = 0; i < 40; i++) i]);

/// Picked photos written as files in [folder], as image_picker leaves its
/// temporary copies; [deleted] lists the names whose copy was deleted.
class PickedFolder {
  PickedFolder(this.folder);

  final Directory folder;
  final deleted = <String>[];
  var _count = 0;

  /// A picked photo named [name] holding [bytes], at a path of its own.
  PickedPhoto photo(String name, List<int> bytes) {
    final file = File(p.join(folder.path, 'picked_${_count++}_$name'))
      ..writeAsBytesSync(bytes);
    return PickedPhoto(
      name: name,
      path: file.path,
      delete: () async {
        deleted.add(name);
        if (file.existsSync()) file.deleteSync();
      },
    );
  }
}

/// An [ExifReader] that answers [values] for every path, or [byPath]'s
/// values for the paths it names, and records the paths read.
class FakeExifReader implements ExifReader {
  FakeExifReader([this.values = ExifValues.empty]);

  ExifValues values;
  final byPath = <String, ExifValues>{};
  final reads = <String>[];

  @override
  Future<ExifValues> read(String path) async {
    reads.add(path);
    return byPath[path] ?? values;
  }
}

/// An [ImageSizeReader] that answers [size] (stored) and [upright] (null
/// by default: the copy then follows the EXIF orientation), and records
/// the paths read.
class FakeImageSizeReader implements ImageSizeReader {
  FakeImageSizeReader([this.size]);

  PixelSize? size;
  PixelSize? upright;
  final reads = <String>[];

  @override
  Future<PixelSize?> read(String path) async {
    reads.add(path);
    return size;
  }

  @override
  Future<PixelSize?> readUpright(String path) async => upright;
}

/// A [DisplayCopyMaker] that writes [bytes] bytes at the target path, or
/// fails when [fails] is set, and records each request.
class FakeDisplayCopyMaker implements DisplayCopyMaker {
  var bytes = 300000;
  var fails = false;
  final requests =
      <({String sourcePath, String targetPath, PixelSize size, int quality})>[];

  @override
  Future<int?> make({
    required String sourcePath,
    required String targetPath,
    required PixelSize size,
    int quality = displayCopyJpegQuality,
  }) async {
    requests.add((
      sourcePath: sourcePath,
      targetPath: targetPath,
      size: size,
      quality: quality,
    ));
    if (fails) return null;
    File(targetPath)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(Uint8List(bytes));
    return bytes;
  }
}

/// A [GallerySaver] that answers [result] and records what it was given:
/// the bytes of the file at the path, and the name.
class FakeGallerySaver implements GallerySaver {
  GallerySaveResult result = GallerySaveResult.saved;
  final saves = <({String path, String name, List<int> bytes})>[];

  @override
  Future<GallerySaveResult> save(String path, String displayName) async {
    saves.add((
      path: path,
      name: displayName,
      bytes: File(path).readAsBytesSync(),
    ));
    return result;
  }
}

/// A [LocationService] that answers [result] and records each timeout.
class FakePhotoLocation implements LocationService {
  FakePhotoLocation([this.result = const LocationTimedOut()]);

  LocationResult result;
  final timeouts = <Duration>[];

  int get calls => timeouts.length;

  /// Whether location permission is granted (S03-19 AC3).
  bool permitted = true;

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    timeouts.add(timeout);
    return result;
  }
}

/// A [PhotoSource] that answers [camera] and [gallery], and records the
/// limits asked for.
class FakePhotoSource implements PhotoSource {
  PhotoSourceResult camera = PhotoSourceResult.cancelled;
  PhotoSourceResult gallery = PhotoSourceResult.cancelled;
  var cameraCalls = 0;
  final galleryLimits = <int>[];

  @override
  Future<PhotoSourceResult> takePhoto() async {
    cameraCalls++;
    return camera;
  }

  @override
  Future<PhotoSourceResult> pickPhotos(int limit) async {
    galleryLimits.add(limit);
    return gallery;
  }
}
