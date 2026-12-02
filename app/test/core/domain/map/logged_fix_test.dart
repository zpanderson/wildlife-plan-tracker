// S03-19: where an entry was logged (domain): which fixes count, when an
// entry form may show Android's prompt, and section 1's lines.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';

void main() {
  group('S03-19 AC2 (observation 102): which fixes count', () {
    test('S03-19 AC2: a fix in range with a finite accuracy of 0 or more is '
        'kept as the phone reported it, never rounded', () {
      final fix = LoggedFix.tryCreate(30.7510241234, -98.6754139876, 7.9)!;
      expect(fix.latitude, 30.7510241234);
      expect(fix.longitude, -98.6754139876);
      expect(fix.accuracyMetres, 7.9);
      expect(fix.point, GeoPoint(30.751024, -98.675414));
      expect(LoggedFix.tryCreate(90, -180, 0), isNotNull);
      expect(LoggedFix.tryCreate(-90, 180, 0), isNotNull);
    });

    test('S03-19 AC2: no accuracy, or one that is NaN, infinite or below 0, '
        'counts as no position; an accuracy is never made up', () {
      for (final accuracy in [
        null,
        double.nan,
        double.infinity,
        double.negativeInfinity,
        -0.1,
      ]) {
        expect(
          LoggedFix.tryCreate(30.75, -98.67, accuracy),
          isNull,
          reason: '$accuracy',
        );
      }
    });

    test('S03-19 AC2: a latitude or longitude out of range, NaN or infinite '
        'counts as no position', () {
      for (final (latitude, longitude) in <(double?, double?)>[
        (90.000001, 0),
        (-90.1, 0),
        (0, 180.000001),
        (0, -181),
        (double.nan, 0),
        (0, double.infinity),
        (null, 0),
        (0, null),
      ]) {
        expect(
          LoggedFix.tryCreate(latitude, longitude, 8),
          isNull,
          reason: '$latitude, $longitude',
        );
      }
    });
  });

  group('S03-19 AC3: when an entry form may show the prompt', () {
    test('S03-19 AC3: only when no entry form and nothing else has asked', () {
      expect(
        entryMayAskForLocation(askedForEntries: false, askedElsewhere: false),
        isTrue,
      );
      expect(
        entryMayAskForLocation(askedForEntries: true, askedElsewhere: false),
        isFalse,
      );
      expect(
        entryMayAskForLocation(askedForEntries: false, askedElsewhere: true),
        isFalse,
      );
      expect(
        entryMayAskForLocation(askedForEntries: true, askedElsewhere: true),
        isFalse,
      );
    });

    test('S03-19 AC2: Save waits at most 5 more seconds', () {
      expect(savePositionWait, const Duration(seconds: 5));
      expect(findingPositionLabel, 'Finding your position…');
    });
  });

  group("S03-19 AC6: section 1's lines", () {
    final at = GeoPoint(30.751024, -98.675413);

    test('S03-19 AC6: each status reads as section 1 says', () {
      expect(
        loggedSiteLine(
          LoggedSiteStatus.onSite,
          position: at,
          accuracyMetres: 8,
        ),
        'Logged at 30.75102, -98.67541, accurate to about 26 ft',
      );
      expect(
        loggedSiteLine(
          LoggedSiteStatus.tooRough,
          position: at,
          accuracyMetres: 198.12,
        ),
        'Logged at 30.75102, -98.67541, accurate to about 650 ft. '
        "That's too rough to show it was on site.",
      );
      expect(
        loggedSiteLine(
          LoggedSiteStatus.outside,
          position: at,
          accuracyMetres: 8,
        ),
        'Logged outside the property boundary, at 30.75102, -98.67541',
      );
      expect(
        loggedSiteLine(
          LoggedSiteStatus.noBoundary,
          position: at,
          accuracyMetres: 8,
        ),
        'Logged at 30.75102, -98.67541. Draw the property boundary on the '
        'map to show whether entries were logged on site.',
      );
      expect(
        loggedSiteLine(LoggedSiteStatus.notRecorded),
        "Where it was logged wasn't recorded",
      );
      expect(loggedOnSiteChip, 'Logged on site');
    });

    test('S03-19 AC6: with no position the line is "not recorded" whatever '
        'the status; with no accuracy, the accuracy is left out', () {
      for (final status in LoggedSiteStatus.values) {
        expect(loggedSiteLine(status), loggedNotRecordedLine);
      }
      expect(
        loggedSiteLine(LoggedSiteStatus.tooRough, position: at),
        "Logged at 30.75102, -98.67541. That's too rough to show it was on "
        'site.',
      );
    });

    test('S03-19 AC6: the accuracy uses the number format in whole feet', () {
      expect(
        loggedSiteLine(
          LoggedSiteStatus.tooRough,
          position: at,
          accuracyMetres: 1000,
        ),
        contains('accurate to about 3,281 ft.'),
      );
    });
  });
}
