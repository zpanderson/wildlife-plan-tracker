import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/photos/display_copy.dart';

/// Reads an image's width and height from its header, without decoding its
/// pixels (S03-15 AC5).
abstract interface class ImageSizeReader {
  /// The stored pixel size of the image at [path] (before orientation), or
  /// null when it can't be read, e.g. a HEIC the engine doesn't read.
  /// Never throws.
  Future<PixelSize?> read(String path);
}

/// [ImageSizeReader] on `dart:ui`: `ImmutableBuffer.fromFilePath` and
/// `ImageDescriptor.encoded` read the header only. No package is needed.
class EngineImageSizeReader implements ImageSizeReader {
  const EngineImageSizeReader();

  @override
  Future<PixelSize?> read(String path) async {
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

/// The image size reader. Tests override it with a fake.
final imageSizeReaderProvider = Provider<ImageSizeReader>(
  (ref) => const EngineImageSizeReader(),
);
