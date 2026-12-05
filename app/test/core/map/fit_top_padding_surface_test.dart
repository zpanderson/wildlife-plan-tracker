// S04-46 AC2 on the real surface (flutter_map 8.3.2) with a fake tile
// source (blank tiles, no network): a fit's top padding, at the start and
// for a later move, and a fit without one as before.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';

import '../../support/fake_map_surface.dart';

/// Two points about 445 km apart north to south and 95 km east to west, so
/// a fit on a 360 x 640 dp map is limited by its height.
final north = GeoPoint(34.0, -100.0);
final south = GeoPoint(30.0, -99.0);
final bounds = GeoBounds.around([north, south]);

/// A surface filling a 360 x 640 dp screen, its camera started by [start].
Future<MapSurfaceController> pumpSurface(
  WidgetTester tester, {
  CameraMove? start,
}) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final controller = MapSurfaceController();
  if (start != null) controller.move(start);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [tileSourceProvider.overrideWithValue(FakeTileSource())],
      child: MaterialApp(
        home: MapSurface(
          layer: diskBaseLayers().defaultLayer,
          scene: MapScene.empty,
          controller: controller,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.getSize(find.byType(FlutterMap)), const Size(360, 640));
  return controller;
}

/// Where [point] is on the map, in dp from its top left.
Offset onMap(WidgetTester tester, GeoPoint point) => tester
    .widget<FlutterMap>(find.byType(FlutterMap))
    .mapController!
    .camera
    .latLngToScreenOffset(LatLng(point.latitude, point.longitude));

void main() {
  group('S04-46 AC2: the real surface fits with a top padding', () {
    void expectTopPadding(
      WidgetTester tester,
      double top, {
      double bottom = 72,
    }) {
      final n = onMap(tester, north);
      final s = onMap(tester, south);
      // At least the top padding below the top and [bottom] above the
      // bottom, within 1 dp; the fit is limited by the height, so both are
      // met.
      expect(n.dy, greaterThanOrEqualTo(top - 1));
      expect(640 - s.dy, greaterThanOrEqualTo(bottom - 1));
      expect(n.dy, closeTo(top, 1));
      expect(640 - s.dy, closeTo(bottom, 1));
    }

    testWidgets('S04-46 AC2: at the start, a fit of two points with a top '
        'padding of 200 puts the northern point at least 200 dp below the '
        'map\'s top and the southern one at least 72 dp above its bottom', (
      tester,
    ) async {
      await pumpSurface(
        tester,
        start: FitToBounds(bounds, padding: 72, topPadding: 200),
      );
      expectTopPadding(tester, 200);
    });

    testWidgets('S04-46 AC2: a later move with a top padding of 200 does the '
        'same', (tester) async {
      final controller = await pumpSurface(
        tester,
        start: CenterOn(GeoPoint(31.0, -99.9), 6),
      );
      controller.move(FitToBounds(bounds, padding: 72, topPadding: 200));
      await tester.pumpAndSettle();
      expectTopPadding(tester, 200);
    });

    testWidgets('S04-46 AC2: a fit without a top padding keeps its padding '
        'all round, at the start and for a later move, as before', (
      tester,
    ) async {
      await pumpSurface(tester, start: FitToBounds(bounds, padding: 72));
      expectTopPadding(tester, 72);

      final controller = await pumpSurface(
        tester,
        start: CenterOn(GeoPoint(31.0, -99.9), 6),
      );
      controller.move(FitToBounds(bounds, padding: 72));
      await tester.pumpAndSettle();
      expectTopPadding(tester, 72);

      // The property map's own fits: 48 dp all round.
      controller.move(FitToBounds(bounds));
      await tester.pumpAndSettle();
      expectTopPadding(tester, fitPadding, bottom: fitPadding);
    });
  });
}
