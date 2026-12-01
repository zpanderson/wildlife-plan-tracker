import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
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

/// The distance between two points in metres, by S03-6's length rule.
double metresBetween(GeoPoint a, GeoPoint b) =>
    a == b ? 0 : lengthMetres(LineGeometry([a, b]));

Matcher within1m(GeoPoint expected) => predicate<GeoPoint?>(
  (actual) => actual != null && metresBetween(actual, expected) <= 1,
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
          accuracyMetres: 8,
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
      // An L: 0.01° east then 0.01° north. East-west metres are shorter at
      // 30°N, so the half-way point is on the north leg.
      final corner = p(30.00, -97.99);
      final line = LineGeometry([p(30.00, -98.00), corner, p(30.01, -97.99)]);
      final half = featureLocation(line)!;
      final eastLeg = metresBetween(p(30.00, -98.00), corner);
      expect(half.longitude, -97.99);
      expect(
        eastLeg + metresBetween(corner, half),
        closeTo(lengthMetres(line) / 2, 1),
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

  group('S03-14 AC11: partSquareMetres', () {
    test(
      'S03-14 AC11: a part\'s size matches areaAcres for one valid part',
      () {
        final acres = areaAcres(rectangle)!;
        expect(
          partSquareMetres(rectangle.parts.single) / squareMetresPerAcre,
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
      expect(partSquareMetres(bowTie), greaterThanOrEqualTo(0));
    });
  });
}
