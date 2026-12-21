// S05-11: a past year's "Add". The feature form's "When was it there?"
// fields, its "Add to the 2023 map?" box, and the feature it adds to
// `YearRanch`, for the form's tests and the map's.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';

import 'feature_helpers.dart';
import 'year_map_helpers.dart';

Finder get featureForm => find.byType(FeatureFormScreen);
Finder get whenThere => find.byKey(const ValueKey('feature-when-there'));
Finder get sinceField => find.byKey(const ValueKey('feature-since'));
Finder get sinceClear => find.byKey(const ValueKey('feature-since-clear'));
Finder get stillThere => find.byKey(const ValueKey('feature-still-there'));
Finder get whenThereLine =>
    find.byKey(const ValueKey('feature-when-there-line'));
Finder get whenThereAdvice =>
    find.byKey(const ValueKey('feature-when-there-advice'));
Finder get yearAddBox => find.byKey(const ValueKey('feature-year-add-box'));
Finder get yearAddBoxLine =>
    find.byKey(const ValueKey('feature-year-add-line'));
Finder get sameEveryYear =>
    find.byKey(const ValueKey('feature-same-every-year'));
Finder get formSaveButton => find.widgetWithText(FilledButton, 'Save');

/// The form's field labeled [label]: its text.
String formFieldText(WidgetTester tester, String label) => tester
    .widget<TextField>(find.widgetWithText(TextField, label))
    .controller!
    .text;

/// The form's field labeled [label]: its error, or null.
String? formFieldError(WidgetTester tester, String label) => tester
    .widget<TextField>(find.widgetWithText(TextField, label))
    .decoration
    ?.errorText;

/// Taps [finder], scrolled into view in the form.
Future<void> tapInForm(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Chooses "Feeder" as the new point's type.
Future<void> chooseFeeder(WidgetTester tester) async {
  await tapInForm(tester, find.byKey(const ValueKey('feature-type')));
  await tester.tap(find.text('Feeder').last);
  await tester.pumpAndSettle();
}

/// Picks [date] for "On the property since".
Future<void> setSince(WidgetTester tester, DateTime date) async {
  await tapInForm(
    tester,
    find.descendant(of: sinceField, matching: find.byType(TextField)),
  );
  await enterPickerDate(tester, date);
}

/// Picks [date] for "Taken down on".
Future<void> setTakenDown(WidgetTester tester, DateTime date) async {
  await tapInForm(tester, find.widgetWithText(TextField, 'Taken down on'));
  await enterPickerDate(tester, date);
}

/// Taps "Still there today": off when it was on, and on again.
Future<void> toggleStillThere(WidgetTester tester) =>
    tapInForm(tester, stillThere);

/// Taps the form's Save.
Future<void> saveFeatureForm(WidgetTester tester) async {
  await tester.tap(formSaveButton);
  await tester.pumpAndSettle();
}

/// "Add" in "Add to the 2023 map?".
Future<void> addInYearAddBox(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('feature-year-add')));
  await tester.pumpAndSettle();
}

/// A past year's "Add" on [r]'s map, which shows that year: a long-press
/// at [at] opens the form, "Feeder" is chosen, "On the property since" is
/// [since] (cleared when [clearSince]), and with [takenDown] "Still there
/// today" goes off with that date; Save, then "Add" in its box. Returns the
/// new feature's id.
Future<String> addOnPastYear(
  WidgetTester tester,
  YearRanch r,
  GeoPoint at, {
  DateTime? since,
  bool clearSince = false,
  DateTime? takenDown,
}) async {
  r.map.surface.longPress(at);
  await tester.pumpAndSettle();
  expect(whenThere, findsOneWidget);
  await chooseFeeder(tester);
  if (clearSince) await tapInForm(tester, sinceClear);
  if (since != null) await setSince(tester, since);
  if (takenDown != null) {
    await toggleStillThere(tester);
    await setTakenDown(tester, takenDown);
  }
  await saveFeatureForm(tester);
  expect(yearAddBox, findsOneWidget);
  await addInYearAddBox(tester);
  expect(featureForm, findsNothing);
  return (await addedTo(r))!.id;
}

/// The feature the form added to [r]: the one not in [YearRanch.ids].
Future<MapFeature?> addedTo(YearRanch r) async {
  for (final row in await r.map.db.select(r.map.db.mapFeatures).get()) {
    if (row.propertyId == r.property.id && !r.ids.containsValue(row.id)) {
      return row;
    }
  }
  return null;
}

/// Feature [id]'s live placements in [r] as stored, as (date, shape) in
/// date order, "from the beginning" first.
Future<List<(String?, String?)>> placementRows(YearRanch r, String id) async {
  final db = r.map.db;
  final rows = [
    for (final row in await (db.select(
      db.mapFeaturePlacements,
    )..where((p) => p.mapFeatureId.equals(id))).get())
      if (row.deletedAt == null) row,
  ];
  rows.sort((a, b) => (a.effectiveFrom ?? '').compareTo(b.effectiveFrom ?? ''));
  return [for (final row in rows) (row.effectiveFrom, row.geometry)];
}
