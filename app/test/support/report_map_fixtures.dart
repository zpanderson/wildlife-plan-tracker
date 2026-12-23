// An invented ranch for the report's map page (S13-3): a boundary about
// 1.8 miles across near 30, -98, with places of each shape. Not a real
// property.
//
// Imports only `lib/` and packages (T2).
import 'dart:math' show Random;

import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';

import 'report_fixtures.dart';

/// The point [east] and [north] of the ranch's south west corner, as
/// fractions of its width and height.
GeoPoint ranchPoint(double east, double north) =>
    GeoPoint(30 + north * 0.02, -98.03 + east * 0.03);

AreaGeometry ranchArea(List<(double, double)> corners) => AreaGeometry([
  AreaPart([for (final (east, north) in corners) ranchPoint(east, north)]),
]);

/// The ranch's boundary: the whole square, so fractions are its corners.
final ranchBoundary = ranchArea([(0, 0), (1, 0), (1, 1), (0, 1)]);

ReportFeature ranchPlace(
  String id,
  MapFeatureType type,
  Geometry geometry, {
  String? name,
  Activity? activity,
}) => ReportFeature(
  MapFeatureInfo(
    id: id,
    type: type,
    name: name ?? 'Place $id',
    geometry: geometry,
    activity: activity ?? type.suggestedActivity,
  ),
);

/// Five places. From the north, west to east: the box, the plot; the
/// route; the feeder; the gate.
final ranchPlaces = [
  ranchPlace(
    'gate',
    MapFeatureType.gate,
    PointGeometry(ranchPoint(0.6, 0.02)),
    name: 'Main gate',
  ),
  ranchPlace(
    'feeder',
    MapFeatureType.feeder,
    PointGeometry(ranchPoint(0.8, 0.3)),
    name: 'Feeder 4',
  ),
  ranchPlace(
    'route',
    MapFeatureType.spotlightRoute,
    LineGeometry([
      ranchPoint(0.1, 0.5),
      ranchPoint(0.3, 0.5),
      ranchPoint(0.5, 0.5),
    ]),
    name: 'Night route',
  ),
  ranchPlace(
    'plot',
    MapFeatureType.foodPlot,
    ranchArea([(0.6, 0.85), (0.7, 0.85), (0.7, 0.95), (0.6, 0.95)]),
    name: 'North plot',
  ),
  ranchPlace(
    'box',
    MapFeatureType.nestBox,
    PointGeometry(ranchPoint(0.2, 0.9)),
    name: 'Box 1',
  ),
];

/// The ranch's 2026, with an entry linked to each of [worked].
YearReport ranchReport({
  List<ReportFeature>? places,
  Iterable<String> worked = const ['box', 'route'],
  BoundaryReading? boundary,
  int year = 2026,
}) => reportOf(
  features: places ?? ranchPlaces,
  boundary: boundary ?? BoundaryReading.readable(ranchBoundary),
  year: year,
  entries: [
    workEntry(
      'e1',
      DateTime.utc(2026, 2, 3),
      activity: Activity.habitatControl,
      featureIds: worked,
    ),
  ],
);

/// An imagery layer as the bundled one is, with the tiles [onPhone].
MapImagery ranchImagery([Iterable<TileId> onPhone = const []]) => MapImagery(
  attribution: 'Test imagery credit',
  minZoom: 0,
  maxNativeZoom: 16,
  tileSize: 256,
  onPhone: onPhone,
);

/// A second invented ranch, with ten places of every shape, laid out over
/// the first's square: an irregular boundary, three boxes in a row, a plot,
/// brush, a feeder, a trough, a route, a gate and a camera.
final tenPlacesBoundary = ranchArea([
  (0, 0.05), (0.62, 0), (0.98, 0.12), (1, 0.8), (0.7, 1), (0.12, 0.93), //
]);

List<ReportFeature> tenPlaces() {
  PointGeometry at(double east, double north) =>
      PointGeometry(ranchPoint(east, north));
  return [
    ranchPlace('b1', MapFeatureType.nestBox, at(0.2, 0.8), name: 'Box 1'),
    ranchPlace('b2', MapFeatureType.nestBox, at(0.26, 0.76), name: 'Box 2'),
    ranchPlace('b3', MapFeatureType.nestBox, at(0.33, 0.71), name: 'Box 3'),
    ranchPlace(
      'fp',
      MapFeatureType.foodPlot,
      ranchArea([(0.55, 0.75), (0.7, 0.78), (0.72, 0.9), (0.58, 0.88)]),
      name: 'North plot',
    ),
    ranchPlace(
      'bt',
      MapFeatureType.brushTreatment,
      ranchArea([(0.1, 0.2), (0.35, 0.15), (0.4, 0.4), (0.15, 0.45)]),
      name: 'Creek brush',
    ),
    ranchPlace('fd', MapFeatureType.feeder, at(0.8, 0.5), name: 'Feeder 4'),
    ranchPlace(
      'ws',
      MapFeatureType.waterSource,
      at(0.6, 0.45),
      name: 'Windmill trough',
    ),
    ranchPlace(
      'sr',
      MapFeatureType.spotlightRoute,
      LineGeometry([
        ranchPoint(0.05, 0.55),
        ranchPoint(0.3, 0.6),
        ranchPoint(0.5, 0.55),
        ranchPoint(0.75, 0.3),
        ranchPoint(0.92, 0.28),
      ]),
      name: 'Spotlight route',
    ),
    ranchPlace('gt', MapFeatureType.gate, at(0.62, 0.02), name: 'Main gate'),
    ranchPlace(
      'cam',
      MapFeatureType.gameCamera,
      at(0.45, 0.3),
      name: 'Camera 1',
    ),
  ];
}

/// [tenPlaces] and thirty more at random, always the same: S13-3's crowded
/// picture, where several cover each other.
List<ReportFeature> fortyPlaces() {
  final random = Random(4);
  const types = [
    MapFeatureType.nestBox,
    MapFeatureType.nestBox,
    MapFeatureType.feeder,
    MapFeatureType.gameCamera,
    MapFeatureType.trap,
    MapFeatureType.waterSource,
    MapFeatureType.erosionStructure,
    MapFeatureType.blindOrStand,
    MapFeatureType.otherPoint,
  ];
  return [
    ...tenPlaces(),
    for (var i = 0; i < 30; i++)
      ranchPlace(
        'm$i',
        types[i % types.length],
        PointGeometry(
          ranchPoint(
            0.08 + random.nextDouble() * 0.84,
            0.12 + random.nextDouble() * 0.7,
          ),
        ),
        name: '${types[i % types.length].defaultName} ${i + 10}',
      ),
  ];
}

/// Two in three of [fortyPlaces], which are worked.
List<String> fortyWorked() => [
  for (final (i, place) in fortyPlaces().indexed)
    if (i % 3 != 1) place.info.id,
];
