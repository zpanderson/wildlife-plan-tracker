// S05-26 AC1: where "Show property" moves the camera (O59): the view's
// boundary, else today's, else the placed point, else the address's
// point, else none. Made-up places, near the other map tests' rectangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/inner_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/show_property.dart';

AreaGeometry square(double south, double west, double size) => AreaGeometry([
  AreaPart([
    GeoPoint(south, west),
    GeoPoint(south, west + size),
    GeoPoint(south + size, west + size),
    GeoPoint(south + size, west),
  ]),
]);

/// Today's boundary, and a year's that was larger.
final today = square(30.0, -98.0, 0.01);
final earlier = square(30.0, -98.0, 0.02);

final placed = GeoPoint(30.02, -98.03);
final address = GeoPoint(30.04, -98.05);

String pointText(GeoPoint point) => toGeoJson(PointGeometry(point));

/// A boundary this version can't read (D16).
const unreadableShape = '{"type":"GeometryCollection","geometries":[]}';

/// A feeder at [at], with its shape.
MapFeatureInfo feeder(String id, GeoPoint at) => MapFeatureInfo(
  id: id,
  type: MapFeatureType.feeder,
  name: 'Feeder $id',
  geometry: PointGeometry(at),
);

void main() {
  group('S05-26 AC1: showPropertyTarget', () {
    test("S05-26 AC1: the view's boundary is fit to its bounds, whatever "
        'points the property has', () {
      expect(
        showPropertyTarget(
          viewBoundary: today,
          todaysBoundary: today,
          mapPoint: PropertyMapPoint.placed(placed),
        ),
        MapStartFit(boundsOf(today)),
      );
    });

    test("S05-26 AC1: a past year whose boundary differs from today's gets "
        "that year's", () {
      expect(
        showPropertyTarget(
          viewBoundary: earlier,
          todaysBoundary: today,
          mapPoint: const PropertyMapPoint.none(),
        ),
        MapStartFit(boundsOf(earlier)),
      );
    });

    test("S05-26 AC1: a past year with no boundary gets today's, fit the "
        'same way, before a placed or an address\'s point', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: today,
          mapPoint: PropertyMapPoint.placed(placed),
        ),
        MapStartFit(boundsOf(today)),
      );
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: today,
          mapPoint: PropertyMapPoint.fromAddress(address),
        ),
        MapStartFit(boundsOf(today)),
      );
    });

    test('S05-26 AC1: with no boundary, a placed point, centered at the zoom '
        'for a property', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: PropertyMapPoint.placed(placed),
        ),
        MapStartPropertyPoint(placed),
      );
    });

    test("S05-26 AC1: with no boundary and no placed point, the address's "
        'point, the same way', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: PropertyMapPoint.fromAddress(address),
        ),
        MapStartPropertyPoint(address),
      );
    });

    test("S05-26 AC1: a placed point and an address's: the placed one "
        "(propertyMapPoint's order)", () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: propertyMapPoint(
            boundary: null,
            mapPoint: pointText(placed),
            addressPoint: pointText(address),
          ),
        ),
        MapStartPropertyPoint(placed),
      );
    });

    test('S05-26 AC1: none of the three gives none', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: const PropertyMapPoint.none(),
        ),
        isNull,
      );
    });

    test('S05-26 AC1 (D16): a boundary this version can\'t read falls '
        'through to the placed point', () {
      final unreadable = readBoundary(unreadableShape);
      expect(unreadable.isUnreadable, isTrue);
      expect(
        showPropertyTarget(
          viewBoundary: unreadable.area,
          todaysBoundary: unreadable.area,
          mapPoint: propertyMapPoint(
            boundary: unreadableShape,
            mapPoint: pointText(placed),
            addressPoint: null,
          ),
        ),
        MapStartPropertyPoint(placed),
      );
    });

    test("S05-26 AC1 (D16): an unreadable view's boundary falls through to "
        "today's", () {
      expect(
        showPropertyTarget(
          viewBoundary: readBoundary(unreadableShape).area,
          todaysBoundary: today,
          mapPoint: const PropertyMapPoint.none(),
        ),
        MapStartFit(boundsOf(today)),
      );
    });

    test('S05-26 AC1: an unreadable placed point gives none, never the '
        "address's point", () {
      final reading = propertyMapPoint(
        boundary: null,
        mapPoint: unreadableShape,
        addressPoint: pointText(address),
      );
      expect(reading.reason, isNotNull);
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: reading,
        ),
        isNull,
      );
    });

    test('S05-26 AC1: an unreadable address\'s point gives none', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: propertyMapPoint(
            boundary: null,
            mapPoint: null,
            addressPoint: unreadableShape,
          ),
        ),
        isNull,
      );
    });

    test("S05-26 AC1: the boundary's inner point (propertyMapPoint from a "
        "boundary) comes with today's boundary, which is fit", () {
      final reading = propertyMapPoint(
        boundary: toGeoJson(today),
        mapPoint: pointText(placed),
        addressPoint: null,
      );
      expect(reading.source, MapPointSource.boundary);
      expect(
        showPropertyTarget(
          viewBoundary: today,
          todaysBoundary: today,
          mapPoint: reading,
        ),
        MapStartFit(boundsOf(today)),
      );
    });

    group(
      "S05-26 AC1: on today's map, the same target as mapStart's start",
      () {
        test('S05-26 AC1: a property whose start is its boundary', () {
          final features = [feeder('1', GeoPoint(30.005, -98.005))];
          final start = mapStart(
            boundary: today,
            features: features,
            visible: features,
            mapPoint: null,
          );
          expect(start, isA<MapStartFit>());
          expect(
            showPropertyTarget(
              viewBoundary: today,
              todaysBoundary: today,
              mapPoint: propertyMapPoint(
                boundary: toGeoJson(today),
                mapPoint: null,
                addressPoint: null,
              ),
            ),
            start,
          );
        });

        for (final (label, reading) in [
          ('placed', PropertyMapPoint.placed(placed)),
          ("address's", PropertyMapPoint.fromAddress(address)),
        ]) {
          test('S05-26 AC1: a property whose start is its $label point', () {
            final start = mapStart(
              boundary: null,
              features: const [],
              visible: const [],
              mapPoint: reading.point,
            );
            expect(start, isA<MapStartPropertyPoint>());
            expect(
              showPropertyTarget(
                viewBoundary: null,
                todaysBoundary: null,
                mapPoint: reading,
              ),
              start,
            );
          });
        }
      },
    );

    test('S05-26 AC1: features never count: features and a placed point but '
        "no boundary get the point, not the features' fit", () {
      final features = [
        feeder('1', GeoPoint(30.1, -98.1)),
        feeder('2', GeoPoint(30.2, -98.2)),
      ];
      // The start fits the features (S04-4 AC1)...
      expect(
        mapStart(
          boundary: null,
          features: features,
          visible: features,
          mapPoint: placed,
        ),
        isA<MapStartFit>(),
      );
      // ...but "Show property" shows the property.
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: PropertyMapPoint.placed(placed),
        ),
        MapStartPropertyPoint(placed),
      );
    });
  });

  group('QA S05-26 (round 16): showPropertyTarget', () {
    test('QA S05-26 AC1 (round 16, reading 4): a point from the boundary '
        "with no boundary passed gives none, never the property's other "
        'points', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: PropertyMapPoint.fromBoundary(GeoPoint(30.005, -98.005)),
        ),
        isNull,
      );
    });

    test('QA S05-26 AC1 (round 16, reading 3): a readable boundary whose '
        "points are all one point gets mapStart's own target for it, one "
        'point at the zoom for one point', () {
      // Four positions, the last closing the ring, so three are kept.
      final dot = AreaGeometry([
        AreaPart([for (var i = 0; i < 4; i++) GeoPoint(30.0, -98.0)]),
      ]);
      final target = showPropertyTarget(
        viewBoundary: dot,
        todaysBoundary: today,
        mapPoint: PropertyMapPoint.placed(placed),
      );
      expect(target, MapStartFeaturePoint(GeoPoint(30.0, -98.0)));
      expect(
        target,
        mapStart(
          boundary: dot,
          features: const [],
          visible: const [],
          mapPoint: null,
        ),
      );
    });

    test('QA S05-26 AC1 (round 16): a boundary in two parts is fit to both '
        "parts' bounds", () {
      final twoParts = AreaGeometry([
        ...square(30.0, -98.0, 0.01).parts,
        ...square(30.1, -98.2, 0.01).parts,
      ]);
      expect(
        showPropertyTarget(
          viewBoundary: twoParts,
          todaysBoundary: today,
          mapPoint: const PropertyMapPoint.none(),
        ),
        MapStartFit(
          GeoBounds(
            southWest: GeoPoint(30.0, -98.2),
            northEast: GeoPoint(30.11, -97.99),
          ),
        ),
      );
    });

    test('QA S05-26 AC1 (round 16): a placed point this version can read, '
        "with an address's point this version can't, gets the placed "
        'point', () {
      expect(
        showPropertyTarget(
          viewBoundary: null,
          todaysBoundary: null,
          mapPoint: propertyMapPoint(
            boundary: null,
            mapPoint: pointText(placed),
            addressPoint: unreadableShape,
          ),
        ),
        MapStartPropertyPoint(placed),
      );
    });
  });
}
