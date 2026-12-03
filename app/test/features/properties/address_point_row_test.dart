// S04-2 AC7: Property details' map point row with an address's point.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

final addressPoint = GeoPoint(30.7509, -98.6754);
final placed = GeoPoint(30.75102, -98.67541);

Finder row() => find.byKey(const ValueKey('map-point-row'));
Finder placeButton() => find.byKey(const ValueKey('place-on-map-button'));
Finder locationButton() => find.byKey(const ValueKey('use-my-location-button'));
Finder removeButton() => find.byKey(const ValueKey('remove-map-point-button'));

String rowValue(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('map-point-value'))).data!;

String? rowSource(WidgetTester tester) {
  final source = find.byKey(const ValueKey('map-point-source'));
  return source.evaluate().isEmpty ? null : tester.widget<Text>(source).data;
}

/// A property with an address in Llano and that address's point.
Future<(FeatureTestApp, Property)> setUpApp(WidgetTester tester) async {
  useScreenSize(tester, height: 2000);
  final f = FeatureTestApp();
  final created = await f.property('Home Ranch');
  final property = await f.app.properties.update(
    created.id,
    PropertyFields.of(created).copyWith(
      addressStreet: '1234 County Road 102',
      addressCity: 'Llano',
      addressState: 'TX',
      addressZip: '78643',
      addressPoint: addressPoint,
    ),
  );
  return (f, property);
}

Future<void> openDetails(WidgetTester tester, FeatureTestApp f) async {
  await f.pump(tester);
  await tapHomeMenu(tester, 'Property details');
  expect(find.byType(PropertyDetailsScreen), findsOneWidget);
  await tester.ensureVisible(row());
  await tester.pumpAndSettle();
}

Future<Property> stored(FeatureTestApp f, String id) async =>
    (await f.app.properties.getById(id))!;

void main() {
  testWidgets("S04-2 AC7: with only an address's point: the point, \"From "
      'the address (approximate)", and "Place on map", "Use my current '
      'location" and "Remove"', (tester) async {
    final (f, _) = await setUpApp(tester);
    await openDetails(tester, f);
    expect(rowValue(tester), '30.75090, -98.67540');
    expect(rowSource(tester), 'From the address (approximate)');
    expect(
      find.descendant(of: placeButton(), matching: find.text('Place on map')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: locationButton(),
        matching: find.text('Use my current location'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: removeButton(), matching: find.text('Remove')),
      findsOneWidget,
    );
  });

  testWidgets('S04-2 AC7: "Remove" clears the address\'s point and keeps the '
      'address; the row then says "Not placed"', (tester) async {
    final (f, property) = await setUpApp(tester);
    await openDetails(tester, f);
    await tapVisible(tester, removeButton());
    final after = await stored(f, property.id);
    expect(after.addressPoint, isNull);
    expect(after.addressStreet, '1234 County Road 102');
    expect(after.addressCity, 'Llano');
    expect(after.addressState, 'TX');
    expect(after.addressZip, '78643');
    expect(after.mapPoint, isNull);
    expect(rowValue(tester), 'Not placed');
    expect(rowSource(tester), isNull);
    expect(removeButton(), findsNothing);
  });

  testWidgets('S04-2 AC7: "Use my current location" stores a placed point, '
      'and the row says "Placed on the map"; the address\'s point is kept', (
    tester,
  ) async {
    final (f, property) = await setUpApp(tester);
    f.location.result = const LocationFound(
      latitude: 30.600001,
      longitude: -98.400004,
      accuracyMetres: 8,
    );
    await openDetails(tester, f);
    await tapVisible(tester, locationButton());
    final after = await stored(f, property.id);
    expect(
      after.mapPoint,
      '{"type":"Point","coordinates":[-98.400004,30.600001]}',
    );
    expect(after.addressPoint, toGeoJson(PointGeometry(addressPoint)));
    expect(rowValue(tester), '30.60000, -98.40000');
    expect(rowSource(tester), 'Placed on the map');
  });

  testWidgets('S04-2 AC7: "Place on map" stores a placed point, and the row '
      'says "Placed on the map"', (tester) async {
    final (f, property) = await setUpApp(tester);
    await openDetails(tester, f);
    await tapVisible(tester, placeButton());
    expect(find.byType(PlaceOnMapScreen), findsOneWidget);
    f.surface.camera!.apply(CentreOn(GeoPoint(30.51234, -98.43219), 15));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final after = await stored(f, property.id);
    expect(
      after.mapPoint,
      '{"type":"Point","coordinates":[-98.43219,30.51234]}',
    );
    expect(after.addressPoint, toGeoJson(PointGeometry(addressPoint)));
    await tester.ensureVisible(row());
    expect(rowValue(tester), '30.51234, -98.43219');
    expect(rowSource(tester), 'Placed on the map');
  });

  testWidgets("S04-2 AC7: with a placed point and an address's point stored, "
      '"Remove" removes the placed one and the row shows the address\'s, '
      '"From the address (approximate)"', (tester) async {
    final (f, property) = await setUpApp(tester);
    await f.app.properties.setMapPoint(property.id, placed);
    await openDetails(tester, f);
    expect(rowValue(tester), '30.75102, -98.67541');
    expect(rowSource(tester), 'Placed on the map');

    await tapVisible(tester, removeButton());
    final after = await stored(f, property.id);
    expect(after.mapPoint, isNull);
    expect(after.addressPoint, toGeoJson(PointGeometry(addressPoint)));
    expect(rowValue(tester), '30.75090, -98.67540');
    expect(rowSource(tester), 'From the address (approximate)');
    expect(removeButton(), findsOneWidget);

    // A second "Remove" clears the address's point.
    await tapVisible(tester, removeButton());
    expect((await stored(f, property.id)).addressPoint, isNull);
    expect(rowValue(tester), 'Not placed');
  });

  testWidgets('S04-2 AC7: with a boundary, "From the property boundary" and '
      'no buttons, whatever points are stored', (tester) async {
    final (f, property) = await setUpApp(tester);
    await f.app.properties.setBoundary(property.id, rectangle);
    await openDetails(tester, f);
    for (final withPlaced in [false, true]) {
      if (withPlaced) {
        await f.app.properties.setMapPoint(property.id, placed);
        await tester.pumpAndSettle();
      }
      expect(rowValue(tester), '30.00500, -97.99500', reason: '$withPlaced');
      expect(rowSource(tester), 'From the property boundary');
      expect(placeButton(), findsNothing);
      expect(locationButton(), findsNothing);
      expect(removeButton(), findsNothing);
    }

    // D22: deleting the boundary and the placed point shows the address's.
    await f.app.properties.clearBoundary(property.id);
    await f.app.properties.clearMapPoint(property.id);
    await tester.pumpAndSettle();
    expect(rowSource(tester), 'From the address (approximate)');
  });
}
