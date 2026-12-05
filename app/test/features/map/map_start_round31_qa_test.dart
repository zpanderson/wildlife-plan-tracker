// QA round 31 (v0.4.0): D04-15 and D04-18's fix (S04-35's batch) on the
// app's two maps with the real surface. What the developer's
// map_start_tiles_test.dart and QA's earlier files leave open: the default
// view (nothing to fit), a property placed by a point only, the overview
// opened offline with the check answering at once (the developer's reading
// 1: one frame at the card's fit before the banner's), and a rotation
// after the start.
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'map_overview_test.dart' show allRow, openSwitcher, overview;
import 'not_on_map_test.dart' show card, phone;
import 'overview_fit_banner_round30_qa_test.dart'
    show banner, expectMarkersBelowCards, expectSameCamera, openSpiedOverview;
import 'overview_fit_cards_test.dart'
    show mapRect, markerBoxOf, panhandle, statusColumn, tapDiscOpensSheet;

typedef _Request = ({String layer, int z, int x, int y});

MapCamera _camera(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

/// The tiles [camera] shows at tile zoom [z], widened by [margin] tiles.
bool _inView(MapCamera camera, int z, _Request r, {int margin = 1}) {
  final n = 1 << z;
  int x(double lon) => ((lon + 180) / 360 * n).floor();
  int y(double lat) {
    final rad = lat * math.pi / 180;
    return ((1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2 * n)
        .floor();
  }

  final b = camera.visibleBounds;
  return r.z == z &&
      r.x >= x(b.west) - margin &&
      r.x <= x(b.east) + margin &&
      r.y >= y(b.north) - margin &&
      r.y <= y(b.south) + margin;
}

/// Pumps [f]'s app with the real surface and forgets the tiles asked for
/// so far.
Future<void> _pumpReal(WidgetTester tester, FeatureTestApp f) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(tiles: f.tiles, location: f.location),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void _forgetTiles(FeatureTestApp f) {
  f.tiles.requests.clear();
  imageCache
    ..clear()
    ..clearLiveImages();
}

void main() {
  group('QA D04-15: the property map\'s start', () {
    testWidgets('QA D04-15: a property with nothing to show opens at Texas '
        '(the default view) and asks for tiles only at its zoom', (
      tester,
    ) async {
      await phone(tester, 1.0);
      final f = FeatureTestApp();
      final home = await f.app.addProperty('Home Ranch');
      await f.app.setLastProperty(home.id);
      await _pumpReal(tester, f);
      _forgetTiles(f);
      await openMapTab(tester);
      final camera = _camera(tester);
      expect(camera.zoom, texasZoom);
      expect(f.tiles.requests, isNotEmpty);
      expect({for (final r in f.tiles.requests) r.z}, {texasZoom.round()});
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA D04-15: a property placed by its map point only opens '
        'at the point and asks for tiles only at that zoom, none at Texas\'s '
        'start', (tester) async {
      await phone(tester, 1.0);
      final f = FeatureTestApp();
      final home = await f.app.addProperty('Home Ranch');
      await f.app.properties.setMapPoint(home.id, GeoPoint(30.05, -99.14));
      await f.app.setLastProperty(home.id);
      await _pumpReal(tester, f);
      _forgetTiles(f);
      await openMapTab(tester);
      final camera = _camera(tester);
      expect(camera.center.latitude, closeTo(30.05, 1e-6));
      expect(camera.center.longitude, closeTo(-99.14, 1e-6));
      final z = camera.zoom.round();
      expect(z, isNot(texasZoom.round()));
      expect({for (final r in f.tiles.requests) r.z}, {z});
      for (final r in f.tiles.requests) {
        expect(_inView(camera, z, r), isTrue, reason: '$r');
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('QA D04-15: the overview\'s start', () {
    testWidgets('QA D04-15 (reading 1): opened offline with the check '
        'answering at once, the overview\'s surface starts at the card\'s '
        'fit and moves to the banner\'s on attach; every tile asked for is '
        'at the zoom shown, none at Texas\'s start, and those outside the '
        'view it ends at are counted', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await panhandle();
      f.app.network.online = false;
      await _pumpReal(tester, f);
      await openMapTab(tester);
      await openSwitcher(tester);
      _forgetTiles(f);
      await tester.tap(allRow);
      // Frame by frame until the overview's surface is built.
      var frames = 0;
      while (find
          .descendant(of: overview, matching: find.byType(FlutterMap))
          .evaluate()
          .isEmpty) {
        await tester.pump();
        expect(++frames, lessThan(50));
      }
      // The view its first frame showed: the start it was built with (the
      // card's fit, waiting then), at the map's size.
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(map.options.initialCameraFit, isNull);
      final first = MapCamera(
        crs: const Epsg3857(),
        center: map.options.initialCenter,
        zoom: map.options.initialZoom,
        rotation: 0,
        nonRotatedSize: tester.getSize(find.byType(FlutterMap)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(card, findsOneWidget);
      final ended = _camera(tester);
      // The banner's fit is a different view from the card's: further out.
      expect(ended.zoom, lessThan(first.zoom - 0.5));
      final z = ended.zoom.round();
      expect(first.zoom.round(), z, reason: 'both at one tile zoom here');
      expect({for (final r in f.tiles.requests) r.z}, {z});
      final outside = [
        for (final r in f.tiles.requests)
          if (!_inView(ended, z, r)) '${r.z}/${r.x}/${r.y}',
      ];
      final strictlyOutside = [
        for (final r in f.tiles.requests)
          if (!_inView(ended, z, r, margin: 0)) '${r.z}/${r.x}/${r.y}',
      ];
      final inFirst = [
        for (final r in f.tiles.requests)
          if (_inView(first, z, r)) r,
      ];
      debugPrint(
        'QA round 31, reading 1: first frame at zoom ${first.zoom} '
        '(${first.center}), ended at zoom ${ended.zoom} (${ended.center}); '
        '${f.tiles.requests.length} tile requests, ${inFirst.length} in the '
        'first view (with its one-tile buffer), ${outside.length} outside '
        'the view it ends at with its buffer ($outside), '
        '${strictlyOutside.length} outside it without ($strictlyOutside)',
      );
      // The first frame's tiles are among those of the view it ends at
      // (flutter_map asks for one tile beyond the view on each side).
      expect(inFirst, isNotEmpty);
      expect(outside, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA D04-15: rotated after its start (360 x 640 to 640 x 360), '
        'the overview keeps its camera and asks for no tile at another zoom', (
      tester,
    ) async {
      await phone(tester, 1.0);
      final (f, _, _) = await panhandle();
      await _pumpReal(tester, f);
      await openMapTab(tester);
      await openSwitcher(tester);
      await tester.tap(allRow);
      await tester.pumpAndSettle();
      final before = _camera(tester);
      _forgetTiles(f);
      tester.view.physicalSize = Size(
        tester.view.physicalSize.height,
        tester.view.physicalSize.width,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final after = _camera(tester);
      expect(after.zoom, closeTo(before.zoom, 1e-9));
      expect(after.center.latitude, closeTo(before.center.latitude, 1e-9));
      expect(after.center.longitude, closeTo(before.center.longitude, 1e-9));
      expect({
        for (final r in f.tiles.requests) r.z,
      }, anyOf(isEmpty, {before.zoom.round()}));
    });
  });

  group('QA S04-50 AC3 retest (D04-18 fixed): opened offline with the check '
      'answering at once, on the real surface', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('QA S04-50 AC3: at ${scale}x on 360 x 640 dp with every '
          'property placed (no card), each marker lies below the banner and '
          'a tap on its disc opens its sheet', (tester) async {
        await phone(tester, scale);
        final f = FeatureTestApp();
        final amarillo = await f.app.addProperty('Amarillo');
        await f.app.properties.setMapPoint(
          amarillo.id,
          GeoPoint(35.2, -101.83),
        );
        await f.app.setLastProperty(amarillo.id);
        final dalhart = await f.app.addProperty('Dalhart');
        await f.app.properties.setMapPoint(
          dalhart.id,
          GeoPoint(36.06, -102.52),
        );
        f.app.network.online = false;
        await openSpiedOverview(tester, f);
        expect(card, findsNothing);
        expect(banner, findsOneWidget);
        expectMarkersBelowCards(tester, [dalhart.id, amarillo.id]);
        for (final id in [dalhart.id, amarillo.id]) {
          await tapDiscOpensSheet(tester, id);
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('QA S04-50 AC3: at ${scale}x, opened offline at once, '
          'the camera ends where "Show all properties" then puts it (the fit '
          'counting the banner), and Dalhart\'s box is below the cards', (
        tester,
      ) async {
        await phone(tester, scale);
        final (f, dalhart, amarillo) = await panhandle();
        f.app.network.online = false;
        final spy = await openSpiedOverview(tester, f);
        final opened = spy.camera;
        expectMarkersBelowCards(tester, [dalhart, amarillo]);
        final top = markerBoxOf(tester, dalhart).top - mapRect(tester).top;
        final cards = tester.getRect(statusColumn).bottom - mapRect(tester).top;
        await tester.tap(find.byTooltip(OverviewTexts.showAll));
        await tester.pumpAndSettle();
        expectSameCamera(spy.camera, opened);
        debugPrint(
          'QA round 31, S04-50 AC3 at ${scale}x opened offline at once: '
          'status cards end $cards dp into the map; Dalhart\'s box top at '
          '$top dp',
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('QA S04-50 AC3: on 640 x 360 dp at 1.0x with the card, '
        'opened offline at once, the camera ends where "Show all properties" '
        'puts it, with nothing thrown', (tester) async {
      await phone(tester, 1.0);
      tester.view.physicalSize = const Size(1920, 1080);
      final (f, _, _) = await panhandle();
      f.app.network.online = false;
      final spy = await openSpiedOverview(tester, f);
      expect(banner, findsOneWidget);
      final opened = spy.camera;
      // The two Panhandle markers draw as one group here (observation 125),
      // so the camera is what is checked: where "Show all properties" puts
      // it, the fit counting the banner (at its cap here).
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expectSameCamera(spy.camera, opened);
      expect(tester.takeException(), isNull);
    });
  });
}
