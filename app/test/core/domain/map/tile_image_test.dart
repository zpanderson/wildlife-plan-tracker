// S04-23 AC2, AC3: which bytes are a tile the store keeps: a JPEG's or a
// PNG's first bytes (pure Dart, `core/domain/map/tile_math.dart`).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';

void main() {
  group('S04-23 AC2: isTileImage', () {
    test("S04-23 AC2: JPEG's FF D8 FF and PNG's 89 50 4E 47 are images", () {
      expect(isTileImage(const [0xFF, 0xD8, 0xFF]), isTrue);
      expect(isTileImage(const [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]), isTrue);
      expect(isTileImage(const [0x89, 0x50, 0x4E, 0x47]), isTrue);
      expect(
        isTileImage(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        isTrue,
      );
    });

    test('S04-23 AC2: anything else is not: a page, GIF, WebP, empty or '
        'cut short', () {
      expect(isTileImage('<html>Sign in to Wi-Fi</html>'.codeUnits), isFalse);
      expect(isTileImage('{"error":{"code":500}}'.codeUnits), isFalse);
      expect(isTileImage('GIF89a'.codeUnits), isFalse);
      expect(isTileImage('RIFF\x00\x00\x00\x00WEBP'.codeUnits), isFalse);
      expect(isTileImage(const []), isFalse);
      // A JPEG's or a PNG's start cut short.
      expect(isTileImage(const [0xFF, 0xD8]), isFalse);
      expect(isTileImage(const [0x89, 0x50, 0x4E]), isFalse);
      // One byte off.
      expect(isTileImage(const [0xFF, 0xD8, 0xFE, 0xE0]), isFalse);
      expect(isTileImage(const [0x89, 0x50, 0x4E, 0x46]), isFalse);
      // The right bytes, but not first.
      expect(isTileImage(const [0x00, 0xFF, 0xD8, 0xFF]), isFalse);
    });
  });

  test('S04-24 AC2: maxFailedInARow is 20', () {
    expect(maxFailedInARow, 20);
  });
}
