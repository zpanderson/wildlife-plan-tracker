import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';

void main() {
  group('S03-14 AC10: displayCopySize', () {
    const table = [
      (4032, 3024, 1, 2048, 1536),
      (4032, 3024, 6, 1536, 2048),
      (3024, 4032, 1, 1536, 2048),
      (4000, 1800, 1, 2048, 922),
      (8160, 6120, 8, 1536, 2048),
      (2048, 1536, 1, 2048, 1536),
      (1080, 1920, 3, 1080, 1920),
      (1080, 1920, 5, 1920, 1080),
      (10000, 1, 1, 2048, 1),
    ];
    for (final (w, h, o, cw, ch) in table) {
      test('S03-14 AC10: $w × $h, orientation $o gives $cw × $ch', () {
        expect(displayCopySize(w, h, o), PixelSize(cw, ch));
      });
    }

    test('S03-14 AC10: the copy is upright for every orientation', () {
      for (var o = 1; o <= 8; o++) {
        final size = displayCopySize(4032, 3024, o);
        expect(
          size,
          o >= 5 ? PixelSize(1536, 2048) : PixelSize(2048, 1536),
          reason: '$o',
        );
      }
    });

    test('S03-14 AC10: never enlarged, and a square keeps its shape', () {
      expect(displayCopySize(640, 480, 1), PixelSize(640, 480));
      expect(displayCopySize(1, 1, 1), PixelSize(1, 1));
      expect(displayCopySize(5000, 5000, 6), PixelSize(2048, 2048));
      expect(displayCopySize(2049, 2049, 1), PixelSize(2048, 2048));
    });

    test('S03-14 AC10: an orientation outside 1 to 8 counts as 1', () {
      expect(displayCopySize(4032, 3024, 0), PixelSize(2048, 1536));
      expect(displayCopySize(4032, 3024, 9), PixelSize(2048, 1536));
    });

    test('S03-14 AC10: a width or height under 1 throws an ArgumentError', () {
      expect(() => displayCopySize(0, 10, 1), throwsArgumentError);
      expect(() => displayCopySize(10, 0, 1), throwsArgumentError);
      expect(() => displayCopySize(-5, 10, 1), throwsArgumentError);
    });

    test('S03-14 AC10: the long edge (2,048) and the JPEG quality (85) are named constants', () {
      expect(displayCopyLongEdge, 2048);
      expect(displayCopyJpegQuality, 85);
    });
  });
}
