// S03-11 and S03-12 on the real surface, with a fake tile source (no
// network): taps that add points while drawing, the shape being drawn as its
// own layer, the boundary's outline taking taps, and handles.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/surface/flutter_map_surface.dart';

import '../../support/fake_map_surface.dart';

final centre = GeoPoint(30.0, -98.0);

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// About 116 px each side of the centre at zoom 15.
final boundary = AreaGeometry.ring(box(29.995, 30.005, -98.005, -97.995));

/// A small food plot at the centre.
final plot = MapFeatureInfo(
  id: 'plot',
  type: MapFeatureType.foodPlot,
  name: 'Plot',
  activity: Activity.supplementalFood,
  geometry: AreaGeometry.ring(box(29.999, 30.001, -98.001, -97.999)),
);

class Calls {
  final taps = <GeoPoint>[];
  final featureTaps = <String>[];
  var boundaryTaps = 0;
  final vertexDrags = <(String, int, GeoPoint)>[];
}

/// The real surface with the callbacks a screen passes in each mode.
class Harness {
  Harness({
    required this.scene,
    this.featureTaps = true,
    this.boundaryTaps = true,
    this.vertexDrags = false,
  });

  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final calls = Calls();
  final layer = diskBaseLayers().defaultLayer;
  MapScene scene;
  bool featureTaps;
  bool boundaryTaps;
  bool vertexDrags;

  /// Whether double-tap zoom is on (off while drawing).
  bool doubleTap = false;

  Widget build() => ProviderScope(
    overrides: [tileSourceProvider.overrideWithValue(tiles)],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            height: 600,
            child: MapSurface(
              layer: layer,
              scene: scene,
              controller: controller,
              doubleTapZoom: doubleTap,
              onTap: calls.taps.add,
              onFeatureTap: featureTaps ? calls.featureTaps.add : null,
              onBoundaryTap: boundaryTaps ? () => calls.boundaryTaps++ : null,
              onVertexDrag: vertexDrags
                  ? (id, i, point) => calls.vertexDrags.add((id, i, point))
                  : null,
              onVertexDragEnd: vertexDrags ? (_, _) {} : null,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester) async {
    controller.move(CentreOn(centre, 15));
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }

  Future<void> rebuild(WidgetTester tester, MapScene next) async {
    scene = next;
    await tester.pumpWidget(build());
    await tester.pump();
  }
}

Offset mapCentre(WidgetTester tester) =>
    tester.getCenter(find.byType(FlutterMap));

/// The boundary's west edge is about 116.5 px west of the centre.
const westEdge = Offset(-116.5, 0);

Future<void> tapAt(WidgetTester tester, Offset offset) async {
  await tester.tapAt(mapCentre(tester) + offset);
  await tester.pumpAndSettle(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('S03-11 AC1: while drawing (no feature taps), a tap on an area '
      'is a tap on the map, with its coordinates', (tester) async {
    final harness = Harness(
      scene: buildMapScene(
        [plot],
        null,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      ),
      featureTaps: false,
      boundaryTaps: false,
    );
    await harness.pump(tester);
    await tapAt(tester, Offset.zero);
    expect(harness.calls.featureTaps, isEmpty);
    expect(harness.calls.taps, hasLength(1));
    expect(harness.calls.taps.single.latitude, closeTo(30.0, 1e-4));
    expect(harness.calls.taps.single.longitude, closeTo(-98.0, 1e-4));
  });

  testWidgets('S03-11 AC1: while drawing, a tap on a line or a point is a tap '
      'on the map too', (tester) async {
    final features = [
      MapFeatureInfo(
        id: 'fence',
        type: MapFeatureType.fence,
        name: 'Fence',
        geometry: LineGeometry([p(30.0, -98.01), p(30.0, -97.99)]),
      ),
      MapFeatureInfo(
        id: 'feeder',
        type: MapFeatureType.feeder,
        name: 'Feeder 1',
        activity: Activity.supplementalFood,
        geometry: PointGeometry(p(30.002, -98.0)),
      ),
    ];
    final harness = Harness(
      scene: buildMapScene(
        features,
        null,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      ),
      featureTaps: false,
      boundaryTaps: false,
    );
    await harness.pump(tester);
    await tapAt(tester, const Offset(-100, 0));
    // The feeder, 0.002° north: about 54 px up at zoom 15.
    await tapAt(tester, const Offset(0, -54));
    expect(harness.calls.featureTaps, isEmpty);
    expect(harness.calls.taps, hasLength(2));
  });

  testWidgets('S03-11 AC1: the shape being drawn is its own layer: a closed '
      'ring as a polygon, an open line as a polyline, nothing for 1 point', (
    tester,
  ) async {
    SceneSketch sketch(List<GeoPoint> points, {required bool closed}) =>
        SceneSketch(
          points: points,
          closed: closed,
          strokeColor: sketchStrokeColor,
          strokeWidth: 3,
          fillColor: closed ? sketchFillColor : 0,
        );
    final ring = box(29.999, 30.001, -98.001, -97.999);
    final harness = Harness(
      scene: MapScene.empty.withSketch(sketch(ring, closed: true), [
        for (final (i, point) in ring.indexed)
          SceneHandle(featureId: sketchId, index: i, point: point),
      ]),
    );
    await harness.pump(tester);
    final layer = find.byKey(const ValueKey('sketch-layer'));
    expect(tester.widget(layer), isA<PolygonLayer<String>>());
    final polygon = tester.widget<PolygonLayer<String>>(layer).polygons.single;
    expect(polygon.points, hasLength(4));
    expect(polygon.color, const Color(sketchFillColor));
    expect(find.byKey(const ValueKey('handle-sketch-3')), findsOneWidget);

    await harness.rebuild(
      tester,
      MapScene.empty.withSketch(
        sketch(ring.take(3).toList(), closed: false),
        [],
      ),
    );
    expect(tester.widget(layer), isA<PolylineLayer<String>>());

    await harness.rebuild(
      tester,
      MapScene.empty.withSketch(sketch([ring.first], closed: true), []),
    );
    expect(layer, findsNothing);
  });

  testWidgets('S03-12 AC6: a tap on the boundary\'s outline (within 24 dp) '
      'opens it; a tap inside, away from the outline, is the map\'s', (
    tester,
  ) async {
    final harness = Harness(
      scene: buildMapScene(
        const [],
        boundary,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      ),
    );
    await harness.pump(tester);
    await tapAt(tester, westEdge);
    expect(harness.calls.boundaryTaps, 1);
    await tapAt(tester, westEdge + const Offset(20, 0));
    expect(harness.calls.boundaryTaps, 2, reason: '20 px inside the outline');
    await tapAt(tester, westEdge + const Offset(-20, 0));
    expect(harness.calls.boundaryTaps, 3, reason: '20 px outside it');
    final taps = harness.calls.taps.length;
    await tapAt(tester, westEdge + const Offset(60, 0));
    expect(harness.calls.boundaryTaps, 3, reason: '60 px inside: the map');
    expect(harness.calls.taps.length, taps + 1);
  });

  testWidgets('S03-12 AC6: a feature over the boundary\'s outline takes the '
      'tap', (tester) async {
    final edgePlot = MapFeatureInfo(
      id: 'edge-plot',
      type: MapFeatureType.foodPlot,
      name: 'Edge plot',
      activity: Activity.supplementalFood,
      geometry: AreaGeometry.ring(box(29.999, 30.001, -98.006, -98.004)),
    );
    final harness = Harness(
      scene: buildMapScene(
        [edgePlot],
        boundary,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      ),
    );
    await harness.pump(tester);
    await tapAt(tester, westEdge);
    expect(harness.calls.featureTaps, ['edge-plot']);
    expect(harness.calls.boundaryTaps, 0);
  });

  testWidgets('S03-12 AC6: while a tool runs (no boundary taps), the outline '
      'takes no taps', (tester) async {
    final harness = Harness(
      scene: buildMapScene(
        const [],
        boundary,
        MapFilter.none(),
        null,
        choices: SymbolChoices.none,
      ),
      boundaryTaps: false,
      featureTaps: false,
    );
    await harness.pump(tester);
    await tapAt(tester, westEdge);
    expect(harness.calls.boundaryTaps, 0);
    expect(harness.calls.taps, hasLength(1));
  });

  testWidgets('S03-11 AC6 (map design 3.7): while only the shape being '
      'edited and its handles change, the layers under it are the same '
      'widgets, so they aren\'t projected again', (tester) async {
    final base = buildMapScene(
      [plot],
      boundary,
      MapFilter.none(),
      null,
      choices: SymbolChoices.none,
    );
    SceneSketch sketch(GeoPoint corner) => SceneSketch(
      points: [corner, p(30.002, -97.998), p(30.002, -98.002)],
      closed: true,
      strokeColor: sketchStrokeColor,
      strokeWidth: 3,
    );
    final harness = Harness(
      scene: base.withSketch(sketch(p(29.998, -98.0)), [
        SceneHandle(featureId: 'x', index: 0, point: p(29.998, -98.0)),
      ]),
      vertexDrags: true,
    );
    await harness.pump(tester);
    List<Widget> layers() => tester
        .widgetList(
          find.byWidgetPredicate(
            (w) =>
                (w is PolygonLayer || w is PolylineLayer || w is MarkerLayer) &&
                w.key != const ValueKey('sketch-layer'),
          ),
        )
        .toList();
    final before = layers();
    expect(before, isNotEmpty);
    await harness.rebuild(
      tester,
      base.withMyLocation(null).withSketch(sketch(p(29.997, -98.0)), [
        SceneHandle(featureId: 'x', index: 0, point: p(29.997, -98.0)),
      ]),
    );
    final after = layers();
    // The areas' and the boundary's layers are the very same widgets; only
    // the handles' marker layer is new.
    final polygonLayersBefore = before.whereType<PolygonLayer<String>>();
    final polygonLayersAfter = after.whereType<PolygonLayer<String>>();
    expect(polygonLayersAfter.length, polygonLayersBefore.length);
    for (final (i, layer) in polygonLayersAfter.indexed) {
      expect(identical(layer, polygonLayersBefore.elementAt(i)), isTrue);
    }
  });

  testWidgets('S03-11 AC1: a handle that isn\'t draggable (while drawing) '
      'lets the map pan under it', (tester) async {
    final harness = Harness(
      scene: MapScene(
        handles: [SceneHandle(featureId: sketchId, index: 0, point: centre)],
      ),
    );
    await harness.pump(tester);
    final before = harness.controller.centre!;
    await tester.dragFrom(mapCentre(tester), const Offset(-120, 0));
    await tester.pumpAndSettle();
    expect(harness.controller.centre!.longitude, greaterThan(before.longitude));
    expect(harness.calls.vertexDrags, isEmpty);
  });

  testWidgets('S03-11 AC6: a draggable handle reports its moves and the map '
      'stays put', (tester) async {
    final harness = Harness(
      scene: MapScene(
        handles: [SceneHandle(featureId: 'plot', index: 3, point: centre)],
      ),
      vertexDrags: true,
    );
    await harness.pump(tester);
    final before = harness.controller.centre!;
    final gesture = await tester.startGesture(mapCentre(tester));
    for (final dx in [20.0, 20.0, 20.0]) {
      await gesture.moveBy(Offset(dx, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(harness.calls.vertexDrags, isNotEmpty);
    expect(harness.calls.vertexDrags.last.$2, 3);
    expect(harness.controller.centre, before);
  });

  testWidgets('S03-11 AC1: taps still reach the map after double-tap zoom '
      'is switched off for drawing and on again, and the camera stays '
      '(flutter_map 8.3.2 went deaf to taps after the switch)', (tester) async {
    final harness = Harness(scene: MapScene.empty)..doubleTap = true;
    await harness.pump(tester);
    final surfaceState = tester.state(find.byType(FlutterMapSurface));
    Future<void> tapCentre() async {
      await tester.tapAt(mapCentre(tester));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
    }

    await tapCentre();
    expect(harness.calls.taps, hasLength(1));
    // The user pans first: the camera must survive the switch.
    await tester.dragFrom(mapCentre(tester), const Offset(-80, 40));
    await tester.pumpAndSettle();
    final centre = harness.controller.centre;
    final zoom = harness.controller.zoom;

    harness.doubleTap = false;
    await harness.rebuild(tester, MapScene.empty);
    await tester.pumpAndSettle();
    expect(
      tester
              .widget<FlutterMap>(find.byType(FlutterMap))
              .options
              .interactionOptions
              .flags &
          InteractiveFlag.doubleTapZoom,
      0,
    );
    expect(harness.controller.centre, centre);
    expect(harness.controller.zoom, zoom);
    expect(tester.state(find.byType(FlutterMapSurface)), same(surfaceState));
    await tapCentre();
    expect(harness.calls.taps, hasLength(2), reason: 'drawing hears taps');
    // A second tap at once is a second point, not a zoom.
    await tester.tapAt(mapCentre(tester) + const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(mapCentre(tester) + const Offset(30, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(harness.calls.taps, hasLength(4));
    expect(harness.controller.zoom, zoom);

    harness.doubleTap = true;
    await harness.rebuild(tester, MapScene.empty);
    await tester.pumpAndSettle();
    expect(harness.controller.centre, centre);
    await tapCentre();
    expect(harness.calls.taps, hasLength(5));
    // The controller still moves the camera.
    harness.controller.zoomIn();
    await tester.pumpAndSettle();
    expect(harness.controller.zoom, zoom! + 1);
  });

  test('S03-12 AC6: the band along the boundary is 48 dp wide (NFR-5)', () {
    expect(boundaryHitWidth, 48);
  });
}
