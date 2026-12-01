import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/photos/display_copy.dart';

/// Makes a photo's display copy: an upright JPEG of a given size (PHO-3,
/// S03-14 AC10, S03-15 AC5).
abstract interface class DisplayCopyMaker {
  /// Writes a JPEG of [size] (upright, as S03-14's `displayCopySize` gives
  /// it) at [quality] from the image at [sourcePath] to [targetPath], with
  /// the EXIF orientation applied and no EXIF kept, and returns its size in
  /// bytes. Returns null, leaving no file at [targetPath], when it can't
  /// (for example, a HEIC the phone can't decode, Q62). Never throws.
  Future<int?> make({
    required String sourcePath,
    required String targetPath,
    required PixelSize size,
    int quality = displayCopyJpegQuality,
  });
}

/// [DisplayCopyMaker] on `flutter_image_compress` (Q65).
///
/// Its width and height are minimums, checked against the stored
/// (unrotated) image, and swapped first when the EXIF orientation turns
/// the picture a quarter turn; it then scales by the smaller ratio, never
/// above 1, and rotates once. So asking for S03-14 AC10's upright size
/// gives that size, long edge first (flutter_image_compress_common 1.1.1,
/// `CompressFileHandler` and `calcScale`).
class CompressDisplayCopyMaker implements DisplayCopyMaker {
  const CompressDisplayCopyMaker();

  @override
  Future<int?> make({
    required String sourcePath,
    required String targetPath,
    required PixelSize size,
    int quality = displayCopyJpegQuality,
  }) async {
    final target = File(targetPath);
    try {
      await target.parent.create(recursive: true);
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        targetPath,
        minWidth: size.width,
        minHeight: size.height,
        quality: quality,
        format: CompressFormat.jpeg,
        autoCorrectionAngle: true,
        keepExif: false,
      );
      if (result == null) {
        await _deleteQuietly(target);
        return null;
      }
      final length = await target.length();
      if (length <= 0) {
        await _deleteQuietly(target);
        return null;
      }
      return length;
    } on Object {
      await _deleteQuietly(target);
      return null;
    }
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on Object {
      // Swept at the next start (S03-15 AC10).
    }
  }
}

/// The display copy maker. Tests override it with a fake.
final displayCopyMakerProvider = Provider<DisplayCopyMaker>(
  (ref) => const CompressDisplayCopyMaker(),
);
