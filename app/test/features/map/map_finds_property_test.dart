// S04-4: the map finds the property. Where the Map tab and "Place on map"
// start (AC2), the property marker in the scene (AC3), the marker and the
// map's long-press and legend (AC4, the screen's side), the empty card
// (AC5) and when the camera moves on its own (AC6). With the fake surface.
// 2026-12-21 (S09-1, M4): the app bar's "Filters" and "Legend" are one
// "Layers" button on the map; "Legend" is a row in its sheet.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';

final addressPoint = GeoPoint(30.7509, -98.6754);
final placed = GeoPoint(30.75102, -98.67541);

final card = find.ancestor(
  of: find.text(emptyMapTitle),
  matching: find.byType(Card),
);
Finder inCard(Finder finder) => find.descendant(of: card, matching: finder);
final legendAction = find.byKey(const ValueKey('map-open-legend'));

/// Gives [property] an address in Llano and that address's point.
Future<Property> withAddressPoint(
  FeatureTestApp f,
  Property property, [
  GeoPoint? point,
]) => f.app.properties.update(
  property.id,
  PropertyFields.of(property).copyWith(
    addressStreet: '1234 County Road 102',
    addressCity: 'Llano',
    addressState: 'TX',
    addressZip: '78643',
    addressPoint: point ?? addressPoint,
  ),
);

/// The Map tab open on "Home Ranch", after [setUp] has stored what the
/// test needs; returns its camera.
Future<(FeatureTestApp, Property, FakeCameraView)> openMapWith(
  WidgetTester tester, [
  Future<void> Function(FeatureTestApp f, Property property)? setUp,
]) async {
  final f = FeatureTestApp();
  final property = await f.property('Home Ranch');
  await setUp?.call(f, property);
  await f.pump(tester);
  await openMapTab(tester);
  return (f, property, f.surface.camera!);
}

/// The texts of the card's buttons, in order.
List<String> cardButtons(WidgetTester tester) => [
  for (final button in tester.widgetList<ButtonStyleButton>(
    inCard(find.byWidgetPredicate((w) => w is ButtonStyleButton)),
  ))
    tester
        .widgetList<Text>(
          find.descendant(
            of: find.byWidget(button),
            matching: find.byType(Text),
          ),
        )
        .single
        .data!,
];

void main() {
  group('S04-4 AC2 AC3: where the Map tab starts, and the marker', () {
    testWidgets("S04-4 AC3: with only an address's point, the camera centers "
        'on it at propertyZoom (15), and the scene has one SceneProperty '
        'there, approximate', (tester) async {
      final (f, property, camera) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      expect(camera.moves, [CenterOn(addressPoint, propertyZoom)]);
      expect(f.surface.scene.properties, [
        SceneProperty(
          propertyId: property.id,
          name: 'Home Ranch',
          point: addressPoint,
          approximate: true,
        ),
      ]);
      expect(find.text(emptyMapTitle), findsNothing);
    });

    testWidgets('S04-4 AC3: with only a placed point, the camera centers on '
        'it at propertyZoom, and the marker is not approximate', (
      tester,
    ) async {
      final (f, property, camera) = await openMapWith(
        tester,
        (f, p) => f.app.properties.setMapPoint(p.id, placed),
      );
      expect(camera.moves, [CenterOn(placed, propertyZoom)]);
      expect(f.surface.scene.properties, [
        SceneProperty(
          propertyId: property.id,
          name: 'Home Ranch',
          point: placed,
          approximate: false,
        ),
      ]);
    });

    testWidgets("S04-4 AC3: a placed point and an address's: the placed one "
        '(D22)', (tester) async {
      final (f, _, camera) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.app.properties.setMapPoint(p.id, placed);
      });
      expect(camera.moves, [CenterOn(placed, propertyZoom)]);
      expect(f.surface.scene.properties.single.point, placed);
      expect(f.surface.scene.properties.single.approximate, isFalse);
    });

    testWidgets('S04-4 AC3: a property with a boundary has no marker, and '
        'the camera fits the boundary', (tester) async {
      final (f, _, camera) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.app.properties.setMapPoint(p.id, placed);
        await f.app.properties.setBoundary(p.id, rectangle);
      });
      expect(camera.moves, [FitToBounds(boundsOf(rectangle))]);
      expect(f.surface.scene.properties, isEmpty);
    });

    testWidgets('S04-4 AC2: features with a shape come before the map '
        'point; the marker still shows, with no boundary', (tester) async {
      final (f, _, camera) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.add(p.id, 'Plot', rectangle);
      });
      expect(camera.moves, [FitToBounds(boundsOf(rectangle))]);
      expect(f.surface.scene.properties.single.point, addressPoint);
    });

    testWidgets("S04-4 AC2: a boundary this version can't read falls through "
        'to the map point', (tester) async {
      final (f, _, camera) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.db.customStatement(
          'UPDATE properties SET boundary = ? WHERE id = ?',
          [collectionGeoJson, p.id],
        );
      });
      expect(camera.moves, [CenterOn(addressPoint, propertyZoom)]);
      expect(f.surface.scene.properties.single.point, addressPoint);
    });

    testWidgets('S04-4 AC2: with nothing at all, Texas', (tester) async {
      final (_, _, camera) = await openMapWith(tester);
      expect(camera.moves, [CenterOn(texasCenter, texasZoom)]);
    });
  });

  group('S04-4 AC2: where "Place on map" starts', () {
    Future<FakeCameraView> openPlaceOnMap(
      WidgetTester tester,
      Future<void> Function(FeatureTestApp f, Property property) setUp,
    ) async {
      final f = FeatureTestApp();
      final property = await f.property('Home Ranch');
      await setUp(f, property);
      await f.pump(tester);
      await pushTo(tester, '/properties/${property.id}/place-on-map');
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      return f.surface.camera!;
    }

    testWidgets("S04-4 AC2: with only an address's point, where mapStart "
        'says: centered on it at propertyZoom', (tester) async {
      final camera = await openPlaceOnMap(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      expect(camera.moves.first, CenterOn(addressPoint, propertyZoom));
    });

    testWidgets("S04-4 AC2: with a placed point (and an address's), at the "
        'placed point, at zoom 17 as before', (tester) async {
      final camera = await openPlaceOnMap(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.app.properties.setMapPoint(p.id, placed);
      });
      expect(camera.moves.first, CenterOn(placed, pointZoom));
    });

    testWidgets("S04-4 AC2: features come before the address's point, as on "
        'the Map tab', (tester) async {
      final camera = await openPlaceOnMap(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.add(p.id, 'Plot', rectangle);
      });
      expect(camera.moves.first, FitToBounds(boundsOf(rectangle)));
    });

    testWidgets("S04-4 AC2: a boundary comes before the address's point", (
      tester,
    ) async {
      final camera = await openPlaceOnMap(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.app.properties.setBoundary(p.id, rectangle);
      });
      expect(camera.moves.first, FitToBounds(boundsOf(rectangle)));
    });
  });

  group('S04-4 AC4: the marker on the screen', () {
    testWidgets('S04-4 AC4: a long-press on the marker reaches the map: the '
        'new point form opens there', (tester) async {
      final (f, _, _) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      expect(f.surface.surface.onLongPress, isNotNull);
      f.surface.longPress(addressPoint);
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75090, -98.67540'), findsOneWidget);
    });

    testWidgets('S04-4 AC4: the legend lists "Property location" while the '
        'marker shows, and not with a boundary', (tester) async {
      final (f, property, _) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      await openLegendFromLayers(tester);
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('legend-property-location'));
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text('Property location')),
        findsOneWidget,
      );
      expect(find.text(LegendTexts.empty), findsNothing);

      await f.app.properties.setBoundary(property.id, rectangle);
      await tester.pumpAndSettle();
      expect(f.surface.scene.properties, isEmpty);
      expect(row, findsNothing);
      expect(find.byKey(const ValueKey('legend-boundary')), findsOneWidget);
    });
  });

  group('S04-4 AC5: the empty card', () {
    // S04-11 AC1 replaced S04-4 AC5's address sentence: the card has none.
    testWidgets('S04-4 AC5, S04-11 AC1: with nothing, the card has its '
        'title, its sentence, then "Draw boundary", "Place on map" and "Add a '
        'point", "Add a point" last, and no sentence about the '
        'address', (tester) async {
      await openMapWith(tester);
      expect(card, findsOneWidget);
      expect(cardButtons(tester), [
        'Draw boundary',
        'Place on map',
        'Add a point',
      ]);
      expect(
        tester
            .widgetList<Text>(inCard(find.byType(Text)))
            .map((text) => text.data),
        [
          'Put your property on the map',
          'Draw your boundary or add a point, and the map will show it here.',
          'Draw boundary',
          'Place on map',
          'Add a point',
        ],
      );
      expect(inCard(find.textContaining('address')), findsNothing);
      expect(inCard(find.textContaining('suggestion')), findsNothing);
    });

    testWidgets('S04-4 AC5: "Place on map" opens '
        '/properties/<id>/place-on-map', (tester) async {
      final (_, property, _) = await openMapWith(tester);
      await tester.tap(inCard(find.text('Place on map')));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      final state = GoRouterState.of(
        tester.element(find.byType(PlaceOnMapScreen)),
      );
      expect(state.uri.path, '/properties/${property.id}/place-on-map');
    });

    testWidgets('S04-4 AC5: a feature whose shape this version can\'t read '
        'leaves the card', (tester) async {
      await openMapWith(
        tester,
        (f, p) => f.raw(
          'f-circle',
          p.id,
          type: 'foodPlot',
          geometry: collectionGeoJson,
          name: 'Round plot',
        ),
      );
      expect(card, findsOneWidget);
    });

    for (final (name, setUp)
        in <(String, Future<void> Function(FeatureTestApp, Property))>[
          ("an address's point", (f, p) => withAddressPoint(f, p)),
          (
            'a placed point',
            (f, p) => f.app.properties.setMapPoint(p.id, placed),
          ),
          (
            'a boundary',
            (f, p) => f.app.properties.setBoundary(p.id, rectangle),
          ),
          ('a feature', (f, p) => f.add(p.id, 'Plot', rectangle)),
        ]) {
      testWidgets('S04-4 AC5: with $name there is no card', (tester) async {
        await openMapWith(tester, setUp);
        expect(find.text(emptyMapTitle), findsNothing);
      });
    }

    testWidgets('S04-4 AC5: the card goes when a map point is set, and comes '
        'back when it is removed', (tester) async {
      final (f, property, _) = await openMapWith(tester);
      expect(card, findsOneWidget);
      await f.app.properties.setMapPoint(property.id, placed);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      await f.app.properties.clearMapPoint(property.id);
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
    });
  });

  group('S04-4 AC6: when the camera moves on its own', () {
    testWidgets('S04-4 AC6: with no boundary and no feature, the camera goes '
        'where mapStart says when the map point is set, moved or removed', (
      tester,
    ) async {
      final (f, property, camera) = await openMapWith(tester);
      expect(camera.moves, [CenterOn(texasCenter, texasZoom)]);

      await f.app.properties.setMapPoint(property.id, placed);
      await tester.pumpAndSettle();
      expect(camera.moves.last, CenterOn(placed, propertyZoom));

      final moved = GeoPoint(30.76, -98.68);
      await f.app.properties.setMapPoint(property.id, moved);
      await tester.pumpAndSettle();
      expect(camera.moves.last, CenterOn(moved, propertyZoom));

      // The placed point removed: the address's point, then Texas.
      await withAddressPoint(f, (await f.app.properties.getById(property.id))!);
      await tester.pumpAndSettle();
      expect(camera.moves.last, CenterOn(moved, propertyZoom));
      await f.app.properties.clearMapPoint(property.id);
      await tester.pumpAndSettle();
      expect(camera.moves.last, CenterOn(addressPoint, propertyZoom));
      await f.app.properties.clearAddressPoint(property.id);
      await tester.pumpAndSettle();
      expect(camera.moves.last, CenterOn(texasCenter, texasZoom));
      expect(camera.moves, hasLength(5));

      // Something else about the property changes: no move.
      await f.app.properties.update(
        property.id,
        PropertyFields.of((await f.app.properties.getById(property.id))!)
            .copyWith(name: 'Renamed'),
      );
      await tester.pumpAndSettle();
      expect(camera.moves, hasLength(5));
    });

    testWidgets('S04-4 AC6: "Place on map" saved from the card moves the '
        "Map tab's camera to the placed point", (tester) async {
      final (f, _, camera) = await openMapWith(tester);
      await tester.tap(inCard(find.text('Place on map')));
      await tester.pumpAndSettle();
      final placeCamera = f.surface.camera!;
      expect(placeCamera, isNot(same(camera)));
      placeCamera.apply(CenterOn(GeoPoint(30.51234, -98.43219), 15));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsNothing);
      expect(find.byType(MapScreen), findsOneWidget);
      expect(
        camera.moves.last,
        CenterOn(GeoPoint(30.51234, -98.43219), propertyZoom),
      );
      expect(card, findsNothing);
    });

    testWidgets('S04-4 AC6: with a feature with a shape, or a boundary, a '
        'map point set, moved or removed never moves the camera', (
      tester,
    ) async {
      for (final shaped in [
        (FeatureTestApp f, Property p) => f.add(p.id, 'Plot', rectangle),
        (FeatureTestApp f, Property p) =>
            f.app.properties.setBoundary(p.id, rectangle),
      ]) {
        final (f, property, camera) = await openMapWith(tester, shaped);
        expect(camera.moves, [FitToBounds(boundsOf(rectangle))]);
        await f.app.properties.setMapPoint(property.id, placed);
        await tester.pumpAndSettle();
        await f.app.properties.setMapPoint(property.id, GeoPoint(30.7, -98.7));
        await tester.pumpAndSettle();
        await f.app.properties.clearMapPoint(property.id);
        await tester.pumpAndSettle();
        expect(camera.moves, [FitToBounds(boundsOf(rectangle))]);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('S04-4 AC6: adding, moving or deleting a feature never moves '
        'the camera', (tester) async {
      final (f, property, camera) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      expect(camera.moves, [CenterOn(addressPoint, propertyZoom)]);
      final feeder = await f.feeder(property.id, 'Feeder 1');
      await tester.pumpAndSettle();
      await f.features.setGeometry(
        feeder.info.id,
        toGeoJson(PointGeometry(GeoPoint(30.70, -98.60))),
      );
      await tester.pumpAndSettle();
      await f.features.softDelete(feeder.info.id);
      await tester.pumpAndSettle();
      expect(camera.moves, [CenterOn(addressPoint, propertyZoom)]);

      // On a property with nothing: the card goes and comes back, and the
      // camera stays.
      await tester.pumpWidget(const SizedBox());
      final (g, other, otherCamera) = await openMapWith(tester);
      final plot = await g.features.add(
        other.id,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: 'Plot',
          geometry: toGeoJson(rectangle),
        ),
      );
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      await g.features.softDelete(plot.info.id);
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(otherCamera.moves, [CenterOn(texasCenter, texasZoom)]);
    });

    testWidgets('S04-4 AC6: the boundary deleted still moves the camera '
        '(S03-12 AC7), now to the map point', (tester) async {
      final (f, property, camera) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.app.properties.setBoundary(p.id, rectangle);
      });
      expect(camera.moves, [FitToBounds(boundsOf(rectangle))]);
      await f.app.properties.clearBoundary(property.id);
      await tester.pumpAndSettle();
      expect(camera.moves.last, CenterOn(addressPoint, propertyZoom));
    });
  });
}
