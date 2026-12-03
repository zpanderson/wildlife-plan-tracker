import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

MapFeatureInfo feature(
  String id,
  MapFeatureType type, {
  Activity? activity,
  Geometry? geometry,
  bool noShape = false,
}) => MapFeatureInfo(
  id: id,
  type: type,
  name: id,
  activity: activity,
  geometry: noShape
      ? null
      : geometry ??
            switch (type.kind) {
              GeometryKind.point => PointGeometry(p(30.005, -97.995)),
              GeometryKind.line => LineGeometry([
                p(30.001, -97.999),
                p(30.009, -97.991),
              ]),
              GeometryKind.area => AreaGeometry.ring(
                box(30.002, 30.004, -97.998, -97.996),
              ),
            },
  unreadableReason: noShape ? 'Unknown geometry type "Circle"' : null,
);

final pasture = feature(
  'pasture',
  MapFeatureType.pasture,
  activity: Activity.habitatControl,
  geometry: AreaGeometry.ring(box(30.00, 30.02, -98.00, -97.98)),
);
final foodPlot = feature(
  'foodPlot',
  MapFeatureType.foodPlot,
  activity: Activity.supplementalFood,
  geometry: AreaGeometry.ring(box(30.005, 30.006, -97.995, -97.994)),
);
final burnUnit = feature(
  'burnUnit',
  MapFeatureType.burnUnit,
  activity: Activity.habitatControl,
  geometry: AreaGeometry.ring(box(30.00, 30.01, -98.00, -97.99)),
);
final fence = feature('fence', MapFeatureType.fence);
final route = feature(
  'route',
  MapFeatureType.spotlightRoute,
  activity: Activity.census,
);
final feeder = feature(
  'feeder',
  MapFeatureType.feeder,
  activity: Activity.supplementalFood,
);
final gate = feature('gate', MapFeatureType.gate);
final unreadable = feature(
  'unreadable',
  MapFeatureType.otherArea,
  activity: Activity.habitatControl,
  noShape: true,
);

final boundary = AreaGeometry.ring(box(29.99, 30.03, -98.01, -97.97));

MapScene scene(
  List<MapFeatureInfo> features, {
  AreaGeometry? boundary,
  MapFilter? filter,
  String? selection,
  Map<String, Set<int>> years = const {},
}) => buildMapScene(
  features,
  boundary,
  filter ?? MapFilter.none(),
  selection,
  entryYearsByFeature: years,
  choices: SymbolChoices.none,
);

void main() {
  group('S03-8 AC4: buildMapScene', () {
    test('S03-8 AC4: an area is a polygon with a 3 dp outline in its '
        "activity's colour and a 30% fill of it", () {
      final area = scene([foodPlot]).areas.single;
      expect(area.featureId, 'foodPlot');
      expect(area.parts, (foodPlot.geometry! as AreaGeometry).parts);
      expect(area.strokeColor, 0xFFFFEA00);
      expect(area.strokeWidth, 3);
      expect(area.fillColor, 0x4DFFEA00);
      expect(area.fillColor >>> 24, (0.3 * 255).round());
      expect(area.dashed, isFalse);
      expect(area.selected, isFalse);
    });

    test("S03-8 AC4: a line is 4 dp wide, in its activity's colour", () {
      final line = scene([route]).lines.single;
      expect(line.featureId, 'route');
      expect(line.points, (route.geometry! as LineGeometry).points);
      expect(line.color, 0xFF00E5FF);
      expect(line.width, 4);
    });

    test('S03-8 AC4: a point names its type, never an icon, on a disc of '
        "its activity's colour, with a black icon", () {
      final point = scene([feeder]).points.single;
      expect(point.featureId, 'feeder');
      expect(point.point, p(30.005, -97.995));
      expect(point.type, MapFeatureType.feeder);
      expect(point.color, 0xFFFFEA00);
      expect(point.iconColor, 0xFF000000);
    });

    test('S03-8 AC4: a feature with no activity uses the grey (O10)', () {
      final result = scene([gate, fence]);
      expect(result.points.single.color, noActivityColor);
      expect(result.lines.single.color, noActivityColor);
      final area = scene([
        feature('area', MapFeatureType.otherArea),
      ]).areas.single;
      expect(area.strokeColor, 0xFF9E9E9E);
      expect(area.fillColor, 0x4D9E9E9E);
    });

    test('S03-8 AC4: areas are ordered largest first, so a small area '
        'inside a large one is on top', () {
      // Given smallest first, in the order the database returns them.
      final result = scene([foodPlot, pasture, burnUnit]);
      expect(result.areas.map((a) => a.featureId), [
        'pasture',
        'burnUnit',
        'foodPlot',
      ]);
    });

    test('S03-8 AC4: areas of equal size keep their order', () {
      final a = feature(
        'a',
        MapFeatureType.otherArea,
        geometry: AreaGeometry.ring(box(30.0, 30.01, -98.0, -97.99)),
      );
      final b = feature(
        'b',
        MapFeatureType.otherArea,
        geometry: AreaGeometry.ring(box(30.0, 30.01, -98.0, -97.99)),
      );
      expect(scene([a, b]).areas.map((x) => x.featureId), ['a', 'b']);
      expect(scene([b, a]).areas.map((x) => x.featureId), ['b', 'a']);
    });

    test('S03-8 AC4: an area whose edges cross is still ordered and drawn', () {
      final bowTie = feature(
        'bowTie',
        MapFeatureType.otherArea,
        geometry: AreaGeometry.ring([
          p(30.0, -98.0),
          p(30.01, -97.99),
          p(30.0, -97.99),
          p(30.01, -98.0),
        ]),
      );
      final result = scene([bowTie, pasture]);
      expect(result.areas.map((a) => a.featureId), ['pasture', 'bowTie']);
    });

    test('S03-8 AC4: the boundary is a white dashed outline with no fill, '
        'under everything else', () {
      final result = scene([pasture, feeder], boundary: boundary);
      final drawn = result.boundary.single;
      expect(drawn.featureId, isNull);
      expect(drawn.parts, boundary.parts);
      expect(drawn.strokeColor, 0xFFFFFFFF);
      expect(drawn.dashed, isTrue);
      expect(drawn.fillColor, 0);
      // It is its own bottom layer, never among the features.
      expect(result.areas.map((a) => a.featureId), ['pasture']);
      expect(result.featureIds, isNot(contains(null)));
      expect(scene([]).boundary, isEmpty);
    });

    test('S03-8 AC4: features the filter hides are not in the scene '
        '(S03-6 AC11)', () {
      final all = [pasture, foodPlot, route, feeder, gate, fence];
      final byActivity = scene(
        all,
        filter: MapFilter(hiddenActivities: [Activity.supplementalFood]),
      );
      expect(byActivity.featureIds, unorderedEquals([
        'pasture',
        'route',
        'gate',
        'fence',
      ]));
      final byNoActivity = scene(all, filter: MapFilter(hideNoActivity: true));
      expect(byNoActivity.featureIds, isNot(contains('gate')));
      expect(byNoActivity.featureIds, isNot(contains('fence')));
      final byType = scene(
        all,
        filter: MapFilter(hiddenTypes: [MapFeatureType.feeder]),
      );
      expect(byType.points.map((x) => x.featureId), ['gate']);
      final byYear = scene(
        all,
        filter: MapFilter(year: 2026),
        years: {
          'feeder': {2026},
          'pasture': {2025},
        },
      );
      expect(byYear.featureIds, ['feeder']);
    });

    test('S03-8 AC4: a feature with no shape is not in the scene '
        '(S03-6 AC2)', () {
      final result = scene([unreadable, feeder]);
      expect(result.featureIds, ['feeder']);
      expect(result.areas, isEmpty);
    });

    test('S03-8 AC4: the selected feature comes last, with a wider '
        'outline', () {
      final area = scene([pasture, foodPlot], selection: 'pasture');
      expect(area.areas.map((a) => a.featureId), ['foodPlot', 'pasture']);
      expect(area.areas.last.selected, isTrue);
      expect(area.areas.last.strokeWidth, greaterThan(3));
      expect(area.areas.first.strokeWidth, 3);

      final secondRoute = feature(
        'route2',
        MapFeatureType.road,
        geometry: LineGeometry([p(30.0, -98.0), p(30.01, -98.0)]),
      );
      final lines = scene([route, secondRoute, fence], selection: 'route');
      expect(lines.lines.map((l) => l.featureId), ['route2', 'fence', 'route']);
      expect(lines.lines.last.width, greaterThan(4));
      expect(lines.lines.first.width, 4);

      final points = scene([feeder, gate], selection: 'feeder');
      expect(points.points.map((x) => x.featureId), ['gate', 'feeder']);
      expect(points.points.last.selected, isTrue);
      expect(
        points.points.last.outlineWidth,
        greaterThan(points.points.first.outlineWidth),
      );
    });

    test('S03-8 AC4: a selection the filter hides is not drawn', () {
      final result = scene(
        [feeder, gate],
        selection: 'feeder',
        filter: MapFilter(hiddenTypes: [MapFeatureType.feeder]),
      );
      expect(result.featureIds, ['gate']);
    });
  });
}
