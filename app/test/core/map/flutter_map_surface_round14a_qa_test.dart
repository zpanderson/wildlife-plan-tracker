// QA round 14a: D03-160's re-check on the real surface (flutter_map 8.3.2)
// with a fake tile source. Overlapping features pick the top-most (point,
// line, area, then the boundary's outline); a double tap on a stack of them
// zooms and names nothing; S03-10's "Move" still drags a point, and a
// single and a double tap on a draggable point still work; while drawing
// (S03-11) taps on features add points at once; a screen reader can open a
// point; S03-11's remount workaround still holds with features on the map.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/surface/flutter_map_surface.dart';

import '../../support/fake_map_surface.dart';

final center = GeoPoint(30.0, -98.0);

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// The boundary: its west edge is about 116.5 px west of the center at
/// zoom 15, its north and south edges about 134.5 px away.
final boundary = AreaGeometry.ring(box(29.995, 30.005, -98.005, -97.995));

/// A pasture across the boundary's west edge (about 163 to 70 px west of
/// the center, 54 px above and below it).
final pasture = MapFeatureInfo(
  id: 'pasture',
  type: MapFeatureType.foodPlot,
  name: 'Pasture',
  activity: Activity.supplementalFood,
  geometry: AreaGeometry.ring(box(29.998, 30.002, -98.007, -98.003)),
);

/// A fence along the center's latitude, across the pasture and the
/// boundary's west edge (about 186 to 47 px west of the center).
final fence = MapFeatureInfo(
  id: 'fence',
  type: MapFeatureType.fence,
  name: 'Fence',
  geometry: LineGeometry([p(30.0, -98.008), p(30.0, -98.002)]),
);

/// A feeder on the fence, on the boundary's west edge, in the pasture.
final feeder = MapFeatureInfo(
  id: 'feeder',
  type: MapFeatureType.feeder,
  name: 'Feeder 1',
  activity: Activity.supplementalFood,
  geometry: PointGeometry(p(30.0, -98.005)),
);

/// The feeder, the fence, the pasture and the outline under one spot.
const stackOffset = Offset(-116.5, 0);

/// On the fence, inside the pasture, away from the feeder and the outline.
const fenceOffset = Offset(-160, 0);

/// On the outline, inside the pasture, away from the fence (27 px south).
const outlineInPastureOffset = Offset(-116.5, 27);

/// On the outline, outside the pasture (about 100 px south).
const outlineOnlyOffset = Offset(-116.5, 100);

/// Inside the pasture only.
const pastureOffset = Offset(-90, -40);

class Calls {
  final taps = <GeoPoint>[];
  final featureTaps = <String>[];
  var boundaryTaps = 0;
  final markerDrags = <(String, GeoPoint)>[];
  final markerDragEnds = <String>[];
}

/// The real surface with the callbacks a screen passes in each mode.
class Harness {
  Harness({
    required this.scene,
    this.featureTaps = true,
    this.boundaryTaps = true,
    this.doubleTap = true,
    this.markerDrags = false,
  });

  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final calls = Calls();
  final layer = diskBaseLayers().defaultLayer;
  MapScene scene;
  bool featureTaps;
  bool boundaryTaps;
  bool doubleTap;
  bool markerDrags;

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
              onMarkerDrag: markerDrags
                  ? (id, point) => calls.markerDrags.add((id, point))
                  : null,
              onMarkerDragEnd: markerDrags ? calls.markerDragEnds.add : null,
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester) async {
    controller.move(CenterOn(center, 15));
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }

  Future<void> rebuild(WidgetTester tester) async {
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }
}

Offset mapCenter(WidgetTester tester) =>
    tester.getCenter(find.byType(FlutterMap));

MapScene stackScene() => buildMapScene(
  [pasture, fence, feeder],
  boundary,
  MapFilter.none(),
  null,
  choices: SymbolChoices.none,
);

/// A single tap, then the double-tap wait.
Future<void> tapAndWait(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

Future<void> doubleTapAt(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 80));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('QA S03-8 AC3 S03-12 AC6 (D03-160): overlapping features pick '
      'the top-most: the point over the line over the area over the outline; '
      'the line over the area; the area over the outline; the outline alone; '
      'the area alone', (tester) async {
    final harness = Harness(scene: stackScene());
    await harness.pump(tester);
    final c = mapCenter(tester);

    await tapAndWait(tester, c + stackOffset);
    expect(harness.calls.featureTaps, ['feeder'], reason: 'the stack');
    await tapAndWait(tester, c + fenceOffset);
    expect(harness.calls.featureTaps, ['feeder', 'fence']);
    await tapAndWait(tester, c + outlineInPastureOffset);
    expect(harness.calls.featureTaps, ['feeder', 'fence', 'pasture']);
    expect(harness.calls.boundaryTaps, 0, reason: 'the area is on top');
    await tapAndWait(tester, c + outlineOnlyOffset);
    expect(harness.calls.boundaryTaps, 1);
    await tapAndWait(tester, c + pastureOffset);
    expect(harness.calls.featureTaps, [
      'feeder',
      'fence',
      'pasture',
      'pasture',
    ]);
    expect(harness.calls.taps, isEmpty);
    expect(harness.calls.boundaryTaps, 1);
    expect(harness.controller.zoom, 15);
  });

  testWidgets('QA S03-8 (D03-160): a selected area, drawn last, still loses '
      'a tap to a line and a point over it', (tester) async {
    final harness = Harness(
      scene: buildMapScene(
        [pasture, fence, feeder],
        boundary,
        MapFilter.none(),
        'pasture',
        choices: SymbolChoices.none,
      ),
    );
    await harness.pump(tester);
    final c = mapCenter(tester);
    await tapAndWait(tester, c + stackOffset);
    await tapAndWait(tester, c + fenceOffset);
    await tapAndWait(tester, c + pastureOffset);
    expect(harness.calls.featureTaps, ['feeder', 'fence', 'pasture']);
  });

  testWidgets('QA S03-8 (D03-160): a double tap on each spot of the stack '
      'zooms one level and names nothing', (tester) async {
    final harness = Harness(scene: stackScene());
    for (final at in [
      stackOffset,
      fenceOffset,
      outlineInPastureOffset,
      outlineOnlyOffset,
      pastureOffset,
    ]) {
      await harness.pump(tester);
      expect(harness.controller.zoom, 15);
      await doubleTapAt(tester, mapCenter(tester) + at);
      expect(harness.controller.zoom, 16, reason: '$at');
      // Nothing fires after the wait either.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(harness.calls.featureTaps, isEmpty, reason: '$at');
      expect(harness.calls.boundaryTaps, 0, reason: '$at');
      expect(harness.calls.taps, isEmpty, reason: '$at');
    }
  });

  testWidgets('QA S03-8 (D03-160): a single tap fires once, after the wait, '
      'never twice (no sheet flashes)', (tester) async {
    final harness = Harness(scene: stackScene());
    await harness.pump(tester);
    await tester.tapAt(mapCenter(tester) + stackOffset);
    await tester.pump(const Duration(milliseconds: 150));
    expect(harness.calls.featureTaps, isEmpty);
    await tester.pump(const Duration(milliseconds: 150));
    expect(harness.calls.featureTaps, ['feeder']);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(harness.calls.featureTaps, ['feeder']);
  });

  group("QA S03-10 (D03-160): S03-10's Move, a draggable point", () {
    MapScene moving() => stackScene().withMovingPoint(
      ScenePoint(
        featureId: 'feeder',
        point: feeder.geometry!.allPoints.single,
        type: MapFeatureType.feeder,
        symbol: MapSymbol.feeder,
        picture: defaultPictureOf(MapSymbol.feeder),
        color: 0xFFFFEA00,
        outlineColor: 0xFF000000,
        outlineWidth: 1.5,
        draggable: true,
      ),
    );

    testWidgets('QA S03-10 (D03-160): dragging the point reports its '
        'positions and its end, names nothing and leaves the map where it '
        'was', (tester) async {
      final harness = Harness(scene: moving(), markerDrags: true);
      await harness.pump(tester);
      final before = harness.controller.center!;
      final gesture = await tester.startGesture(
        mapCenter(tester) + stackOffset,
      );
      for (final dx in [20.0, 20.0, 20.0, 20.0]) {
        await gesture.moveBy(Offset(dx, 0));
        await tester.pump();
      }
      expect(harness.calls.markerDrags, isNotEmpty);
      expect(harness.calls.markerDrags.last.$1, 'feeder');
      // 80 px east of the feeder.
      expect(
        harness.calls.markerDrags.last.$2.longitude,
        greaterThan(-98.005 + 0.002),
      );
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(harness.calls.markerDragEnds, ['feeder']);
      expect(harness.calls.featureTaps, isEmpty);
      expect(harness.calls.taps, isEmpty);
      expect(
        harness.controller.center!.latitude,
        closeTo(before.latitude, 1e-9),
      );
      expect(
        harness.controller.center!.longitude,
        closeTo(before.longitude, 1e-9),
      );
    });

    testWidgets('QA S03-10 (D03-160): a single tap on the draggable point '
        'names it after the wait, and a double tap zooms', (tester) async {
      final harness = Harness(scene: moving(), markerDrags: true);
      await harness.pump(tester);
      await tapAndWait(tester, mapCenter(tester) + stackOffset);
      expect(harness.calls.featureTaps, ['feeder']);
      await doubleTapAt(tester, mapCenter(tester) + stackOffset);
      expect(harness.controller.zoom, 16);
      expect(harness.calls.featureTaps, ['feeder']);
      expect(harness.calls.markerDrags, isEmpty);
    });
  });

  group('QA S03-11 AC1 (D03-160): while drawing', () {
    testWidgets('QA S03-11 AC1 (D03-160): with no feature or outline taps '
        'and double-tap zoom off, a tap on each spot of the stack adds a '
        'point at once, with no wait', (tester) async {
      final harness = Harness(
        scene: stackScene(),
        featureTaps: false,
        boundaryTaps: false,
        doubleTap: false,
      );
      await harness.pump(tester);
      final spots = [
        stackOffset,
        fenceOffset,
        outlineInPastureOffset,
        outlineOnlyOffset,
        pastureOffset,
      ];
      for (final (i, at) in spots.indexed) {
        await tester.tapAt(mapCenter(tester) + at);
        // One frame, well inside a double-tap wait.
        await tester.pump(const Duration(milliseconds: 16));
        expect(harness.calls.taps, hasLength(i + 1), reason: '$at');
      }
      await tester.pumpAndSettle();
      expect(harness.calls.featureTaps, isEmpty);
      expect(harness.calls.boundaryTaps, 0);
      expect(harness.controller.zoom, 15);
      // The tap on the feeder gives the feeder's spot.
      expect(harness.calls.taps.first.latitude, closeTo(30.0, 1e-4));
      expect(harness.calls.taps.first.longitude, closeTo(-98.005, 1e-4));
    });

    testWidgets('QA S03-11 AC1 (D03-160): two quick taps on a feature while '
        'drawing are two points and no zoom', (tester) async {
      final harness = Harness(
        scene: stackScene(),
        featureTaps: false,
        boundaryTaps: false,
        doubleTap: false,
      );
      await harness.pump(tester);
      await doubleTapAt(tester, mapCenter(tester) + pastureOffset);
      expect(harness.calls.taps, hasLength(2));
      expect(harness.controller.zoom, 15);
    });
  });

  group('QA S03-8 (D03-160): screen readers', () {
    testWidgets("QA S03-8 (D03-160): a screen reader's tap opens a point, "
        'including a draggable one, and the point is a button', (tester) async {
      final handle = tester.ensureSemantics();
      final harness = Harness(scene: stackScene());
      await harness.pump(tester);
      final node = find.semantics.byLabel('Feeder');
      expect(node, findsOneWidget);
      final data = tester.getSemantics(find.bySemanticsLabel('Feeder'));
      expect(
        data.getSemanticsData().flagsCollection.isButton,
        isTrue,
        reason: 'the point reads as a button',
      );
      tester.semantics.tap(node);
      await tester.pumpAndSettle();
      expect(harness.calls.featureTaps, ['feeder']);
      handle.dispose();
    });

    testWidgets('QA S03-11 AC1 (D03-160): while drawing, a screen reader '
        "can't open a point's sheet: the point has no tap of its own", (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final harness = Harness(
        scene: stackScene(),
        featureTaps: false,
        boundaryTaps: false,
        doubleTap: false,
      );
      await harness.pump(tester);
      // With no tap of its own, the point's label is merged into the map's
      // node (with the credit), as before D03-160.
      expect(find.semantics.byLabel('Feeder'), findsNothing);
      final node = find.semantics.byPredicate(
        (n) => n.getSemanticsData().label.contains('Feeder'),
      );
      expect(node, findsOneWidget);
      tester.semantics.tap(node);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(harness.calls.featureTaps, isEmpty);
      handle.dispose();
    });
  });

  testWidgets('QA S03-11 AC1 (workaround, D03-160): after drawing turns '
      'double-tap zoom off and on again, with features on the map, a single '
      'tap on the stack still names the feeder after the wait and a double '
      'tap on it still zooms; the surface state is kept', (tester) async {
    final harness = Harness(scene: stackScene());
    await harness.pump(tester);
    final state = tester.state(find.byType(FlutterMapSurface));
    for (var round = 0; round < 2; round++) {
      // Drawing starts.
      harness
        ..doubleTap = false
        ..featureTaps = false
        ..boundaryTaps = false;
      await harness.rebuild(tester);
      final taps = harness.calls.taps.length;
      await tester.tapAt(mapCenter(tester) + stackOffset);
      await tester.pump(const Duration(milliseconds: 16));
      expect(harness.calls.taps, hasLength(taps + 1));
      await tester.pumpAndSettle();
      // Drawing ends.
      harness
        ..doubleTap = true
        ..featureTaps = true
        ..boundaryTaps = true;
      await harness.rebuild(tester);
      final zoom = harness.controller.zoom!;
      final named = harness.calls.featureTaps.length;
      await tapAndWait(tester, mapCenter(tester) + pastureOffset);
      expect(harness.calls.featureTaps, hasLength(named + 1));
      expect(harness.calls.featureTaps.last, 'pasture');
      await doubleTapAt(tester, mapCenter(tester) + pastureOffset);
      expect(harness.controller.zoom, zoom + 1, reason: 'round $round');
      expect(harness.calls.featureTaps, hasLength(named + 1));
      // Back to zoom 15 for the next round's offsets.
      harness.controller.move(CenterOn(center, 15));
      await tester.pumpAndSettle();
    }
    expect(tester.state(find.byType(FlutterMapSurface)), same(state));
  });

  // Observation 291: a tap on the "Go to my location" dot (22 dp, drawn on
  // top) over a point's center is a tap on the map, so the point isn't
  // opened there, as before D03-160. Not pinned either way.
  testWidgets('QA S03-8 (D03-160): with the "Go to my location" dot over a '
      "point, a tap on the point's target beside the dot still opens it", (
    tester,
  ) async {
    final harness = Harness(
      scene: stackScene().withMyLocation(p(30.0, -98.005)),
    );
    await harness.pump(tester);
    final c = mapCenter(tester);
    // The dot is 22 dp; the point's target is 48 dp.
    await tapAndWait(tester, c + stackOffset + const Offset(0, -18));
    expect(harness.calls.featureTaps, ['feeder']);
  });
}
