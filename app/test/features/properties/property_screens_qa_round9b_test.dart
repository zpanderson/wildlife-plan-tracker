// QA, Sprint 3 round 9b: S03-29 batch 1 on the screens. The property form
// and Property details at 320 dp with large text in both themes (AC15),
// opening and saving the form without a change (nothing is written or
// stamped, S03-31 AC8), and edge cases of the owner cards and account rows.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'property_screens_a11y_test.dart' show fullProperty, meetsGuidelines;

/// A 320 × 568 dp phone at 2x text, in [brightness].
void _smallPhone(WidgetTester tester, Brightness brightness) {
  useScreenSize(tester, width: 320, height: 568);
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// Checks the guidelines on every screenful of the page's main scroll
/// view, from top to bottom, with nothing overflowing on the way. Returns
/// the number of screenfuls checked.
Future<int> _everyScreenful(WidgetTester tester, String where) async {
  final scrollable = find.byType(Scrollable).first;
  var pages = 0;
  // 2026-12-21 (S09-3, S09-4): a cut button at the end is moved back by
  // [_unclipTop], and the next drag clamps at the end again; a screenful
  // that doesn't move on is the end.
  var last = -1.0;
  while (true) {
    expect(tester.takeException(), isNull, reason: '$where, page $pages');
    await meetsGuidelines(tester, '$where, page $pages');
    pages++;
    final position = tester.state<ScrollableState>(scrollable).position;
    if (position.pixels >= position.maxScrollExtent) break;
    await tester.drag(scrollable, const Offset(0, -350));
    await tester.pumpAndSettle();
    await _unclipTop(tester, scrollable);
    if (position.pixels <= last) break;
    last = position.pixels;
    expect(pages, lessThan(80), reason: 'the page ends');
  }
  return pages;
}

/// Moves the view back so no button is cut by the top of the scroll view
/// (S04-9's handoff): a button mostly under the app bar would be measured
/// by its visible sliver, which no user can be shown. Screenfuls still
/// overlap, so every row is still checked whole on some screenful.
Future<void> _unclipTop(WidgetTester tester, Finder scrollable) async {
  final top = tester.getRect(scrollable).top;
  for (final element
      in find
          .byWidgetPredicate((w) => w is ButtonStyleButton || w is InkWell)
          .evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    // A button, not a large tappable card; and less than a drag back.
    // 2026-12-21 (S08-1): 160, not 120: at 2x text a two-line row with a
    // 14 sp second line ("Map icons", "App defaults") is about 130 tall.
    if (rect.height <= 160 && rect.top < top && rect.bottom > top) {
      await tester.drag(scrollable, Offset(0, top - rect.top));
      await tester.pumpAndSettle();
      return;
    }
  }
}

/// Every row of [tables], as stored.
Future<Map<String, List<Map<String, Object?>>>> _rows(
  TestApp app, [
  List<String> tables = const [
    'properties',
    'property_owners',
    'appraisal_accounts',
  ],
]) async => {
  for (final table in tables)
    table: [
      for (final row
          in await app.db
              .customSelect('SELECT * FROM $table ORDER BY id')
              .get())
        Map.of(row.data),
    ],
};

/// The columns that differ between [before] and [after], as
/// "table.column (row name)".
List<String> _differences(
  Map<String, List<Map<String, Object?>>> before,
  Map<String, List<Map<String, Object?>>> after,
) => [
  for (final table in before.keys)
    for (final (i, row) in after[table]!.indexed)
      for (final column in row.keys)
        if ('${row[column]}' != '${before[table]![i][column]}')
          '$table.$column (${row['name'] ?? row['account_number']})',
];

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('QA S03-29 AC15: at 320 dp with 2x text '
        '(${brightness.name}), Property details, filled, with the Travis '
        'account highlighted and the high fence advice, meets the tap-target '
        'and contrast guidelines on every screenful', (tester) async {
      _smallPhone(tester, brightness);
      final (app, property) = await fullProperty();
      await app.properties.update(
        property.id,
        PropertyFields.of(property).copyWith(highFenceNote: null),
      );
      await openDetails(tester, app, property);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      final pages = await _everyScreenful(tester, 'details');
      expect(pages, greaterThan(3));
      expect(find.text('Pat Roe'), findsOneWidget);
    });

    testWidgets('QA S03-29 AC15: at 320 dp with 2x text '
        '(${brightness.name}), the property form, filled, with the Travis '
        'account highlighted and the high fence advice, meets the tap-target '
        'and contrast guidelines on every screenful', (tester) async {
      _smallPhone(tester, brightness);
      final (app, property) = await fullProperty();
      await app.properties.update(
        property.id,
        PropertyFields.of(property).copyWith(highFenceNote: null),
      );
      await openEdit(tester, app, property);
      expect(find.byKey(const ValueKey('high-fence-advice')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('account-row-highlight')),
        findsOneWidget,
      );
      final pages = await _everyScreenful(tester, 'form');
      expect(pages, greaterThan(5));
      expect(find.text('Add owner'), findsOneWidget);
    });
  }

  testWidgets('QA S03-29 AC15: the 48 dp targets of the owner cards and '
      'account rows ("Remove owner", "Move up", "Add owner", "Remove account '
      'number", the County dropdown, the chips\' remove buttons) at 2x text', (
    tester,
  ) async {
    _smallPhone(tester, Brightness.light);
    final (app, property) = await fullProperty();
    await openEdit(tester, app, property);
    for (final finder in [
      find.widgetWithText(TextButton, 'Remove owner').first,
      find.widgetWithText(TextButton, 'Move up').first,
      find.byTooltip('Remove account number').first,
      accountCountyDropdown(),
      find.text('Add owner'),
      find.text('Add county'),
      find.byTooltip('Remove Burnet County'),
    ]) {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      final target = find.ancestor(
        of: finder,
        matching: find.byWidgetPredicate(
          (w) =>
              w is ButtonStyleButton ||
              w is IconButton ||
              w is DropdownButtonFormField<String>,
        ),
      );
      final size = tester.getSize(
        target.evaluate().isEmpty ? finder : target.first,
      );
      expect(size.height, greaterThanOrEqualTo(48), reason: '$finder');
    }
  });

  testWidgets('QA S03-29 AC12 (S03-31 AC8): opening Edit property on a '
      'filled property and saving with no change writes nothing: no row of '
      'the property, its owners or its accounts is stamped', (tester) async {
    useScreenSize(tester, height: 4200);
    final (app, property) = await fullProperty();
    // A first save matches the fixture's ecoregion text to the list
    // (S02-6 AC9), as any property saved by this version has it.
    await openEdit(tester, app, property);
    await saveForm(tester);
    app.now = app.now.add(const Duration(hours: 2));
    final before = await _rows(app);
    await tapHomeMenu(tester, 'Edit property');
    await saveForm(tester);
    expect(find.text('Edit property'), findsNothing);
    expect(_differences(before, await _rows(app)), isEmpty);
  });

  testWidgets('QA S03-29 AC10: changing one owner\'s City stamps that owner '
      'only; the property and the other owners and accounts keep their '
      'stamps', (tester) async {
    useScreenSize(tester, height: 4200);
    final (app, property) = await fullProperty();
    await openEdit(tester, app, property);
    await saveForm(tester);
    app.now = app.now.add(const Duration(hours: 2));
    final before = await _rows(app);
    await tapHomeMenu(tester, 'Edit property');
    // The second owner card's City (the property's City is index 0).
    await typeIn(tester, 'City', 'Round Rock', index: 2);
    await saveForm(tester);
    final after = await _rows(app);
    expect(
      _differences(before, after),
      unorderedEquals([
        'property_owners.updated_at (John Doe)',
        'property_owners.updated_by (John Doe)',
        'property_owners.mailing_city (John Doe)',
      ]),
    );
    final john = (await app.owners.getForProperty(property.id))[1];
    expect(john.mailingCity, 'Round Rock');
  });

  // Changed on 2026-12-04 for S04-27 AC1, which replaces observation 161's
  // behavior: a State other than the prefilled "TX" now counts as a value,
  // so the card asks for a name instead of being dropped.
  testWidgets('QA S03-29 AC1, AC10 (observation 161; S04-27 AC1): a new '
      'owner card with only State changed to "CO" shows "Enter the '
      'owner\'s name" and blocks Save, and is dropped once removed', (
    tester,
  ) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    final property = await app.properties.create(
      const PropertyFields(name: 'Home Ranch'),
    );
    await openEdit(tester, app, property);
    await tapVisible(tester, find.text('Add owner'));
    await typeIn(tester, 'State', 'CO', index: 1);
    expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
    await saveForm(tester);
    expect(find.text('Edit property'), findsOneWidget);
    await tapVisible(tester, find.text('Remove owner'));
    await saveForm(tester);
    expect(find.text('Edit property'), findsNothing);
    expect(await app.owners.getForProperty(property.id), isEmpty);
  });

  testWidgets('QA S03-29 AC10: an owner card with only a phone needs a '
      'name; a long owner name of exactly 100 characters saves, 101 shows '
      'the length error', (tester) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    final property = await app.properties.create(
      const PropertyFields(name: 'Home Ranch'),
    );
    await openEdit(tester, app, property);
    await tapVisible(tester, find.text('Add owner'));
    await typeIn(tester, 'Phone', '555-0100');
    await saveForm(tester);
    expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
    expect(find.text('Edit property'), findsOneWidget);
    await typeIn(tester, 'Name', 'N' * 101, index: 1);
    expect(errorUnder(tester, 'Name', index: 1), 'Use 100 characters or fewer');
    await typeIn(tester, 'Name', 'N' * 100, index: 1);
    expect(errorUnder(tester, 'Name', index: 1), isNull);
    await saveForm(tester);
    final owners = await app.owners.getForProperty(property.id);
    expect(
      [for (final o in owners) (o.name, o.phone)],
      [('N' * 100, '555-0100')],
    );
  });

  testWidgets('QA S03-29 AC14: "Partial" chosen in the form with no note '
      'saves, and Property details shows the advice under "High fence"; '
      'tapping Partial again clears the choice and the advice', (tester) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    final property = await app.properties.create(
      const PropertyFields(name: 'Home Ranch'),
    );
    await openDetails(tester, app, property);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    final partial = find.descendant(
      of: find.byKey(const ValueKey('high-fence')),
      matching: find.text('Partial'),
    );
    await tapVisible(tester, partial);
    expect(find.byKey(const ValueKey('high-fence-advice')), findsOneWidget);
    await tapVisible(tester, partial);
    expect(find.byKey(const ValueKey('high-fence-advice')), findsNothing);
    await tapVisible(tester, partial);
    await saveForm(tester);
    expect(find.byType(PropertyDetailsScreen), findsOneWidget);
    expect(
      (await app.properties.getById(property.id))!.highFence,
      HighFence.partial,
    );
    final high = tester.getRect(find.text('High fence'));
    final advice = tester.getRect(
      find.byKey(const ValueKey('high-fence-advice')),
    );
    expect(advice.top, greaterThan(high.top));
  });

  testWidgets('QA S03-29 AC26 (O18): with County Llano only, an account '
      'stored in Burnet (another phone) shows its dropdown with "Burnet '
      'County (not on this property)" and the advice; Save keeps it in '
      'Burnet, and a new account goes to Llano', (tester) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: const PropertyFields(
        name: 'Home Ranch',
        county: 'Llano County',
        countyFips: llanoFips,
      ),
      accounts: const [
        AccountFields(number: 'R1', countyFips: llanoFips),
        AccountFields(number: 'B1', countyFips: burnetFips),
      ],
    );
    await openEdit(tester, app, property);
    expect(accountCountyDropdowns(), findsOneWidget);
    expect(accountCountyItems(tester), [
      'Llano County',
      'Burnet County (not on this property)',
    ]);
    expect(
      find.textContaining("Burnet County isn't one of this property's"),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Add account number'));
    await typeIn(tester, 'Account number', 'R2', index: 2);
    await saveForm(tester);
    final accounts = await app.accounts.getForProperty(property.id);
    expect(
      [for (final a in accounts) (a.accountNumber, a.countyFips)],
      [('R1', llanoFips), ('B1', burnetFips), ('R2', llanoFips)],
    );
  });

  testWidgets('QA S03-29 AC13: a 10,000-character legal description shows '
      'in full on Property details, and very long owner and street texts '
      'wrap without overflow at 320 dp', (tester) async {
    useScreenSize(tester, width: 320, height: 568);
    final app = TestApp();
    final legal = List.filled(1000, 'Abstract 9').join(' ').substring(0, 10000);
    final property = await app.propertyService.save(
      fields: PropertyFields(
        name: 'H' * 100,
        legalDescription: legal,
        addressStreet: 'S' * 200,
        addressCity: 'C' * 100,
      ),
      owners: [
        OwnerFields(name: 'O' * 100, mailingStreet: 'P' * 200, phone: '9' * 30),
      ],
    );
    await openDetails(tester, app, property);
    expect(tester.takeException(), isNull);
    expect(find.text(legal), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('O' * 100),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // Changed on 2026-12-05 by S04-34 AC9 (v0.4.0 observation 78): the
  // refusal (an `ArgumentError`) reached the zone with no message. Save
  // now catches it and says "The property couldn't be saved."; nothing
  // reaches the zone, and the form stays open.
  testWidgets('QA S03-29 (observation 164), S04-34 AC9: a stored additional '
      'county "12345" from another writer shows as "County 12345"; adding '
      'Burnet County and saving is refused below the form: "The property '
      'couldn\'t be saved." shows, nothing goes unhandled, and the form '
      'stays open', (tester) async {
    useScreenSize(tester, height: 2600);
    final app = TestApp();
    final property = await app.seedProperty(
      const PropertyFields(
        name: 'Home Ranch',
        county: 'Llano County',
        countyFips: llanoFips,
        additionalCounties: ['12345'],
      ),
    );
    await openEdit(tester, app, property);
    expect(find.text('County 12345'), findsOneWidget);
    await addAdditionalCounty(tester, 'Burnet', 'Burnet County');
    final errors = <Object>[];
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await runZonedGuarded(
      () => tester.tap(save),
      (error, _) => errors.add(error),
    );
    await tester.pumpAndSettle();
    expect(errors, isEmpty);
    expect(find.text('Edit property'), findsOneWidget);
    expect(
      find.widgetWithText(SnackBar, "The property couldn't be saved."),
      findsOneWidget,
    );
    expect(find.text('County 12345'), findsOneWidget);
    expect(find.text('Burnet County'), findsWidgets);
    final saved = (await app.properties.getById(property.id))!;
    expect(saved.additionalCounties, '["12345"]');
  });
}
