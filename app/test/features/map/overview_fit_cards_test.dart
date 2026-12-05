// S04-46: the overview's fit keeps markers below its status cards (v0.4.0
// observation 79). The fake surface: the move's top padding at each fit
// (AC3) and what doesn't move the camera (AC4). The real surface
// (flutter_map): QA's case offline (AC5; QA's online tests are in
// not_on_map_round21_qa_test.dart) and a map too short for the cards and
// the fit (AC6). AC1 and AC2 are in overview_fit_top_padding_test.dart and
// fit_top_padding_surface_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/map_overlays.dart';
import 'package:wildlife_plan_tracker/features/map/not_on_map_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/feature_helpers.dart';
import 'not_on_map_round21_qa_test.dart' show openRealOverview;
import 'not_on_map_test.dart' show card, notOnMapSheet, phone;
import 'overview_map_test.dart'
    show
        markerLabels,
        openOverview,
        placedOf,
        setZoom,
        sheet,
        tapMarker,
        twoPlaced,
        zoomInButton;

/// The map: the overlays fill it.
Rect mapRect(WidgetTester tester) =>
    tester.getRect(find.byKey(const ValueKey('map-overlays')));

/// The status cards' scrolling column: the scroll view in the overlays
/// that holds the card or the banner.
Finder get statusColumn => find
    .ancestor(
      of: find
          .descendant(
            of: find.byType(MapOverlays),
            matching: find.byWidgetPredicate(
              (w) => w is NotOnMapCard || w is OfflineBanner,
            ),
          )
          .first,
      matching: find.byType(SingleChildScrollView),
    )
    .first;

/// The status cards' bottom edge from the map's top (0 with none).
double cardsBottom(WidgetTester tester) {
  final any = find.descendant(
    of: find.byType(MapOverlays),
    matching: find.byWidgetPredicate(
      (w) => w is NotOnMapCard || w is OfflineBanner,
    ),
  );
  if (any.evaluate().isEmpty) return 0;
  return tester.getRect(statusColumn).bottom - mapRect(tester).top;
}

/// The overview's fit top padding for the status cards as laid out now
/// (S04-46 AC1, AC3).
double cardsTopPadding(WidgetTester tester) => overviewFitTopPadding(
  cardsBottom: cardsBottom(tester),
  mapHeight: mapRect(tester).height,
);

/// The overview's camera move for [start] below the status cards as laid
/// out now (S04-46 AC3).
CameraMove fitBelowCards(WidgetTester tester, OverviewStart start) =>
    overviewCameraMove(start, topPadding: cardsTopPadding(tester));

/// The move waiting when the overview's first surface was built: where
/// it started. The overview's surfaces are told apart from the property
/// map's by their long-press, which only the property map has.
CameraMove? overviewStartedAt(FeatureTestApp f) =>
    f.surface.pendingAtBuild[f.surface.built.indexWhere(
      (s) => s.onLongPress == null,
    )];

/// Whether the overview shows Dalhart and Amarillo: a marker each, or one
/// for both.
void expectPanhandleMarkers(
  WidgetTester tester,
  String dalhart,
  String amarillo,
) {
  final both = find.text('2 properties');
  if (both.evaluate().isNotEmpty) {
    expect(both, findsOneWidget);
    return;
  }
  for (final id in [dalhart, amarillo]) {
    expect(find.byKey(ValueKey('property-$id')), findsOneWidget);
  }
}

/// The camera's moves, as the fake surface recorded them.
List<CameraMove> movesOf(FeatureTestApp f) => f.surface.camera!.moves;

/// The overview's start for the placed properties as stored now.
Future<OverviewStart> startOf(FeatureTestApp f) async =>
    overviewStart([for (final p in await placedOf(f)) p.point]);

/// Dalhart and Amarillo (two Panhandle ranches) placed, Home Ranch current
/// and not placed: QA's case for observation 79.
Future<(FeatureTestApp, String, String)> panhandle() async {
  final f = FeatureTestApp();
  final home = await f.app.addProperty('Home Ranch');
  await f.app.setLastProperty(home.id);
  final amarillo = await f.app.addProperty('Amarillo');
  await f.app.properties.setMapPoint(amarillo.id, GeoPoint(35.2, -101.83));
  final dalhart = await f.app.addProperty('Dalhart');
  await f.app.properties.setMapPoint(dalhart.id, GeoPoint(36.06, -102.52));
  return (f, dalhart.id, amarillo.id);
}

/// The drawn box of the marker whose anchor is [id], on the real surface.
Rect markerBoxOf(WidgetTester tester, String id) =>
    tester.getRect(find.byKey(ValueKey('property-$id')));

/// Taps the disc of [id]'s marker on the real surface, waits out the
/// double-tap wait, and expects its sheet, not "Not on the map"; then
/// closes the sheet.
Future<void> tapDiscOpensSheet(WidgetTester tester, String id) async {
  final box = markerBoxOf(tester, id);
  await tester.tapAt(Offset(box.center.dx, box.top + 16));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  expect(sheet, findsOneWidget, reason: 'the sheet of $id');
  expect(notOnMapSheet, findsNothing);
  Navigator.of(tester.element(sheet)).pop();
  await tester.pumpAndSettle();
  expect(sheet, findsNothing);
}

void main() {
  group('S04-46 AC3: each fit counts the status cards', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S04-46 AC3: at ${scale}x on 360 x 640 dp with Roboto, '
          'online with one property not placed, the overview opens with one '
          'move, whose top padding is the card\'s bottom edge from the '
          'map\'s top plus 72, and the surface starts there', (tester) async {
        await phone(tester, scale);
        final (f, _, _) = await twoPlaced();
        await f.app.addProperty('Creek Place'); // Not placed.
        await openOverview(tester, f);
        expect(find.text(overviewOfflineBannerText), findsNothing);
        expect(card, findsOneWidget);

        final map = mapRect(tester);
        final cardBottom = tester.getRect(card).bottom - map.top;
        expect(map.height, 504);
        final moves = movesOf(f);
        expect(moves, hasLength(1));
        final move = moves.single as FitToBounds;
        expect(move.topPadding, closeTo(cardBottom + 72, 1e-9));
        expect(move.padding, overviewFitPadding);
        expect(move.topPadding, greaterThan(overviewFitPadding));
        expect(
          moves.single,
          overviewCameraMove(await startOf(f), topPadding: cardBottom + 72),
        );
        // The first surface built started at that move: none was built at
        // another view while the card was measured.
        expect(overviewStartedAt(f), moves.single);
        expect(find.byKey(const ValueKey('overview-measuring')), findsNothing);
        expect(tester.takeException(), isNull);
        debugPrint(
          'S04-46 AC3 at ${scale}x: card ends ${cardBottom}dp into the '
          '${map.height}dp map; top padding ${move.topPadding}',
        );
      });
    }

    testWidgets('S04-46 AC3: "Show all properties", a change in the placed '
        'points and a group\'s "Zoom in" each fit below the status cards as '
        'laid out then', (tester) async {
      await phone(tester, 1.3);
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      await f.app.properties.setMapPoint(a.id, GeoPoint(31.0, -100.0));
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, GeoPoint(31.0, -96.5));
      final c = await f.app.addProperty('Creek Place'); // Not placed.
      await f.app.addProperty('Dry Creek'); // Not placed.
      await openOverview(tester, f);
      expect(movesOf(f), [fitBelowCards(tester, await startOf(f))]);

      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));

      // A property placed: the card still shows, for the other.
      await f.app.properties.setMapPoint(c.id, GeoPoint(29.4, -98.5));
      await tester.pumpAndSettle();
      expect(find.text("1 property isn't on the map"), findsOneWidget);
      expect(movesOf(f), hasLength(3));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));

      // A group's "Zoom in" (as at the state view).
      await setZoom(tester, f, 4.2);
      expect(markerLabels(f), ['3 properties']);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      await tester.tap(zoomInButton);
      await tester.pumpAndSettle();
      final points = [for (final p in await placedOf(f)) p.point];
      expect(movesOf(f).last, fitBelowCards(tester, overviewStart(points)));
      expect(
        (movesOf(f).last as FitToBounds).topPadding,
        greaterThan(overviewFitPadding),
      );
    });

    testWidgets('S04-46 AC3: with no status card each move is exactly as '
        'before (72 dp all round), and the surface is built at once', (
      tester,
    ) async {
      await phone(tester, 1.3);
      final (f, _, b) = await twoPlaced();
      await openOverview(tester, f);
      expect(card, findsNothing);
      final start = overviewCameraMove(await startOf(f));
      expect((start as FitToBounds).topPadding, overviewFitPadding);
      expect(movesOf(f), [start]);
      expect(overviewStartedAt(f), start);

      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), [start, start]);

      await f.app.properties.setMapPoint(b.id, GeoPoint(30.0, -97.0));
      await tester.pumpAndSettle();
      expect(movesOf(f).last, overviewCameraMove(await startOf(f)));
    });

    testWidgets('S04-46 AC3: every placed property at one point is centered '
        'as before with the card showing: keepCenterClear keeps the center '
        'clear', (tester) async {
      await phone(tester, 2.0);
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      final at = GeoPoint(31.0, -100.0);
      await f.app.properties.setMapPoint(a.id, at);
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, at);
      await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      expect(card, findsOneWidget);
      expect(movesOf(f), [CenterOn(at, propertyZoom)]);
      final map = mapRect(tester);
      expect(
        tester.getRect(statusColumn).bottom,
        lessThanOrEqualTo(map.center.dy - 24 - 8 + 0.01),
      );
    });
  });

  group('S04-46 AC4: the status cards alone don\'t move the camera', () {
    // Changed on 2026-12-05 for S04-50 AC4 (v0.4.0 observation 104): the
    // banner now shows after a pan, so the camera isn't where the fit put
    // it and nothing moves. With the camera still at the fit, the banner
    // makes the fit again once (the next test, and
    // overview_fit_banner_test.dart).
    testWidgets('S04-46 AC4: the offline banner showing (after a pan) and '
        'going, and the text size changing, don\'t move the camera; the next '
        '"Show all properties" counts the cards showing then', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      final first = (movesOf(f).single as FitToBounds).topPadding;

      // A pan (S04-50 AC4): the camera leaves the fit.
      final camera = f.surface.camera!;
      camera.center = GeoPoint(
        camera.center.latitude,
        camera.center.longitude + 0.01,
      );
      camera.onChanged!();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(1));

      // The banner shows: the cards are taller, and nothing moves.
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(cardsTopPadding(tester), greaterThan(first));
      expect(movesOf(f), hasLength(1));

      // Larger text: nothing moves.
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(1));

      // The next fit counts what shows now: the card and the banner.
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
      expect((movesOf(f).last as FitToBounds).topPadding, greaterThan(first));

      // The banner goes: nothing moves; the next fit is the card's alone.
      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsNothing);
      expect(movesOf(f), hasLength(2));
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(3));
      expect(movesOf(f).last, movesOf(f).first);
    });

    testWidgets('S04-50 AC4: the offline banner showing with the camera still '
        'at the fit makes one move: the same fit below the card and the '
        'banner; its going and the text size changing move nothing', (
      tester,
    ) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      final first = movesOf(f).single as FitToBounds;

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(movesOf(f), hasLength(2));
      final again = movesOf(f).last as FitToBounds;
      expect(again, fitBelowCards(tester, await startOf(f)));
      expect(again.bounds, first.bounds);
      expect(again.topPadding, greaterThan(first.topPadding));

      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await tester.pumpAndSettle();
      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.byType(OfflineBanner), findsNothing);
      expect(movesOf(f), hasLength(2));
    });
  });

  group('S04-46 AC5: QA\'s case on the real surface, offline', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S04-46 AC5: at ${scale}x on 360 x 640 dp, offline (the '
          'card and the banner), after "Show all properties" each placed '
          'property\'s marker lies wholly below the status cards and a tap '
          'on its disc opens its sheet', (tester) async {
        await phone(tester, scale);
        final (f, dalhart, amarillo) = await panhandle();
        f.app.network.online = false;
        await openRealOverview(tester, f);
        expect(find.text(overviewOfflineBannerText), findsOneWidget);
        expect(card, findsOneWidget);

        await tester.tap(find.byTooltip(OverviewTexts.showAll));
        await tester.pumpAndSettle();
        final status = tester.getRect(statusColumn);
        for (final id in [dalhart, amarillo]) {
          final box = markerBoxOf(tester, id);
          expect(box.top, greaterThanOrEqualTo(status.bottom), reason: id);
          expect(box.bottom, lessThanOrEqualTo(mapRect(tester).bottom));
        }
        for (final id in [dalhart, amarillo]) {
          await tapDiscOpensSheet(tester, id);
        }
        expect(tester.takeException(), isNull);
        debugPrint(
          'S04-46 AC5 offline at ${scale}x: status cards end '
          '${status.bottom - mapRect(tester).top}dp into the map; Dalhart '
          'box top ${markerBoxOf(tester, dalhart).top - mapRect(tester).top}',
        );
      });
    }
  });

  group('S04-46 AC6: a map too short for the cards and the fit', () {
    testWidgets('S04-46 AC6: on 640 x 360 dp at 2.0x, offline, with one '
        'property not placed, the top padding is the cap (56 dp of height '
        'kept for the fit) when the overview opens and on "Show all '
        'properties"; the camera moves with no exception and the markers '
        'show', (tester) async {
      await phone(tester, 2.0);
      tester.view.physicalSize = const Size(1920, 1080);
      final (f, dalhart, amarillo) = await panhandle();
      f.app.network.online = false;
      await openRealOverview(tester, f);
      expect(tester.takeException(), isNull);
      expect(find.text(overviewOfflineBannerText), findsOneWidget);
      final map = mapRect(tester);
      final cap = map.height - overviewFitPadding - overviewMarkerHeight;
      expect(cap, greaterThan(overviewFitPadding));
      // The cards reach past the cap.
      expect(cardsBottom(tester) + overviewFitPadding, greaterThan(cap));
      expect(cardsTopPadding(tester), cap);
      expectPanhandleMarkers(tester, dalhart, amarillo);

      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectPanhandleMarkers(tester, dalhart, amarillo);
      debugPrint('S04-46 AC6: map ${map.height}dp tall; top padding $cap');
    });

    testWidgets('S04-46 AC6: with the fake surface, the moves\' top padding '
        'is that cap, at the start and on "Show all properties"', (
      tester,
    ) async {
      await phone(tester, 2.0);
      tester.view.physicalSize = const Size(1920, 1080);
      final (f, _, _) = await panhandle();
      f.app.network.online = false;
      await openOverview(tester, f);
      expect(find.text(overviewOfflineBannerText), findsOneWidget);
      final map = mapRect(tester);
      final cap = map.height - overviewFitPadding - overviewMarkerHeight;
      expect(movesOf(f), hasLength(1));
      expect((movesOf(f).single as FitToBounds).topPadding, cap);
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect((movesOf(f).last as FitToBounds).topPadding, cap);
      expect(f.surface.scene.properties, isNotEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
