// S08-12 (Q285, O87; ux-review.md M1): the maps' "+" and "−" are off by
// default, since pinching zooms; "Zoom buttons" in "Map layers" turns them
// on for use with gloves, kept on this phone (`map.zoomButtons`).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/features/map/map_layers_sheet.dart';

import '../../support/feature_helpers.dart';

Finder get _zoomIn => find.byTooltip('Zoom in');
Finder get _zoomOut => find.byTooltip('Zoom out');
Finder get _layers => find.byKey(const ValueKey('map-layers'));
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
}
