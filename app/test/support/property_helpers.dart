// Helpers for widget tests of the property form and Property details
// (S03-1, S03-29).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart'
    show MapFiltersSheet;
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import 'test_app.dart';

export 'location_helpers.dart';

/// FIPS codes of the counties the tests use.
const llanoFips = '48299';
const burnetFips = '48053';
const sanSabaFips = '48411';

/// A screen of [width] × [height] logical pixels.
void useScreenSize(
  WidgetTester tester, {
  double width = 540,
  double height = 1300,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// Scrolls a tappable row of Property details' list that is half under
/// the app bar fully into view, before a tap-target check: the guideline
/// would count the row's hidden part as too small. Where a scroll stops
/// depends on every row above it (S06-7 added one, 2026-12-08). Since
/// S09-1 (2026-12-21, R2) "Saved imagery" is in the map's "Layers" sheet:
/// when that sheet shows, its list is the one.
Future<void> revealHalfHiddenRow(WidgetTester tester) async {
  final sheet = find.byType(MapFiltersSheet);
  final scrollable = find
      .descendant(
        of: sheet.evaluate().isNotEmpty
            ? sheet
            : find.byType(PropertyDetailsScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  final list = tester.state<ScrollableState>(scrollable);
  final top = tester.getTopLeft(scrollable).dy;
  // Again while one is cut: in "Layers" (S09-1) the filter's chips are
  // close together, so showing one can cut the one above it.
  for (var pass = 0; pass < 10; pass++) {
    var moved = false;
    for (final row
        in find
            .descendant(
              of: scrollable,
              // A chip's tap target is taller than its ink.
              matching: find.byWidgetPredicate(
                (w) => w is InkWell || w is RawChip,
              ),
            )
            .evaluate()) {
      final rect = tester.getRect(find.byWidget(row.widget));
      if (rect.top < top && rect.bottom > top) {
        list.position.jumpTo(list.position.pixels - (top - rect.top));
        moved = true;
        break;
      }
    }
    await tester.pumpAndSettle();
    if (!moved) return;
  }
}

/// The bundled county directory with Llano's suggested report due date set
/// to Apr 30 (a test fixture: the bundled file has none, Q21).
CountyDirectory directoryWithSuggestion() {
  final raw = jsonDecode(
    File('assets/catalog/counties.json').readAsStringSync(),
  ) as Map<String, Object?>;
  for (final county in raw['counties']! as List<Object?>) {
    final map = county! as Map<String, Object?>;
    if (map['fips'] == llanoFips) {
      map['suggestedReportDue'] = {'month': 4, 'day': 30};
    }
  }
  return parseCountyDirectory(jsonEncode(raw));
}

/// Opens Home's overflow menu and taps [item].
Future<void> tapHomeMenu(WidgetTester tester, String item) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

/// Makes [property] current, pumps [app] and opens Property details from
/// Home's menu.
Future<void> openDetails(
  WidgetTester tester,
  TestApp app,
  Property property,
) async {
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await tapHomeMenu(tester, 'Property details');
}

/// Makes [property] current, pumps [app] and opens Edit property from
/// Home's menu.
Future<void> openEdit(
  WidgetTester tester,
  TestApp app,
  Property property,
) async {
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await tapHomeMenu(tester, 'Edit property');
}

/// Pumps an app with no property and opens "Add property".
Future<void> openAdd(WidgetTester tester, TestApp app) async {
  await app.pump(tester);
  await tapVisible(tester, find.widgetWithText(FilledButton, 'Add property'));
}

/// Taps the form's "Save".
Future<void> saveForm(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

/// The text field labeled [label], the [index]th of them.
Finder textField(String label, {int index = 0}) =>
    find.widgetWithText(TextFormField, label).at(index);

/// Types [text] into [label]'s [index]th field.
Future<void> typeIn(
  WidgetTester tester,
  String label,
  String text, {
  int index = 0,
}) async {
  final target = textField(label, index: index);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.enterText(target, text);
  await tester.pumpAndSettle();
}

/// The text in [label]'s [index]th field.
String textIn(WidgetTester tester, String label, {int index = 0}) => tester
    .widget<EditableText>(
      find.descendant(
        of: textField(label, index: index),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

/// The error under [label]'s [index]th field, or null.
String? errorUnder(WidgetTester tester, String label, {int index = 0}) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: textField(label, index: index),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

/// Opens "Add county", searches for [search] and taps [displayName].
Future<void> addAdditionalCounty(
  WidgetTester tester,
  String search,
  String displayName,
) async {
  await tapVisible(tester, find.text('Add county'));
  await tester.enterText(
    find.widgetWithText(TextField, 'Search counties'),
    search,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(displayName).last);
  await tester.pumpAndSettle();
}

/// Opens the dropdown [dropdown] and taps the item [text].
Future<void> chooseInDropdown(
  WidgetTester tester,
  Finder dropdown,
  String text,
) async {
  await tester.ensureVisible(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  // A long menu (31 days) builds only what it shows: scroll to the item.
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(text),
      48,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// Every "County" dropdown of the account rows.
Finder accountCountyDropdowns() => find.byWidgetPredicate(
  (w) =>
      w is DropdownButtonFormField<String> &&
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('account-county-'),
);

/// The [index]th "County" dropdown of the account rows (of the rows that
/// show one).
Finder accountCountyDropdown({int index = 0}) =>
    accountCountyDropdowns().at(index);

/// Whether a county dropdown's shown value is [text] (the selected item's
/// label), for the [index]th account row's dropdown.
String? accountCountyShown(WidgetTester tester, {int index = 0}) {
  final button = find.descendant(
    of: accountCountyDropdown(index: index),
    matching: find.byWidgetPredicate((w) => w is DropdownButton<String>),
  );
  final dropdown = tester.widget<DropdownButton<String>>(button);
  final value = dropdown.value;
  if (value == null) return null;
  final item = dropdown.items!.singleWhere((i) => i.value == value);
  return (item.child as Text).data;
}

/// The item labels of the [index]th account row's County dropdown.
List<String> accountCountyItems(WidgetTester tester, {int index = 0}) {
  final button = find.descendant(
    of: accountCountyDropdown(index: index),
    matching: find.byWidgetPredicate((w) => w is DropdownButton<String>),
  );
  return [
    for (final item in tester.widget<DropdownButton<String>>(button).items!)
      (item.child as Text).data!,
  ];
}

/// Scrolls Property details on until no button is cut by the top of its
/// scroll view. A cut button's semantics are its visible part, which the
/// tap-target guideline measures; since S09-3 (2026-12-21) each card's
/// "Add …" link can sit just above a row a test scrolled to. Scrolling on by
/// the cut button's visible height keeps everything below it in view; at
/// the end, it scrolls back to show the button whole. Does nothing when
/// Property details isn't showing.
Future<void> hideButtonsCutAtTop(WidgetTester tester) async {
  final details = find.byType(PropertyDetailsScreen);
  if (details.evaluate().isEmpty) return;
  final scrollable = find
      .descendant(of: details, matching: find.byType(Scrollable))
      .first;
  final position = tester.state<ScrollableState>(scrollable).position;
  for (var i = 0; i < 5; i++) {
    final top = tester.getRect(scrollable).top;
    double? delta;
    for (final element
        in find
            .descendant(
              of: scrollable,
              matching: find.byWidgetPredicate(
                (w) => w is ButtonStyleButton || w is InkWell,
              ),
            )
            .evaluate()) {
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize || !box.attached) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.top < top && rect.bottom > top) {
        // On past it, or at the end, back to show it whole.
        final on = rect.bottom - top;
        delta = position.pixels + on <= position.maxScrollExtent
            ? on
            : rect.top - top;
        break;
      }
    }
    if (delta == null) return;
    position.jumpTo(position.pixels + delta);
    await tester.pumpAndSettle();
  }
}
