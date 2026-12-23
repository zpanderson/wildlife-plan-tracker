// S12-2: the places row on Log work and Edit entry, and its list
// (features/log/places_field.dart, place_picker.dart).
//
// Imports only `lib/` and packages (T2).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

/// The row, in the amount's place.
Finder get placesRow => find.byKey(const ValueKey('places-row'));

/// "12 boxes · from the map".
Finder get placesAmountLine => find.byKey(const ValueKey('places-amount'));

/// "Type a number instead".
Finder get typeNumberLink => find.byKey(const ValueKey('places-type-number'));

/// "Use the map: 12 boxes".
Finder get useMapLink => find.byKey(const ValueKey('places-use-map'));

/// "Add a box here" (S12-3).
Finder get addPlace => find.byKey(const ValueKey('places-add'));

/// "Box 14 is on the map now. …".
Finder get placesAdded => find.byKey(const ValueKey('places-added'));

/// The list's row of the feature with [id].
Finder placeTile(String id) => find.byKey(ValueKey('picker-feature-$id'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Shows the amount's field on a form that offers the map first: a tap on
/// "Type a number instead".
Future<void> typeANumber(WidgetTester tester) => _tap(tester, typeNumberLink);

/// Opens the list from the row.
Future<void> openPlaces(WidgetTester tester) => _tap(tester, placesRow);

/// Ticks or unticks [ids] in the open list.
Future<void> tickPlaces(WidgetTester tester, Iterable<String> ids) async {
  for (final id in ids) {
    await _tap(tester, placeTile(id));
  }
}

Future<void> donePlaces(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('places-done')));
  await tester.pumpAndSettle();
}

/// What the row says: how many are chosen, then their names.
List<String> placesRowTexts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(const ValueKey('places-chosen')),
      matching: find.byType(Text),
    ),
  ))
    ?text.data,
];

/// A square area with its corner at [lat], -98 and sides of [size] degrees,
/// drawn as the map's tools draw it.
AreaGeometry squareArea(double size, {double lat = 30.75}) =>
    AreaGeometry.ring([
      GeoPoint(lat, -98),
      GeoPoint(lat, -98 + size),
      GeoPoint(lat + size, -98 + size),
      GeoPoint(lat + size, -98),
    ]);

/// [area]'s acres as an entry stores them.
double storedAcres(AreaGeometry area) => (areaAcres(area)! * 100).round() / 100;
