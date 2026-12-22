// QA round 9a, S03-8 AC13 (D03-112): Property details, now built by S03-1,
// shows the "Saved imagery" section. S03-1 is copied verbatim from Sprint 2,
// so S03-8 AC13 states this addition (backlog section 1). 2026-12-21
// (S09-1, R2): the section moved to the map's "Layers"; the same three
// lines show there, and Property details no longer has them.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFiltersSheet;
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart' show mapLayersButton, openMapTab;
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

void main() {
  testWidgets(
    'QA S03-8 AC13 (D03-112, S09-1 R2): the map\'s "Layers" shows "Saved '
    'imagery: 38.2 MB", "Imagery for all properties on this phone." and '
    '"Clear saved imagery"; Property details doesn\'t',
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
      final section = find.text('Saved imagery: 38.2 MB');
      expect(section, findsNothing);
      Navigator.of(tester.element(find.byType(PropertyDetailsScreen))).pop();
      await tester.pumpAndSettle();

      await openMapTab(tester);
      await tester.tap(mapLayersButton);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        section,
        200,
        scrollable: find
            .descendant(
              of: find.byType(MapFiltersSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(section, findsOneWidget);
      expect(
        find.text('Imagery for all properties on this phone.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Clear saved imagery'),
        findsOneWidget,
      );
    },
  );
}
