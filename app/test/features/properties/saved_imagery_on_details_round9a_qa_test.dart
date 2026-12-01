// QA round 9a, S03-8 AC13 (D03-112): Property details, now built by S03-1,
// shows the "Saved imagery" section. S03-1 is copied verbatim from Sprint 2,
// so S03-8 AC13 states this addition (backlog section 1).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

void main() {
  testWidgets(
    'QA S03-8 AC13 (D03-112): Property details shows "Saved imagery: 38.2 MB", '
    '"Imagery for all properties on this phone." and "Clear saved imagery"',
    skip: true, // D03-112: the section isn't on Property details yet.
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

      final section = find.text('Saved imagery: 38.2 MB');
      await tester.scrollUntilVisible(section, 200);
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
