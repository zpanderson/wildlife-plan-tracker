// QA round 14a: S03-29 AC19 to AC21 probes on Property details and "Place
// on map": the Map tab's filters don't hide anything there (Q140); the
// boundary's later changes; a boundary this version can't read; the 100 ft
// line of the accuracy warning (Q141); a fix with more than 6 decimals; the
// physical address never places the property (O16); a point far from the
// property is never blocked (O18); large text at 320 dp in both themes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

final placed = GeoPoint(30.75102, -98.67541);

Finder row() => find.byKey(const ValueKey('map-point-row'));
Finder placeButton() => find.byKey(const ValueKey('place-on-map-button'));
Finder locationButton() => find.byKey(const ValueKey('use-my-location-button'));
Finder removeButton() => find.byKey(const ValueKey('remove-map-point-button'));
Finder warning() => find.byKey(const ValueKey('map-point-accuracy'));

String rowValue(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('map-point-value'))).data!;

String? rowSource(WidgetTester tester) {
  final source = find.byKey(const ValueKey('map-point-source'));
  return source.evaluate().isEmpty ? null : tester.widget<Text>(source).data;
}

/// S03-6 AC14's U shape: its centroid is in the notch.
final uShape = AreaGeometry.ring([
  gp(30.000, -98.000),
  gp(30.000, -97.990),
  gp(30.010, -97.990),
  gp(30.010, -97.993),
  gp(30.003, -97.993),
  gp(30.003, -97.997),
  gp(30.010, -97.997),
  gp(30.010, -98.000),
]);

Future<String?> storedPoint(FeatureTestApp f, String id) async =>
    (await f.app.properties.getById(id))!.mapPoint;

Future<void> openDetails(WidgetTester tester, FeatureTestApp f) async {
  await f.pump(tester);
  await tapHomeMenu(tester, 'Property details');
  expect(find.byType(PropertyDetailsScreen), findsOneWidget);
  await tester.ensureVisible(row());
  await tester.pumpAndSettle();
}

Future<void> meetsGuidelines(WidgetTester tester, String reason) async {
  // 2026-12-21 (S09-3): no button cut by the scroll view's top.
  await hideButtonsCutAtTop(tester);
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: reason,
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: reason,
    );
  } finally {
    handle.dispose();
  }
}

void main() {
  testWidgets('QA S03-29 AC20 (Q140): "Place on map" draws every feature '
      "whatever the Map tab's filters hide, and starts fitted to all of "
      'them', (tester) async {
    useScreenSize(tester, height: 2000);
    final f = FeatureTestApp();
    final property = await f.property('Home Ranch');
    await f.add(
      property.id,
      'Plot',
      rectangle,
      activity: Activity.supplementalFood,
    );
    await f.add(property.id, 'Route', route, activity: Activity.census);
    await f.add(
      property.id,
      'Feeder 1',
      PointGeometry(gp(30.05, -97.95)),
      type: MapFeatureType.feeder,
      activity: Activity.supplementalFood,
    );
    // The Map tab hides food, census and feeders, and asks for a year with
    // no entries.
    await MapFilterStore(f.app.settings).save(
      property.id,
      MapFilter(
        hiddenActivities: const [Activity.supplementalFood, Activity.census],
        hiddenTypes: const [MapFeatureType.feeder],
        year: 2020,
      ),
    );
    await openDetails(tester, f);
    await tapVisible(tester, placeButton());
    expect(find.byType(PlaceOnMapScreen), findsOneWidget);
    final scene = f.surface.scene;
    expect(scene.areas, hasLength(1));
    expect(scene.lines, hasLength(1));
    expect(scene.points, hasLength(1));
    // No filter bar, legend or filter button on this screen.
    expect(find.byKey(const ValueKey('map-filter-bar')), findsNothing);
    expect(find.byIcon(Icons.filter_list), findsNothing);
    final move = f.surface.camera!.moves.first;
    expect(move, isA<FitToBounds>());
    final bounds = (move as FitToBounds).bounds;
    expect(bounds.contains(gp(30.05, -97.95)), isTrue);
    expect(bounds.contains(gp(30.02, -98.00)), isTrue);
  });

  testWidgets('QA S03-29 AC19 AC21 (Q141): a rough fix, then a boundary drawn '
      '(a U shape), changed and deleted: the row follows the boundary with '
      'no warning or buttons, the stored point is never touched, and the '
      'placed point comes back after the delete', (tester) async {
    useScreenSize(tester, height: 2000);
    final f = FeatureTestApp();
    final property = await f.property('Home Ranch');
    f.location.result = const LocationFound(
      latitude: 30.6,
      longitude: -98.4,
      accuracyMeters: 198.12,
    );
    await openDetails(tester, f);
    await tapVisible(tester, locationButton());
    expect(warning(), findsOneWidget);
    final stored = await storedPoint(f, property.id);
    expect(stored, '{"type":"Point","coordinates":[-98.4,30.6]}');

    // S03-12: the boundary is drawn.
    await f.app.properties.setBoundary(property.id, uShape);
    await tester.pumpAndSettle();
    expect(rowSource(tester), 'From the property boundary');
    // In the U's west arm, not in its notch.
    expect(rowValue(tester), '30.00442, -97.99850');
    expect(warning(), findsNothing);
    expect(placeButton(), findsNothing);
    expect(locationButton(), findsNothing);
    expect(removeButton(), findsNothing);
    expect(await storedPoint(f, property.id), stored);

    // The boundary is edited.
    await f.app.properties.setBoundary(property.id, rectangle);
    await tester.pumpAndSettle();
    expect(rowValue(tester), '30.00500, -97.99500');
    expect(await storedPoint(f, property.id), stored);

    // S03-12 AC7: deleted.
    await f.app.properties.clearBoundary(property.id);
    await tester.pumpAndSettle();
    expect(rowValue(tester), '30.60000, -98.40000');
    expect(rowSource(tester), 'Placed on the map');
    expect(removeButton(), findsOneWidget);
  });

  testWidgets("QA S03-29 AC17 AC19 (D16): a boundary this version can't read "
      'falls through to the placed point, with its buttons; the boundary is '
      'kept as it was', (tester) async {
    useScreenSize(tester, height: 2000);
    final f = FeatureTestApp();
    final property = await f.property('Home Ranch');
    await f.app.properties.setMapPoint(property.id, placed);
    await f.db.customStatement(
      'UPDATE properties SET boundary = ? WHERE id = ?',
      [collectionGeoJson, property.id],
    );
    await openDetails(tester, f);
    expect(rowValue(tester), '30.75102, -98.67541');
    expect(rowSource(tester), 'Placed on the map');
    expect(placeButton(), findsOneWidget);
    expect(removeButton(), findsOneWidget);
    await tapVisible(tester, removeButton());
    expect(rowValue(tester), 'Not placed');
    final after = await f.app.properties.getById(property.id);
    expect(after!.boundary, collectionGeoJson);
    expect(after.mapPoint, isNull);
  });

  for (final (meters, warns, text) in [
    (30.48, false, null),
    (30.49, true, 'Accurate to about 100 ft'),
  ]) {
    testWidgets('QA S03-29 AC21: a fix accurate to $meters m '
        '${warns ? 'warns "$text"' : 'gives no warning'} (100 ft is '
        '30.48 m)', (tester) async {
      useScreenSize(tester, height: 2000);
      final f = FeatureTestApp();
      await f.property('Home Ranch');
      f.location.result = LocationFound(
        latitude: 30.6,
        longitude: -98.4,
        accuracyMeters: meters,
      );
      await openDetails(tester, f);
      await tapVisible(tester, locationButton());
      if (warns) {
        expect(tester.widget<FieldWarning>(warning()).message, text);
      } else {
        expect(warning(), findsNothing);
      }
    });
  }

  testWidgets('QA S03-29 AC21: a rough fix with more than 6 decimals is '
      'stored rounded, and the warning still shows for it', (tester) async {
    useScreenSize(tester, height: 2000);
    final f = FeatureTestApp();
    final property = await f.property('Home Ranch');
    f.location.result = const LocationFound(
      latitude: 30.123456789,
      longitude: -98.987654321,
      accuracyMeters: 120,
    );
    await openDetails(tester, f);
    await tapVisible(tester, locationButton());
    expect(
      await storedPoint(f, property.id),
      '{"type":"Point","coordinates":[-98.987654,30.123457]}',
    );
    expect(rowValue(tester), '30.12346, -98.98765');
    expect(
      tester.widget<FieldWarning>(warning()).message,
      'Accurate to about 394 ft',
    );
  });

  testWidgets('QA S03-29 (O16): a property with a physical address and no '
      'point reads "Not placed": the address is never looked up, and the '
      "phone's position isn't asked for until the user asks", (tester) async {
    useScreenSize(tester, height: 2000);
    final f = FeatureTestApp();
    final property = await f.app.seedProperty(
      const PropertyFields(
        name: 'Home Ranch',
        addressStreet: '1200 County Road 102',
        addressCity: 'Llano',
        addressState: 'TX',
        addressZip: '78643',
      ),
    );
    await f.app.setLastProperty(property.id);
    await openDetails(tester, f);
    expect(rowValue(tester), 'Not placed');
    expect(rowSource(tester), isNull);
    expect(f.location.calls, 0);
    expect(await storedPoint(f, property.id), isNull);
  });

  testWidgets('QA S03-29 AC20 AC21 (O18): a point far from the property '
      '(outside Texas, away from its features) is saved with no block and no '
      'advice', (tester) async {
    useScreenSize(tester, height: 2000);
    final f = FeatureTestApp();
    final property = await f.property('Home Ranch');
    await f.add(property.id, 'Plot', rectangle);
    f.location.result = const LocationFound(
      latitude: 45.5,
      longitude: -122.6,
      accuracyMeters: 5,
    );
    await openDetails(tester, f);
    await tapVisible(tester, locationButton());
    expect(rowValue(tester), '45.50000, -122.60000');
    expect(rowSource(tester), 'Placed on the map');
    expect(find.byType(AdviceView), findsNothing);

    await tapVisible(tester, placeButton());
    f.surface.camera!.apply(CenterOn(GeoPoint(-33.9, 151.2), 12));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaceOnMapScreen), findsNothing);
    expect(
      await storedPoint(f, property.id),
      '{"type":"Point","coordinates":[151.2,-33.9]}',
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('QA S03-29 AC19 (NFR-5): at 2.0x on a 320 × 568 phone, the '
        'row "From the property boundary" and the row for a point this '
        "version can't read meet both guidelines and fit "
        '(${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useScreenSize(tester, width: 320, height: 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final f = FeatureTestApp();
      final property = await f.property(
        'The Very Long Named Hill Country Wildlife Ranch and Pasture',
      );
      await f.app.properties.setBoundary(property.id, uShape);
      await openDetails(tester, f);
      expect(tester.takeException(), isNull);
      expect(rowSource(tester), 'From the property boundary');
      for (final part in [
        find.byKey(const ValueKey('map-point-value')),
        find.byKey(const ValueKey('map-point-source')),
      ]) {
        await tester.ensureVisible(part);
        await tester.pumpAndSettle();
        final rect = tester.getRect(part);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        await meetsGuidelines(tester, 'boundary row at $part');
      }

      await f.app.properties.clearBoundary(property.id);
      await f.db.customStatement(
        'UPDATE properties SET map_point = ? WHERE id = ?',
        ['{"type":"Curve","coordinates":[]}', property.id],
      );
      f.db.markTablesUpdated([f.db.properties]);
      await tester.pumpAndSettle();
      expect(rowValue(tester), "Shape can't be shown in this version");
      for (final part in [
        find.byKey(const ValueKey('map-point-value')),
        placeButton(),
        locationButton(),
        removeButton(),
      ]) {
        await tester.ensureVisible(part);
        await tester.pumpAndSettle();
        final rect = tester.getRect(part);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        expect(rect.height, greaterThanOrEqualTo(48));
        await meetsGuidelines(tester, 'unreadable row at $part');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
