/// Reading the text in a page's picture behind an interface (S14-7; D10,
/// D98, O96; plan-reading.md 6.6).
///
/// The adapter over ML Kit is [MlKitPageTextRecognizer], and this is the
/// only file under lib/ that imports `google_mlkit_text_recognition`, which
/// also gives what it needs of `google_mlkit_commons` (the layers test). The
/// model
/// for Latin letters is in the APK, so nothing is downloaded, and the page
/// and its text stay on the phone; ML Kit sends Google statistics on its
/// use (D98), so it runs only when the person asks to read a scan.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' show Rect;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/plan_reading/scanned_page.dart';

/// What reading a page's text gave.
sealed class PageTextResult {
  const PageTextResult();
}

/// The page was read: its [lines], none for a page with no text found.
final class PageTextRead extends PageTextResult {
  const PageTextRead(this.lines);

  final List<PageLine> lines;
}

/// The recognizer didn't run or didn't finish. [error] is for the log.
final class PageTextNotRead extends PageTextResult {
  const PageTextNotRead(this.error);

  final String error;

  @override
  String toString() => 'PageTextNotRead($error)';
}

/// Reads the text in a page's picture.
abstract interface class PageTextRecognizer {
  /// The lines of text in [picture]. Never throws.
  Future<PageTextResult> recognize(PagePicture picture);
}

/// [PageTextRecognizer] on ML Kit's bundled Latin model.
///
/// Each page opens a recognizer and closes it, so none is left holding the
/// model's memory. A page that takes longer than [timeLimit] isn't read.
final class MlKitPageTextRecognizer implements PageTextRecognizer {
  const MlKitPageTextRecognizer({this.timeLimit = const Duration(minutes: 1)});

  final Duration timeLimit;

  @override
  Future<PageTextResult> recognize(PagePicture picture) async {
    TextRecognizer? recognizer;
    try {
      recognizer = TextRecognizer();
      // The plugin's converter takes the bytes in this order (its
      // `createBitmapFromRawData`, 1.0.3), whatever its comments say.
      final text = await recognizer
          .processImage(
            InputImage.fromBitmap(
              bitmap: picture.bgra,
              width: picture.width,
              height: picture.height,
            ),
          )
          .timeout(timeLimit);
      return PageTextRead([
        for (final block in text.blocks)
          for (final line in block.lines)
            PageLine(
              text: line.text,
              corners: _corners(line.cornerPoints, line.boundingBox),
              confidence: line.confidence,
              words: [
                for (final word in line.elements)
                  PageWord(
                    text: word.text,
                    corners: _corners(word.cornerPoints, word.boundingBox),
                    confidence: word.confidence,
                  ),
              ],
            ),
      ]);
    } on Object catch (error) {
      return PageTextNotRead('$error');
    } finally {
      try {
        await recognizer?.close().timeout(timeLimit);
      } on Object {
        // Nothing to keep.
      }
    }
  }

  /// ML Kit's four corners, or its upright box's where it gives none.
  static List<Point<int>> _corners(List<Point<int>> corners, Rect box) =>
      corners.length == 4
      ? List.unmodifiable(corners)
      : List.unmodifiable([
          for (final corner in [
            box.topLeft,
            box.topRight,
            box.bottomRight,
            box.bottomLeft,
          ])
            Point(corner.dx.round(), corner.dy.round()),
        ]);
}

/// The text recognizer. Tests override it with `FakePageTextRecognizer`
/// (`test/support/page_text_fakes.dart`).
final pageTextRecognizerProvider = Provider<PageTextRecognizer>(
  (ref) => const MlKitPageTextRecognizer(),
);
