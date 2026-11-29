// Helpers for the county, district and ecoregion fields (S02-6) in widget
// tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The "County" field (it opens the picker).
Finder countyField() => find.byKey(const ValueKey('county-field'));

/// The text the "County" field shows: the county, or "Choose county".
String countyFieldText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('county-value'))).data!;

/// Opens the picker from the "County" field, searches for [search] and taps
/// [displayName], e.g. "Llano County".
Future<void> pickCounty(
  WidgetTester tester,
  String search,
  String displayName,
) async {
  await tester.ensureVisible(countyField());
  await tester.pumpAndSettle();
  await tester.tap(countyField());
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextField, 'Search counties'),
    search,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(displayName).last);
  await tester.pumpAndSettle();
}

/// The "Ecoregion" dropdown.
Finder ecoregionDropdown() => find.byKey(const ValueKey('ecoregion-dropdown'));

/// The chosen ecoregion key, or '' for "Not set".
String? ecoregionValue(WidgetTester tester) =>
    tester.widget<DropdownButton<String>>(ecoregionDropdown()).value;

/// Chooses [name] ("Not set" or an ecoregion) in the "Ecoregion" dropdown.
Future<void> chooseEcoregion(WidgetTester tester, String name) async {
  await tester.ensureVisible(ecoregionDropdown());
  await tester.pumpAndSettle();
  await tester.tap(ecoregionDropdown());
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}
