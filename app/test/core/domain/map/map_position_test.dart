// S04-30: the new-feature route's `accuracy` from a hand-made link (AC3),
// and the drawing's own warning for a rough fix (AC4).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';

void main() {
  group("S04-30 AC3: the new-feature route's accuracy", () {
    test('S04-30 AC3: a finite number of 0 or more is the accuracy', () {
      expect(readAccuracyMeters('8.0'), 8);
      expect(readAccuracyMeters('8'), 8);
      expect(readAccuracyMeters('48.77'), 48.77);
      expect(readAccuracyMeters('0'), 0);
      expect(readAccuracyMeters('0.0'), 0);
      // What the app's own link writes (`double.toString`).
      expect(readAccuracyMeters(12.5.toString()), 12.5);
    });

    for (final text in [
      'NaN',
      'Infinity',
      '-Infinity',
      '1e400', // Too large for a double: Infinity.
      '-1',
      '-0.5',
      'abc',
      '8 ft',
      '',
    ]) {
      test('S04-30 AC3: "$text" counts as no accuracy', () {
        expect(readAccuracyMeters(text), isNull);
      });
    }

    test('S04-30 AC3: no `accuracy` counts as no accuracy', () {
      expect(readAccuracyMeters(null), isNull);
    });

    // D04-9 (QA round 1; AC3 clarified on 2026-12-04): over 100 km counts
    // as no accuracy, so the feet never overflow.
    test('S04-30 AC3 D04-9: 100,000 m is kept and 100,000.001 m is not', () {
      expect(maxReadAccuracyMeters, 100000);
      expect(readAccuracyMeters('100000'), 100000);
      expect(readAccuracyMeters('1e5'), 100000);
      expect(readAccuracyMeters('100000.001'), isNull);
      expect(accuracyLabel(100000), 'Accurate to about 328,084 ft');
    });

    for (final text in ['1e6', '1e21', '1e300', '1e308']) {
      test('S04-30 AC3 D04-9: "$text", over 100 km, counts as no accuracy', () {
        expect(readAccuracyMeters(text), isNull);
      });
    }
  });

  group("S04-30 AC4: the drawing's warning beyond 100 ft", () {
    test("S04-30 AC4: 160 ft gives the drawing's own text", () {
      expect(
        drawingRoughPositionWarning(48.77),
        'Your position is only accurate to about 160 ft. Tap the map or use '
        '"Add point" to place this point exactly, or keep it.',
      );
    });

    test('S04-30 AC4: none at 100 ft (30.48 m) or better, as S03-9 AC2', () {
      expect(drawingRoughPositionWarning(5), isNull);
      expect(drawingRoughPositionWarning(30.48), isNull);
      expect(drawingRoughPositionWarning(30.49), contains('about 100 ft'));
    });

    test('S04-30 AC4: adding a feature keeps its own text (S03-9 AC2)', () {
      expect(
        roughPositionWarning(48.77),
        'Your position is only accurate to about 160 ft. Long-press the map '
        'to place the point exactly, or save it here anyway.',
      );
    });
  });
}
