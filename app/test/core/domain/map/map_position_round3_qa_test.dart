// QA round 3, S04-30 AC3 (D04-9 retest): the limit of 100,000 m on a
// hand-made `accuracy` (AC3 clarified on 2026-12-04), its edges, the app's
// own link over the limit, and what the feet show at the limit. The last
// group pinned the behavior of accuracies that don't come from a link
// (observation 14); S04-37 changed it (see the group's note).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';

void main() {
  group('QA S04-30 AC3 D04-9 (round 3): over 100 km counts as no accuracy', () {
    test('QA S04-30 AC3 D04-9: the limit is a named constant of 100,000 m '
        'beside readAccuracyMeters, and its own text is kept', () {
      expect(maxReadAccuracyMeters, 100000.0);
      expect(
        readAccuracyMeters(maxReadAccuracyMeters.toString()),
        maxReadAccuracyMeters,
      );
    });

    for (final text in [
      '1e308',
      '1e300',
      '1e21',
      '1e+21',
      '100000.001',
      // The next double above 100,000 (2^-36 more): just over the limit.
      '100000.00000000002',
      '100001',
      '1e5000', // Infinity once parsed: still none.
      '1.7976931348623157e308', // The largest finite double.
      '5.5e307',
    ]) {
      test('QA S04-30 AC3 D04-9: "$text" counts as no accuracy, and the form '
          'shows nothing for it', () {
        expect(readAccuracyMeters(text), isNull);
      });
    }

    for (final (text, meters) in [
      ('100000', 100000.0),
      ('100000.0', 100000.0),
      ('1e5', 100000.0),
      ('1.0E5', 100000.0),
      ('+100000', 100000.0),
      (' 100000 ', 100000.0),
      // Rounds to exactly 100,000 when parsed, so it is kept.
      ('100000.000000000001', 100000.0),
      ('99999.999', 99999.999),
    ]) {
      test('QA S04-30 AC3 D04-9: "$text" is kept as $meters m', () {
        expect(readAccuracyMeters(text), meters);
      });
    }

    test('QA S04-30 AC3 D04-9: at the limit the feet show as a 6-digit '
        'number in the accuracy line and in both warnings', () {
      final meters = readAccuracyMeters('100000')!;
      expect(accuracyFeet(meters), '328,084');
      expect(accuracyLabel(meters), 'Accurate to about 328,084 ft');
      expect(
        roughPositionWarning(meters),
        startsWith('Your position is only accurate to about 328,084 ft. '),
      );
      expect(
        drawingRoughPositionWarning(meters),
        startsWith('Your position is only accurate to about 328,084 ft. '),
      );
    });

    test('QA S04-30 AC3 D04-9: whatever readAccuracyMeters keeps shows in '
        'feet without an error and with no more than 6 digits', () {
      for (final text in [
        '0',
        '1e-300',
        '8',
        '30.49',
        '12345.678',
        '99999.999',
        '100000',
        '100000.001',
        '1e300',
        '1e308',
        '1.7976931348623157e308',
      ]) {
        final meters = readAccuracyMeters(text);
        if (meters == null) continue;
        expect(() => accuracyLabel(meters), returnsNormally, reason: text);
        expect(
          accuracyFeet(meters).replaceAll(',', '').length,
          lessThanOrEqualTo(6),
          reason: text,
        );
      }
    });

    test("QA S04-30 AC3 D04-9: the app's own link with an accuracy over the "
        'limit still travels, and is read back as none', () {
      for (final meters in <double>[
        100000.001,
        1e6,
        1e21,
        1e300,
        1e308,
        double.maxFinite,
      ]) {
        final query = Uri.parse(
          AppRoutes.newMapFeature('p1', geometry: '{}', accuracyMeters: meters),
        ).queryParameters;
        expect(query['accuracy'], meters.toString(), reason: '$meters');
        expect(
          readAccuracyMeters(query['accuracy']),
          isNull,
          reason: '$meters',
        );
      }
    });
  });

  // Observation 14 (round 3): only the route reads a hand-made accuracy
  // through readAccuracyMeters. A phone's fix (the location service refuses
  // only a non-finite or negative one) and a stored row (its check is only
  // "0 or more") are shown in feet unbounded. Android reports accuracy as a
  // 32-bit float, so no phone fix gets near the overflow.
  //
  // Changed on 2026-12-04 for S04-37 AC5 (v0.4.0 observation 14): these two
  // tests pinned the behavior S04-37 replaces (the float's feet shown as a
  // clamped 19-digit number, and 1e308 throwing). Now every accuracy over
  // maxReadAccuracyMeters shows as none, as AC2 to AC4 ask: no accuracy
  // line, no warning, no "accurate to about", and nothing throws. They
  // were named "QA S04-30 obs 14: today the feet of Android's largest
  // possible accuracy (a float, about 3.4e38 m) show without an error" and
  // "QA S04-30 obs 14: today an accuracy over about 5.5e307 m that doesn't
  // come through the route still throws when shown in feet (the drawing,
  // Move and a restored entry)".
  group(
    'QA S04-30 observation 14 (round 3): accuracies not read from a link',
    () {
      test("QA S04-30 obs 14 (S04-37 AC4): Android's largest possible "
          'accuracy (a float, about 3.4e38 m) shows as no accuracy, without '
          'an error', () {
        const floatMax = 3.4028234663852886e38;
        expect(() => accuracyLabel(floatMax), returnsNormally);
        expect(() => drawingRoughPositionWarning(floatMax), returnsNormally);
        expect(() => moveRoughPositionWarning(floatMax), returnsNormally);
        // S04-37 AC4: over the limit, shown as no accuracy.
        expect(accuracyLabel(floatMax), isNull);
        expect(drawingRoughPositionWarning(floatMax), isNull);
        expect(moveRoughPositionWarning(floatMax), isNull);
      });

      test('QA S04-30 obs 14 (S04-37 AC2 to AC4): an accuracy over about '
          "5.5e307 m that doesn't come through the route shows as none, "
          'without an error (the drawing, Move, a restored entry and a '
          'restored photo)', () {
        // S04-37 AC4: no warning and nothing throws.
        expect(drawingRoughPositionWarning(1e308), isNull);
        expect(moveRoughPositionWarning(1e308), isNull);
        // S04-37 AC2: the restored entry's line leaves the accuracy out.
        expect(
          loggedSiteLine(
            LoggedSiteStatus.tooRough,
            position: GeoPoint(30.75, -98.67),
            accuracyMeters: 1e308,
          ),
          "Logged at 30.75000, -98.67000. That's too rough to show it was on "
          'site.',
        );
        // S04-37 AC3: a restored photo's line reads "From the phone's GPS".
        expect(
          photoLocation(
            PhotoPosition(
              GeoPoint(30.75, -98.67),
              PhotoValueSource.device,
              accuracyMeters: 1e308,
            ),
          ).source,
          "From the phone's GPS",
        );
      });
    },
  );
}
