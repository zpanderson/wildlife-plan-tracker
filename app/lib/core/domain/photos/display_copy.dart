/// The display copy's size (S03-14 AC10, PHO-3): upright, at most 2,048 px
/// on its long edge, never enlarged.
library;

/// The display copy's longest edge, in pixels (PHO-3).
const displayCopyLongEdge = 2048;

/// The display copy's JPEG quality (PHO-3).
const displayCopyJpegQuality = 85;

/// A width and height in whole pixels, each at least 1.
final class PixelSize {
  /// Throws an [ArgumentError] when [width] or [height] is under 1.
  PixelSize(this.width, this.height) {
    if (width < 1) throw ArgumentError.value(width, 'width', 'Must be >= 1');
    if (height < 1) {
      throw ArgumentError.value(height, 'height', 'Must be >= 1');
    }
  }

  final int width;
  final int height;

  @override
  bool operator ==(Object other) =>
      other is PixelSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => '$width × $height';
}

/// Whether EXIF [orientation] turns the picture a quarter turn, so its
/// upright width is the stored height (orientations 5 to 8).
bool orientationSwapsSides(int orientation) =>
    orientation >= 5 && orientation <= 8;

/// The display copy's size for an original of [width] × [height] pixels as
/// stored, with EXIF [orientation]: upright, its long edge at most
/// [displayCopyLongEdge], never enlarged, and its short edge rounded to the
/// nearest pixel, at least 1. An orientation outside 1 to 8 counts as 1.
///
/// Throws an [ArgumentError] when [width] or [height] is under 1.
PixelSize displayCopySize(int width, int height, int orientation) {
  if (width < 1) throw ArgumentError.value(width, 'width', 'Must be >= 1');
  if (height < 1) throw ArgumentError.value(height, 'height', 'Must be >= 1');
  final swap = orientationSwapsSides(orientation);
  final uprightWidth = swap ? height : width;
  final uprightHeight = swap ? width : height;
  final longEdge = uprightWidth > uprightHeight ? uprightWidth : uprightHeight;
  if (longEdge <= displayCopyLongEdge) {
    return PixelSize(uprightWidth, uprightHeight);
  }
  final scale = displayCopyLongEdge / longEdge;
  int scaled(int edge) => edge == longEdge
      ? displayCopyLongEdge
      : _atLeastOne((edge * scale).round());
  return PixelSize(scaled(uprightWidth), scaled(uprightHeight));
}

int _atLeastOne(int value) => value < 1 ? 1 : value;
