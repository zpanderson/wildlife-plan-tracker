// S04-4 AC1: where a map starts (mapStart), and AC3's and AC4's pure parts:
// the camera move for each start, the scene's property marker and the
// legend's "Property location".
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_legend.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

final boundary = AreaGeometry.ring(box(30.0, 30.01, -98.0, -97.99));

final feeder = MapFeatureInfo(
  id: 'feeder',
  type: MapFeatureType.feeder,
  name: 'Feeder 1',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(p(30.005, -97.995)),
);

final plot = MapFeatureInfo(
  id: 'plot',
  type: MapFeatureType.foodPlot,
  name: 'Plot',
  activity: Activity.supplementalFood,
  geometry: AreaGeometry.ring(box(30.02, 30.03, -98.02, -98.01)),
);

/// A feature whose shape this version can't read (D16).
const unreadable = MapFeatureInfo(
  id: 'circle',
  type: MapFeatureType.foodPlot,
  name: 'Round plot',
  geometry: null,
  unreadableReason: 'Unknown geometry type "Circle"',
);

final mapPoint = p(30.7509, -98.6754);

void main() {
  group('S04-4 AC1: mapStart, first that applies', () {
    test('S04-4 AC1: a readable boundary: fit its bounds, whatever the '
        'features and the map point', () {
      for (final visible in [
        <MapFeatureInfo>[],
        [feeder],
        [feeder, plot],
      ]) {
        expect(
          mapStart(
            boundary: boundary,
            features: [feeder, plot],
            visible: visible,
            mapPoint: mapPoint,
          ),
          MapStartFit(boundsOf(boundary)),
        );
      }
    });

    test("S04-4 AC1: a boundary this version can't read falls through "
        '(it reads as no area)', () {
      for (final text in [
        '{"type":"Curve","coordinates":[]}',
        toGeoJson(PointGeometry(p(30, -98))),
      ]) {
        final reading = readBoundary(text);
        expect(reading.area, isNull);
        expect(
          mapStart(
            boundary: reading.area,
            features: const [],
            visible: const [],
            mapPoint: mapPoint,
          ),
          MapStartPropertyPoint(mapPoint),
          reason: text,
        );
        expect(
          mapStart(
            boundary: reading.area,
            features: [plot],
            visible: [plot],
            mapPoint: mapPoint,
          ),
          MapStartFit(boundsOf(plot.geometry!)),
          reason: text,
        );
      }
    });

    test('S04-4 AC1: visible features with a shape: fit them; one point is '
        'centered at zoom 17', () {
      expect(
        mapStart(
          boundary: null,
          features: [feeder, plot],
          visible: [feeder, plot],
          mapPoint: mapPoint,
        ),
        MapStartFit(
          GeoBounds.around([
            ...feeder.geometry!.allPoints,
            ...plot.geometry!.allPoints,
          ]),
        ),
      );
      final one = mapStart(
        boundary: null,
        features: [feeder, plot],
        visible: [feeder],
        mapPoint: mapPoint,
      );
      expect(one, MapStartFeaturePoint(p(30.005, -97.995)));
      expect(startMove(one), CentreOn(p(30.005, -97.995), pointZoom));
      expect(pointZoom, 17);
    });

    test('S04-4 AC1: with every feature hidden by the filters, every '
        'feature with a shape (carried-over item 16)', () {
      expect(
        mapStart(
          boundary: null,
          features: [feeder, plot, unreadable],
          visible: const [],
          mapPoint: mapPoint,
        ),
        MapStartFit(
          GeoBounds.around([
            ...feeder.geometry!.allPoints,
            ...plot.geometry!.allPoints,
          ]),
        ),
      );
      expect(
        mapStart(
          boundary: null,
          features: [feeder, unreadable],
          visible: const [],
          mapPoint: null,
        ),
        MapStartFeaturePoint(p(30.005, -97.995)),
      );
      // Only the visible ones count when some are shown.
      expect(
        mapStart(
          boundary: null,
          features: [feeder, plot],
          visible: [plot],
          mapPoint: null,
        ),
        MapStartFit(boundsOf(plot.geometry!)),
      );
    });

    test("S04-4 AC1: the property's map point (placed or the address's): "
        'center on it at zoom 15, propertyZoom', () {
      for (final features in [
        <MapFeatureInfo>[],
        [unreadable],
      ]) {
        final start = mapStart(
          boundary: null,
          features: features,
          visible: features,
          mapPoint: mapPoint,
        );
        expect(start, MapStartPropertyPoint(mapPoint));
        expect(startMove(start), CentreOn(mapPoint, propertyZoom));
      }
      expect(propertyZoom, 15);
    });

    test('S04-4 AC1: nothing: Texas', () {
      for (final features in [
        <MapFeatureInfo>[],
        [unreadable],
      ]) {
        final start = mapStart(
          boundary: null,
          features: features,
          visible: const [],
          mapPoint: null,
        );
        expect(start, const MapStartTexas());
        expect(startMove(start), CentreOn(texasCentre, texasZoom));
      }
    });

    test('S04-4 AC1: a fitted start moves with FitToBounds', () {
      expect(
        startMove(MapStartFit(boundsOf(boundary))),
        FitToBounds(boundsOf(boundary)),
      );
    });
  });

  group('S04-4 AC3: the scene\'s property marker', () {
    test('S04-4 AC3: buildMapScene carries the property markers, whatever '
        'the filter hides', () {
      final marker = SceneProperty(
        propertyId: 'p1',
        name: 'Home Ranch',
        point: mapPoint,
        approximate: true,
      );
      final scene = buildMapScene(
        [feeder],
        null,
        MapFilter(hiddenTypes: [MapFeatureType.feeder]),
        null,
        properties: [marker],
        choices: SymbolChoices.none,
      );
      expect(scene.properties, [marker]);
      expect(scene.points, isEmpty);
      expect(
        buildMapScene(
          [feeder],
          null,
          MapFilter.none(),
          null,
          choices: SymbolChoices.none,
        ).properties,
        isEmpty,
      );
      // Kept through the scene's copies.
      expect(scene.withMyLocation(mapPoint).properties, [marker]);
    });
  });

  group('S04-4 AC4: the legend', () {
    test('S04-4 AC4: "Property location" is listed while the marker shows', () {
      final legend = MapLegend.of(
        const [],
        hasBoundary: false,
        hasPropertyLocation: true,
      );
      expect(legend.propertyLocation, isTrue);
      expect(legend.isEmpty, isFalse);
      final none = MapLegend.of(const [], hasBoundary: false);
      expect(none.propertyLocation, isFalse);
      expect(none.isEmpty, isTrue);
      expect(legend, isNot(none));
    });
  });
}
