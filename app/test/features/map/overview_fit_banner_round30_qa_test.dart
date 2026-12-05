// QA round 30 (v0.4.0): S04-50, the overview fits again when the offline
// banner comes after its fit (observation 104). What the developer's
// overview_fit_banner_test.dart leaves open: the overview opened offline
// on the real surface with the check answering between the measuring
// frame and the surface's first frame (D04-18); whether flutter_map
// reports any camera after a fit with no user input, at 360 x 640 and
// 640 x 360 dp and three text sizes; a rotation between the fit and the
// banner; and on the fake surface, a pan in the same frame as the banner,
// camera reports that differ only by rounding, the banner flickering, the
// text size or the card changing in the banner's frame, and a marker's
// sheet open when the banner comes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/map/surface/flutter_map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'map_overview_test.dart' show enterOverview, overview;
import 'not_on_map_test.dart' show card, phone;
import 'overview_fit_cards_test.dart'
    show
        fitBelowCards,
        mapRect,
        markerBoxOf,
        movesOf,
        overviewStartedAt,
        panhandle,
        startOf,
        statusColumn,
        tapDiscOpensSheet;
import 'overview_map_test.dart'
    show openMapIn, openOverview, remove, sheet, tapMarker, twoPlaced;

Finder get banner => find.byType(OfflineBanner);

/// A camera the overview's controller reported.
typedef Camera = ({GeoPoint center, double zoom});

/// Watches the overview's real surface: the move waiting when each of its
/// surfaces was built (where flutter_map starts) and every camera its
/// controller reports.
class OverviewSpy {
  final pendingAtBuild = <CameraMove?>[];
  final reports = <Camera>[];
  MapSurfaceController? controller;

  Camera get camera => (center: controller!.center!, zoom: controller!.zoom!);

  Widget build(MapSurface surface) {
    // The property map's surface has a long-press; the overview's hasn't.
    if (surface.onLongPress == null) {
      pendingAtBuild.add(surface.controller.pending);
      final c = surface.controller;
      if (!identical(c, controller)) {
        controller = c;
        c.addListener(() {
          final center = c.center;
          final zoom = c.zoom;
          if (center != null && zoom != null) {
            reports.add((center: center, zoom: zoom));
          }
        });
      }
    }
    return FlutterMapSurface(surface: surface);
  }
}

/// Opens "All properties" on the real surface (flutter_map), watched by
/// the returned spy.
Future<OverviewSpy> openSpiedOverview(
  WidgetTester tester,
  FeatureTestApp f,
) async {
  final spy = OverviewSpy();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(tiles: f.tiles, location: f.location),
        mapSurfaceBuilderProvider.overrideWithValue(spy.build),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  await enterOverview(tester);
  return spy;
}

/// The distinct cameras in [reports], in order (a camera reported twice in
/// a row counts once).
List<Camera> distinct(List<Camera> reports) => [
  for (var i = 0; i < reports.length; i++)
    if (i == 0 ||
        reports[i].center != reports[i - 1].center ||
        (reports[i].zoom - reports[i - 1].zoom).abs() > 1e-9)
      reports[i],
];

void expectSameCamera(Camera actual, Camera expected, {String? reason}) {
  expect(actual.center, expected.center, reason: reason);
  expect(actual.zoom, closeTo(expected.zoom, 1e-9), reason: reason);
}

/// Every placed marker's box lies wholly below the status cards and within
/// the map.
void expectMarkersBelowCards(WidgetTester tester, List<String> ids) {
  final status = tester.getRect(statusColumn);
  for (final id in ids) {
    final box = markerBoxOf(tester, id);
    expect(box.top, greaterThanOrEqualTo(status.bottom), reason: id);
    expect(box.bottom, lessThanOrEqualTo(mapRect(tester).bottom), reason: id);
  }
}

/// Dalhart's box top from the map's top, and the status cards' bottom.
String measured(WidgetTester tester, String dalhart) =>
    'status cards end '
    '${tester.getRect(statusColumn).bottom - mapRect(tester).top} dp into '
    'the map; Dalhart\'s box top at '
    '${markerBoxOf(tester, dalhart).top - mapRect(tester).top} dp';

void main() {
  group('QA S04-50 AC1, AC3 (D04-18): opened offline on the real surface, '
      'the check answering before the surface\'s first frame', () {
    // The check answers at once: after the measuring frame's fit (the card
    // alone), before the frame that builds the surface. Expected: the fit
    // made again counting the banner is where the camera ends. As built it
    // fails at 1.0x and 1.3x (at 2.0x the card's fit already clears the
    // banner). When D04-18 is fixed, unskip these three and delete the two
    // "(as built)" twins below. The "(fake vs real, as built)" test pins
    // what the overview leaves waiting for the surface; a fix in the
    // surface leaves it true, a fix in the overview may change it.
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('QA D04-18: at ${scale}x on 360 x 640 dp, opened with the '
          'check answering "offline" at once (after the first fit), each '
          'placed property\'s marker lies wholly below the status cards and '
          'a tap on its disc opens its sheet', (tester) async {
        await phone(tester, scale);
        final (f, dalhart, amarillo) = await panhandle();
        f.app.network.online = false;
        await openSpiedOverview(tester, f);
        expect(banner, findsOneWidget);
        expect(card, findsOneWidget);
        expectMarkersBelowCards(tester, [dalhart, amarillo]);
        for (final id in [dalhart, amarillo]) {
          await tapDiscOpensSheet(tester, id);
        }
        expect(tester.takeException(), isNull);
      }, skip: true); // D04-18
    }

    testWidgets('QA D04-18 (as built): at 1.0x, the surface is built with '
        'the card\'s fit waiting (flutter_map\'s start fit); the fit counting '
        'the banner replaces it and is applied when the surface attaches, '
        'then flutter_map applies its start fit: the camera goes back to the '
        'card\'s fit and Dalhart\'s box is under the banner', (tester) async {
      await phone(tester, 1.0);
      final (f, dalhart, _) = await panhandle();
      f.app.network.online = false;
      final spy = await openSpiedOverview(tester, f);
      expect(banner, findsOneWidget);

      // Built once, with the card's fit (top padding 112 + 72) waiting.
      expect(spy.pendingAtBuild.first, isA<FitToBounds>());
      final start = spy.pendingAtBuild.first! as FitToBounds;
      expect(start.topPadding, 184);
      // Two cameras: the banner's fit (on attach), then the card's.
      final cameras = distinct(spy.reports);
      expect(cameras, hasLength(2), reason: '$cameras');
      expect(cameras.last.zoom, greaterThan(cameras.first.zoom));
      // Where "Show all properties" puts it: the first, not the last.
      final ended = spy.camera;
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expectSameCamera(spy.camera, cameras.first);
      debugPrint(
        'QA round 30, D04-18: cameras $cameras; ended at $ended; '
        'after "Show all properties" ${spy.camera}',
      );
    });

    testWidgets('QA D04-18 (as built): at 1.0x, as opened, Dalhart\'s box '
        'top is at 168 dp while the status cards end at 220 dp: its disc '
        'is under the banner (observation 104\'s numbers)', (tester) async {
      await phone(tester, 1.0);
      final (f, dalhart, _) = await panhandle();
      f.app.network.online = false;
      await openSpiedOverview(tester, f);
      final map = mapRect(tester);
      expect(tester.getRect(statusColumn).bottom - map.top, 220);
      expect(markerBoxOf(tester, dalhart).top - map.top, closeTo(168, 0.01));
      debugPrint('QA round 30, D04-18 as opened: ${measured(tester, dalhart)}');
    });

    testWidgets('QA S04-50 AC3: every property placed (no card, so no '
        'measuring frame), opened with the check answering "offline" at '
        'once, each marker lies below the banner', (tester) async {
      await phone(tester, 1.0);
      final f = FeatureTestApp();
      final amarillo = await f.app.addProperty('Amarillo');
      await f.app.properties.setMapPoint(amarillo.id, GeoPoint(35.2, -101.83));
      await f.app.setLastProperty(amarillo.id);
      final dalhart = await f.app.addProperty('Dalhart');
      await f.app.properties.setMapPoint(dalhart.id, GeoPoint(36.06, -102.52));
      f.app.network.online = false;
      await openSpiedOverview(tester, f);
      expect(card, findsNothing);
      expect(banner, findsOneWidget);
      expectMarkersBelowCards(tester, [dalhart.id, amarillo.id]);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-50: flutter_map reports no camera of its own after a fit', () {
    // Portrait and landscape, at three text sizes: once the overview has
    // settled, two seconds pass with no input and no camera is reported;
    // the banner then leaves the camera exactly where "Show all
    // properties" puts it (the fit made again, or at the cap the same).
    for (final (name, size) in [
      ('360 x 640', const Size(1080, 1920)),
      ('640 x 360', const Size(1920, 1080)),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('QA S04-50 AC1: on $name dp at ${scale}x, the real '
            'surface reports nothing after the fit with no input, and when '
            'the check answers "offline" the camera ends where "Show all '
            'properties" puts it', (tester) async {
          await phone(tester, scale);
          tester.view.physicalSize = size;
          final (f, dalhart, amarillo) = await panhandle();
          final answer = Completer<bool>();
          f.app.network.answerLater = answer;
          final spy = await openSpiedOverview(tester, f);
          final fitted = spy.camera;
          final reported = spy.reports.length;
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();
          expect(spy.reports, hasLength(reported), reason: 'no input');

          answer.complete(false);
          await tester.pumpAndSettle();
          expect(banner, findsOneWidget);
          final afterBanner = spy.camera;
          await tester.tap(find.byTooltip(OverviewTexts.showAll));
          await tester.pumpAndSettle();
          expectSameCamera(afterBanner, spy.camera);
          if (name == '360 x 640') {
            // Below the cap here: the banner moved the camera, once.
            expect(afterBanner.zoom, lessThan(fitted.zoom));
            expectMarkersBelowCards(tester, [dalhart, amarillo]);
          }
          debugPrint(
            'QA round 30, $name at ${scale}x: fit $fitted; after the banner '
            '$afterBanner; status cards end '
            '${tester.getRect(statusColumn).bottom - mapRect(tester).top} '
            'dp into a map ${mapRect(tester).height} dp tall',
          );
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final (from, to) in [
      (const Size(1080, 1920), const Size(1920, 1080)),
      (const Size(1920, 1080), const Size(1080, 1920)),
    ]) {
      testWidgets('QA S04-50 AC1: a rotation (${from.width ~/ 3} x '
          '${from.height ~/ 3} dp to ${to.width ~/ 3} x ${to.height ~/ 3}) '
          'between the fit and the banner reports no new camera, so the '
          'banner still makes the fit again, for the new size', (tester) async {
        await phone(tester, 1.0);
        tester.view.physicalSize = from;
        final (f, _, _) = await panhandle();
        final answer = Completer<bool>();
        f.app.network.answerLater = answer;
        final spy = await openSpiedOverview(tester, f);
        final fitted = spy.camera;
        final reported = spy.reports.length;

        tester.view.physicalSize = to;
        await tester.pumpAndSettle();
        // Any camera reported keeps the fit's center and zoom.
        for (final camera in spy.reports.skip(reported)) {
          expectSameCamera(camera, fitted);
        }
        expectSameCamera(spy.camera, fitted);

        answer.complete(false);
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        final afterBanner = spy.camera;
        expect(
          afterBanner.center != fitted.center ||
              (afterBanner.zoom - fitted.zoom).abs() > 1e-9,
          isTrue,
          reason: 'the banner made the fit again',
        );
        await tester.tap(find.byTooltip(OverviewTexts.showAll));
        await tester.pumpAndSettle();
        expectSameCamera(afterBanner, spy.camera);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('QA S04-50 AC1, AC2: the rule on the fake surface', () {
    Future<FeatureTestApp> openWithCard(WidgetTester tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      return f;
    }

    testWidgets('QA S04-50 AC2: a pan reported in the same frame as the '
        'banner, before it, moves nothing', (tester) async {
      final f = await openWithCard(tester);
      final camera = f.surface.camera!;
      camera.center = GeoPoint(
        camera.center.latitude,
        camera.center.longitude + 0.01,
      );
      camera.onChanged!();
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(1));
    });

    testWidgets('QA S04-50 AC2: the banner asked for, then a pan, both '
        'before the next frame, moves nothing', (tester) async {
      final f = await openWithCard(tester);
      f.surface.tilesFailed();
      final camera = f.surface.camera!;
      camera.center = GeoPoint(
        camera.center.latitude - 0.01,
        camera.center.longitude,
      );
      camera.onChanged!();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(1));
    });

    testWidgets('QA S04-50 AC1: the same camera reported again (as on a '
        'resize) and a zoom differing by under 1e-6 are not the user\'s: '
        'the banner still makes one move', (tester) async {
      final f = await openWithCard(tester);
      final camera = f.surface.camera!;
      camera.onChanged!();
      await tester.pump();
      camera.onChanged!();
      camera.zoom += 5e-7;
      camera.onChanged!();
      // A center that rounds to the same millionth of a degree.
      camera.center = GeoPoint(
        camera.center.latitude + 4e-7,
        camera.center.longitude,
      );
      camera.onChanged!();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(1));

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });

    for (final nudge in ['zoom by 2e-6', 'center by a millionth of a degree']) {
      testWidgets('QA S04-50 AC2: the camera reported with its $nudge '
          'changed is the user\'s: the banner moves nothing', (tester) async {
        final f = await openWithCard(tester);
        final camera = f.surface.camera!;
        if (nudge.startsWith('zoom')) {
          camera.zoom += 2e-6;
        } else {
          camera.center = GeoPoint.fromMicrodegrees(
            camera.center.latitudeE6 + 1,
            camera.center.longitudeE6,
          );
        }
        camera.onChanged!();
        await tester.pumpAndSettle();
        f.surface.tilesFailed();
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        expect(movesOf(f), hasLength(1));
      });
    }

    testWidgets('QA S04-50 AC1, AC2: the banner coming and going three times, '
        'once within a single frame, makes one move in all', (tester) async {
      final f = await openWithCard(tester);
      // Within one frame: on and off again, then on.
      f.surface.tilesFailed();
      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      expect(movesOf(f), hasLength(1));
      for (var i = 0; i < 3; i++) {
        f.surface.tilesFailed();
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        expect(movesOf(f), hasLength(2), reason: 'round $i');
        f.surface.tilesRecovered();
        await tester.pumpAndSettle();
        expect(banner, findsNothing);
        expect(movesOf(f), hasLength(2), reason: 'round $i');
      }
    });

    testWidgets('QA S04-50 AC1: the text size changing in the banner\'s frame '
        'makes one move, measuring the cards at the new size', (tester) async {
      final f = await openWithCard(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });

    testWidgets('QA S04-50 AC2: the text size changing before the banner '
        'is not a camera move: the banner still makes one', (tester) async {
      final f = await openWithCard(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(1));
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });

    testWidgets('QA S04-50 AC1: the "Not on the map" card coming in the '
        'banner\'s frame (a property added, not placed) makes one move, '
        'counting both', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      await f.app.addProperty('Creek Place'); // Not placed.
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });

    testWidgets('QA S04-50 AC1: a placed property removed in the banner\'s '
        'frame (S04-15 AC7\'s fit) makes one move, not two', (tester) async {
      await phone(tester, 1.0);
      final (f, _, b) = await twoPlaced();
      final c = await f.app.addProperty('Creek Place');
      await f.app.properties.setMapPoint(c.id, GeoPoint(29.4, -98.5));
      await f.app.addProperty('Dry Creek'); // Not placed.
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      await remove(f, b.id);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });

    testWidgets('QA S04-50 AC1: with a marker\'s sheet open, the banner makes '
        'the fit again under the sheet; "Open map" then ends the overview '
        'with no exception and moves only the property map', (tester) async {
      await phone(tester, 1.0);
      final (f, _, b) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      final camera = f.surface.camera!;
      expect(camera.moves, hasLength(1));
      await tapMarker(tester, f, b.id);

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(camera.moves, hasLength(2));
      expect(camera.moves.last, fitBelowCards(tester, await startOf(f)));

      await tester.tap(openMapIn('Bar B'));
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(camera.moves, hasLength(2));
      expect(tester.takeException(), isNull);
    });

    // The fake surface doesn't model flutter_map's start fit, which is
    // applied after the surface attaches; that is why the developer's
    // fake-surface "opened offline" test passes while D04-18 fails.
    testWidgets('QA S04-50 (fake vs real, as built): opened offline with the '
        'check answering at once, the fake surface ends at the fit counting '
        'the banner, but the surface was built with the card\'s fit waiting, '
        'which is where flutter_map starts (D04-18)', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      f.app.network.online = false;
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      expect(movesOf(f).single, fitBelowCards(tester, await startOf(f)));
      // As built: the start the surface was given is another fit.
      expect(overviewStartedAt(f), isNot(movesOf(f).single));
    });
  });
}
