// S04-50: the overview fits again when the offline banner comes after its
// fit (v0.4.0 observation 104). The fake surface: the one move when the
// camera is still at the fit (AC1) and none when the user has moved it, or
// the fit counted the banner, or only the cards or the text size change
// (AC2). The real surface (flutter_map): QA's case, the network check
// answering "offline" after the first fit (AC3), and a pan before it. AC4's
// changed S04-46 test is in overview_fit_cards_test.dart.
import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/offline_banner.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/feature_helpers.dart';
import 'not_on_map_round21_qa_test.dart' show openRealOverview;
import 'not_on_map_test.dart' show card, phone;
import 'overview_fit_cards_test.dart'
    show
        cardsTopPadding,
        fitBelowCards,
        mapRect,
        markerBoxOf,
        movesOf,
        panhandle,
        startOf,
        statusColumn,
        tapDiscOpensSheet;
import 'overview_map_test.dart'
    show
        markerLabels,
        openOverview,
        placedOf,
        remove,
        setZoom,
        tapMarker,
        twoPlaced,
        zoomInButton;

Finder get banner => find.byType(OfflineBanner);

/// Two placed properties and one not (the card shows), Home Ranch current.
Future<FeatureTestApp> twoPlacedOneNot() async {
  final (f, _, _) = await twoPlaced();
  await f.app.addProperty('Creek Place'); // Not placed.
  return f;
}

/// A pan on the fake surface: the camera's center moves by [by] degrees
/// of longitude, as a drag would report it.
Future<void> pan(WidgetTester tester, FeatureTestApp f, {double by = 0.01}) =>
    panTo(
      tester,
      f,
      GeoPoint(
        f.surface.camera!.center.latitude,
        f.surface.camera!.center.longitude + by,
      ),
    );

Future<void> panTo(
  WidgetTester tester,
  FeatureTestApp f,
  GeoPoint center,
) async {
  final camera = f.surface.camera!;
  camera.center = center;
  camera.onChanged!();
  await tester.pumpAndSettle();
}

/// The fit's bounds and deepest zoom: what "the same fit" keeps.
(GeoBounds, double?, double) fitOf(CameraMove move) {
  final fit = move as FitToBounds;
  return (fit.bounds, fit.maxZoom, fit.padding);
}

void main() {
  group('S04-50 AC1: the banner after the fit, the camera still there', () {
    testWidgets('S04-50 AC1: with the card, when tiles fail after the first '
        'fit, the camera makes one move: the same fit with the top padding '
        'for the card and the banner as laid out', (tester) async {
      await phone(tester, 1.0);
      final f = await twoPlacedOneNot();
      await openOverview(tester, f);
      expect(card, findsOneWidget);
      expect(movesOf(f), hasLength(1));
      final first = movesOf(f).single as FitToBounds;

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));
      final again = movesOf(f).last as FitToBounds;
      expect(again, fitBelowCards(tester, await startOf(f)));
      expect(fitOf(again), fitOf(first));
      expect(again.topPadding, cardsTopPadding(tester));
      expect(again.topPadding, greaterThan(first.topPadding));
      // One move only: more frames move nothing.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(tester.takeException(), isNull);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S04-50 AC1: at ${scale}x on 360 x 640 dp, when the network '
          'check answers "offline" after the first fit, the same fit is made '
          'once more below the card and the banner', (tester) async {
        await phone(tester, scale);
        final f = await twoPlacedOneNot();
        final answer = Completer<bool>();
        f.app.network.answerLater = answer;
        await openOverview(tester, f);
        expect(banner, findsNothing);
        expect(movesOf(f), hasLength(1));
        final first = movesOf(f).single as FitToBounds;

        answer.complete(false);
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        expect(movesOf(f), hasLength(2));
        final again = movesOf(f).last as FitToBounds;
        expect(again, fitBelowCards(tester, await startOf(f)));
        expect(fitOf(again), fitOf(first));
        expect(again.topPadding, greaterThan(first.topPadding));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-50 AC1: with every property placed (no card), the '
        'first fit has no top padding of its own; when the banner shows the '
        'same fit is made below it', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      expect(card, findsNothing);
      final first = overviewCameraMove(await startOf(f));
      expect(movesOf(f), [first]);

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));
      final again = movesOf(f).last as FitToBounds;
      expect(again, fitBelowCards(tester, await startOf(f)));
      expect(fitOf(again), fitOf(first));
      final bannerBottom =
          tester.getRect(statusColumn).bottom - mapRect(tester).top;
      expect(again.topPadding, closeTo(bannerBottom + 72, 1e-9));
    });

    testWidgets('S04-50 AC1: after "Show all properties" (the user had '
        'panned before it), the banner makes that fit again', (tester) async {
      await phone(tester, 1.3);
      final f = await twoPlacedOneNot();
      await openOverview(tester, f);
      await pan(tester, f);
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(3));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });

    testWidgets('S04-50 AC1: after a group\'s "Zoom in", the banner makes '
        'that group\'s fit again, not the fit of every property', (
      tester,
    ) async {
      await phone(tester, 1.3);
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      await f.app.properties.setMapPoint(a.id, GeoPoint(31.0, -100.0));
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, GeoPoint(31.0, -96.5));
      final c = await f.app.addProperty('Creek Place');
      await f.app.properties.setMapPoint(c.id, GeoPoint(29.4, -98.5));
      final far = await f.app.addProperty('Far Place');
      await f.app.properties.setMapPoint(far.id, GeoPoint(35.2, -101.8));
      await f.app.addProperty('Dry Creek'); // Not placed.
      await openOverview(tester, f);

      // At the state view, the three southern ranches are one group.
      await setZoom(tester, f, 4.2);
      final groups = markerLabels(f);
      expect(groups, contains('3 properties'));
      final group = f.surface.scene.properties.firstWhere(
        (p) => p.label == '3 properties',
      );
      await tapMarker(tester, f, group.propertyId);
      await tester.tap(zoomInButton);
      await tester.pumpAndSettle();
      final southern = [
        for (final p in await placedOf(f))
          if (p.id != far.id) p.point,
      ];
      final groupFit = movesOf(f).last;
      expect(groupFit, fitBelowCards(tester, overviewStart(southern)));
      final count = movesOf(f).length;

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(count + 1));
      expect(movesOf(f).last, fitBelowCards(tester, overviewStart(southern)));
      expect(fitOf(movesOf(f).last), fitOf(groupFit));
      expect(
        movesOf(f).last,
        isNot(fitBelowCards(tester, await startOf(f))),
        reason: 'the group\'s fit, not every property\'s',
      );
    });

    testWidgets('S04-50 AC1: every placed property at one point (a center) '
        'doesn\'t move when the banner shows', (tester) async {
      await phone(tester, 1.0);
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      final at = GeoPoint(31.0, -100.0);
      await f.app.properties.setMapPoint(a.id, at);
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, at);
      await f.app.addProperty('Creek Place'); // Not placed.
      await openOverview(tester, f);
      expect(movesOf(f), [CenterOn(at, propertyZoom)]);

      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), [CenterOn(at, propertyZoom)]);
      // keepCenterClear keeps the center clear of the cards, as before.
      final map = mapRect(tester);
      expect(
        tester.getRect(statusColumn).bottom,
        lessThanOrEqualTo(map.center.dy - 24 - 8 + 0.01),
      );
    });

    testWidgets('S04-50 AC1: on 640 x 360 dp at 2.0x the card alone already '
        'takes the top padding to its cap, so the fit counting the banner is '
        'the same move: the camera is already there and nothing more is '
        'asked of it', (tester) async {
      await phone(tester, 2.0);
      tester.view.physicalSize = const Size(1920, 1080);
      final (f, _, _) = await panhandle();
      final answer = Completer<bool>();
      f.app.network.answerLater = answer;
      await openOverview(tester, f);
      final cap =
          mapRect(tester).height - overviewFitPadding - overviewMarkerHeight;
      expect(movesOf(f), hasLength(1));
      expect((movesOf(f).single as FitToBounds).topPadding, cap);

      answer.complete(false);
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(cardsTopPadding(tester), cap);
      expect(movesOf(f), hasLength(1));
      // That fit now counts the banner: its going and coming move nothing.
      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(1));
    });

    testWidgets('S04-50 AC1: the banner and "Show all properties" in the '
        'same frame make one move, which counts the banner', (tester) async {
      await phone(tester, 1.0);
      final f = await twoPlacedOneNot();
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));

      f.surface.tilesFailed();
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
    });
  });

  group('S04-50 AC2: the camera stays', () {
    // Each way the user can move the camera on the fake surface.
    final userMoves =
        <String, Future<void> Function(WidgetTester, FeatureTestApp)>{
          'a pan': (tester, f) => pan(tester, f),
          'a pinch': (tester, f) => setZoom(tester, f, 12.3),
          'a double tap': (tester, f) async {
            final camera = f.surface.camera!;
            camera.apply(CenterOn(camera.center, camera.zoom + 1));
            await tester.pumpAndSettle();
          },
          '"+"': (tester, f) async {
            await tester.tap(find.byTooltip('Zoom in'));
            await tester.pumpAndSettle();
          },
          '"−"': (tester, f) async {
            await tester.tap(find.byTooltip('Zoom out'));
            await tester.pumpAndSettle();
          },
          '"+" then "−" (back at the fit\'s zoom)': (tester, f) async {
            await tester.tap(find.byTooltip('Zoom in'));
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('Zoom out'));
            await tester.pumpAndSettle();
          },
          'a pan and back': (tester, f) async {
            final at = f.surface.camera!.center;
            await pan(tester, f);
            await panTo(tester, f, at);
          },
        };
    for (final MapEntry(key: name, value: move) in userMoves.entries) {
      testWidgets('S04-50 AC2: after $name since the fit, the banner moves '
          'nothing', (tester) async {
        await phone(tester, 1.0);
        final f = await twoPlacedOneNot();
        await openOverview(tester, f);
        await move(tester, f);
        final before = List.of(movesOf(f));

        f.surface.tilesFailed();
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        expect(movesOf(f), before);
        // The next "Show all properties" counts the banner, as before.
        await tester.tap(find.byTooltip(OverviewTexts.showAll));
        await tester.pumpAndSettle();
        expect(movesOf(f), hasLength(before.length + 1));
        expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));
      });
    }

    testWidgets('S04-50 AC2: after "Show all properties" made while the '
        'banner showed, the banner going and coming back moves nothing', (
      tester,
    ) async {
      await phone(tester, 1.0);
      final f = await twoPlacedOneNot();
      await openOverview(tester, f);
      await pan(tester, f);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(1));
      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
      expect(movesOf(f).last, fitBelowCards(tester, await startOf(f)));

      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));
    });

    // With the fake surface the check's "offline" comes after the measuring
    // frame's fit but before the surface attaches, so the fit made again
    // replaces the waiting one: the camera's one move counts the banner.
    testWidgets('S04-50 AC2: opened offline, the camera makes one move, '
        'counting the banner; the banner going and coming back moves '
        'nothing', (tester) async {
      await phone(tester, 1.0);
      final f = await twoPlacedOneNot();
      f.app.network.online = false;
      await openOverview(tester, f);
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(1));
      expect(movesOf(f).single, fitBelowCards(tester, await startOf(f)));

      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(1));
    });

    testWidgets('S04-50 AC2: after the banner\'s one move, the banner going '
        'and coming back over the same fit moves nothing the second time; '
        'nor do the card or the text size', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));

      f.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(banner, findsNothing);
      f.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(movesOf(f), hasLength(2));

      // The card comes (a property added, not placed), and the text size
      // changes: nothing moves.
      await f.app.addProperty('Creek Place');
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await tester.pumpAndSettle();
      expect(movesOf(f), hasLength(2));
    });

    testWidgets('S04-50 AC2: with no banner, the card coming and going and '
        'the text size changing move nothing', (tester) async {
      await phone(tester, 1.0);
      final (f, _, _) = await twoPlaced();
      await openOverview(tester, f);
      expect(movesOf(f), hasLength(1));
      final c = await f.app.addProperty('Creek Place');
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await tester.pumpAndSettle();
      await remove(f, c.id);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(movesOf(f), hasLength(1));
    });
  });

  group('S04-50 AC3: QA\'s case on the real surface', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S04-50 AC3: at ${scale}x on 360 x 640 dp, when the network '
          'check answers "offline" after the first fit, each placed '
          'property\'s marker lies wholly below the status cards and a tap '
          'on its disc opens its sheet', (tester) async {
        await phone(tester, scale);
        final (f, dalhart, amarillo) = await panhandle();
        final answer = Completer<bool>();
        f.app.network.answerLater = answer;
        await openRealOverview(tester, f);
        expect(card, findsOneWidget);
        expect(banner, findsNothing);

        answer.complete(false);
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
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
          'S04-50 AC3 at ${scale}x: status cards end '
          '${status.bottom - mapRect(tester).top}dp into the map; Dalhart '
          'box top ${markerBoxOf(tester, dalhart).top - mapRect(tester).top}',
        );
      });

      testWidgets('S04-50 AC3: at ${scale}x, every property placed (no '
          'card), when the check answers "offline" after the first fit, each '
          'marker lies wholly below the banner and a tap on its disc opens '
          'its sheet', (tester) async {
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
        final answer = Completer<bool>();
        f.app.network.answerLater = answer;
        await openRealOverview(tester, f);
        expect(card, findsNothing);
        expect(banner, findsNothing);

        answer.complete(false);
        await tester.pumpAndSettle();
        expect(banner, findsOneWidget);
        final status = tester.getRect(statusColumn);
        for (final id in [dalhart.id, amarillo.id]) {
          final box = markerBoxOf(tester, id);
          expect(box.top, greaterThanOrEqualTo(status.bottom), reason: id);
          expect(box.bottom, lessThanOrEqualTo(mapRect(tester).bottom));
        }
        for (final id in [dalhart.id, amarillo.id]) {
          await tapDiscOpensSheet(tester, id);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('S04-50 AC2: on the real surface, after a pan the banner '
        'moves nothing: the markers stay where the pan left them', (
      tester,
    ) async {
      await phone(tester, 1.0);
      final (f, dalhart, _) = await panhandle();
      final answer = Completer<bool>();
      f.app.network.answerLater = answer;
      await openRealOverview(tester, f);
      final map = mapRect(tester);
      final fitted = markerBoxOf(tester, dalhart);
      // A drag in the map's lower half, clear of the markers and buttons.
      await tester.dragFrom(
        Offset(map.left + 60, map.bottom - 100),
        const Offset(0, 40),
      );
      await tester.pumpAndSettle();
      final panned = markerBoxOf(tester, dalhart);
      expect(panned.top, isNot(closeTo(fitted.top, 1)));

      answer.complete(false);
      await tester.pumpAndSettle();
      expect(banner, findsOneWidget);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(markerBoxOf(tester, dalhart).top, closeTo(panned.top, 0.01));
      expect(markerBoxOf(tester, dalhart).left, closeTo(panned.left, 0.01));
      expect(tester.takeException(), isNull);
    });
  });
}
