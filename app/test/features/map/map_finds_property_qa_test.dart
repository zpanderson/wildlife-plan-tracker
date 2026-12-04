// QA, Sprint 4 round 2: S04-4 edge cases the criteria imply, with the fake
// surface.
//
// - AC6 and AC3: the property changes (A with an address's point, B with a
//   placed point, C with nothing): the camera and the marker follow;
// - AC6: a map point set while the filters hide every feature never moves
//   the camera, and no card shows;
// - AC3, AC5 and AC2: a placed point this version can't read, with an
//   address's point stored, is not replaced by the address's (S04-2 AC4):
//   no marker, the card shows, and "Place on map" doesn't start there;
// - AC4: the legend lists "Property location" beside the features'.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/feature_helpers.dart';

final _addressPoint = GeoPoint(30.7509, -98.6754);
final _placed = GeoPoint(26.30, -98.16);

/// A placed point a newer build might write: json_valid, not a point.
const _unreadablePlaced = '{"type":"Curve","coordinates":[]}';

Future<Property> _withAddressPoint(FeatureTestApp f, Property property) =>
    f.app.properties.update(
      property.id,
      PropertyFields.of(property).copyWith(
        addressStreet: '1234 County Road 102',
        addressCity: 'Llano',
        addressState: 'TX',
        addressZip: '78643',
        addressPoint: _addressPoint,
      ),
    );

final _card = find.ancestor(
  of: find.text(emptyMapTitle),
  matching: find.byType(Card),
);

void main() {
  testWidgets('QA S04-4 AC6, AC3: when the current property changes, the '
      "camera goes where mapStart says for the new one (its address's point "
      'or placed point at propertyZoom, or Texas), and the marker follows', (
    tester,
  ) async {
    final f = FeatureTestApp();
    final a = await _withAddressPoint(f, await f.app.addProperty('Alpha'));
    final b = await f.app.addProperty('Bravo');
    await f.app.properties.setMapPoint(b.id, _placed);
    final c = await f.app.addProperty('Charlie');
    await f.app.setLastProperty(a.id);
    await f.pump(tester);
    await openMapTab(tester);
    expect(f.surface.camera!.moves.last, CenterOn(_addressPoint, propertyZoom));
    expect(f.surface.scene.properties.single.approximate, isTrue);

    await f.app.setLastProperty(b.id);
    await tester.pumpAndSettle();
    expect(f.surface.camera!.moves.last, CenterOn(_placed, propertyZoom));
    expect(f.surface.scene.properties, [
      SceneProperty(
        propertyId: b.id,
        name: 'Bravo',
        point: _placed,
        approximate: false,
      ),
    ]);
    expect(_card, findsNothing);

    await f.app.setLastProperty(c.id);
    await tester.pumpAndSettle();
    expect(f.surface.camera!.moves.last, CenterOn(texasCenter, texasZoom));
    expect(f.surface.scene.properties, isEmpty);
    expect(_card, findsOneWidget);

    await f.app.setLastProperty(a.id);
    await tester.pumpAndSettle();
    expect(f.surface.camera!.moves.last, CenterOn(_addressPoint, propertyZoom));
    expect(f.surface.scene.properties.single.propertyId, a.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA S04-4 AC6, AC5: with every feature hidden by the filters, '
      'a map point set or removed never moves the camera (it fits every '
      'feature), the marker shows and goes, and no card shows', (tester) async {
    final f = FeatureTestApp();
    final property = await f.property('Home Ranch');
    await f.feeder(property.id, 'Feeder 1', at: GeoPoint(30.70, -98.60));
    await f.feeder(property.id, 'Feeder 2', at: GeoPoint(30.80, -98.70));
    // No entry in 2024: the year filter hides both.
    await MapFilterStore(f.app.settings)
        .save(property.id, MapFilter(year: 2024));
    await f.pump(tester);
    await openMapTab(tester);
    final camera = f.surface.camera!;
    final first = camera.moves.single;
    expect(first, isA<FitToBounds>());
    expect(_card, findsNothing);

    await f.app.properties.setMapPoint(property.id, _placed);
    await tester.pumpAndSettle();
    expect(f.surface.scene.properties.single.point, _placed);
    await f.app.properties.clearMapPoint(property.id);
    await tester.pumpAndSettle();
    expect(f.surface.scene.properties, isEmpty);
    expect(camera.moves, [first]);
    expect(_card, findsNothing);
  });

  testWidgets('QA S04-4 AC3, AC5 (S04-2 AC4): a placed point this version '
      "can't read is not replaced by the address's: no marker, the camera "
      'at Texas and the card with "Place on map"', (tester) async {
    final f = FeatureTestApp();
    final property = await _withAddressPoint(f, await f.property('Home Ranch'));
    await f.db.customStatement(
      'UPDATE properties SET map_point = ? WHERE id = ?',
      [_unreadablePlaced, property.id],
    );
    await f.pump(tester);
    await openMapTab(tester);
    expect(f.surface.camera!.moves, [CenterOn(texasCenter, texasZoom)]);
    expect(f.surface.scene.properties, isEmpty);
    expect(_card, findsOneWidget);
    expect(
      find.descendant(of: _card, matching: find.text('Place on map')),
      findsOneWidget,
    );
    // Nothing was rewritten.
    final stored = (await f.app.properties.getById(property.id))!;
    expect(stored.mapPoint, _unreadablePlaced);
    expect(stored.addressPoint, isNotNull);
  });

  testWidgets('QA S04-4 AC2 (S04-2 AC4): "Place on map" with a placed '
      "point this version can't read and an address's point starts at "
      "Texas, not at the address's point", (tester) async {
    final f = FeatureTestApp();
    final property = await _withAddressPoint(f, await f.property('Home Ranch'));
    await f.db.customStatement(
      'UPDATE properties SET map_point = ? WHERE id = ?',
      [_unreadablePlaced, property.id],
    );
    await f.pump(tester);
    await pushTo(tester, '/properties/${property.id}/place-on-map');
    expect(find.byType(PlaceOnMapScreen), findsOneWidget);
    expect(f.surface.camera!.moves.first, CenterOn(texasCenter, texasZoom));
  });

  testWidgets('QA S04-4 AC4: the legend lists "Property location" after the '
      "features' rows and the marker's own picture, while the marker shows "
      'beside visible features', (tester) async {
    final f = FeatureTestApp();
    final property = await _withAddressPoint(f, await f.property('Home Ranch'));
    await f.feeder(property.id, 'Feeder 1');
    await f.pump(tester);
    await openMapTab(tester);
    await tester.tap(find.byTooltip(LegendTexts.action));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('legend-property-location'));
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('Property location')),
      findsOneWidget,
    );
    expect(find.text('Supplemental food'), findsWidgets);
    expect(
      tester.getTopLeft(row).dy,
      greaterThan(tester.getTopLeft(find.text('Supplemental food').last).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
