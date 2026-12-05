// QA round 26 (v0.4.0): S04-46, the overview's fit below its status cards.
// What the developer's overview_fit_cards_test.dart leaves open: the
// measuring frame frame by frame (it lasts one frame, nothing is built at
// another view, and it asks for no tile), a map with no height (the frame doesn't stick), the card coming
// and going with the placed points in the same change, a card that comes
// alone, the overview opened offline when the network check answers after
// the first fit (observation 104), and the surface's first tiles (D04-15).
import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'map_overview_test.dart' show allRow, openSwitcher, overview;
import 'not_on_map_round21_qa_test.dart' show hitsStatusCards, openRealOverview;
import 'not_on_map_test.dart' show card, phone;
import 'overview_fit_cards_test.dart'
    show
        cardsTopPadding,
        fitBelowCards,
        mapRect,
        markerBoxOf,
        movesOf,
        overviewStartedAt,
        panhandle,
        startOf,
        statusColumn,
        tapDiscOpensSheet;
import 'overview_map_test.dart' show openOverview, twoPlaced;

Finder get measuring => find.byKey(const ValueKey('overview-measuring'));

/// How many times the overview's surface has been built (the property
/// map's has a long-press).
int overviewBuilds(FeatureTestApp f) =>
    f.surface.built.where((s) => s.onLongPress == null).length;

/// Opens the real overview (Home Ranch and Bar B placed, and Creek Place
/// not placed [withCard]) with the image cache emptied, and returns the
/// tiles its surface asked for and the tile zoom of the view it shows.
/// The measuring frame, if any, asks for none.
Future<(List<({String layer, int z, int x, int y})>, int)> overviewTileRequests(
  WidgetTester tester, {
  required bool withCard,
}) async {
  await phone(tester, 1.0);
  final (f, _, _) = await twoPlaced();
  if (withCard) await f.app.addProperty('Creek Place'); // Not placed.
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
  await openMapTab(tester);
  await openSwitcher(tester);
  f.tiles.requests.clear();
  // Tiles the property map loaded are cached: forget them, so every tile
  // the overview needs is asked for.
  imageCache
    ..clear()
    ..clearLiveImages();
  await tester.tap(allRow);
  var frames = 0;
  var measured = false;
  while (find
      .descendant(of: overview, matching: find.byType(FlutterMap))
      .evaluate()
      .isEmpty) {
    await tester.pump();
    if (measuring.evaluate().isNotEmpty) {
      measured = true;
      expect(f.tiles.requests, isEmpty, reason: 'the measuring frame');
    }
    expect(++frames, lessThan(50));
  }
  expect(measured, withCard);
  await tester.pumpAndSettle();
  expect(overview, findsOneWidget);
  expect(card, withCard ? findsOneWidget : findsNothing);
  final camera = tester
      .widget<FlutterMap>(find.byType(FlutterMap))
      .mapController!
      .camera;
  // The fit's tile zoom isn't Texas's, so a request at 6 is another view's.
  final shown = camera.zoom.round();
  expect(shown, isNot(texasZoom.round()));
  expect(f.tiles.requests, isNotEmpty);
  expect(tester.takeException(), isNull);
  return (f.tiles.requests, shown);
}

void main() {
  group('QA S04-46 AC3: the measuring frame', () {
    testWidgets('QA S04-46 AC3: with the card, the overview shows the gray '
        'background for exactly one frame and builds no surface in it; the '
        'next frame builds the surface with the first fit pending, and no '
        'other move follows', (tester) async {
      await phone(tester, 1.3);
      final (f, _, _) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      await f.pump(tester);
      await openMapTab(tester);
      await openSwitcher(tester);
      await tester.tap(allRow);

      // Frame by frame until the overview shows its data.
      var frames = 0;
      while (measuring.evaluate().isEmpty && overviewBuilds(f) == 0) {
        await tester.pump();
        expect(++frames, lessThan(50), reason: 'the overview never showed');
      }
      // The measuring frame: the card over the background, no surface.
      expect(measuring, findsOneWidget);
      expect(card, findsOneWidget);
      expect(overviewBuilds(f), 0);
      final background = tester.widget<ColoredBox>(measuring);
      expect(background.color, const Color(mapBackgroundColor));

      // One frame later: the surface, started at the fit below the card.
      await tester.pump();
      expect(measuring, findsNothing);
      expect(overviewBuilds(f), 1);
      final pending = overviewStartedAt(f);
      expect(pending, isA<FitToBounds>());
      expect(
        (pending! as FitToBounds).topPadding,
        greaterThan(overviewFitPadding),
      );

      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      expect(movesOf(f), [pending]);
      expect(pending, fitBelowCards(tester, await startOf(f)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-46 AC3: with no status card there is no measuring '
        'frame: the surface is built in the first frame that shows the '
        'overview', (tester) async {
      await phone(tester, 1.3);
      final (f, _, _) = await twoPlaced();
      await f.pump(tester);
      await openMapTab(tester);
      await openSwitcher(tester);
      await tester.tap(allRow);
      var frames = 0;
      while (measuring.evaluate().isEmpty && overviewBuilds(f) == 0) {
        await tester.pump();
        expect(++frames, lessThan(50), reason: 'the overview never showed');
      }
      expect(measuring, findsNothing);
      expect(overviewBuilds(f), 1);
      expect(overviewStartedAt(f), overviewCameraMove(await startOf(f)));
      await tester.pumpAndSettle();
      expect(movesOf(f), [overviewCameraMove(await startOf(f))]);
    });

    // D04-15 (QA round 26): the real surface asks for tiles at Texas's
    // start (zoom 6, around texasCenter) in its first frame, before
    // flutter_map applies its start fit, on the overview with or without
    // the card (and on the property map). The measuring frame itself asks
    // for none; the surface it then builds still does.
    for (final withCard in [false, true]) {
      testWidgets('QA S04-46 (D04-15, as built): on the real surface '
          '${withCard ? 'with' : 'without'} the card, the measuring frame '
          'asks for no tile, and the overview\'s surface asks for tiles at '
          'the fit\'s zoom and at Texas\'s start (zoom 6), which the user '
          'never sees', (tester) async {
        final (requests, shown) = await overviewTileRequests(
          tester,
          withCard: withCard,
        );
        final zooms = {for (final r in requests) r.z};
        expect(zooms, {texasZoom.round(), shown});
        final unseen = [
          for (final r in requests)
            if (r.z == texasZoom.round()) '${r.z}/${r.x}/${r.y}',
        ];
        debugPrint(
          'QA round 26, D04-15 (card: $withCard): ${requests.length} tile '
          'requests, ${unseen.length} at zoom 6 ($unseen); the overview '
          'shows tiles at zoom $shown',
        );
      });
    }

    testWidgets('QA D04-15: with the card, the overview asks for tiles only '
        'at the zoom of the view it shows (D30: no imagery beyond what the '
        'camera shows)', (tester) async {
      final (requests, shown) = await overviewTileRequests(
        tester,
        withCard: true,
      );
      expect({for (final r in requests) r.z}, {shown});
    }, skip: true); // D04-15

    testWidgets('QA S04-46 AC3: a map with no height doesn\'t hold the '
        'measuring frame: the surface is built and the overview shows', (
      tester,
    ) async {
      await phone(tester, 1.0);
      // 360 x 136 dp: the app bar and the navigation bar take it all.
      tester.view.physicalSize = const Size(1080, 408);
      final (f, _, _) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      await f.pump(tester);
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      try {
        await openMapTab(tester);
        await openSwitcher(tester);
        await tester.tap(allRow);
        await tester.pumpAndSettle();
      } finally {
        FlutterError.onError = previous;
      }
      expect(overview, findsOneWidget);
      expect(measuring, findsNothing);
      expect(errors, isEmpty);
      expect(movesOf(f), hasLength(1));
      final move = movesOf(f).single as FitToBounds;
      expect(overviewStartedAt(f), move);
      // The map's height is 0, so the top padding is overviewFitPadding.
      expect(mapRect(tester).height, 0);
      expect(move.topPadding, overviewFitPadding);
      debugPrint(
        'QA round 26, a map 0 dp tall: ${errors.length} layout errors '
        '(${errors.map((e) => e.exceptionAsString().split('\n').first).toSet()})',
      );
    });
  });

  group('QA S04-46 AC3, AC4: the card and the placed points together', () {
    testWidgets('QA S04-46 AC3: the last property placed: the card goes in '
        'the same change, and the fit is exactly the one with no card (72 dp '
        'all round)', (tester) async {
      await phone(tester, 1.3);
      final (f, _, _) = await twoPlaced();
      final c = await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      expect(card, findsOneWidget);
      expect(movesOf(f), hasLength(1));

      await f.app.properties.setMapPoint(c.id, GeoPoint(29.4, -98.5));
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, overviewCameraMove(await startOf(f)));
      expect((movesOf(f).last as FitToBounds).topPadding, overviewFitPadding);
    });

    testWidgets('QA S04-46 AC3: a placed property\'s point cleared: the card '
        'comes in the same change, and the fit counts it', (tester) async {
      await phone(tester, 2.0);
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      await f.app.properties.setMapPoint(a.id, GeoPoint(31.0, -100.0));
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, GeoPoint(31.0, -96.5));
      final c = await f.app.addProperty('Creek Place');
      await f.app.properties.setMapPoint(c.id, GeoPoint(29.4, -98.5));
      await openOverview(tester, f);
      expect(card, findsNothing);
      expect(movesOf(f), [overviewCameraMove(await startOf(f))]);

      await f.app.properties.clearMapPoint(c.id);
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
      expect(
        (movesOf(f).last as FitToBounds).topPadding,
        greaterThan(overviewFitPadding),
      );
    });

    testWidgets('QA S04-46 AC4: a property added that isn\'t placed brings '
        'the card alone: the camera doesn\'t move', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      expect(card, findsNothing);
      expect(movesOf(f), hasLength(1));
      await f.app.addProperty('Creek Place'); // Not placed.
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(movesOf(f), hasLength(1));
      // The next fit counts it.
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });
  });

  // Changed on 2026-12-05 for S04-50 AC3 (v0.4.0 observation 104): when
  // the banner comes after the first fit with the camera still there, the
  // same fit is made again counting it, so Dalhart's disc is no longer
  // under the banner. Was "(observation 104, as built)", which expected
  // the disc under the status cards until "Show all properties".
  group('QA S04-46 (observation 104, changed for S04-50 AC3): opened '
      'offline, the banner comes after the first fit', () {
    testWidgets('QA S04-46 (observation 104, changed for S04-50 AC3): at 1.0x '
        'on 360 x 640 dp, the real surface, when the network check answers '
        '"offline" after the overview\'s first fit, the fit counted the card '
        'alone; once the banner shows, the same fit is made below it and '
        'Dalhart\'s disc opens its sheet', (tester) async {
      await phone(tester, 1.0);
      final (f, dalhart, _) = await panhandle();
      final answer = Completer<bool>();
      f.app.network.answerLater = answer;
      await openRealOverview(tester, f);
      expect(card, findsOneWidget);
      expect(find.byType(OfflineBanner), findsNothing);
      // The first fit, below the card alone.
      final cardBottom = tester.getRect(statusColumn).bottom;
      expect(
        markerBoxOf(tester, dalhart).top,
        greaterThanOrEqualTo(cardBottom),
      );

      // The check answers: the banner shows, and the camera is still at
      // the fit, so the fit is made again counting it (S04-50 AC1).
      answer.complete(false);
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsOneWidget);
      final status = tester.getRect(statusColumn);
      final box = markerBoxOf(tester, dalhart);
      final disc = Offset(box.center.dx, box.top + 16);
      // The disc is below the status cards and a tap there reaches the map.
      expect(box.top, greaterThanOrEqualTo(status.bottom));
      expect(hitsStatusCards(tester, disc), isFalse);
      await tapDiscOpensSheet(tester, dalhart);
      debugPrint(
        'QA round 26, observation 104: status cards end '
        '${status.bottom - mapRect(tester).top} dp into the map; Dalhart\'s '
        'box top ${box.top - mapRect(tester).top} dp',
      );

      // "Show all properties" fits below them (AC5).
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(
        markerBoxOf(tester, dalhart).top,
        greaterThanOrEqualTo(tester.getRect(statusColumn).bottom),
      );
      expect(cardsTopPadding(tester), greaterThan(overviewFitPadding));
      expect(tester.takeException(), isNull);
    });
  });
}
