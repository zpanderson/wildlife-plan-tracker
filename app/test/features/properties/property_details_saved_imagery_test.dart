// D03-112: Property details (S03-1 AC4) shows S03-8 AC13's "Saved imagery"
// section after the property's own sections, and clearing works from there.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart';

import '../../support/fake_map_surface.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

void main() {
  testWidgets(
    'S03-8 AC13 (D03-112): Property details shows "Saved imagery" as a '
    'heading after Owners, and its Clear empties the store',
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
            savedImageryProvider.overrideWithValue(store),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tapHomeMenu(tester, 'Property details');
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);

      final details = find.byType(PropertyDetailsScreen);
      final heading = find.descendant(
        of: details,
        matching: find.text('Saved imagery'),
      );
      await tester.scrollUntilVisible(heading, 200);
      expect(heading, findsOneWidget);
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(heading),
        isSemantics(label: 'Saved imagery', isHeader: true),
      );
      semantics.dispose();
      // Last, after the owners (backlog section 1's order).
      expect(
        tester.getRect(heading).top,
        greaterThan(tester.getRect(find.text(ownersHeading)).bottom),
      );
      // Aligned with the screen's other headings, not indented twice.
      expect(
        tester.getRect(heading).left,
        tester.getRect(find.text(ownersHeading)).left,
      );

      expect(find.text('Saved imagery: 38.2 MB'), findsOneWidget);
      final clear = find.widgetWithText(OutlinedButton, 'Clear saved imagery');
      await tester.scrollUntilVisible(clear, 200);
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
