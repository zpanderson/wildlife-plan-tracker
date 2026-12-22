// S03-29 AC19 to AC21 (NFR-5): the "Place on map" row and screen meet the
// tap-target and contrast guidelines in both themes, and fit a 320 × 568
// phone at 2.0x text.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../../support/feature_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

Finder row() => find.byKey(const ValueKey('map-point-row'));
Finder placeButton() => find.byKey(const ValueKey('place-on-map-button'));
Finder locationButton() => find.byKey(const ValueKey('use-my-location-button'));
Finder removeButton() => find.byKey(const ValueKey('remove-map-point-button'));

Future<void> meetsGuidelines(WidgetTester tester, String screen) async {
  // 2026-12-21 (S09-3): no button cut by the scroll view's top.
  await hideButtonsCutAtTop(tester);
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: screen,
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: screen,
    );
  } finally {
    handle.dispose();
  }
}

/// A property with a point from the phone, accurate to about 650 ft, on
/// Property details, scrolled to the row.
Future<FeatureTestApp> detailsWithRoughFix(WidgetTester tester) async {
  final f = FeatureTestApp();
  await f.property('Home Ranch');
  f.location.result = const LocationFound(
    latitude: 30.6,
    longitude: -98.4,
    accuracyMeters: 198.12,
  );
  await f.pump(tester);
  await tapHomeMenu(tester, 'Property details');
  await tapVisible(tester, locationButton());
  expect(find.byKey(const ValueKey('map-point-accuracy')), findsOneWidget);
  await tester.ensureVisible(row());
  await tester.pumpAndSettle();
  return f;
}

void expectWholeTarget(WidgetTester tester, Finder finder, Size screen) {
  final rect = tester.getRect(finder);
  expect(rect.width, greaterThanOrEqualTo(48), reason: '$finder');
  expect(rect.height, greaterThanOrEqualTo(48), reason: '$finder');
  expect(rect.left, greaterThanOrEqualTo(0), reason: '$finder');
  expect(rect.top, greaterThanOrEqualTo(0), reason: '$finder');
  expect(rect.right, lessThanOrEqualTo(screen.width), reason: '$finder');
  expect(rect.bottom, lessThanOrEqualTo(screen.height), reason: '$finder');
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('S03-29 AC19 AC21: the row, with a placed point and the '
        'accuracy warning, meets both guidelines (${brightness.name})', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useScreenSize(tester, height: 1000);
      await detailsWithRoughFix(tester);
      expect(removeButton(), findsOneWidget);
      await meetsGuidelines(tester, 'details');
    });

    testWidgets('S03-29 AC20: "Place on map" meets both guidelines '
        '(${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useScreenSize(tester, height: 900);
      final f = FeatureTestApp();
      final property = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(property.id, GeoPoint(30.6, -98.4));
      await f.pump(tester);
      await tapHomeMenu(tester, 'Property details');
      await tapVisible(tester, placeButton());
      await meetsGuidelines(tester, 'place on map');
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('S03-29 AC19 to AC21: at 2.0x on a 320 × 568 phone, the row '
        'with its warning and buttons, and "Place on map", meet both '
        'guidelines (${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useScreenSize(tester, width: 320, height: 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await detailsWithRoughFix(tester);
      // Each part of the row on screen in turn.
      for (final part in [
        find.byKey(const ValueKey('map-point-value')),
        find.text('Accurate to about 650 ft'),
        placeButton(),
        locationButton(),
        removeButton(),
      ]) {
        await tester.ensureVisible(part);
        await tester.pumpAndSettle();
        await meetsGuidelines(tester, 'details at $part');
      }

      await tapVisible(tester, placeButton());
      expect(
        find.text('Move the map to put the cross on your property'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await meetsGuidelines(tester, 'place on map');
    });
  }

  testWidgets('S03-29 AC19 AC21: at 2.0x on a 320 × 568 phone, the row\'s '
      'value, warning and buttons fit, each button at least 48 dp', (
    tester,
  ) async {
    useScreenSize(tester, width: 320, height: 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await detailsWithRoughFix(tester);
    expect(tester.takeException(), isNull);
    const screen = Size(320, 568);
    for (final button in [placeButton(), locationButton(), removeButton()]) {
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expectWholeTarget(tester, button, screen);
    }
    await tester.ensureVisible(find.text('Accurate to about 650 ft'));
    await tester.pumpAndSettle();
    expect(find.text('Accurate to about 650 ft'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('S03-29 AC20: at 2.0x on a 320 × 568 phone, "Place on map" '
      'keeps the cross on the map, clear of the zoom buttons and the bar, '
      'and every button whole and at least 48 dp', (tester) async {
    useScreenSize(tester, width: 320, height: 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final f = FeatureTestApp();
    await f.property('Home Ranch');
    await f.pump(tester);
    await tapHomeMenu(tester, 'Property details');
    await tapVisible(tester, placeButton());
    expect(tester.takeException(), isNull);
    const screen = Size(320, 568);
    final save = find.widgetWithText(FilledButton, 'Save');
    final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
    final zoomIn = find.byTooltip('Zoom in');
    final zoomOut = find.byTooltip('Zoom out');
    for (final button in [save, cancel, zoomIn, zoomOut]) {
      expectWholeTarget(tester, button, screen);
    }
    final map = tester.getRect(find.byKey(const ValueKey('fake-map-surface')));
    final cross = tester.getRect(
      find.byKey(const ValueKey('place-on-map-crosshair')),
    );
    expect(cross.center, map.center);
    final crossBox = Rect.fromCenter(
      center: cross.center,
      width: 48,
      height: 48,
    );
    for (final button in [zoomIn, zoomOut]) {
      expect(tester.getRect(button).overlaps(crossBox), isFalse);
      expect(
        map.contains(tester.getRect(button).bottomRight - const Offset(1, 1)),
        isTrue,
      );
    }
    final bar = tester.getRect(find.byKey(const ValueKey('place-on-map-bar')));
    expect(bar.top, greaterThanOrEqualTo(map.bottom - 0.01));
    expect(map.height, greaterThan(120));
    // Save works at this size.
    f.surface.camera!.apply(CenterOn(GeoPoint(30.2, -98.2), 15));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Placed on the map'), findsOneWidget);
  });
}
