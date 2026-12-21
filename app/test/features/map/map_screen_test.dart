import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/test_app.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

/// The app with the map's fakes: no tiles from the network, no flutter_map
/// unless [realSurface], and a fake location service.
class MapTestApp {
  MapTestApp({this.realSurface = false});

  final bool realSurface;
  // S08-12 (2026-12-21): with "+" and "−", as these layouts were measured.
  final app = TestApp(mapZoomButtons: true);
  final tiles = FakeTileSource();
  final surface = FakeMapSurface();
  final location = FakeLocationService();

  late final features = MapFeatureRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          ...mapOverrides(
            tiles: tiles,
            surface: realSurface ? null : surface,
            location: location,
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<Property> property(String name) async {
    final property = await app.addProperty(name);
    await app.setLastProperty(property.id);
    return property;
  }

  Future<void> addPoint(
    String propertyId,
    String name,
    GeoPoint point, {
    MapFeatureType type = MapFeatureType.feeder,
    Activity? activity = Activity.supplementalFood,
  }) => features.add(
    propertyId,
    MapFeatureFields(
      type: type,
      name: name,
      activity: activity,
      geometry: toGeoJson(PointGeometry(point)),
    ),
  );

  Future<void> addArea(String propertyId, String name, List<GeoPoint> ring) =>
      features.add(
        propertyId,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: name,
          activity: Activity.supplementalFood,
          geometry: toGeoJson(AreaGeometry.ring(ring)),
        ),
      );
}

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Future<void> openMap(WidgetTester tester) async {
  await tester.tap(navTab('Map'));
  await tester.pumpAndSettle();
}

void main() {
  group('S03-8 AC1: four tabs', () {
    testWidgets('S03-8 AC1: the NavigationBar has Home, Entries, Map and '
        'Properties', (tester) async {
      final map = MapTestApp();
      await map.pump(tester);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(
        bar.destinations.cast<NavigationDestination>().map((d) => d.label),
        ['Home', 'Entries', 'Map', 'Properties'],
      );
      expect(bar.selectedIndex, 0);

      await openMap(tester);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(find.byType(MapScreen), findsOneWidget);

      await tester.tap(navTab('Properties'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        3,
      );
      expect(appBarTitle('Properties'), findsOneWidget);
    });

    testWidgets('S03-8 AC1: the Map tab keeps its own navigation stack', (
      tester,
    ) async {
      final map = MapTestApp();
      await map.pump(tester);
      await openMap(tester);

      final mapNavigator = Navigator.of(tester.element(find.byType(MapScreen)));
      mapNavigator.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              Scaffold(appBar: AppBar(title: const Text('Map detail'))),
        ),
      );
      await tester.pumpAndSettle();
      expect(appBarTitle('Map detail'), findsOneWidget);

      await tester.tap(navTab('Home'));
      await tester.pumpAndSettle();
      expect(appBarTitle('Map detail'), findsNothing);
      expect(appBarTitle('Home'), findsOneWidget);

      await openMap(tester);
      expect(appBarTitle('Map detail'), findsOneWidget);
      expect(
        Navigator.of(
          tester.element(find.byType(MapScreen, skipOffstage: false)),
        ),
        same(mapNavigator),
      );
      mapNavigator.pop();
      await tester.pumpAndSettle();
      expect(find.byType(MapScreen), findsOneWidget);
    });

    testWidgets('S03-8 AC1 (NFR-3): the Map tab is built only when opened', (
      tester,
    ) async {
      final map = MapTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      expect(find.byType(MapScreen, skipOffstage: false), findsNothing);
      expect(map.surface.built, isEmpty);

      await openMap(tester);
      expect(map.surface.built, isNotEmpty);
    });
  });

  group('S03-8 AC2: the property on the map', () {
    testWidgets("S03-8 AC2: with no property, the Map tab shows S01-7's "
        '"Add property" prompt', (tester) async {
      final map = MapTestApp();
      await map.pump(tester);
      await openMap(tester);
      expect(appBarTitle('Map'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Add property'), findsOneWidget);
      expect(map.surface.built, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Add property'));
      await tester.pumpAndSettle();
      expect(appBarTitle('Add property'), findsOneWidget);
    });

    testWidgets('S03-8 AC2: with a current property, the AppBar shows its name '
        'and the map shows the satellite base layer with its attribution', (
      tester,
    ) async {
      final map = MapTestApp(realSurface: true);
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      expect(appBarTitle('Rocking R'), findsOneWidget);
      final layer = diskBaseLayers().defaultLayer;
      expect(find.text(layer.attribution), findsOneWidget);
      expect(map.tiles.requests, isNotEmpty);
      expect(map.tiles.requests.first.layer, layer.id);
    });

    testWidgets('S03-8 AC2: the map draws the current property through '
        'MapSurface', (tester) async {
      final map = MapTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.addArea(
        property.id,
        'Plot',
        box(30.74, 30.745, -98.69, -98.685),
      );
      await map.app.properties.setBoundary(
        property.id,
        AreaGeometry.ring(box(30.73, 30.76, -98.70, -98.66)),
      );
      await map.pump(tester);
      await openMap(tester);

      final scene = map.surface.scene;
      expect(scene.points.single.type, MapFeatureType.feeder);
      expect(scene.points.single.point, p(30.75, -98.68));
      expect(scene.areas.single.strokeColor, 0xFFFFEA00);
      expect(scene.boundary.single.dashed, isTrue);
      expect(map.surface.surface.layer.id, 'usgs_imagery_only');
    });
  });

  group('S03-8 AC6: the camera', () {
    testWidgets('S03-8 AC6: with a boundary, the camera fits it with 48 dp '
        'of padding', (tester) async {
      final map = MapTestApp();
      final property = await map.property('Rocking R');
      final boundary = AreaGeometry.ring(box(30.73, 30.76, -98.70, -98.66));
      await map.app.properties.setBoundary(property.id, boundary);
      await map.addPoint(property.id, 'Feeder 1', p(30.80, -98.80));
      await map.pump(tester);
      await openMap(tester);

      expect(map.surface.camera!.moves, [
        FitToBounds(boundsOf(boundary), padding: 48),
      ]);
      expect(find.text(emptyMapTitle), findsNothing);
    });

    testWidgets('S03-8 AC6: with no boundary, the camera fits the visible '
        'features', (tester) async {
      final map = MapTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.addPoint(property.id, 'Feeder 2', p(30.76, -98.66));
      await map.pump(tester);
      await openMap(tester);

      expect(map.surface.camera!.moves, [
        FitToBounds(
          GeoBounds(southWest: p(30.75, -98.68), northEast: p(30.76, -98.66)),
        ),
      ]);
    });

    testWidgets('S03-8 AC6: one point is shown at zoom 17', (tester) async {
      final map = MapTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75102, -98.67541));
      await map.pump(tester);
      await openMap(tester);

      expect(map.surface.camera!.moves, [CenterOn(p(30.75102, -98.67541), 17)]);
      expect(map.surface.camera!.zoom, 17);
    });

    testWidgets('S03-8 AC6: with no target, the map shows Texas and the card '
        '"Put your property on the map"', (tester) async {
      final map = MapTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      expect(map.surface.camera!.moves, [CenterOn(p(31.0, -99.9), 6)]);
      expect(find.text('Put your property on the map'), findsOneWidget);
      expect(
        find.text(
          'Draw your boundary or add a point, and the map will show it here.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S03-8 AC6: when the current property changes, the camera '
        'fits the new one', (tester) async {
      final map = MapTestApp();
      final first = await map.property('Rocking R');
      await map.addPoint(first.id, 'Feeder 1', p(30.75, -98.68));
      final second = await map.app.addProperty('Bar Q');
      await map.addPoint(second.id, 'Feeder 9', p(26.30, -98.16));
      await map.pump(tester);
      await openMap(tester);
      expect(map.surface.camera!.moves, [CenterOn(p(30.75, -98.68), 17)]);

      // A feature added later doesn't move the camera.
      await map.addPoint(first.id, 'Feeder 2', p(30.80, -98.60));
      await tester.pumpAndSettle();
      expect(map.surface.camera!.moves, hasLength(1));

      await map.app.setLastProperty(second.id);
      await tester.pumpAndSettle();
      expect(appBarTitle('Bar Q'), findsOneWidget);
      // The map may be built again for the new property; either way its
      // camera's last move fits the new property.
      expect(map.surface.camera!.moves.last, CenterOn(p(26.30, -98.16), 17));
      expect(map.surface.camera!.zoom, 17);
      expect(map.surface.camera!.center, p(26.30, -98.16));
    });

    testWidgets('S03-8 AC6: the map route with propertyId makes that '
        'property current first (F10)', (tester) async {
      final map = MapTestApp();
      await map.property('Rocking R');
      final other = await map.app.addProperty('Bar Q');
      await map.pump(tester);
      final router = ProviderScope.containerOf(
        tester.element(find.byType(NavigationBar)),
      ).read(routerProvider);
      router.go(AppRoutes.mapOf(other.id));
      await tester.pumpAndSettle();
      expect(appBarTitle('Bar Q'), findsOneWidget);
      expect(await map.app.settings.getValue('lastPropertyId'), other.id);
    });
  });

  group('S03-8 AC8: the offline banner', () {
    testWidgets('S03-8 AC8: offline (the network check), the banner shows, '
        'and goes once tiles load again', (tester) async {
      final map = MapTestApp();
      map.app.network.online = false;
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      expect(find.text(offlineBannerText), findsOneWidget);
      // S03-28 AC4 changed the wording of S03-8 AC8's banner.
      expect(
        offlineBannerText,
        "You're offline. Imagery you've viewed or saved still shows, and "
        'other areas stay blank until you reconnect. Your map features and '
        'GPS still work.',
      );
      // The check asked the tile server only, nothing about the property.
      expect(map.app.network.checked, [
        Uri.parse('https://basemap.nationalmap.gov/'),
      ]);

      map.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsNothing);
    });

    testWidgets('S03-8 AC8: when the surface reports tiles failed, the banner '
        'shows, and goes once they load again', (tester) async {
      final map = MapTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      expect(find.text(offlineBannerText), findsNothing);

      map.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsOneWidget);

      map.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsNothing);
    });
  });

  group('S03-8 AC9: Go to my location', () {
    testWidgets('S03-8 AC9: it asks for one position, centers the map there '
        "at zoom 17 and shows a dot that doesn't follow the phone", (
      tester,
    ) async {
      final map = MapTestApp();
      await map.property('Rocking R');
      map.location.result = const LocationFound(
        latitude: 30.751023,
        longitude: -98.675411,
        accuracyMeters: 8,
      );
      await map.pump(tester);
      await openMap(tester);

      await tester.tap(find.byTooltip('Go to my location'));
      await tester.pumpAndSettle();

      expect(map.location.calls, 1);
      final here = p(30.751023, -98.675411);
      expect(map.surface.camera!.moves.last, CenterOn(here, 17));
      expect(map.surface.scene.myLocation, here);

      // The phone moves; the dot doesn't, until asked again.
      map.location.result = const LocationFound(
        latitude: 30.76,
        longitude: -98.66,
        accuracyMeters: 8,
      );
      await tester.pump(const Duration(minutes: 1));
      expect(map.location.calls, 1);
      expect(map.surface.scene.myLocation, here);
    });

    final errors = <String, (LocationResult, String)>{
      'permission denied': (
        const LocationPermissionDenied(),
        'Location is off for Wildlife Plan Tracker. Allow it in Android '
            'Settings, or long-press the map to place the point.',
      ),
      'permission denied for good': (
        const LocationPermissionDeniedForever(),
        'Location is off for Wildlife Plan Tracker. Allow it in Android '
            'Settings, or long-press the map to place the point.',
      ),
      'location off': (
        const LocationOff(),
        "Turn on location in Android's quick settings, or long-press the map "
            'to place the point.',
      ),
      'a timeout': (
        const LocationTimedOut(),
        "Couldn't find your position. Try again in the open, or long-press "
            'the map.',
      ),
    };
    for (final MapEntry(key: name, value: (result, message))
        in errors.entries) {
      testWidgets('S03-8 AC9: $name shows as in S03-9 AC3', (tester) async {
        final map = MapTestApp();
        await map.property('Rocking R');
        map.location.result = result;
        await map.pump(tester);
        await openMap(tester);
        final movesBefore = map.surface.camera!.moves.length;

        await tester.tap(find.byTooltip('Go to my location'));
        await tester.pumpAndSettle();

        expect(find.widgetWithText(SnackBar, message), findsOneWidget);
        expect(map.surface.camera!.moves, hasLength(movesBefore));
        expect(map.surface.scene.myLocation, isNull);
      });
    }

    test('S03-8 AC9: until S03-9 adds geolocator, the app finds no position '
        "and says so with S03-9 AC3's timeout message", () async {
      expect(
        await const UnavailableLocationService().currentPosition(),
        isA<LocationTimedOut>(),
      );
    });
  });

  group('S03-8 AC14: zoom buttons', () {
    testWidgets('S03-8 AC14: "+" and "−" zoom one level each, are 48 dp, and '
        'are disabled at their end of the zoom range', (tester) async {
      final map = MapTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      await openMap(tester);

      final zoomIn = find.byTooltip('Zoom in');
      final zoomOut = find.byTooltip('Zoom out');
      for (final button in [zoomIn, zoomOut]) {
        final size = tester.getSize(button);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      bool enabled(Finder finder) =>
          tester
              .widget<IconButton>(
                find
                    .ancestor(of: finder, matching: find.byType(IconButton))
                    .first,
              )
              .onPressed !=
          null;

      final camera = map.surface.camera!;
      expect(camera.zoom, 17);
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
      expect(camera.zoom, 18);
      await tester.tap(zoomOut);
      await tester.pumpAndSettle();
      expect(camera.zoom, 17);

      // The deepest zoom: maxNativeZoom (16) plus 3.
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
      await tester.tap(zoomIn);
      await tester.pumpAndSettle();
      expect(camera.zoom, 19);
      expect(enabled(zoomIn), isFalse);
      expect(enabled(zoomOut), isTrue);

      // The least zoom: minZoom (0).
      camera.apply(CenterOn(camera.center, 1));
      await tester.pumpAndSettle();
      await tester.tap(zoomOut);
      await tester.pumpAndSettle();
      expect(camera.zoom, 0);
      expect(enabled(zoomOut), isFalse);
      expect(enabled(zoomIn), isTrue);
    });
  });

  group('S03-8 AC10: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-8 AC10: with sample features and the banner, the '
          'AppBar, banner and buttons pass the guidelines '
          '(${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = MapTestApp();
        map.app.network.online = false;
        final property = await map.property('Rocking R');
        await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
        await map.addArea(
          property.id,
          'Plot',
          box(30.74, 30.745, -98.69, -98.685),
        );
        await map.pump(tester);
        await openMap(tester);
        expect(find.text(offlineBannerText), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });

      testWidgets('S03-8 AC10: with no target, the card passes the '
          'guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final map = MapTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);
        expect(find.text(emptyMapTitle), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
