// The property form (`property_form_screen.dart`), filed by unit (T1).
// Helpers come only from `test/support/` (T2).
//
// S05-24 (2026-12-05): a refused Save turns the address suggestions back
// on. Save closes the form's suggesters before its write (S04-3 AC6); when
// the write is refused (S04-34 AC9) the session's refusal hook
// (`save(onRefused:)`) reopens each of them, so the next edit asks as
// before Save (v0.4.0 observations 137 and 139). Through the whole app
// with `FakeAddressLookup`; made-up names and addresses only.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart'
    show propertySaveFailedMessage;

import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _heading = 'Suggested addresses, from Google';

/// A place found for `1234 County Road <road>` in Llano, [zip].
LookupPlace _place(String road, {String zip = '78643'}) => LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road $road',
  city: 'Llano',
  state: 'Texas',
  postalCode: zip,
  countryCode: 'US',
  latitude: 30.750912,
  longitude: -98.675401,
);

String _line(String road, {String zip = '78643'}) =>
    '1234 County Road $road, Llano, TX $zip';

/// The physical address's query for `1234 County Road <road>` in Llano.
String _physicalQuery(String road) => lookupQuery(
  street: '1234 County Road $road',
  city: 'Llano',
  state: 'TX',
  zip: '78643',
)!;

/// An owner card's query for [street] in Llano.
String _mailingQuery(String street) =>
    lookupQuery(street: street, city: 'Llano', state: 'TX', zip: '78643')!;

List<String> _queries(TestApp app) => [
  for (final request in app.addressLookup.requests) request.query,
];

/// Every owner card's box "Mailing address is the property's address".
Finder get _boxes => find.byKey(const ValueKey('owner-at-property'));

bool _checked(WidgetTester tester, int index) =>
    tester.widget<CheckboxListTile>(_boxes.at(index)).value ?? false;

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

/// "Home Ranch" at 1234 County Road 102, Llano, with Jane Doe at a PO box
/// (her box unchecked) and John Doe at the ranch (his box checked when the
/// form opens).
Future<Property> _seed(TestApp app) => app.propertyService.save(
  fields: const PropertyFields(
    name: 'Home Ranch',
    addressStreet: '1234 County Road 102',
    addressCity: 'Llano',
    addressState: 'TX',
    addressZip: '78643',
  ),
  owners: const [
    OwnerFields(
      name: 'Jane Doe',
      mailingStreet: 'PO Box 12',
      mailingCity: 'Llano',
      mailingState: 'TX',
      mailingZip: '78643',
    ),
    OwnerFields(
      name: 'John Doe',
      mailingStreet: '1234 County Road 102',
      mailingCity: 'Llano',
      mailingState: 'TX',
      mailingZip: '78643',
    ),
  ],
  accounts: const [],
);

/// Taps Save with every write to properties refused: "The property
/// couldn't be saved." shows and the form stays with its values.
Future<void> _refusedSave(WidgetTester tester, TestApp app) async {
  await refuseWrites(app.db, 'properties');
  final errors = await tapCatchingErrors(
    tester,
    find.widgetWithText(FilledButton, 'Save'),
  );
  expect(errors, isEmpty);
  expect(find.text(propertySaveFailedMessage), findsOneWidget);
  expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
}

void main() {
  group('S05-24: a refused Save turns the address suggestions back on', () {
    testWidgets('S05-24 AC1: Edit property, Save refused: the next edit of '
        'the physical address asks after the pause and the list shows; an '
        "owner card whose box is checked asks nothing; one that doesn't "
        "follow the property's address asks, and its list shows", (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup
        ..answer(_physicalQuery('104'), [_place('104')])
        ..answer(_mailingQuery('1234 County Road 105'), [
          _place('105', zip: '78609'),
        ]);
      final property = await _seed(app);
      await openEdit(tester, app, property);
      expect(_checked(tester, 0), isFalse);
      expect(_checked(tester, 1), isTrue);

      await _enter(tester, 'Street address', '1234 County Road 103');
      await _pausePast(tester);
      expect(_queries(app), [_physicalQuery('103')], reason: 'before Save');

      await _refusedSave(tester, app);
      expect(textIn(tester, 'Street address'), '1234 County Road 103');
      expect(_queries(app), hasLength(1), reason: 'Save asks nothing');

      // The physical address: John's card follows it (not an edit of his),
      // and asks nothing.
      await _enter(tester, 'Street address', '1234 County Road 104');
      expect(_queries(app), hasLength(1), reason: 'not before the pause');
      await _pausePast(tester);
      expect(_queries(app), [_physicalQuery('103'), _physicalQuery('104')]);
      expect(find.text(_line('104')), findsOneWidget);
      expect(find.text(_heading), findsOneWidget);
      expect(
        textIn(tester, 'Street or PO box', index: 1),
        '1234 County Road 104',
        reason: "John's card follows",
      );

      // Jane's card doesn't follow the property's address: it asks.
      await _enter(
        tester,
        'Street or PO box',
        '1234 County Road 105',
        index: 0,
      );
      await _pausePast(tester);
      expect(_queries(app), [
        _physicalQuery('103'),
        _physicalQuery('104'),
        _mailingQuery('1234 County Road 105'),
      ]);
      expect(find.text(_line('105', zip: '78609')), findsOneWidget);
      await tester.pump(lookupPause * 3);
      expect(app.addressLookup.requests, hasLength(3), reason: 'nothing more');
      expect(tester.takeException(), isNull);
    });

    testWidgets("S05-24 AC1 (S04-44): after a refused Save, an owner card's "
        'box checked asks nothing however the property address changes; '
        'unchecked, its next edit asks', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp()..addressLookup.available = true;
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Name', 'Home Ranch East');
      await _refusedSave(tester, app);
      expect(app.addressLookup.requests, isEmpty);

      // Jane's box checked after the refusal: her card follows the
      // property's address, and only the physical address asks.
      await tapVisible(tester, _boxes.at(0));
      expect(_checked(tester, 0), isTrue);
      await _enter(tester, 'Street address', '1234 County Road 106');
      await _pausePast(tester);
      await tester.pump(lookupPause * 3);
      expect(_queries(app), [_physicalQuery('106')]);

      // John's box unchecked: his card is his own again, and its next edit
      // asks.
      await tapVisible(tester, _boxes.at(1));
      expect(_checked(tester, 1), isFalse);
      await _enter(tester, 'Street or PO box', 'PO Box 77', index: 1);
      await _pausePast(tester);
      expect(_queries(app), [
        _physicalQuery('106'),
        _mailingQuery('PO Box 77'),
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S05-24 AC1: Add property, Save refused: the next edit of '
        'the address asks after the pause and the list shows', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp()..addressLookup.available = true;
      const street = '1234 County Road 107';
      final query = lookupQuery(street: street, state: 'TX')!;
      app.addressLookup.answer(query, [_place('107')]);
      await openAdd(tester, app);
      await _enter(tester, 'Name', 'Home Ranch');
      await _enter(tester, 'Street address', '1234 County Road 10');
      await _pausePast(tester);
      expect(app.addressLookup.requests, hasLength(1));

      await _refusedSave(tester, app);
      expect(await app.properties.getAll(), isEmpty);
      await _enter(tester, 'Street address', street);
      await _pausePast(tester);
      expect(_queries(app).last, query);
      expect(app.addressLookup.requests, hasLength(2));
      expect(find.text(_line('107')), findsOneWidget);
    });

    testWidgets('S05-24 AC2: a Save whose write succeeds asks nothing after '
        'Save, and the answer to a lookup that ran then changes nothing', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup
        ..answer(_physicalQuery('108'), [_place('108')])
        ..holding = true;
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 108');
      await _pausePast(tester);
      expect(app.addressLookup.heldQueries, [_physicalQuery('108')]);

      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing, reason: 'closed');
      app.addressLookup
        ..holding = false
        ..releaseAll();
      await tester.pump(lookupPause * 3);
      await tester.pumpAndSettle();
      expect(_queries(app), [_physicalQuery('108')], reason: 'asked once');
      expect(find.text(_heading), findsNothing);
      expect(tester.takeException(), isNull);
      final saved = (await app.properties.getAll()).single;
      expect(saved.addressStreet, '1234 County Road 108');
      expect(saved.addressPoint, isNull, reason: 'no pick');
    });

    testWidgets('S05-24 AC3 (observation 139): a lookup still running when '
        'Save closes the suggesters, the write refused: its query is asked '
        'once more, that answer shows, and nothing more is asked after a '
        'return to the field or a pause', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup
        ..answer(_physicalQuery('109'), [_place('109')])
        ..holding = true;
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 109');
      await _pausePast(tester);
      expect(app.addressLookup.heldQueries, [_physicalQuery('109')]);

      await _refusedSave(tester, app);
      expect(_queries(app), hasLength(1), reason: 'reopening asks nothing');

      // The answer asked before Save is no one's; its query goes out once
      // more, and that answer shows.
      app.addressLookup
        ..holding = false
        ..releaseAll();
      await tester.pumpAndSettle();
      expect(_queries(app), [_physicalQuery('109'), _physicalQuery('109')]);
      expect(find.text(_line('109')), findsOneWidget);

      // A return to the field, a pause, and the same text typed again ask
      // nothing more.
      await tester.tap(textField('City'));
      await tester.pump();
      await tester.tap(textField('Street address'));
      await tester.pump(lookupPause * 3);
      await _enter(tester, 'Street address', '1234 County Road 109');
      await _pausePast(tester);
      await tester.pump(lookupPause * 3);
      expect(app.addressLookup.requests, hasLength(2), reason: 'no loop');
      expect(tester.takeException(), isNull);
    });
  });
}
