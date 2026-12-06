import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// S03-6 AC5's rectangle.
final rectangle = AreaGeometry.ring(box(30, 30.01, -98, -97.99));

/// S03-6 AC14's two-part boundary.
final twoParts = AreaGeometry([
  AreaPart(box(30, 30.01, -98, -97.99)),
  AreaPart(box(30, 30.01, -97.98, -97.97)),
]);

void main() {
  group('S03-6 AC15: loggedSiteStatus', () {
    test('S03-6 AC15: no position is notRecorded', () {
      expect(
        loggedSiteStatus(null, null, rectangle),
        LoggedSiteStatus.notRecorded,
      );
      expect(loggedSiteStatus(null, 5, null), LoggedSiteStatus.notRecorded);
    });

    test('S03-6 AC15: a position with no boundary is noBoundary', () {
      expect(
        loggedSiteStatus(p(30.005, -97.995), 10, null),
        LoggedSiteStatus.noBoundary,
      );
    });

    test('S03-6 AC15: inside at 10 m and 30.48 m is onSite, and at 30.49 m tooRough', () {
      final inside = p(30.005, -97.995);
      expect(loggedSiteStatus(inside, 10, rectangle), LoggedSiteStatus.onSite);
      expect(
        loggedSiteStatus(inside, 30.48, rectangle),
        LoggedSiteStatus.onSite,
      );
      expect(
        loggedSiteStatus(inside, 30.49, rectangle),
        LoggedSiteStatus.tooRough,
      );
      expect(onSiteAccuracyMeters, 30.48);
    });

    test('S03-6 AC15: inside with no accuracy is tooRough', () {
      expect(
        loggedSiteStatus(p(30.005, -97.995), null, rectangle),
        LoggedSiteStatus.tooRough,
      );
      expect(
        loggedSiteStatus(p(30.005, -97.995), double.nan, rectangle),
        LoggedSiteStatus.tooRough,
      );
    });

    test('S03-6 AC15: outside is outside, whatever its accuracy', () {
      final outside = p(30.02, -97.995);
      expect(loggedSiteStatus(outside, 5, rectangle), LoggedSiteStatus.outside);
      expect(
        loggedSiteStatus(outside, 500, rectangle),
        LoggedSiteStatus.outside,
      );
      expect(
        loggedSiteStatus(outside, null, rectangle),
        LoggedSiteStatus.outside,
      );
    });

    test('S03-6 AC15: on the boundary\'s edge counts as inside (Q75)', () {
      expect(
        loggedSiteStatus(p(30.00, -97.995), 10, rectangle),
        LoggedSiteStatus.onSite,
      );
    });

    test('S03-6 AC15: in the second part of a two-part boundary is onSite at 10 m (O11)', () {
      expect(
        loggedSiteStatus(p(30.005, -97.975), 10, twoParts),
        LoggedSiteStatus.onSite,
      );
      expect(
        loggedSiteStatus(p(30.005, -97.995), 10, twoParts),
        LoggedSiteStatus.onSite,
      );
      expect(
        loggedSiteStatus(p(30.005, -97.985), 10, twoParts),
        LoggedSiteStatus.outside,
      );
    });

    test('S03-6 AC15: in a hole is outside', () {
      final withHole = AreaGeometry([
        AreaPart(
          box(30, 30.01, -98, -97.99),
          holes: [box(30.004, 30.006, -97.996, -97.994)],
        ),
      ]);
      expect(
        loggedSiteStatus(p(30.005, -97.995), 10, withHole),
        LoggedSiteStatus.outside,
      );
      expect(
        loggedSiteStatus(p(30.002, -97.995), 10, withHole),
        LoggedSiteStatus.onSite,
      );
    });
  });

  group('S04-29 AC2: a stored boundary this version can\'t read (Q131)', () {
    final at = p(30.75102, -98.67541);

    test('S04-29 AC2: with no readable boundary and one stored, the status '
        'is unreadableBoundary, whatever the accuracy', () {
      for (final accuracy in [8.0, 198.12, null]) {
        expect(
          loggedSiteStatus(at, accuracy, null, boundaryUnreadable: true),
          LoggedSiteStatus.unreadableBoundary,
          reason: '$accuracy',
        );
      }
    });

    test('S04-29 AC2: the line is "Logged at 30.75102, -98.67541" alone: no '
        'accuracy, no status and no "Draw the property boundary"', () {
      for (final accuracy in [8.0, 198.12, null]) {
        expect(
          loggedSiteLine(
            LoggedSiteStatus.unreadableBoundary,
            position: at,
            accuracyMeters: accuracy,
          ),
          'Logged at 30.75102, -98.67541',
        );
      }
    });

    test('S04-29 AC2: with no boundary, or with a readable one, the status '
        'is as before; with no position, notRecorded', () {
      expect(loggedSiteStatus(at, 8, null), LoggedSiteStatus.noBoundary);
      expect(
        loggedSiteStatus(at, 8, null, boundaryUnreadable: false),
        LoggedSiteStatus.noBoundary,
      );
      final around = AreaGeometry.ring(box(30.75, 30.76, -98.68, -98.67));
      expect(
        loggedSiteStatus(at, 8, around, boundaryUnreadable: true),
        LoggedSiteStatus.onSite,
      );
      expect(
        loggedSiteStatus(at, 8, rectangle, boundaryUnreadable: true),
        LoggedSiteStatus.outside,
      );
      expect(
        loggedSiteStatus(null, 8, null, boundaryUnreadable: true),
        LoggedSiteStatus.notRecorded,
      );
      expect(
        loggedSiteLine(LoggedSiteStatus.unreadableBoundary),
        loggedNotRecordedLine,
      );
    });
  });

  group('S05-8 AC3: "Logged on site" uses the boundary on the entry\'s '
      'start date', () {
    // The ranch had both tracts until it sold the east one on Jun 1, 2025.
    final rows = [
      Placement(
        id: 'b-both',
        shapeText: toGeoJson(twoParts),
        geometry: twoParts,
        createdAt: DateTime.utc(2020),
      ),
      Placement(
        id: 'b-sold',
        effectiveFrom: DateTime.utc(2025, 6, 1),
        shapeText: toGeoJson(rectangle),
        geometry: rectangle,
        createdAt: DateTime.utc(2025, 6, 1),
      ),
    ];
    // Logged in the east tract, accurate to 8 m.
    final east = p(30.005, -97.975);

    LoggedSiteStatus status(DateTime? date) {
      final boundary = loggedSiteBoundary(
        propertyId: 'ranch',
        today: BoundaryReading.readable(rectangle),
        rows: rows,
        date: date,
      );
      return loggedSiteStatus(
        east,
        8,
        boundary.area,
        boundaryUnreadable: boundary.isUnreadable,
      );
    }

    test('S05-8 AC3: an entry logged in the pasture before it was sold is '
        'still on site; one logged there after the sale is outside', () {
      expect(status(DateTime.utc(2024, 3, 14)), LoggedSiteStatus.onSite);
      expect(status(DateTime.utc(2025, 5, 31)), LoggedSiteStatus.onSite);
      expect(status(DateTime.utc(2025, 6, 1)), LoggedSiteStatus.outside);
      expect(status(DateTime.utc(2026, 3, 14)), LoggedSiteStatus.outside);
    });

    test("S05-8 AC3: with no date, today's boundary; with no rows, the "
        'stored boundary from the beginning; before any boundary, none', () {
      expect(status(null), LoggedSiteStatus.outside);
      expect(
        loggedSiteBoundary(
          propertyId: 'ranch',
          today: BoundaryReading.readable(twoParts),
          rows: const [],
          date: DateTime.utc(2019),
        ).area,
        twoParts,
      );
      final later = [
        Placement(
          id: 'b-later',
          effectiveFrom: DateTime.utc(2025),
          shapeText: toGeoJson(rectangle),
          geometry: rectangle,
          createdAt: DateTime.utc(2025),
        ),
      ];
      final before = loggedSiteBoundary(
        propertyId: 'ranch',
        today: BoundaryReading.readable(rectangle),
        rows: later,
        date: DateTime.utc(2024, 7, 1),
      );
      expect(before.area, isNull);
      expect(before.isUnreadable, isFalse);
      expect(
        loggedSiteStatus(p(30.005, -97.995), 8, before.area),
        LoggedSiteStatus.noBoundary,
      );
    });

    test('S05-8 AC3: a boundary this version can\'t read on that date gives '
        'no status, as today\'s does (S04-29 AC2)', () {
      final unreadable = [
        const Placement(
          id: 'b-circle',
          shapeText: '{"type":"Circle"}',
          unreadableReason: 'A Circle',
        ),
      ];
      final boundary = loggedSiteBoundary(
        propertyId: 'ranch',
        today: const BoundaryReading.unreadable('A Circle'),
        rows: unreadable,
        date: DateTime.utc(2024),
      );
      expect(boundary.isUnreadable, isTrue);
      expect(
        loggedSiteStatus(
          east,
          8,
          boundary.area,
          boundaryUnreadable: boundary.isUnreadable,
        ),
        LoggedSiteStatus.unreadableBoundary,
      );
    });
  });
}
