/// A page of a scan as a picture, and what a text recognizer read on it
/// (S14-7; plan-reading.md 6.6). It knows nothing of any particular form.
library;

import 'dart:math';
import 'dart:typed_data';

import '../photos/display_copy.dart' show PixelSize;

/// How finely a PDF's page is drawn, in pixels an inch.
const pagePictureDpi = 200;

/// The most pixels in a page's picture: 8 million, 32 MB. A Letter page at
/// [pagePictureDpi] has 3.7 million. The recognizer's plugin copies the
/// picture twice in Android's own memory, where running out closes the app.
const maxPagePixels = 8000000;

/// The picture's size for a PDF page of [width] by [height] points: at
/// [pagePictureDpi], or less where that passes [maxPagePixels]. Null when
/// the page has no size.
PixelSize? pdfPictureSize(double width, double height) {
  if (!(width > 0 && height > 0 && width.isFinite && height.isFinite)) {
    return null;
  }
  return _fitted(width * pagePictureDpi / 72, height * pagePictureDpi / 72);
}

/// The picture's size for a photo of [upright] pixels: its own, or less
/// where that passes [maxPagePixels].
PixelSize photoPictureSize(PixelSize upright) =>
    _fitted(upright.width.toDouble(), upright.height.toDouble());

PixelSize _fitted(double width, double height) {
  final scale = min(1.0, sqrt(maxPagePixels / width / height));
  int edge(double length) => max(1, min(maxPagePixels, length * scale).floor());
  final fittedWidth = edge(width);
  return PixelSize(
    fittedWidth,
    min(edge(height), maxPagePixels ~/ fittedWidth),
  );
}

/// A page as a picture, the right way up.
final class PagePicture {
  PagePicture({required this.width, required this.height, required this.bgra})
    : assert(bgra.length == width * height * 4);

  final int width;
  final int height;

  /// Its pixels in rows from the top left, each blue, green, red and an
  /// unused byte of 255.
  final Uint8List bgra;
}

/// A line of text read on a page.
final class PageLine {
  const PageLine({
    required this.text,
    required this.corners,
    required this.confidence,
    required this.words,
  });

  final String text;

  /// Its corners in the picture's pixels: the text's own top left, top
  /// right, bottom right and bottom left, so they tilt with it.
  final List<Point<int>> corners;

  /// From 0 to 1, or null when the recognizer doesn't say.
  final double? confidence;

  final List<PageWord> words;

  @override
  String toString() => '"$text" $confidence $corners';
}

/// A word of a [PageLine], as a [PageLine] is.
final class PageWord {
  const PageWord({
    required this.text,
    required this.corners,
    required this.confidence,
  });

  final String text;
  final List<Point<int>> corners;
  final double? confidence;

  @override
  String toString() => '"$text" $confidence $corners';
}
