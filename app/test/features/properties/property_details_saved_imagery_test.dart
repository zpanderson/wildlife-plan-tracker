// D03-112: Property details (S03-1 AC4) showed S03-8 AC13's "Saved imagery"
// section after the property's own sections. 2026-12-21 (S09-1, R2): it
// moved to the map's "Layers", which covers every property; clearing works
// from there, and Property details no longer has it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFiltersSheet;
import 'package:wildlife_plan_tracker/features/map/map_layers_sheet.dart'
    show MapLayersTexts;
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart' show mapLayersButton, openMapTab;
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

void main() {
  testWidgets(
    'S03-8 AC13 (D03-112, S09-1 R2): "Saved imagery" is a heading in the '
    'map\'s "Layers", not on Property details, and its Clear empties the '
    'store',
    (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      final store = FakeSavedImagery(38200000);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...app.overrides,
            ...mapOverrides(
              tiles: FakeTileSource(),
              surface: FakeMapSurface(),
              savedImagery: store,
            ),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tapHomeMenu(tester, 'Property details');
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('details-card-map')),
        200,
      );
      expect(
        find.descendant(
          of: find.byType(PropertyDetailsScreen),
          matching: find.text('Saved imagery'),
        ),
        findsNothing,
      );
      Navigator.of(tester.element(find.byType(PropertyDetailsScreen))).pop();
      await tester.pumpAndSettle();

      await openMapTab(tester);
      await tester.tap(mapLayersButton);
      await tester.pumpAndSettle();
      final sheet = find.byType(MapFiltersSheet);
      final heading = find.descendant(
        of: sheet,
        matching: find.text('Saved imagery'),
      );
      final scroll = find
          .descendant(of: sheet, matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(heading, 200, scrollable: scroll);
      expect(heading, findsOneWidget);
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(heading),
        isSemantics(label: 'Saved imagery', isHeader: true),
      );
      semantics.dispose();
      // Aligned with the sheet's other headings.
      expect(
        tester.getRect(heading).left,
        tester.getRect(find.text(MapLayersTexts.onTheMap)).left,
      );

      expect(find.text('Saved imagery: 38.2 MB'), findsOneWidget);
      final clear = find.widgetWithText(OutlinedButton, 'Clear saved imagery');
      await tester.scrollUntilVisible(clear, 200, scrollable: scroll);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(find.text('Clear saved imagery?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Clear'));
      await tester.pumpAndSettle();

      expect(store.clears, 1);
      expect(find.text('Saved imagery: <0.1 MB'), findsOneWidget);
      expect(
        find.text('Imagery for all properties on this phone.'),
        findsOneWidget,
      );
    },
  );
}
