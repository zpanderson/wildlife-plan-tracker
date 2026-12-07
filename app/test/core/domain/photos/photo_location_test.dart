import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// AC11's rectangle.
final rectangle = AreaGeometry([AreaPart(box(30.00, 30.01, -98.00, -97.99))]);

/// S03-6 AC14's U-shaped area.
final uShape = AreaGeometry([
  AreaPart([
    p(30.000, -98.000),
    p(30.000, -97.990),
    p(30.010, -97.990),
    p(30.010, -97.993),
    p(30.003, -97.993),
    p(30.003, -97.997),
    p(30.010, -97.997),
    p(30.010, -98.000),
  ]),
]);

/// The distance between two points in meters, by S03-6's length rule.
double metersBetween(GeoPoint a, GeoPoint b) =>
    a == b ? 0 : lengthMeters(LineGeometry([a, b]));

Matcher within1m(GeoPoint expected) => predicate<GeoPoint?>(
  (actual) => actual != null && metersBetween(actual, expected) <= 1,
  'within 1 m of $expected',
);

PhotoLocationFeature feature(String name, Geometry? geometry) =>
    (name: name, geometry: geometry);

final feeder4 = feature('Feeder 4', PointGeometry(p(30.751024, -98.675413)));

LoggedPosition logged(LoggedSiteStatus status) =>
    (position: p(30.2, -98.2), status: status);

void main() {
  group('S03-14 AC11: photoLocation', () {
    test('S03-14 AC11: a photo with its own EXIF location gives it, "From the photo"', () {
      final location = photoLocation(
        PhotoPosition(p(30.751024, -98.675413), PhotoValueSource.exif),
        feature: feeder4,
        loggedPosition: logged(LoggedSiteStatus.onSite),
      );
      expect(location.kind, PhotoLocationKind.photo);
      expect(location.point, p(30.751024, -98.675413));
      expect(location.source, 'From the photo');
      expect(location.label, '30.75102, -98.67541 · From the photo');
    });

    test('S03-14 AC11: a fix gives "From the phone\'s GPS, accurate to about 26 ft"', () {
      final location = photoLocation(
        PhotoPosition(
          p(30.751024, -98.675413),
          PhotoValueSource.device,
          accuracyMeters: 8,
        ),
      );
      expect(location.source, "From the phone's GPS, accurate to about 26 ft");
      expect(
        location.label,
        "30.75102, -98.67541 · From the phone's GPS, accurate to about 26 ft",
      );
    });

    test('S03-14 AC11: otherwise a point feature gives its position, "From Feeder 4, since the photo has no location"', () {
      final location = photoLocation(
        null,
        feature: feeder4,
        loggedPosition: logged(LoggedSiteStatus.onSite),
      );
      expect(location.kind, PhotoLocationKind.feature);
      expect(location.point, p(30.751024, -98.675413));
      expect(
        location.label,
        '30.75102, -98.67541 · From Feeder 4, since the photo has no location',
      );
    });

    test('S03-14 AC11: a deleted feature still gives its location', () {
      // The caller passes the feature whether or not it is deleted.
      expect(
        photoLocation(null, feature: feeder4).kind,
        PhotoLocationKind.feature,
      );
    });

    test('S03-14 AC11: the line from (30.00, -98.00) to (30.00, -97.99) gives (30.00, -97.995)', () {
      final line = LineGeometry([p(30.00, -98.00), p(30.00, -97.99)]);
      expect(featureLocation(line), within1m(p(30.00, -97.995)));
      expect(
        photoLocation(null, feature: feature('Fence', line)).point,
        within1m(p(30.00, -97.995)),
      );
    });

    test('S03-14 AC11: a line\'s point is halfway along its length, not between its ends', () {
      // An L: 0.01° east then 0.01° north. East-west meters are shorter at
      // 30°N, so the half-way point is on the north leg.
      final corner = p(30.00, -97.99);
      final line = LineGeometry([p(30.00, -98.00), corner, p(30.01, -97.99)]);
      final half = featureLocation(line)!;
      final eastLeg = metersBetween(p(30.00, -98.00), corner);
      expect(half.longitude, -97.99);
      expect(
        eastLeg + metersBetween(corner, half),
        closeTo(lengthMeters(line) / 2, 1),
      );
    });

    test('S03-14 AC11: a line with repeated points still gives its middle', () {
      final line = LineGeometry([
        p(30.00, -98.00),
        p(30.00, -98.00),
        p(30.00, -97.99),
      ]);
      expect(featureLocation(line), within1m(p(30.00, -97.995)));
      final dot = LineGeometry([p(30.00, -98.00), p(30.00, -98.00)]);
      expect(featureLocation(dot), p(30.00, -98.00));
    });

    test('S03-14 AC11: the rectangle gives its centroid (30.005, -97.995)', () {
      expect(featureLocation(rectangle), within1m(p(30.005, -97.995)));
    });

    test('S03-14 AC11: the rectangle with a second, smaller part also gives (30.005, -97.995)', () {
      final twoParts = AreaGeometry([
        AreaPart(box(30.000, 30.002, -97.980, -97.978)),
        rectangle.parts.single,
      ]);
      expect(featureLocation(twoParts), within1m(p(30.005, -97.995)));
      final smallFirst = AreaGeometry([
        rectangle.parts.single,
        twoParts.parts.first,
      ]);
      expect(featureLocation(smallFirst), within1m(p(30.005, -97.995)));
    });

    test('S03-14 AC11: the U-shaped area gives its first point, since its centroid is outside', () {
      expect(featureLocation(uShape), p(30.000, -98.000));
    });

    test('S03-14 AC11: a feature whose shape can\'t be read gives none, and the next rule applies', () {
      final unreadable = feature('Feeder 9', null);
      expect(
        photoLocation(
          null,
          feature: unreadable,
          loggedPosition: logged(LoggedSiteStatus.onSite),
        ).kind,
        PhotoLocationKind.loggedOnSite,
      );
      expect(
        photoLocation(null, feature: unreadable),
        same(PhotoLocation.none),
      );
    });

    test('S03-14 AC11: an entry logged on site gives its logged position', () {
      final location = photoLocation(
        null,
        loggedPosition: logged(LoggedSiteStatus.onSite),
      );
      expect(location.point, p(30.2, -98.2));
      expect(
        location.label,
        '30.20000, -98.20000 · From where the entry was logged on site, since the photo has no location',
      );
    });

    test('S03-14 AC11: any other logged status doesn\'t count (Q67)', () {
      for (final status in LoggedSiteStatus.values.where(
        (s) => s != LoggedSiteStatus.onSite,
      )) {
        expect(
          photoLocation(null, loggedPosition: logged(status)).point,
          isNull,
          reason: '$status',
        );
      }
    });

    test('S03-14 AC11: with none of these, "No location"', () {
      final location = photoLocation(null);
      expect(location.point, isNull);
      expect(location.kind, PhotoLocationKind.none);
      expect(location.label, 'No location');
    });

    test('S03-14 AC11: an entry linked to exactly one feature passes it; several pass none (O9)', () {
      final feeder1 = feature('Feeder 1', PointGeometry(p(30.1, -98.1)));
      final feeder2 = feature('Feeder 2', PointGeometry(p(30.3, -98.3)));
      expect(entryPhotoFeature([feeder1]), feeder1);
      expect(entryPhotoFeature([]), isNull);
      expect(entryPhotoFeature([feeder1, feeder2]), isNull);
    });

    test('S03-14 AC11: an entry photo linked to Feeder 1 and Feeder 2 gets the logged position on site, else "No location"', () {
      final linked = [
        feature('Feeder 1', PointGeometry(p(30.1, -98.1))),
        feature('Feeder 2', PointGeometry(p(30.3, -98.3))),
      ];
      expect(
        photoLocation(
          null,
          feature: entryPhotoFeature(linked),
          loggedPosition: logged(LoggedSiteStatus.onSite),
        ).kind,
        PhotoLocationKind.loggedOnSite,
      );
      expect(
        photoLocation(
          null,
          feature: entryPhotoFeature(linked),
          loggedPosition: logged(LoggedSiteStatus.tooRough),
        ).label,
        'No location',
      );
    });
  });

  group('S03-14 AC11: partSquareMeters', () {
    test(
      'S03-14 AC11: a part\'s size matches areaAcres for one valid part',
      () {
        final acres = areaAcres(rectangle)!;
        expect(
          partSquareMeters(rectangle.parts.single) / squareMetersPerAcre,
          closeTo(acres, 1e-9),
        );
      },
    );

    test('S03-14 AC11: a crossing part still has a size', () {
      final bowTie = AreaPart([
        p(30.00, -98.00),
        p(30.01, -97.99),
        p(30.00, -97.99),
        p(30.01, -98.00),
      ]);
      expect(areaAcres(AreaGeometry([bowTie])), isNull);
      expect(partSquareMeters(bowTie), greaterThanOrEqualTo(0));
    });
  });

  group('S05-7 AC4: a photo without a position reads its feature on its '
      'date', () {
    final before = PointGeometry(p(30.751, -98.675));
    final after = PointGeometry(p(30.761, -98.665));

    /// Feeder 4: at [before] from the beginning, moved to [after] on Jun
    /// 14, 2024, taken down on Mar 1, 2026.
    final feeder = PhotoFeature(
      'Feeder 4',
      PlaceHistory([
        Placement(id: 'a', geometry: before),
        Placement(
          id: 'b',
          effectiveFrom: DateTime.utc(2024, 6, 14),
          geometry: after,
        ),
        Placement(id: 'c', effectiveFrom: DateTime.utc(2026, 3, 1)),
      ]),
    );
    PhotoPlace entryOn(DateTime? date) =>
        entryPhotoPlace(linked: [feeder], entryDate: date);
    const fromFeeder = 'From Feeder 4, since the photo has no location';

    test("S05-7 AC4: the date is when it was taken, else the entry's start "
        'date, else the day it was added', () {
      final taken = DateTime(2024, 1, 2, 23, 30);
      final entry = DateTime.utc(2024, 7, 1);
      final added = DateTime(2025, 2, 3, 0, 15);
      expect(
        photoDate(takenOn: taken, entryDate: entry, addedOn: added),
        DateTime.utc(2024, 1, 2),
      );
      expect(
        photoDate(entryDate: entry, addedOn: added),
        DateTime.utc(2024, 7, 1),
      );
      expect(photoDate(addedOn: added), DateTime.utc(2025, 2, 3));
      expect(photoDate(), isNull);
    });

    test('S05-7 AC4: taken before the move, the old place; from its day, the '
        "new one, whatever the entry's date", () {
      final place = entryOn(DateTime.utc(2025, 1, 1));
      final old = photoLocationIn(
        null,
        place,
        takenOn: DateTime(2024, 6, 13, 23, 59),
      );
      expect(old.point, before.point);
      expect(old.source, fromFeeder);
      expect(
        photoLocationIn(null, place, takenOn: DateTime(2024, 6, 14)).point,
        after.point,
      );
    });

    test("S05-7 AC4: with no time taken, the entry's start date, before the "
        'day it was added', () {
      expect(
        photoLocationIn(null, entryOn(DateTime.utc(2023, 7, 1))).point,
        before.point,
      );
      expect(
        photoLocationIn(
          null,
          entryOn(DateTime.utc(2024, 7, 1)),
          addedOn: DateTime(2023, 1, 1),
        ).point,
        after.point,
      );
    });

    test("S05-7 AC4: with neither (a feature's photo), the day it was "
        'added', () {
      final PhotoPlace place = (feature: feeder, logged: null, entryDate: null);
      expect(
        photoLocationIn(null, place, addedOn: DateTime(2023, 5, 5)).point,
        before.point,
      );
      expect(
        photoLocationIn(null, place, addedOn: DateTime(2025, 5, 5)).point,
        after.point,
      );
    });

    test("S05-7 AC4: on a date the feature wasn't there, no place from it: "
        'the position logged on site, else "No location"', () {
      final gone = entryPhotoPlace(
        linked: [feeder],
        entryDate: DateTime.utc(2026, 4, 1),
        loggedAt: p(30.5, -98.5),
        loggedAccuracyMeters: 8,
        boundary: AreaGeometry([AreaPart(box(30, 31, -99, -98))]),
      );
      expect(photoLocationIn(null, gone).kind, PhotoLocationKind.loggedOnSite);
      expect(
        photoLocationIn(null, entryOn(DateTime.utc(2026, 4, 1))).label,
        'No location',
      );
      // Put in later: not there before its first date.
      final later = PhotoFeature(
        'Feeder 5',
        PlaceHistory([
          Placement(
            id: 'd',
            effectiveFrom: DateTime.utc(2025, 5, 1),
            geometry: after,
          ),
        ]),
      );
      final place = entryPhotoPlace(linked: [later]);
      expect(
        photoLocationIn(null, place, takenOn: DateTime(2025, 4, 30)).label,
        'No location',
      );
      expect(
        photoLocationIn(null, place, takenOn: DateTime(2025, 5, 1)).kind,
        PhotoLocationKind.feature,
      );
    });

    test('S05-7 AC4: a photo with its own position keeps it on any date', () {
      final own = PhotoPosition(p(30.1, -98.1), PhotoValueSource.exif);
      for (final date in [DateTime(2023), DateTime(2026, 4, 1)]) {
        expect(
          photoLocationIn(
            own,
            entryOn(DateTime.utc(2026, 4, 1)),
            takenOn: date,
          ).label,
          '30.10000, -98.10000 · From the photo',
        );
      }
    });

    test("S05-7 AC4: with no date at all, the feature as today's map has "
        'it; PhotoFeature.always is one place from the beginning', () {
      expect(feeder.on(null).geometry, isNull);
      final always = PhotoFeature.always('Feeder 1', before);
      expect(always.on(null).geometry, before);
      expect(always.on(DateTime.utc(1990)).geometry, before);
      expect(PhotoFeature.always('Imported', null).on(null).geometry, isNull);
    });
  });

  group('QA S05-7 AC4 (round 7): the photo\'s own date first', () {
    final here = PointGeometry(p(30.751, -98.675));
    final ranch = AreaGeometry([AreaPart(box(30, 31, -99, -98))]);

    /// Feeder 6: put in on May 1, 2025, taken down on Mar 1, 2026.
    final feeder = PhotoFeature(
      'Feeder 6',
      PlaceHistory([
        Placement(
          id: 'a',
          effectiveFrom: DateTime.utc(2025, 5, 1),
          geometry: here,
        ),
        Placement(id: 'b', effectiveFrom: DateTime.utc(2026, 3, 1)),
      ]),
    );

    test('QA S05-7 AC4 (round 7): a photo taken on a day its feature wasn\'t '
        'there gets no place from it, though the entry\'s date had it: the '
        'position logged on site, else "No location"', () {
      final logged = entryPhotoPlace(
        linked: [feeder],
        entryDate: DateTime.utc(2025, 7, 1),
        loggedAt: p(30.5, -98.5),
        loggedAccuracyMeters: 8,
        boundary: ranch,
      );
      expect(photoLocationIn(null, logged).kind, PhotoLocationKind.feature);
      for (final taken in [DateTime(2025, 4, 30, 23, 59), DateTime(2026, 3)]) {
        expect(
          photoLocationIn(null, logged, takenOn: taken).kind,
          PhotoLocationKind.loggedOnSite,
          reason: '$taken',
        );
      }
      // Logged outside the boundary: not on site, so no location.
      final outside = entryPhotoPlace(
        linked: [feeder],
        entryDate: DateTime.utc(2025, 7, 1),
        loggedAt: p(32.5, -96.5),
        loggedAccuracyMeters: 8,
        boundary: ranch,
      );
      expect(
        photoLocationIn(null, outside, takenOn: DateTime(2026, 3)).label,
        'No location',
      );
      // The day it was added doesn't stand in for a date taken.
      expect(
        photoLocationIn(
          null,
          outside,
          takenOn: DateTime(2026, 3),
          addedOn: DateTime(2025, 7, 1),
        ).label,
        'No location',
      );
    });

    test('QA S05-7 AC4 (round 7): with two features named, none is used on '
        'any date (O9)', () {
      final two = entryPhotoPlace(
        linked: [feeder, PhotoFeature.always('Gate', here)],
        entryDate: DateTime.utc(2025, 7, 1),
      );
      expect(two.feature, isNull);
      expect(
        photoLocationIn(null, two, takenOn: DateTime(2025, 7, 1)).label,
        'No location',
      );
    });
  });
}
