// QA round 31 (v0.4.0): D04-15 and D04-18's fix in the real surface
// (S04-35's batch). What the developer's flutter_map_surface_start_test.dart
// leaves open: the map resized or rotated after its start, a remount (a
// change of double-tap zoom, `_remount`) at the camera it had, the 0 dp
// fallback once the map gets a height, and the start's tiles against the
// view shown.
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';

import '../../support/fake_map_surface.dart';

/// A box about 5 km across near Kerrville.
final _bounds = GeoBounds(
  southWest: GeoPoint(29.98, -98.03),
  northEast: GeoPoint(30.02, -97.97),
);

class _Map {
  final tiles = FakeTileSource();
  final controller = MapSurfaceController();
  final layer = diskBaseLayers().defaultLayer;
  Size size = const Size(360, 600);
  bool doubleTapZoom = true;

  Widget build() => ProviderScope(
    overrides: [tileSourceProvider.overrideWithValue(tiles)],
    child: MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: MapSurface(
              layer: layer,
              scene: MapScene.empty,
              controller: controller,
              doubleTapZoom: doubleTapZoom,
            ),
          ),
        ),
      ),
    ),
  );

  FlutterMap map(WidgetTester tester) =>
      tester.widget<FlutterMap>(find.byType(FlutterMap));

  MapCamera camera(WidgetTester tester) => map(tester).mapController!.camera;

  Set<int> get zooms => {for (final r in tiles.requests) r.z};

  /// The tile zoom flutter_map asks at for [zoom].
  int tileZoom(double zoom) =>
      zoom.round().clamp(layer.minZoom, layer.maxNativeZoom);
}

/// The tile x and y ranges [camera] shows, at its tile zoom, widened by
/// [margin] tiles on each side.
({int z, int minX, int maxX, int minY, int maxY}) _range(
  MapCamera camera,
  int z, {
  int margin = 0,
}) {
  final n = 1 << z;
  int x(double lon) => ((lon + 180) / 360 * n).floor();
  int y(double lat) {
    final r = lat * math.pi / 180;
    return ((1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * n)
        .floor();
  }

  final b = camera.visibleBounds;
  return (
    z: z,
    minX: x(b.west) - margin,
    maxX: x(b.east) + margin,
    minY: y(b.north) - margin,
    maxY: y(b.south) + margin,
  );
}

/// [a] at [b]'s camera; [tolerance] in degrees (a remount restores the
/// center as a `GeoPoint`, to a millionth of a degree).
void _expectSameCamera(MapCamera a, MapCamera b, {double tolerance = 1e-9}) {
  expect(a.zoom, closeTo(b.zoom, 1e-9));
  expect(a.center.latitude, closeTo(b.center.latitude, tolerance));
  expect(a.center.longitude, closeTo(b.center.longitude, tolerance));
}

void main() {
  group('QA D04-15: the real surface after its start', () {
    testWidgets('QA D04-15: opened at a fit, the map passes no start fit to '
        'flutter_map, and every tile it asks for lies in the view it shows '
        '(within flutter_map\'s one-tile buffer)', (tester) async {
      final m = _Map();
      m.controller.move(FitToBounds(_bounds, topPadding: 160));
      await tester.pumpWidget(m.build());
      await tester.pumpAndSettle();
      expect(m.map(tester).options.initialCameraFit, isNull);
      final camera = m.camera(tester);
      final z = m.tileZoom(camera.zoom);
      expect(m.zooms, {z});
      final view = _range(camera, z, margin: 1);
      for (final r in m.tiles.requests) {
        expect(r.x, inInclusiveRange(view.minX, view.maxX), reason: '$r');
        expect(r.y, inInclusiveRange(view.minY, view.maxY), reason: '$r');
      }
    });

    for (final (name, from, to) in [
      (
        'rotated (360 x 600 to 600 x 360)',
        const Size(360, 600),
        const Size(600, 360),
      ),
      (
        'resized (360 x 600 to 360 x 300)',
        const Size(360, 600),
        const Size(360, 300),
      ),
    ]) {
      testWidgets('QA D04-15: $name after its start at a fit, the map keeps '
          'its center and zoom, is not fitted again, and asks for no tile '
          'at another zoom', (tester) async {
        final m = _Map()..size = from;
        final fit = FitToBounds(_bounds, topPadding: 160);
        m.controller.move(fit);
        await tester.pumpWidget(m.build());
        await tester.pumpAndSettle();
        final before = m.camera(tester);
        var reports = 0;
        m.controller.addListener(() => reports++);

        m.size = to;
        await tester.pumpWidget(m.build());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        _expectSameCamera(m.camera(tester), before);
        expect(reports, 0);
        expect(m.map(tester).options.initialCameraFit, isNull);
        expect(m.zooms, {m.tileZoom(before.zoom)});
        // Back to the first size: the same.
        m.size = from;
        await tester.pumpWidget(m.build());
        await tester.pumpAndSettle();
        _expectSameCamera(m.camera(tester), before);
      });
    }

    testWidgets('QA D04-15 (`_remount`): double-tap zoom switched off after '
        'a pan mounts a new map at the camera it had, with no start fit, and '
        'its first frame asks for tiles only at that zoom', (tester) async {
      final m = _Map();
      m.controller.move(FitToBounds(_bounds));
      await tester.pumpWidget(m.build());
      await tester.pumpAndSettle();
      // A pan, so the camera is no longer the fit's.
      await tester.drag(find.byType(FlutterMap), const Offset(-60, 40));
      await tester.pumpAndSettle();
      final before = m.camera(tester);
      final oldMap = m.map(tester).mapController;
      m.tiles.requests.clear();
      imageCache
        ..clear()
        ..clearLiveImages();

      m.doubleTapZoom = false;
      await tester.pumpWidget(m.build());
      // The new map's first frame.
      expect(m.map(tester).mapController, isNot(same(oldMap)));
      expect(m.map(tester).options.initialCameraFit, isNull);
      _expectSameCamera(m.camera(tester), before, tolerance: 1e-6);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      _expectSameCamera(m.camera(tester), before, tolerance: 1e-6);
      expect(m.zooms, {m.tileZoom(before.zoom)});
    });

    testWidgets('QA D04-15 (`_remount`): a remount with a move waiting (asked '
        'in the same frame) starts at the camera it had and then makes the '
        'move', (tester) async {
      final m = _Map();
      m.controller.move(FitToBounds(_bounds));
      await tester.pumpWidget(m.build());
      await tester.pumpAndSettle();
      final place = GeoPoint(30.3, -98.4);
      m.doubleTapZoom = false;
      await tester.pumpWidget(m.build());
      m.controller.move(CenterOn(place, 12));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final camera = m.camera(tester);
      expect(camera.zoom, 12);
      expect(camera.center.latitude, closeTo(place.latitude, 1e-9));
      expect(camera.center.longitude, closeTo(place.longitude, 1e-9));
    });

    // Observation 128: the fallback asks for tiles the user never sees.
    testWidgets('QA D04-15 (the fallback, as built): a map 360 dp wide and '
        '0 dp tall starts as before (Texas, with the fit as flutter_map\'s '
        'start fit) and asks for tiles at Texas\'s start (zoom 6) and, once '
        'the waiting fit is applied to no height, the world tile (zoom 0); '
        'given a height it ends at the fit, with nothing thrown', (
      tester,
    ) async {
      final m = _Map()..size = const Size(360, 0);
      final fit = FitToBounds(_bounds);
      m.controller.move(fit);
      await tester.pumpWidget(m.build());
      await tester.pumpAndSettle();
      expect(m.map(tester).options.initialCameraFit, isNotNull);
      expect({for (final r in m.tiles.requests) r.z}, {texasZoom.round(), 0});
      final atNoHeight = m.tiles.requests.length;

      m.size = const Size(360, 600);
      await tester.pumpWidget(m.build());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final camera = m.camera(tester);
      final z = m.tileZoom(camera.zoom);
      expect(z, isNot(texasZoom.round()));
      // Given a height, it asks only at the fit's zoom.
      expect({for (final r in m.tiles.requests.skip(atNoHeight)) r.z}, {z});
      // It is where the waiting fit puts a map of that size.
      final before = m.camera(tester);
      m.controller.move(fit);
      await tester.pumpAndSettle();
      _expectSameCamera(m.camera(tester), before);
      debugPrint(
        'QA round 31, the 0 dp fallback: $atNoHeight tile requests at no '
        'height (${m.tiles.requests.take(atNoHeight).map((r) => '${r.z}/'
            '${r.x}/${r.y}').join(', ')}), then '
        '${m.tiles.requests.length - atNoHeight} at zoom $z',
      );
    });
  });
}
