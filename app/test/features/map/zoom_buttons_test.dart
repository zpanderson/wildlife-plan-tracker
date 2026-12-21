// S08-12 (Q285, O87; ux-review.md M1): the maps' "+" and "−" are off by
// default, since pinching zooms; "Zoom buttons" in "Map layers" turns them
// on for use with gloves, kept on this phone (`map.zoomButtons`).
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFilterTexts;
import 'package:wildlife_plan_tracker/features/map/map_layers_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';

import '../../support/feature_helpers.dart';
import '../../support/system_bar_checks.dart' show GuardView;

Finder get _zoomIn => find.byTooltip('Zoom in');
Finder get _zoomOut => find.byTooltip('Zoom out');
Finder get _layers => find.byKey(const ValueKey('map-layers'));

/// The property map's filter sheet, where "Map layers" is (2026-12-21, QA
/// Sprint 8 observation 3: it left the app bar, where it cut the name).
Future<void> _openFilters(WidgetTester tester) async {
  await tester.tap(find.byTooltip(MapFilterTexts.action));
  await tester.pumpAndSettle();
}

Finder get _zoomSwitch => find.byKey(const ValueKey('map-layers-zoom-buttons'));

Future<FeatureTestApp> _propertyMap(
  WidgetTester tester, {
  String? stored,
}) async {
  final f = FeatureTestApp(zoomButtons: false);
  await f.property('Rocking R');
  if (stored != null) {
    await f.app.settings.setValue(SettingKeys.mapZoomButtons, stored);
  }
  await f.pump(tester);
  await openMapTab(tester);
  return f;
}

void main() {
  testWidgets('S08-12: on a fresh install the property map has no "+" or '
      '"−"; its other buttons show', (tester) async {
    await _propertyMap(tester);
    expect(_zoomIn, findsNothing);
    expect(_zoomOut, findsNothing);
    expect(find.byTooltip('Go to my location'), findsOneWidget);
  });

  testWidgets('S08-12: "Map layers" on the property map has "Zoom buttons", '
      'off, at least 48 dp, and no county lines switch', (tester) async {
    await _propertyMap(tester);
    await _openFilters(tester);
    expect(tester.getSize(_layers).height, greaterThanOrEqualTo(48));
    await tester.tap(_layers);
    await tester.pumpAndSettle();
    expect(find.text(MapLayersTexts.title), findsWidgets);
    expect(find.text(MapLayersTexts.zoomButtons), findsOneWidget);
    expect(find.text(MapLayersTexts.zoomButtonsNote), findsOneWidget);
    expect(tester.widget<SwitchListTile>(_zoomSwitch).value, isFalse);
    expect(tester.getSize(_zoomSwitch).height, greaterThanOrEqualTo(48));
    expect(find.byKey(const ValueKey('map-layers-county-lines')), findsNothing);
  });

  testWidgets('S08-12: turning "Zoom buttons" on shows "+" and "−" at once, '
      'keeps "true" on this phone, and off hides them again', (tester) async {
    final f = await _propertyMap(tester);
    await _openFilters(tester);
    await tester.tap(_layers);
    await tester.pumpAndSettle();
    await tester.tap(_zoomSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(_zoomSwitch).value, isTrue);
    expect(await f.app.settings.getValue(SettingKeys.mapZoomButtons), 'true');
    Navigator.of(tester.element(_zoomSwitch)).pop();
    await tester.pumpAndSettle();
    expect(_zoomIn, findsOneWidget);
    expect(_zoomOut, findsOneWidget);
    for (final button in [_zoomIn, _zoomOut]) {
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    }

    await _openFilters(tester);
    await tester.tap(_layers);
    await tester.pumpAndSettle();
    await tester.tap(_zoomSwitch);
    await tester.pumpAndSettle();
    expect(await f.app.settings.getValue(SettingKeys.mapZoomButtons), 'false');
    Navigator.of(tester.element(_zoomSwitch)).pop();
    await tester.pumpAndSettle();
    expect(_zoomIn, findsNothing);
  });

  testWidgets('S08-12: a phone that turned them on shows them on its next '
      'start', (tester) async {
    await _propertyMap(tester, stored: 'true');
    expect(_zoomIn, findsOneWidget);
    expect(_zoomOut, findsOneWidget);
  });

  testWidgets('S08-12: a stored value other than "true" is off', (
    tester,
  ) async {
    await _propertyMap(tester, stored: 'yes');
    expect(_zoomIn, findsNothing);
  });

  group('QA S08-12 (2026-12-21)', () {
    // The "All properties" map reads the same switch: off on a fresh
    // install, and its own "Map layers" sheet turns it on for both maps.
    testWidgets('QA S08-12 Q285: on a fresh install the "All properties" map '
        'has no "+" or "−"; "Zoom buttons" in its "Map layers" shows them, '
        'and then on the property map too', (tester) async {
      final f = FeatureTestApp(zoomButtons: false);
      final home = await f.app.addProperty('Home Ranch', county: 'Llano');
      await f.app.setLastProperty(home.id);
      await f.app.properties.setBoundary(home.id, rectangle);
      final other = await f.app.addProperty('Bar B');
      await f.app.properties.setMapPoint(other.id, gp(30.6012, -98.4123));
      await f.pump(tester);
      await openMapTab(tester);
      expect(_zoomIn, findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(PropertyTitle),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('switcher-all-properties')));
      await tester.pumpAndSettle();
      expect(find.byType(OverviewMap), findsOneWidget);
      expect(_zoomIn, findsNothing);
      expect(_zoomOut, findsNothing);

      await tester.tap(find.byKey(const ValueKey('overview-map-layers')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('map-layers-county-lines')),
        findsOneWidget,
      );
      expect(tester.widget<SwitchListTile>(_zoomSwitch).value, isFalse);
      await tester.tap(_zoomSwitch);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(_zoomSwitch)).pop();
      await tester.pumpAndSettle();
      expect(_zoomIn, findsOneWidget);
      expect(_zoomOut, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(OverviewMap), findsNothing);
      expect(_zoomIn, findsOneWidget);
      expect(_zoomOut, findsOneWidget);
    });
  });

  testWidgets('QA Sprint 8 observation 3: "Map layers" is in the filter sheet, '
      'not in the app bar, so at 393 dp the app bar shows the '
      "property's whole name", (tester) async {
    // In Roboto, as Android draws it: the test font draws every glyph
    // 1 em wide.
    await const GuardView(
      '393 dp, 1.0x text, Roboto',
      width: 393,
      inset: 0,
    ).apply(tester);
    final f = FeatureTestApp(zoomButtons: false);
    await f.property('Cedar Hollow Ranch');
    await f.pump(tester);
    await openMapTab(tester);
    expect(
      find.descendant(of: find.byType(AppBar), matching: _layers),
      findsNothing,
    );
    expect(_layers, findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip(MapLayersTexts.title),
      ),
      findsNothing,
    );
    final name = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Cedar Hollow Ranch'),
    );
    expect(name, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(name);
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
    );
    // It is in the filter sheet's title row, and opens the layers sheet.
    await _openFilters(tester);
    expect(tester.getSize(_layers).height, greaterThanOrEqualTo(48));
    await tester.tap(_layers);
    await tester.pumpAndSettle();
    expect(find.text(MapLayersTexts.zoomButtons), findsOneWidget);
  });
}
