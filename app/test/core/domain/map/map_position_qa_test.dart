// QA, S04-30 AC3 and AC4: more hand-made `accuracy` values for
// `readAccuracyMeters`, the app's own link read back, and the drawing's
// warning at its edges.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';

void main() {
  group('QA S04-30 AC3: readAccuracyMeters', () {
    for (final text in [
      '1e400', // Infinity once parsed.
      '-1e400', // -Infinity once parsed.
      '+Infinity',
      '-NaN',
      'nan',
      'infinity',
      ' ',
      '   ',
      '\t',
      '-0.0001',
      '-1e-300',
      '0x10',
      '8,5',
      '1_000',
    ]) {
      test('QA S04-30 AC3: "$text" counts as no accuracy', () {
        expect(readAccuracyMeters(text), isNull);
      });
    }

    test('QA S04-30 AC3: "-0" and "-0.0" are zero, a finite number of 0 or '
        'more, and show "0 ft" (never "-0")', () {
      for (final text in ['-0', '-0.0', '1e-400']) {
        final meters = readAccuracyMeters(text);
        expect(meters, 0, reason: text);
        expect(accuracyLabel(meters!), 'Accurate to about 0 ft');
        expect(roughPositionWarning(meters), isNull);
      }
    });

    test('QA S04-30 AC3: a number with spaces around it is still that number '
        "(Dart's parse trims them)", () {
      expect(readAccuracyMeters(' 8 '), 8);
      expect(readAccuracyMeters('\t8\n'), 8);
      expect(readAccuracyMeters('+8'), 8);
      expect(readAccuracyMeters('.5'), 0.5);
      expect(readAccuracyMeters('8.'), 8);
    });

    test("QA S04-30 AC3: the app's own link (AppRoutes.newMapFeature) is read "
        'back unchanged for every accuracy a fix can give, and none stays '
        'none', () {
      for (final meters in <double>[
        0,
        0.1,
        1,
        4.5,
        8,
        12.5,
        30.48,
        30.49,
        48.77,
        1234.5678,
        1e-7,
        1e21,
        99999.99,
      ]) {
        final query = Uri.parse(
          AppRoutes.newMapFeature('p1', geometry: '{}', accuracyMeters: meters),
        ).queryParameters;
        expect(query['accuracy'], meters.toString());
        expect(
          readAccuracyMeters(query['accuracy']),
          meters,
          reason: '$meters',
        );
      }
      final none = Uri.parse(AppRoutes.newMapFeature('p1', geometry: '{}'))
          .queryParameters;
      expect(none.containsKey('accuracy'), isFalse);
      expect(readAccuracyMeters(none['accuracy']), isNull);
    });

    test('QA S04-30 AC3: a fix whose own accuracy is NaN (a platform quirk) '
        'travels as "NaN" and is read back as none', () {
      final query = Uri.parse(
        AppRoutes.newMapFeature(
          'p1',
          geometry: '{}',
          accuracyMeters: double.nan,
        ),
      ).queryParameters;
      expect(readAccuracyMeters(query['accuracy']), isNull);
    });

    test('QA S04-30 AC3 D04-9: a finite accuracy too large to turn into feet '
        '(1e308) can be shown without an error', () {
      final meters = readAccuracyMeters('1e308');
      expect(() => accuracyLabel(meters ?? 0), returnsNormally);
      expect(() => roughPositionWarning(meters ?? 0), returnsNormally);
    }, skip: 'D04-9');

    test('QA S04-30 AC3: today, a finite accuracy of 1e308 passes '
        'readAccuracyMeters and throws when shown in feet (D04-9; delete '
        'with the fix)', () {
      expect(readAccuracyMeters('1e308'), 1e308);
      expect(() => accuracyLabel(1e308), throwsUnsupportedError);
      expect(() => roughPositionWarning(1e308), throwsUnsupportedError);
      expect(() => drawingRoughPositionWarning(1e308), throwsUnsupportedError);
    });
  });

  group("QA S04-30 AC4: the drawing's warning", () {
    test("QA S04-30 AC4: the drawing's text never speaks of saving, and "
        "rounds feet as S03-9 AC2's does", () {
      for (final meters in [30.49, 48.77, 100.0, 1000.0]) {
        final drawing = drawingRoughPositionWarning(meters)!;
        final adding = roughPositionWarning(meters)!;
        expect(drawing, isNot(contains('save')));
        expect(drawing, isNot(contains('Long-press')));
        // Same opening sentence (the same feet) as adding a feature.
        expect(drawing.split('. ').first, adding.split('. ').first);
      }
    });

    test('QA S04-30 AC4: no warning at 0 m, and none for a negative value '
        '(never passed in)', () {
      expect(drawingRoughPositionWarning(0), isNull);
      expect(drawingRoughPositionWarning(-5), isNull);
    });
  });
}
