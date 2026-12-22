// S09-1 (ux-review.md M1, M4, M5, R2): one "Layers" button, with its word,
// for what the property map's app bar "Filters" and "Legend" and the "Map
// layers" sheet held, and "Saved imagery", which left Property details;
// locate, "Show property" and the overview's "Layers" match. The one-line credit
// (M5) is MapCredit's, pinned in test/core/map/map_credit_test.dart (the
// fake surface here draws none).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_layers_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart'
    show showPropertyLabel;

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';

Future<FeatureTestApp> _map(WidgetTester tester) async {
  final f = FeatureTestApp(zoomButtons: false);
  final property = await f.property('Rocking R');
  await f.app.properties.setMapPoint(property.id, gp(30.75, -98.67));
  await f.feeder(property.id, 'North feeder');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...f.app.overrides,
        ...mapOverrides(
          tiles: f.tiles,
          surface: f.surface,
          location: f.location,
          savedImagery: FakeSavedImagery(38200000),
        ),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  return f;
}

Finder get _sheet => find.byType(MapFiltersSheet);
Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);

void main() {
  testWidgets('S09-1 M4: the app bar\'s "Filters" and "Legend" icons are one '
      '"Layers" with its word, 48 dp, which opens one sheet of the filters, '
      '"Legend", "Zoom buttons" and "Saved imagery"', (tester) async {
    await _map(tester);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(IconButton),
      ),
      findsNothing,
    );
    expect(find.byTooltip('Filters'), findsNothing);
    expect(find.byTooltip(LegendTexts.action), findsNothing);
    expect(
      find.descendant(of: find.byType(AppBar), matching: mapLayersButton),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: mapLayersButton,
        matching: find.text(MapLayersTexts.title),
      ),
      findsOneWidget,
    );
    final layers = tester.getRect(mapLayersButton);
    expect(layers.width, greaterThanOrEqualTo(48));
    expect(layers.height, greaterThanOrEqualTo(48));

    await tester.tap(mapLayersButton);
    await tester.pumpAndSettle();
    expect(_inSheet(find.text(MapLayersTexts.title)), findsOneWidget);
    expect(_inSheet(find.text(MapFilterTexts.activities)), findsOneWidget);
    for (final key in ['map-open-legend', 'map-layers-zoom-buttons']) {
      final finder = find.byKey(ValueKey(key));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      expect(_inSheet(finder), findsOneWidget, reason: key);
    }
    expect(find.byKey(const ValueKey('map-layers-county-lines')), findsNothing);
    await tester.scrollUntilVisible(
      _inSheet(find.text('Clear saved imagery')),
      200,
      scrollable: _inSheet(find.byType(Scrollable)).first,
    );
    expect(_inSheet(find.text('Save imagery for offline use')), findsOneWidget);
  });

  testWidgets('S09-1 M4: "Legend" in "Layers" closes the sheet and shows the '
      'legend over the map, which "Close legend" closes', (tester) async {
    await _map(tester);
    expect(find.byType(MapLegendCard), findsNothing);
    await openLegendFromLayers(tester);
    expect(_sheet, findsNothing);
    expect(find.byType(MapLegendCard), findsOneWidget);
    await tester.tap(find.text(LegendTexts.close));
    await tester.pumpAndSettle();
    expect(find.byType(MapLegendCard), findsNothing);
  });

  testWidgets('S09-1 M1: "Go to my location" and "Show property" are one '
      'size and one style; no "+" or "−" by default', (tester) async {
    await _map(tester);
    expect(find.byTooltip('Zoom in'), findsNothing);
    IconButton button(String tooltip) => tester.widget<IconButton>(
      find.byWidgetPredicate((w) => w is IconButton && w.tooltip == tooltip),
    );
    final tips = ['Go to my location', showPropertyLabel];
    final first = button(tips.first);
    for (final tip in tips) {
      final finder = find.byWidget(button(tip));
      expect(tester.getSize(finder), tester.getSize(find.byWidget(first)));
      expect(button(tip).style, first.style, reason: tip);
      expect(button(tip).onPressed, isNotNull, reason: tip);
    }
  });
}
