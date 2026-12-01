import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/photos/gallery_name.dart';

/// What saving a gallery copy gave (S03-15 AC15, AC16).
enum GallerySaveResult {
  saved,

  /// Storage access was refused (Android 7 to 10).
  refused,

  /// Anything else, e.g. the phone is full.
  failed,
}

/// Saves a copy of a camera photo to the phone's gallery, in the album
/// [galleryAlbum] (Q69, Q72, Q73). It only adds: there is no delete, so
/// the app never touches a gallery copy again (AC17).
abstract interface class GallerySaver {
  /// Saves the file at [path], byte for byte, to the gallery as
  /// [displayName] (e.g. `WPT_20260314_154207.jpg`). Asks for storage
  /// access where Android needs it. Never throws.
  Future<GallerySaveResult> save(String path, String displayName);
}

/// [GallerySaver] on `gal` (Q72).
///
/// `gal` names the gallery file after the file it is given, so the stored
/// original is first copied, unchanged, to a temporary file named
/// [displayName]. `Gal.putImage` asks for storage access itself when it is
/// missing (`requestPermission(toAlbum: true)`): on Android 7 to 10, since
/// gal 3.0.1 writes album files by path up to API 29; never on Android 11
/// and later, which use MediaStore's relative path.
class GalGallerySaver implements GallerySaver {
  GalGallerySaver({Future<Directory> Function()? temporaryFolder})
    : _temporaryFolder = temporaryFolder ?? getTemporaryDirectory;

  final Future<Directory> Function() _temporaryFolder;

  @override
  Future<GallerySaveResult> save(String path, String displayName) async {
    // The name is the app's own (`galleryFileName`); never a path.
    if (displayName != p.basename(displayName) || displayName.startsWith('.')) {
      return GallerySaveResult.failed;
    }
    Directory? folder;
    try {
      folder = await (await _temporaryFolder()).createTemp('gallery_copy_');
      final copy = await File(path).copy(p.join(folder.path, displayName));
      await Gal.putImage(copy.path, album: galleryAlbum);
      return GallerySaveResult.saved;
    } on GalException catch (e) {
      return e.type == GalExceptionType.permissionDenied
          ? GallerySaveResult.refused
          : GallerySaveResult.failed;
    } on Object {
      return GallerySaveResult.failed;
    } finally {
      try {
        await folder?.delete(recursive: true);
      } on Object {
        // The system clears its temporary folder.
      }
    }
  }
}

/// The gallery saver. Tests override it with a fake.
final gallerySaverProvider = Provider<GallerySaver>((ref) => GalGallerySaver());
