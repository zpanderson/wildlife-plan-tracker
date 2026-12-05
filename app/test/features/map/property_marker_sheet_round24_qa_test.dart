// QA round 24 (S04-18): the property marker's sheet on its own map. Edge
// cases the criteria imply: the sheet follows the property live (a point
// from the address becomes a placed one, a boundary takes the marker's
// place, another property becomes current); "Place on map" opens the
// route of the sheet's property; a very long name; the marker while a
// position is being found; and, on the real surface, a tap on the marker
// with no tool and while drawing.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/property_marker.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/property_marker_sheet.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import 'add_point_test.dart' show PointTestApp, openMap, pointAtMyLocation;
import 'draw_shapes_test.dart'
    show barButton, drawingBar, enabled, rectangleTaps, startDrawing, tapBar;
import 'map_finds_property_test.dart'
    show addressPoint, openMapWith, placed, withAddressPoint;
import 'map_position_test.dart' show answerWith, expectNothingShown, finding;

Finder get markerSheet => find.byType(PropertyMarkerSheet);

Finder inSheet(Finder finder) =>
    find.descendant(of: markerSheet, matching: finder);

Finder get placeOnMapButton =>
    inSheet(find.widgetWithText(FilledButton, placeOnMapLabel));

/// The Map tab with the real surface (flutter_map) on "Home Ranch", whose
/// point is placed.
Future<FeatureTestApp> realMap(WidgetTester tester) async {
  final f = FeatureTestApp();
  final property = await f.property('Home Ranch');
  await f.app.properties.setMapPoint(property.id, placed);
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
  expect(find.byType(PropertyMarker), findsOneWidget);
  return f;
}

/// A tap the real map hears once it has waited for a second tap.
Future<void> tapAndWait(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  group('QA S04-18 AC1: the sheet follows the property', () {
    testWidgets('QA S04-18 AC1: an address\'s point placed on the map while '
        'the sheet is open reads "Placed on the map" at once', (tester) async {
      final (f, property, _) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      f.surface.tapProperty(property.id);
      await tester.pumpAndSettle();
      expect(
        inSheet(find.text('From the address (approximate)')),
        findsOneWidget,
      );
      await f.app.properties.setMapPoint(property.id, placed);
      await tester.pumpAndSettle();
      expect(inSheet(find.text('Placed on the map')), findsOneWidget);
      expect(
        inSheet(find.text('From the address (approximate)')),
        findsNothing,
      );
      expect(f.surface.scene.properties.single.point, placed);
    });

    testWidgets('QA S04-18 AC1: a readable boundary stored while the sheet '
        'is open takes the marker\'s place, and the sheet closes', (
      tester,
    ) async {
      final (f, property, _) = await openMapWith(
        tester,
        (f, p) => f.app.properties.setMapPoint(p.id, placed),
      );
      f.surface.tapProperty(property.id);
      await tester.pumpAndSettle();
      expect(markerSheet, findsOneWidget);

      // As drawing the boundary saves it (S03-12).
      await f.app.properties.setBoundary(
        property.id,
        AreaGeometry.ring(rectangleTaps),
      );
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(tester.takeException(), isNull);
      expect(f.surface.scene.properties, isEmpty);
      expect(f.surface.scene.boundary, isNotEmpty);
      expect(find.byType(PlaceOnMapScreen), findsNothing);
    });

    testWidgets('QA S04-18 AC1: another property becoming current closes the '
        'sheet, and nothing opens (S04-5 AC4)', (tester) async {
      late Property creek;
      final (f, home, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setMapPoint(p.id, placed);
        creek = await f.app.addProperty('Creek Place');
      });
      f.surface.tapProperty(home.id);
      await tester.pumpAndSettle();
      expect(markerSheet, findsOneWidget);

      await f.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-18 AC1: "Place on map"', () {
    testWidgets('QA S04-18 AC1: it opens the route of the sheet\'s property, '
        'with two properties stored', (tester) async {
      late Property creek;
      final (f, home, _) = await openMapWith(tester, (f, p) async {
        creek = await f.app.addProperty('Creek Place');
        await f.app.properties.setMapPoint(creek.id, gp(30.5, -98.5));
        await f.app.properties.setMapPoint(p.id, placed);
        // Home Ranch, added first, is made current again.
        await f.app.setLastProperty(p.id);
      });
      f.surface.tapProperty(home.id);
      await tester.pumpAndSettle();
      expect(inSheet(find.text('Home Ranch')), findsOneWidget);
      await tester.tap(placeOnMapButton);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PlaceOnMapScreen>(find.byType(PlaceOnMapScreen))
            .propertyId,
        home.id,
      );
      expect(locationOf(tester), AppRoutes.placeOnMap(home.id));
      expect(home.id, isNot(creek.id));
    });

    testWidgets('QA S04-18 AC1: a very long name shows in full at 320 dp '
        'and 2.0x text, and "Place on map" can be reached and tapped', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // 100 characters, the most a name may have.
      final longName = 'The Very Long Name of a Ranch ' * 3 + 'on the Rio';
      final (f, property, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.update(
          p.id,
          PropertyFields.of(p).copyWith(name: longName),
        );
        await f.app.properties.setMapPoint(p.id, placed);
      });
      f.surface.tapProperty(property.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'no overflow');
      final name = tester.widget<Text>(
        find.byKey(const ValueKey('property-marker-name')),
      );
      expect(name.data, longName);
      expect(name.maxLines, isNull);
      expect(name.overflow, isNull);
      await tester.ensureVisible(placeOnMapButton);
      await tester.pumpAndSettle();
      expect(placeOnMapButton.hitTestable(), findsOneWidget);
      await tester.tap(placeOnMapButton);
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
    });

    for (final dark in [false, true]) {
      testWidgets('QA S04-18 AC1: the sheet meets the tap target and text '
          'contrast guidelines (${dark ? 'dark' : 'light'} theme)', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final handle = tester.ensureSemantics();
        final (f, property, _) = await openMapWith(
          tester,
          (f, p) => withAddressPoint(f, p),
        );
        f.surface.tapProperty(property.id);
        await tester.pumpAndSettle();
        expect(markerSheet, findsOneWidget);
        expect(
          Theme.of(tester.element(markerSheet)).brightness,
          dark ? Brightness.dark : Brightness.light,
        );
        expect(
          tester.getSize(placeOnMapButton).height,
          greaterThanOrEqualTo(48),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });

  group('QA S04-18: the marker while a position is being found', () {
    testWidgets('QA S04-18 (as built): while "Point at my location" waits, '
        'the marker opens its sheet, as a feature does; the fix that comes '
        'with the sheet up opens no form (S04-30 AC1)', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.app.properties.setMapPoint(property.id, addressPoint);
      await map.pump(tester);
      await openMap(tester);
      await pointAtMyLocation(tester);
      expect(finding, findsOneWidget);
      expect(map.surface.surface.onPropertyTap, isNotNull);

      map.surface.tapProperty(property.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(markerSheet, findsOneWidget);
      await answerWith(
        tester,
        map,
        const LocationFound(
          latitude: 30.751024,
          longitude: -98.675413,
          accuracyMeters: 8,
        ),
      );
      expect(markerSheet, findsOneWidget);
      expectNothingShown();
      expect(finding, findsNothing);
      expect(await map.stored(), isEmpty);
    });

    testWidgets('QA S04-18 (as built, observation 93): while "Go to my '
        'location" waits, the marker opens its sheet; the fix that comes '
        'with the sheet up is not dropped: the camera moves and the dot is '
        'drawn behind the sheet', (tester) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.app.properties.setMapPoint(property.id, addressPoint);
      await map.pump(tester);
      await openMap(tester);
      await tester.tap(find.byTooltip('Go to my location'));
      await tester.pump();
      expect(map.location.calls, 1);
      expect(map.surface.surface.onPropertyTap, isNotNull);

      map.surface.tapProperty(property.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(markerSheet, findsOneWidget);
      final moves = map.surface.camera!.moves.length;
      map.location.answer(
        const LocationFound(
          latitude: 30.6,
          longitude: -98.6,
          accuracyMeters: 8,
        ),
      );
      await tester.pumpAndSettle();
      expect(markerSheet, findsOneWidget);
      expect(map.surface.scene.myLocation, gp(30.6, -98.6));
      expect(map.surface.camera!.moves.length, moves + 1);
    });
  });

  group('QA S04-18 AC1, AC2: the real surface', () {
    testWidgets('QA S04-18 AC1: a tap on the marker opens its sheet once the '
        'map has waited for a second tap', (tester) async {
      await realMap(tester);
      await tapAndWait(tester, tester.getCenter(find.byType(PropertyMarker)));
      expect(markerSheet, findsOneWidget);
      expect(inSheet(find.text('Placed on the map')), findsOneWidget);
    });

    testWidgets('QA S04-18 AC2: while drawing, a tap on the marker adds a '
        'point and opens no sheet', (tester) async {
      await realMap(tester);
      await startDrawing(tester, 'Line');
      expect(drawingBar, findsOneWidget);
      expect(enabled(tester, barButton('Undo')), isFalse);
      await tapAndWait(tester, tester.getCenter(find.byType(PropertyMarker)));
      expect(markerSheet, findsNothing);
      expect(enabled(tester, barButton('Undo')), isTrue);
      await tapBar(tester, 'Cancel');
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(drawingBar, findsNothing);
      // The marker takes taps again.
      await tapAndWait(tester, tester.getCenter(find.byType(PropertyMarker)));
      expect(markerSheet, findsOneWidget);
    });

    testWidgets('QA S04-18 AC1: a long-press on the marker reaches the map '
        'and opens the new point form, not the sheet', (tester) async {
      await realMap(tester);
      await tester.longPressAt(tester.getCenter(find.byType(PropertyMarker)));
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
    });
  });

  group('QA S04-18: the overview tests\' discriminator', () {
    testWidgets('QA S04-18: the property map passes onLongPress whatever runs '
        '(no tool, drawing), so "onLongPress != null" names only property '
        'maps in overview_map_test.dart', (tester) async {
      final (f, _, _) = await openMapWith(
        tester,
        (f, p) => f.app.properties.setMapPoint(p.id, placed),
      );
      expect(f.surface.surface.onLongPress, isNotNull);
      expect(f.surface.surface.onPropertyTap, isNotNull);
      await startDrawing(tester, 'Area');
      expect(f.surface.surface.onLongPress, isNotNull);
      expect(f.surface.surface.onPropertyTap, isNull);
    });
  });
}
