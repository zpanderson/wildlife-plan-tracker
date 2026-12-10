/// The report's own copies of its pictures (S06-12 AC5, AC6; design 6.7,
/// "Photos"): their sizes and quality. Pure Dart.
library;

import '../photos/display_copy.dart';

/// The photo appendix's copies, and a document's page picture: 1,280 px on
/// the long edge.
const reportPhotoLongEdge = 1280;

/// The thumbnails under an entry in "Work by activity": 320 px.
const reportThumbnailLongEdge = 320;

/// Both copies' JPEG quality.
const reportCopyJpegQuality = 75;

/// The size of a report copy of a picture of [upright] size: [longEdge] on
/// its long edge, never enlarged, its short edge rounded to the nearest
/// pixel and at least 1.
PixelSize reportCopySize(PixelSize upright, int longEdge) {
  final long = upright.width > upright.height ? upright.width : upright.height;
  if (long <= longEdge) return upright;
  final scale = longEdge / long;
  int scaled(int edge) {
    if (edge == long) return longEdge;
    final value = (edge * scale).round();
    return value < 1 ? 1 : value;
  }

  return PixelSize(scaled(upright.width), scaled(upright.height));
}
