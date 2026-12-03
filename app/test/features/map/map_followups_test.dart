// S03-32 AC5, AC7, AC8 and AC10 on the Map tab, with the fake surface: a
// point saved out of view is brought to the center; Back and a long-press
// while the crosshair of "Point at the center of the map" shows; the offline
// banner after a late network check. AC6's "Add" tappable while a location
// message shows is here too; its layout is in map_overlays_layout_test.dart.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import 'add_point_test.dart'
    show
        PointTestApp,
        addFab,
        answer,
        choose,
        openMap,
        openSheet,
        pointAtMyLocation,
        save,
        typeField;
import 'map_overlays_layout_test.dart' show useLargeText;

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

Finder snack(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));

Finder get crosshair => find.byKey(const ValueKey('map-crosshair'));

/// The Map tab of "Rocking R" with Feeder 1, camera fitted to it.
Future<PointTestApp> pumpRanch(WidgetTester tester) async {
  final map = PointTestApp();
  final property = await map.property('Rocking R');
  await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
  await map.pump(tester);
  await openMap(tester);
  return map;
}

Future<void> startPlacing(WidgetTester tester) async {
  await openSheet(tester);
  await tester.tap(find.text(AddSheetTexts.pointAtCenter));
  await tester.pumpAndSettle();
  expect(crosshair, findsOneWidget);
  expect(find.byType(CrosshairBar), findsOneWidget);
}

/// The Map tab's own PopScope.
PopScope<Object?> innerPopScope(WidgetTester tester) =>
    tester.widget<PopScope<Object?>>(
      find
          .descendant(
            of: find.byType(MapScreen),
            matching: find.byWidgetPredicate((w) => w is PopScope),
          )
          .first,
    );

/// "Add" and the map's buttons: what a snackbar lifts (S03-32 AC6).
Map<String, Rect> liftedRects(WidgetTester tester) => {
  'Add': tester.getRect(addFab),
  for (final tip in ['Zoom in', 'Zoom out', 'Go to my location'])
    tip: tester.getRect(find.byTooltip(tip)),
};

/// The snackbar shows in the Map tab's own Scaffold, and nothing it lifts
/// is under it (S03-32 AC6).
void expectAboveSnackBar(WidgetTester tester) {
  expect(
    find.descendant(
      of: find.byType(MapScreen),
      matching: find.byType(SnackBar),
    ),
    findsOneWidget,
  );
  final snackBar = tester.getRect(find.byType(SnackBar));
  for (final MapEntry(key: name, value: rect) in liftedRects(tester).entries) {
    expect(rect.bottom, lessThanOrEqualTo(snackBar.top), reason: name);
  }
}

void main() {
  group('S03-32 AC5: a saved point outside the view', () {
    testWidgets('S03-32 AC5: "Point at my location" saved outside the '
        'visible area moves the camera so the point is at the center, '
        'keeping the zoom, and "Feeder 2 added" shows', (tester) async {
      final map = await pumpRanch(tester);
      final camera = map.surface.camera!;
      final zoom = camera.zoom;
      final far = p(30.80, -98.60);
      expect(camera.visibleBounds.contains(far), isFalse);

      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        LocationFound(
          latitude: far.latitude,
          longitude: far.longitude,
          accuracyMeters: 5,
        ),
      );
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(snack('Feeder 2 added'), findsOneWidget);
      expect(camera.center, far);
      expect(camera.zoom, zoom);
      expect(camera.moves.last, CenterOn(far, zoom));
    });

    testWidgets('S03-32 AC5: a point saved inside the visible area (a '
        'long-press, "Place point", or a fix in view) leaves the camera '
        'where it was', (tester) async {
      final map = await pumpRanch(tester);
      final camera = map.surface.camera!;
      final inView = p(30.752, -98.682);
      expect(camera.visibleBounds.contains(inView), isTrue);

      Future<void> saveFeeder() async {
        await choose(tester, typeField, 'Feeder');
        await save(tester);
      }

      // A long-press.
      var moves = camera.moves.length;
      final center = camera.center;
      map.surface.longPress(inView);
      await tester.pumpAndSettle();
      await saveFeeder();
      expect(snack('Feeder 2 added'), findsOneWidget);
      expect(camera.moves, hasLength(moves));
      expect(camera.center, center);

      // "Place point", at the center.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await startPlacing(tester);
      await tester.tap(
        find.widgetWithText(FilledButton, CrosshairTexts.placePoint),
      );
      await tester.pumpAndSettle();
      await saveFeeder();
      expect(camera.moves, hasLength(moves));
      expect(camera.center, center);

      // A fix in view.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      moves = camera.moves.length;
      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        LocationFound(
          latitude: inView.latitude,
          longitude: inView.longitude,
          accuracyMeters: 5,
        ),
      );
      await saveFeeder();
      expect(camera.moves, hasLength(moves));
      expect(camera.center, center);
    });

    testWidgets('S03-32 AC5: leaving the form unsaved moves nothing', (
      tester,
    ) async {
      final map = await pumpRanch(tester);
      final camera = map.surface.camera!;
      final moves = camera.moves.length;
      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.8,
          longitude: -98.6,
          accuracyMeters: 5,
        ),
      );
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(camera.moves, hasLength(moves));
    });
  });

  group('S03-32 AC6: "Add" while a message shows', () {
    testWidgets('S03-32 AC6: after a location error, "Add" can be tapped '
        'while the message still shows', (tester) async {
      final map = await pumpRanch(tester);
      await pointAtMyLocation(tester);
      await answer(tester, map, const LocationTimedOut());
      expect(snack(locationTimeoutMessage), findsOneWidget);
      // Still showing: tap "Add" at its center, where the user would.
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      expect(find.byType(AddToMapSheet), findsOneWidget);
    });

    testWidgets('S03-32 AC6: "Feeder 2 added" shows in the Map tab\'s own '
        'Scaffold, which lifts "Add" and the map\'s buttons above it; they '
        'move back when it goes', (tester) async {
      tester.view.physicalSize = const Size(720, 1480);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final map = await pumpRanch(tester);
      final before = liftedRects(tester);
      map.surface.longPress(p(30.752, -98.682));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(snack('Feeder 2 added'), findsOneWidget);
      expectAboveSnackBar(tester);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(liftedRects(tester), before);
    });

    for (final brightness in Brightness.values) {
      testWidgets('S03-32 AC6 (NFR-5): at 2.0x on a 320 × 568 phone, after a '
          'location error, its message lifts "Add" and the map\'s buttons, '
          'both guidelines pass, and "Add" opens its sheet '
          '(${brightness.name})', (tester) async {
        await useLargeText(
          tester,
          phone: const Size(320, 568),
          scale: 2,
          brightness: brightness,
        );
        final map = await pumpRanch(tester);
        // "Add to the map" scrolls at this size (S03-8's D03-111 fix).
        await openSheet(tester);
        await tester.ensureVisible(find.text(AddSheetTexts.pointAtMyLocation));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await answer(tester, map, const LocationTimedOut());
        expect(snack(locationTimeoutMessage), findsOneWidget);
        expect(tester.takeException(), isNull);
        expectAboveSnackBar(tester);

        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();

        await tester.tap(addFab);
        await tester.pumpAndSettle();
        expect(find.byType(AddToMapSheet), findsOneWidget);
      });
    }
  });

  group('S03-32 AC7: Back while the crosshair shows', () {
    testWidgets('S03-32 AC7: Back does what "Cancel" does: the crosshair and '
        'its bar go, nothing is saved, the camera stays, and the app stays '
        'on the Map tab', (tester) async {
      final map = await pumpRanch(tester);
      final camera = map.surface.camera!;
      await startPlacing(tester);
      expect(innerPopScope(tester).canPop, isFalse);
      // The user pans the map.
      camera.apply(CenterOn(p(30.751, -98.681), 16));
      await tester.pumpAndSettle();
      final moves = camera.moves.length;
      final stored = (await map.stored()).length;

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handled, isTrue);
      expect(crosshair, findsNothing);
      expect(find.byType(CrosshairBar), findsNothing);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(addFab, findsOneWidget);
      expect(camera.moves, hasLength(moves));
      expect(camera.center, p(30.751, -98.681));
      expect(await map.stored(), hasLength(stored));
    });

    testWidgets('S03-32 AC7: with no crosshair, Back is left to the app as '
        'before', (tester) async {
      await pumpRanch(tester);
      expect(innerPopScope(tester).canPop, isTrue);
      await startPlacing(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(innerPopScope(tester).canPop, isTrue);
    });
  });

  group('S03-32 AC8: a long-press while the crosshair shows', () {
    for (final leave in ['Save', 'Back']) {
      testWidgets('S03-32 AC8: ends the crosshair and opens the form for the '
          'pressed spot; after $leave from the form, no crosshair', (
        tester,
      ) async {
        final map = await pumpRanch(tester);
        await startPlacing(tester);
        final spot = p(30.7512, -98.6813);
        map.surface.longPress(spot);
        await tester.pumpAndSettle();
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(find.text('30.75120, -98.68130'), findsOneWidget);
        if (leave == 'Save') {
          await choose(tester, typeField, 'Feeder');
          await save(tester);
          final saved = (await map.stored()).singleWhere(
            (f) => f.name == 'Feeder 2',
          );
          expect(
            saved.geometry,
            '{"type":"Point","coordinates":[-98.6813,30.7512]}',
          );
        } else {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        expect(find.byType(FeatureFormScreen), findsNothing);
        expect(find.byType(MapScreen), findsOneWidget);
        expect(crosshair, findsNothing);
        expect(find.byType(CrosshairBar), findsNothing);
        expect(addFab, findsOneWidget);
      });
    }
  });

  group('S03-32 AC10: the offline banner after a late network check', () {
    testWidgets('S03-32 AC10: a network check that answers "offline" after a '
        'tile has loaded from the network shows no banner', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      final later = map.app.network.answerLater = Completer<bool>();
      await map.pump(tester);
      await openMap(tester);
      expect(find.text(offlineBannerText), findsNothing);
      // A tile gets through on a weak signal; the check times out.
      map.surface.tilesRecovered();
      await tester.pump();
      later.complete(false);
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsNothing);
    });

    testWidgets('S03-32 AC10: really offline (the check answers before any '
        'tile loads), the banner shows and stays; it goes with the next tile '
        'from the network, with no failure needed in between', (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      final later = map.app.network.answerLater = Completer<bool>();
      await map.pump(tester);
      await openMap(tester);
      later.complete(false);
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text(offlineBannerText), findsOneWidget);
      map.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsNothing);
    });

    testWidgets('S03-32 AC10: after tiles loaded, failures still show the '
        'banner, and it goes once tiles load again (S03-8 AC8)', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      final later = map.app.network.answerLater = Completer<bool>();
      await map.pump(tester);
      await openMap(tester);
      map.surface.tilesRecovered();
      later.complete(false);
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsNothing);
      map.surface.tilesFailed();
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsOneWidget);
      map.surface.tilesRecovered();
      await tester.pumpAndSettle();
      expect(find.text(offlineBannerText), findsNothing);
    });
  });
}
