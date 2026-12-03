import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/photos/display_copy.dart';

/// Reads an image's width and height without decoding its pixels (S03-15
/// AC5).
abstract interface class ImageSizeReader {
  /// The pixel size of the image at [path] as stored, before its EXIF
  /// orientation (what `photos.width` and `height` keep), or null when it
  /// can't be read. Never throws.
  Future<PixelSize?> read(String path);

  /// The size of the image at [path] as it shows, upright, when the reader
  /// knows it, else null. Never throws. The display copy is made at this
  /// size when it is known, so it is upright even when the EXIF reader
  /// gave no orientation (D03-150).
  Future<PixelSize?> readUpright(String path);
}

/// [ImageSizeReader] with no package.
///
/// [read] takes the size from the file's own header: a JPEG's frame header
/// (SOF) or a PNG's `IHDR`, which hold the size as stored. It doesn't use
/// the engine, which gives the size with the EXIF orientation applied: a
/// 40 × 30 JPEG with Orientation 6 reads as 30 × 40 there (D03-150). Other
/// formats (HEIC) give null, and the EXIF size is used instead.
///
/// [readUpright] is the engine's size: `dart:ui`'s
/// `ImmutableBuffer.fromFilePath` and `ImageDescriptor.encoded`, which read
/// the header only.
class EngineImageSizeReader implements ImageSizeReader {
  const EngineImageSizeReader();

  @override
  Future<PixelSize?> read(String path) async {
    RandomAccessFile? file;
    try {
      file = await File(path).open();
      return await storedSizeFromHeader(file);
    } on Object {
      return null;
    } finally {
      await file?.close();
    }
  }

  @override
  Future<PixelSize?> readUpright(String path) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    try {
      buffer = await ui.ImmutableBuffer.fromFilePath(path);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final width = descriptor.width;
      final height = descriptor.height;
      return width >= 1 && height >= 1 ? PixelSize(width, height) : null;
    } on Object {
      return null;
    } finally {
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}

/// How far into a JPEG the frame header is looked for: past any EXIF
/// segment with its thumbnail.
const _maxJpegHeaderScan = 4 * 1024 * 1024;

/// The stored size in the header of [file]: a JPEG's SOF segment, or a
/// PNG's `IHDR`. Null for anything else, or a header that can't be read.
Future<PixelSize?> storedSizeFromHeader(RandomAccessFile file) async {
  await file.setPosition(0);
  final head = await file.read(24);
  if (head.length >= 24 &&
      head[0] == 0x89 &&
      head[1] == 0x50 &&
      head[2] == 0x4E &&
      head[3] == 0x47 &&
      String.fromCharCodes(head.sublist(12, 16)) == 'IHDR') {
    int word(int at) =>
        (head[at] << 24) |
        (head[at + 1] << 16) |
        (head[at + 2] << 8) |
        head[at + 3];
    return _size(word(16), word(20));
  }
  if (head.length < 4 || head[0] != 0xFF || head[1] != 0xD8) return null;
  var position = 2;
  while (position < _maxJpegHeaderScan) {
    await file.setPosition(position);
    final marker = await file.read(4);
    if (marker.length < 4 || marker[0] != 0xFF) return null;
    final type = marker[1];
    // Fill bytes before a marker.
    if (type == 0xFF) {
      position += 1;
      continue;
    }
    // Markers with no length.
    if (type == 0x01 || (type >= 0xD0 && type <= 0xD7)) {
      position += 2;
      continue;
    }
    final length = (marker[2] << 8) | marker[3];
    if (length < 2) return null;
    final isFrame =
        type >= 0xC0 &&
        type <= 0xCF &&
        type != 0xC4 &&
        type != 0xC8 &&
        type != 0xCC;
    if (isFrame) {
      final frame = await file.read(5);
      if (frame.length < 5) return null;
      final height = (frame[1] << 8) | frame[2];
      final width = (frame[3] << 8) | frame[4];
      return _size(width, height);
    }
    // The start of scan comes after the frame header: none was found.
    if (type == 0xDA || type == 0xD9) return null;
    position += 2 + length;
  }
  return null;
}

PixelSize? _size(int width, int height) =>
    width >= 1 && height >= 1 ? PixelSize(width, height) : null;

/// The image size reader. Tests override it with a fake.
final imageSizeReaderProvider = Provider<ImageSizeReader>(
  (ref) => const EngineImageSizeReader(),
);
