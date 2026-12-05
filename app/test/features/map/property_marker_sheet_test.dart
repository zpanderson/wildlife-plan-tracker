// S04-18: the property marker's sheet on its own map (MAP-14, D29). A tap
// on the marker opens a sheet with the property's name, where its point
// came from and "Place on map" (AC1); while a tool runs the marker takes no
// taps (AC2); on the real surface a screen reader reads the marker as a
// button of its own, apart from the map's credit (AC3, observation 57).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/property_marker.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/property_marker_sheet.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show addFab;
import 'draw_shapes_test.dart'
    show editBar, drawingBar, sheetButton, startDrawing, tapBar;
import 'map_finds_property_test.dart'
    show addressPoint, openMapWith, placed, withAddressPoint;
import 'map_screen_round9a_qa_test.dart' show bundledCredit;

Finder get markerSheet => find.byType(PropertyMarkerSheet);

Finder inSheet(Finder finder) =>
    find.descendant(of: markerSheet, matching: finder);

Finder get placeOnMapButton =>
    inSheet(find.widgetWithText(FilledButton, placeOnMapLabel));

/// What a screen reader hears for Home Ranch's marker (S04-13 AC2).
const markerLabel = '$propertyLocationLabel, Home Ranch';

/// The Map tab on Home Ranch with a placed point, its marker's sheet open.
Future<(FeatureTestApp, Property)> openSheet(WidgetTester tester) async {
  final (f, property, _) = await openMapWith(
    tester,
    (f, p) => f.app.properties.setMapPoint(p.id, placed),
  );
  f.surface.tapProperty(property.id);
  await tester.pumpAndSettle();
  expect(markerSheet, findsOneWidget);
  return (f, property);
}

void main() {
  group('S04-18 AC1: a tap on the marker opens its sheet', () {
    testWidgets('S04-18 AC1: a placed point: the property\'s name, "Placed '
        'on the map" and "Place on map"', (tester) async {
      await openSheet(tester);
      expect(inSheet(find.text('Home Ranch')), findsOneWidget);
      expect(inSheet(find.text('Placed on the map')), findsOneWidget);
      expect(placeOnMapButton, findsOneWidget);
      expect(find.byType(MapScreen), findsOneWidget);
    });

    testWidgets('S04-18 AC1: an address\'s point: "From the address '
        '(approximate)"', (tester) async {
      final (f, property, _) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      expect(f.surface.scene.properties.single.point, addressPoint);
      f.surface.tapProperty(property.id);
      await tester.pumpAndSettle();
      expect(inSheet(find.text('Home Ranch')), findsOneWidget);
      expect(
        inSheet(find.text('From the address (approximate)')),
        findsOneWidget,
      );
      expect(placeOnMapButton, findsOneWidget);
    });

    testWidgets('S04-18 AC1: "Place on map" closes the sheet and opens that '
        'route for the property', (tester) async {
      await openSheet(tester);
      await tester.tap(placeOnMapButton);
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      // Back leads to the map, with no sheet.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(MapScreen), findsOneWidget);
      expect(markerSheet, findsNothing);
    });

    testWidgets('S04-18 AC1: closing the sheet opens nothing', (tester) async {
      await openSheet(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
    });

    testWidgets('S04-18 AC1: the sheet follows the property: a new name '
        'shows, and it closes when the point is removed', (tester) async {
      final (f, property) = await openSheet(tester);
      await f.app.properties.update(
        property.id,
        PropertyFields.of((await f.app.properties.getById(property.id))!)
            .copyWith(name: 'Home Ranch North'),
      );
      await tester.pumpAndSettle();
      expect(inSheet(find.text('Home Ranch North')), findsOneWidget);

      await f.app.properties.clearMapPoint(property.id);
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-18 AC1: S04-4 AC4 stands for the long-press: on the '
        'marker it reaches the map and opens the new point form there', (
      tester,
    ) async {
      final (f, _, _) = await openMapWith(
        tester,
        (f, p) => f.app.properties.setMapPoint(p.id, placed),
      );
      expect(f.surface.surface.onPropertyTap, isNotNull);
      f.surface.longPress(placed);
      await tester.pumpAndSettle();
      expect(markerSheet, findsNothing);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75102, -98.67541'), findsOneWidget);
    });
  });

  group('S04-18 AC2: no marker taps while a tool runs', () {
    Future<(FeatureTestApp, Property)> placedMap(
      WidgetTester tester, {
      bool withRoute = false,
    }) async {
      final (f, property, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setMapPoint(p.id, placed);
        if (withRoute) {
          await f.add(
            p.id,
            'Route',
            LineGeometry([gp(30.751, -98.676), gp(30.752, -98.674)]),
          );
        }
      });
      expect(f.surface.surface.onPropertyTap, isNotNull);
      return (f, property);
    }

    testWidgets('S04-18 AC2: while drawing, the marker takes no taps, and a '
        'tap on it adds a point', (tester) async {
      final (f, _) = await placedMap(tester);
      await startDrawing(tester, 'Line');
      expect(drawingBar, findsOneWidget);
      expect(f.surface.surface.onPropertyTap, isNull);
      expect(() => f.surface.tapProperty('any'), throwsStateError);
      f.surface.tap(placed);
      await tester.pump();
      expect(f.surface.scene.handles.single.point, placed);
      expect(markerSheet, findsNothing);
      // Once drawing ends, the marker takes taps again.
      await tapBar(tester, 'Cancel');
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(drawingBar, findsNothing);
      expect(f.surface.surface.onPropertyTap, isNotNull);
    });

    testWidgets('S04-18 AC2: during a shape edit the marker takes no taps', (
      tester,
    ) async {
      final (f, _) = await placedMap(tester, withRoute: true);
      final id = f.surface.scene.lines.single.featureId;
      await sheetButton(tester, f, id, 'Edit shape');
      expect(editBar, findsOneWidget);
      expect(f.surface.surface.onPropertyTap, isNull);
      await tapBar(tester, 'Cancel');
      expect(f.surface.surface.onPropertyTap, isNotNull);
    });

    testWidgets('S04-18 AC2: during "Move" the marker takes no taps', (
      tester,
    ) async {
      late String feederId;
      final (f, _, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setMapPoint(p.id, placed);
        feederId = (await f.feeder(p.id, 'Feeder 4')).id;
      });
      await sheetButton(tester, f, feederId, 'Move');
      expect(f.surface.surface.onPropertyTap, isNull);
      expect(markerSheet, findsNothing);
    });

    testWidgets('S04-18 AC2: while the crosshair of "Point at the center of '
        'the map" shows, the marker takes no taps', (tester) async {
      final (f, _) = await placedMap(tester);
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('map-crosshair')), findsOneWidget);
      expect(f.surface.surface.onPropertyTap, isNull);
    });
  });

  group('S04-18 AC3: the marker on the real surface, for a screen '
      'reader', () {
    Future<FeatureTestApp> realMap(WidgetTester tester) async {
      final f = FeatureTestApp();
      final property = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(property.id, placed);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            // No fake surface: flutter_map draws the map.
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

    testWidgets('S04-18 AC3: with no tool running, the marker is a button of '
        'its own, "Property location, Home Ranch", apart from the credit, and '
        'its tap action opens the sheet', (tester) async {
      final semantics = tester.ensureSemantics();
      await realMap(tester);
      final node = tester.getSemantics(find.bySemanticsLabel(markerLabel));
      expect(node.label, markerLabel, reason: 'read alone, without the credit');
      expect(
        node,
        matchesSemantics(
          label: markerLabel,
          isButton: true,
          hasTapAction: true,
        ),
      );
      // The credit is read on its own node, which isn't the marker's.
      final credit = tester.getSemantics(
        find.bySemanticsLabel(RegExp(RegExp.escape(bundledCredit()))),
      );
      expect(credit.id, isNot(node.id));
      expect(credit.label, isNot(contains(propertyLocationLabel)));

      tester.semantics.tap(find.semantics.byLabel(markerLabel));
      await tester.pumpAndSettle();
      expect(markerSheet, findsOneWidget);
      expect(inSheet(find.text('Placed on the map')), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('S04-18 AC3: while a tool runs, the marker is read as in '
        'v0.3.1, together with the credit, and is no button', (tester) async {
      final semantics = tester.ensureSemantics();
      await realMap(tester);
      await startDrawing(tester, 'Line');
      expect(drawingBar, findsOneWidget);
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp(RegExp.escape(markerLabel))),
      );
      expect(node.label, startsWith('$markerLabel\n'));
      expect(node.label, contains(bundledCredit()));
      expect(node.getSemanticsData().flagsCollection.isButton, isFalse);
      semantics.dispose();
    });
  });
}
