// S04-44: an owner card's box "Mailing address is the property's address"
// (the owner's request of 2026-12-04; wording Q187), through the whole app
// with `FakeAddressLookup` (never a network or the real geocoder). The box
// copies the physical address into the card on the form; nothing new is
// stored. Made-up names and addresses only.
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import '../map/map_overlays_layout_test.dart' show useLargeText;

const _boxText = "Mailing address is the property's address";
const _hintText = "Type the property's address above first.";

const _llano = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Llano',
  state: 'Texas',
  postalCode: '78643',
  countryCode: 'US',
  latitude: 30.750912,
  longitude: -98.675401,
);
const _llanoLine = '1234 County Road 102, Llano, TX 78643';

/// The point stored with the seeded physical address.
final _storedPoint = GeoPoint(30.7509, -98.6754);

/// Every owner card's box, in order.
Finder get _boxes => find.byKey(const ValueKey('owner-at-property'));

Finder _box(int index) => _boxes.at(index);

CheckboxListTile _tile(WidgetTester tester, int index) =>
    tester.widget<CheckboxListTile>(_box(index));

/// Taps the [index]th card's box.
Future<void> _tapBox(WidgetTester tester, int index) =>
    tapVisible(tester, _box(index));

bool _readOnly(WidgetTester tester, String label, {int index = 0}) => tester
    .widget<EditableText>(
      find.descendant(
        of: textField(label, index: index),
        matching: find.byType(EditableText),
      ),
    )
    .readOnly;

/// The [index]th card's Street, City, State and ZIP. The physical address
/// is City, State and ZIP's index 0, so card i is index i + 1.
(String, String, String, String) _card(WidgetTester tester, int index) => (
  textIn(tester, 'Street or PO box', index: index),
  textIn(tester, 'City', index: index + 1),
  textIn(tester, 'State', index: index + 1),
  textIn(tester, 'ZIP', index: index + 1),
);

/// Whether each of the [index]th card's four address fields is read only.
List<bool> _cardReadOnly(WidgetTester tester, int index) => [
  _readOnly(tester, 'Street or PO box', index: index),
  _readOnly(tester, 'City', index: index + 1),
  _readOnly(tester, 'State', index: index + 1),
  _readOnly(tester, 'ZIP', index: index + 1),
];

(String?, String?, String?, String?) _mailing(PropertyOwner owner) => (
  owner.mailingStreet,
  owner.mailingCity,
  owner.mailingState,
  owner.mailingZip,
);

/// An app whose address lookup is available.
TestApp _lookupApp() => TestApp()..addressLookup.available = true;

/// Types [text] into [label]'s [index]th field as one change, with no
/// settling (so no pause passes).
Future<void> _enter(
  WidgetTester tester,
  String label,
  String text, {
  int index = 0,
}) async {
  final target = textField(label, index: index);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.enterText(target, text);
  await tester.pump();
}

/// Lets [lookupPause] pass, and the answers that came in show.
Future<void> _pausePast(WidgetTester tester) async {
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

/// "Home Ranch" with a physical address and its point, and owners
/// [owners] (by default Jane Doe at a PO box in Llano).
Future<Property> _seed(
  TestApp app, {
  List<OwnerFields> owners = const [
    OwnerFields(
      name: 'Jane Doe',
      mailingStreet: 'PO Box 12',
      mailingCity: 'Llano',
      mailingState: 'TX',
      mailingZip: '78643',
      phone: '325-555-0100',
    ),
  ],
  bool address = true,
}) => app.propertyService.save(
  fields: PropertyFields(
    name: 'Home Ranch',
    addressStreet: address ? '1234 County Road 102' : null,
    addressCity: address ? 'Llano' : null,
    addressState: address ? 'TX' : null,
    addressZip: address ? '78643' : null,
    addressPoint: address ? _storedPoint : null,
  ),
  owners: owners,
  accounts: const [],
);

/// An owner living at the seeded property's address.
const _atRanch = OwnerFields(
  name: 'Jane Doe',
  mailingStreet: '1234 County Road 102',
  mailingCity: 'Llano',
  mailingState: 'TX',
  mailingZip: '78643',
);

void main() {
  group('S04-44 AC1: the box under Name', () {
    testWidgets('S04-44 AC1: on a new card the box is under Name and above '
        'the street, on a row at least 48 dp tall; with the physical '
        'address empty it is disabled, with the hint under it, and a screen '
        'reader hears it as disabled with that reason', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await tapVisible(tester, find.text('Add owner'));
      expect(_boxes, findsOneWidget);
      expect(
        find.descendant(of: _box(0), matching: find.text(_boxText)),
        findsOneWidget,
      );
      final box = tester.getRect(_box(0));
      expect(box.height, greaterThanOrEqualTo(48));
      expect(
        box.top,
        greaterThanOrEqualTo(
          tester.getRect(textField('Name', index: 1)).bottom,
        ),
      );
      expect(
        box.bottom,
        lessThanOrEqualTo(tester.getRect(textField('Street or PO box')).top),
      );
      // The prefilled "TX" alone is an empty address.
      expect(textIn(tester, 'State'), 'TX');
      expect(_tile(tester, 0).enabled, isFalse);
      expect(_tile(tester, 0).value, isFalse);
      expect(
        find.descendant(of: _box(0), matching: find.text(_hintText)),
        findsOneWidget,
      );

      final handle = tester.ensureSemantics();
      final SemanticsNode node = tester.getSemantics(_box(0));
      expect(node.label, contains(_boxText));
      expect(node.label, contains(_hintText));
      expect(
        node,
        isSemantics(
          hasEnabledState: true,
          isEnabled: false,
          hasCheckedState: true,
          isChecked: false,
        ),
      );
      handle.dispose();

      // A tap on a disabled box changes nothing.
      await tester.tap(_box(0));
      await tester.pumpAndSettle();
      expect(_tile(tester, 0).value, isFalse);
      expect(_card(tester, 0), ('', '', 'TX', ''));
    });

    testWidgets('S04-44 AC1: the box turns enabled once a street, city or '
        'ZIP is typed in the physical address, and disabled again when they '
        'are cleared; State alone ("tx", "OK") keeps it disabled', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      for (final state in ['tx', 'OK', '']) {
        await typeIn(tester, 'State', state);
        expect(_tile(tester, 0).enabled, isFalse, reason: '"$state"');
        expect(find.text(_hintText), findsOneWidget, reason: '"$state"');
      }
      await typeIn(tester, 'State', 'TX');
      for (final (label, text) in [
        ('Street address', '1234 County Road 102'),
        ('City', 'Llano'),
        ('ZIP', '78643'),
      ]) {
        await typeIn(tester, label, text);
        expect(_tile(tester, 0).enabled, isTrue, reason: label);
        expect(find.text(_hintText), findsNothing, reason: label);

        final handle = tester.ensureSemantics();
        expect(
          tester.getSemantics(_box(0)),
          isSemantics(hasEnabledState: true, isEnabled: true),
          reason: label,
        );
        handle.dispose();

        await typeIn(tester, label, '   ');
        expect(_tile(tester, 0).enabled, isFalse, reason: '$label cleared');
        expect(find.text(_hintText), findsOneWidget, reason: '$label cleared');
      }
    });
  });

  group('S04-44 AC2: checked, the card shows and follows the physical '
      'address', () {
    testWidgets('S04-44 AC2: checking copies the physical address as cleaned '
        'into Street, City, State and ZIP, read only, and they follow each '
        'edit', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      expect(_tile(tester, 0).value, isFalse);
      expect(_card(tester, 0), ('PO Box 12', 'Llano', 'TX', '78643'));
      expect(_cardReadOnly(tester, 0), [false, false, false, false]);

      await _tapBox(tester, 0);
      expect(_tile(tester, 0).value, isTrue);
      expect(_card(tester, 0), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      expect(_cardReadOnly(tester, 0), [true, true, true, true]);
      // Name and Phone stay the owner's own.
      expect(_readOnly(tester, 'Name', index: 1), isFalse);
      expect(_readOnly(tester, 'Phone'), isFalse);
      expect(textIn(tester, 'Phone'), '325-555-0100');

      // Each edit is followed, as cleaned (cleanAddress).
      await typeIn(tester, 'Street address', '  77   Elm  Street ');
      await typeIn(tester, 'City', 'kingsland');
      await typeIn(tester, 'State', ' tx');
      await typeIn(tester, 'ZIP', '786391234');
      expect(_card(tester, 0), (
        '77 Elm Street',
        'kingsland',
        'TX',
        '78639-1234',
      ));
      await typeIn(tester, 'City', '');
      expect(_card(tester, 0), ('77 Elm Street', '', 'TX', '78639-1234'));
    });

    testWidgets('S04-44 AC2: a picked suggestion that fills the physical '
        "address is followed, and the card's own lookup asks nothing while "
        'the box is checked', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = _lookupApp();
      app.addressLookup.answer('1234 County Road 102, TX', [_llano]);
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _tapBox(tester, 0);
      expect(_card(tester, 0), ('1234 County Road 102', '', 'TX', ''));
      await _pausePast(tester);
      expect(find.text(_llanoLine), findsOneWidget);
      await tapVisible(tester, find.text(_llanoLine));
      expect(_card(tester, 0), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));

      // Returning to the card's read-only fields asks nothing either.
      for (final label in ['Street or PO box', 'City', 'ZIP']) {
        final index = label == 'Street or PO box' ? 0 : 1;
        await tester.ensureVisible(textField(label, index: index));
        await tester.pumpAndSettle();
        await tester.showKeyboard(textField(label, index: index));
        await _pausePast(tester);
      }
      await tester.pump(const Duration(minutes: 1));
      expect(app.addressLookup.requests, hasLength(1));
      expect(
        app.addressLookup.requests.single.query,
        '1234 County Road 102, TX',
      );
      expect(app.addressLookup.requests.single.within, texasLookupBounds);

      // No point goes with the owner: it stays with the physical address
      // (D22, AC3).
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(PropertyFields.of(saved).addressPoint, isNotNull);
      final owner = (await app.owners.getForProperty(saved.id)).single;
      expect(_mailing(owner), ('1234 County Road 102', 'Llano', 'TX', '78643'));
    });

    testWidgets("S04-44 AC2: checking the box during the card's own pause "
        'stops it, so nothing is asked for the card', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = _lookupApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street or PO box', '77 Elm Street');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.ensureVisible(_box(0));
      await tester.pump();
      await tester.tap(_box(0));
      await tester.pump();
      await tester.pump(lookupPause * 3);
      await tester.pumpAndSettle();
      expect(_tile(tester, 0).value, isTrue);
      expect(app.addressLookup.requests, isEmpty);
    });

    testWidgets('S04-44 AC2: after an "unavailable" answer for the same '
        "address, returning to the checked card's fields asks nothing "
        '(S04-27 AC2 applies only while unchecked)', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = _lookupApp();
      const query = '1234 County Road 102, Llano, TX 78643';
      app.addressLookup.fail(query);
      final property = await _seed(app);
      await openEdit(tester, app, property);
      // The card typed as the physical address, so following changes
      // nothing in its query.
      await _enter(tester, 'Street or PO box', '1234 County Road 102');
      await _pausePast(tester);
      expect(app.addressLookup.requests, hasLength(1));
      expect(app.addressLookup.requests.single.query, query);
      await _tapBox(tester, 0);
      for (final (label, index) in [('City', 1), ('ZIP', 1)]) {
        await tester.ensureVisible(textField(label, index: index));
        await tester.pumpAndSettle();
        await tester.showKeyboard(textField(label, index: index));
        await _pausePast(tester);
      }
      await tester.pump(const Duration(minutes: 1));
      expect(app.addressLookup.requests, hasLength(1));
    });
  });

  group('S04-44 AC3: Save writes the physical address for the owner', () {
    testWidgets("S04-44 AC3: the owner's mailing address is the physical "
        "address's saved values, the point stays the property's, and "
        'Property details shows the owner with that address', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app, owners: const []);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      // Typed so that cleaning changes it.
      await typeIn(tester, 'City', '  Llano  ');
      await _tapBox(tester, 0);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);

      final saved = (await app.properties.getById(property.id))!;
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), (
        saved.addressStreet,
        saved.addressCity,
        saved.addressState,
        saved.addressZip,
      ));
      expect(_mailing(owner), ('1234 County Road 102', 'Llano', 'TX', '78643'));
      expect(PropertyFields.of(saved).addressPoint, _storedPoint);

      await tapHomeMenu(tester, 'Property details');
      final item = find.byKey(ValueKey('owner-${owner.id}'));
      expect(
        find.descendant(of: item, matching: find.text(_llanoLine)),
        findsOneWidget,
      );
    });
  });

  group('S04-44 AC4: the box as the form opens', () {
    testWidgets('S04-44 AC4: an owner whose saved address equals the '
        'physical one, trimmed, spaces collapsed and ignoring case, opens '
        "checked, showing the property's text, which Save writes", (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(
        app,
        owners: const [
          OwnerFields(
            name: 'Jane Doe',
            mailingStreet: '1234  county road  102',
            mailingCity: 'LLANO',
            mailingState: 'tx',
            mailingZip: '78643',
          ),
        ],
      );
      await openEdit(tester, app, property);
      expect(_tile(tester, 0).value, isTrue);
      expect(_tile(tester, 0).enabled, isTrue);
      expect(_card(tester, 0), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      expect(_cardReadOnly(tester, 0), [true, true, true, true]);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), ('1234 County Road 102', 'Llano', 'TX', '78643'));
    });

    for (final (name, owner, address) in [
      (
        'a different address',
        const OwnerFields(
          name: 'Jane Doe',
          mailingStreet: '1234 County Road 103',
          mailingCity: 'Llano',
          mailingState: 'TX',
          mailingZip: '78643',
        ),
        true,
      ),
      (
        'a part blank on the owner only (no ZIP)',
        const OwnerFields(
          name: 'Jane Doe',
          mailingStreet: '1234 County Road 102',
          mailingCity: 'Llano',
          mailingState: 'TX',
        ),
        true,
      ),
      (
        'an empty physical address and an owner with no address',
        const OwnerFields(name: 'Jane Doe'),
        false,
      ),
      ('an empty physical address and an owner with one', _atRanch, false),
    ]) {
      testWidgets('S04-44 AC4: $name opens unchecked', (tester) async {
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await _seed(app, owners: [owner], address: address);
        await openEdit(tester, app, property);
        expect(_tile(tester, 0).value, isFalse);
        expect(_tile(tester, 0).enabled, address);
        expect(_card(tester, 0), (
          owner.mailingStreet ?? '',
          owner.mailingCity ?? '',
          owner.mailingState ?? '',
          owner.mailingZip ?? '',
        ));
        expect(_cardReadOnly(tester, 0), [false, false, false, false]);
      });
    }
  });

  group('S04-44 AC5: unchecking', () {
    testWidgets('S04-44 AC5: the copied values stay, now editable, no longer '
        "follow the physical address, and the card's own edits ask its "
        'lookup as on any card', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = _lookupApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      await _tapBox(tester, 0);
      expect(_tile(tester, 0).value, isFalse);
      expect(_card(tester, 0), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      expect(_cardReadOnly(tester, 0), [false, false, false, false]);

      await typeIn(tester, 'City', 'Kingsland');
      await _pausePast(tester);
      expect(_card(tester, 0), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      expect(app.addressLookup.requests.single.within, texasLookupBounds);

      await _enter(tester, 'Street or PO box', '77 Elm Street');
      await _pausePast(tester);
      final card = app.addressLookup.requests.last;
      expect(card.query, '77 Elm Street, Llano, TX 78643');
      expect(card.within, isNull);

      await saveForm(tester);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), ('77 Elm Street', 'Llano', 'TX', '78643'));
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.addressCity, 'Kingsland');
    });
  });

  group('S04-44 AC6: the physical address cleared', () {
    testWidgets('S04-44 AC6: the card follows (its fields empty), the box '
        'stays checked and enabled, and Save stores no mailing address', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      await typeIn(tester, 'Street address', '');
      await typeIn(tester, 'City', '');
      await typeIn(tester, 'ZIP', '');
      // The physical State still shows "TX", which alone is empty.
      expect(textIn(tester, 'State'), 'TX');
      expect(_card(tester, 0), ('', '', '', ''));
      expect(_tile(tester, 0).value, isTrue);
      expect(_tile(tester, 0).enabled, isTrue);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.name, 'Jane Doe');
      expect(owner.phone, '325-555-0100');
      expect(_mailing(owner), (null, null, null, null));
    });

    testWidgets('S04-44 AC6: the box can then be unchecked, and is disabled '
        'from then on while the physical address stays empty', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      await typeIn(tester, 'Street address', '');
      await typeIn(tester, 'City', '');
      await typeIn(tester, 'ZIP', '');
      await _tapBox(tester, 0);
      expect(_tile(tester, 0).value, isFalse);
      expect(_tile(tester, 0).enabled, isFalse);
      expect(_cardReadOnly(tester, 0), [false, false, false, false]);
      await typeIn(tester, 'City', 'Denver', index: 1);
      expect(_card(tester, 0), ('', 'Denver', '', ''));
    });
  });

  group("S04-44 AC7: the card's rules read the copied values", () {
    testWidgets('S04-44 AC7: with Name blank, a checked box over a physical '
        'address shows "Enter the owner\'s name" and blocks Save', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app, owners: const []);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      await _tapBox(tester, 0);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      expect(await app.owners.getForProperty(property.id), isEmpty);
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      expect(_mailing((await app.owners.getForProperty(property.id)).single), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
    });

    testWidgets('S04-44 AC7: the Name is checked again as the followed '
        'address changes: cleared, the blank card asks nothing and is '
        'dropped', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app, owners: const []);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await _tapBox(tester, 0);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await typeIn(tester, 'Street address', '');
      await typeIn(tester, 'City', '');
      await typeIn(tester, 'ZIP', '');
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      expect(await app.owners.getForProperty(property.id), isEmpty);
    });

    testWidgets('S04-44 AC7: a physical address with only a State ("OK") is '
        'empty, so the box stays disabled and no lone State is copied', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app, owners: const []);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      await _tapBox(tester, 0);
      await typeIn(tester, 'Street address', '');
      await typeIn(tester, 'City', '');
      await typeIn(tester, 'ZIP', '');
      await typeIn(tester, 'State', 'OK');
      // Checked before, it follows the empty address: no State copied.
      expect(_card(tester, 0), ('', '', '', ''));
      await _tapBox(tester, 0);
      expect(_tile(tester, 0).enabled, isFalse);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(_mailing(owner), (null, null, null, null));
    });

    testWidgets('S04-44 AC7: more than one card may be checked, and each '
        'owner is saved with the address', (tester) async {
      useScreenSize(tester, height: 3200);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'John Doe', index: 2);
      await _tapBox(tester, 0);
      await _tapBox(tester, 1);
      expect(_tile(tester, 0).value, isTrue);
      expect(_tile(tester, 1).value, isTrue);
      await typeIn(tester, 'Street address', '1236 County Road 102');
      expect(_card(tester, 0), (
        '1236 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      expect(_card(tester, 1), (
        '1236 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      await saveForm(tester);
      final owners = await app.owners.getForProperty(property.id);
      expect([for (final o in owners) o.name], ['Jane Doe', 'John Doe']);
      for (final owner in owners) {
        expect(_mailing(owner), (
          '1236 County Road 102',
          'Llano',
          'TX',
          '78643',
        ), reason: owner.name);
      }
    });
  });

  group('S04-44 AC8: "Discard changes?"', () {
    for (final (name, back) in backs) {
      testWidgets('S04-44 AC8: a form opened with a box checked and closed '
          'with nothing changed shows no dialog ($name)', (tester) async {
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await _seed(app, owners: const [_atRanch]);
        await openEdit(tester, app, property);
        expect(_tile(tester, 0).value, isTrue);
        await back(tester);
        expect(discardChangesDialog, findsNothing);
        expect(find.text('Edit property'), findsNothing);
      });
    }

    testWidgets('S04-44 AC8: unchecking a box opened checked is a change, '
        'though the fields keep the same text; checking it again is none', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app, owners: const [_atRanch]);
      await openEdit(tester, app, property);
      await _tapBox(tester, 0);
      expect(_card(tester, 0), (
        '1234 County Road 102',
        'Llano',
        'TX',
        '78643',
      ));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await keepEditing(tester);
      await _tapBox(tester, 0);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(find.text('Edit property'), findsNothing);
    });

    testWidgets('S04-44 AC8: checking a box is a change, and "Discard" leaves '
        'every table as it was; unchecking it with the copied fields left is '
        'still one, and the fields typed back as they were is none', (
      tester,
    ) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      final before = await databaseRows(app.db);
      await _tapBox(tester, 0);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await keepEditing(tester);

      await _tapBox(tester, 0);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await keepEditing(tester);

      await typeIn(tester, 'Street or PO box', 'PO Box 12');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(find.text('Edit property'), findsNothing);

      await tapHomeMenu(tester, 'Edit property');
      await _tapBox(tester, 0);
      await pageBackDiscarding(tester);
      expect(find.text('Edit property'), findsNothing);
      expect(await databaseRows(app.db), before);
    });
  });

  group('S04-44 AC9: large text, narrow screen, both themes', () {
    for (final brightness in Brightness.values) {
      for (final checked in [true, false]) {
        final state = checked ? 'checked' : 'disabled';
        testWidgets('S04-44 AC9: the box $state at 320 dp with 2.0x text '
            '(${brightness.name}): nothing overflows, and the form passes '
            'the tap-target and contrast guidelines', (tester) async {
          await useLargeText(
            tester,
            phone: const Size(320, 640),
            scale: 2,
            brightness: brightness,
          );
          final app = TestApp();
          if (checked) {
            final property = await _seed(app, owners: const [_atRanch]);
            await openEdit(tester, app, property);
            expect(_tile(tester, 0).value, isTrue);
            expect(_tile(tester, 0).enabled, isTrue);
          } else {
            await openAdd(tester, app);
            await tapVisible(tester, find.text('Add owner'));
            expect(_tile(tester, 0).enabled, isFalse);
            expect(find.text(_hintText), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(_box(0));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // The box's row fits the screen's width, its text wrapping.
          final box = tester.getRect(_box(0));
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(320));
          expect(box.height, greaterThanOrEqualTo(48));

          final handle = tester.ensureSemantics();
          try {
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          } finally {
            handle.dispose();
          }
          // To the end of the form, with no overflow on the way.
          await tester.scrollUntilVisible(
            find.text(addOwnerLabel),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
