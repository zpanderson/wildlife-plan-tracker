// S04-27: the address form's fixes, through the whole app with
// `FakeAddressLookup` (never a network or the real geocoder). AC1, an owner
// card whose only change is its State; AC2, asking again for an address
// whose lookup came back "unavailable" (triage R8.4, overview design 5.5);
// AC4, the field with focus above a list that goes (QA's R8d.1).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import '../map/map_overlays_layout_test.dart' show useLargeText;

const _heading = 'Suggested addresses, from Google';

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

const _buchanan = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Buchanan Dam',
  state: 'TX',
  postalCode: '78609',
  countryCode: 'US',
  latitude: 30.74,
  longitude: -98.42,
);

const _kingsland = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102A',
  city: 'Kingsland',
  state: 'Texas',
  postalCode: '78639',
  countryCode: 'US',
  latitude: 30.66,
  longitude: -98.44,
);

const _three = [_llano, _buchanan, _kingsland];

/// The query Add property asks for the street below, with State "TX".
const _query = '1234 County Road 102, TX';

Finder get _list => find.byKey(const ValueKey('address-suggestions'));

Finder _row(String line) =>
    find.ancestor(of: find.text(line), matching: find.byType(ListTile));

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

/// Moves focus to [label]'s [index]th field, as a tap would, changing
/// nothing in it.
Future<void> _focus(WidgetTester tester, String label, {int index = 0}) async {
  final target = textField(label, index: index);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.showKeyboard(target);
  await tester.pump();
}

/// Lets [lookupPause] pass, and the answers that came in show.
Future<void> _pausePast(WidgetTester tester) async {
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

List<String> _queries(TestApp app) => [
  for (final request in app.addressLookup.requests) request.query,
];

bool _hasFocus(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;

void main() {
  group('S04-27 AC1: an owner card with only its State changed', () {
    testWidgets('S04-27 AC1: a new owner card whose only change is State '
        '"CO" shows "Enter the owner\'s name" and blocks Save until a name '
        'is typed', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      // The property's own Name is index 0; the card's is index 1.
      await typeIn(tester, 'State', 'CO', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");

      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      expect(await app.owners.getForProperty(property.id), isEmpty);

      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.name, 'Jane Roe');
      // Changed on 2026-12-05 for S04-40 AC7 (O39, the owner's answer to
      // Q182): an owner card keeps a State typed on its own, so the owner
      // is saved with mailing State "CO". Before, S03-29 AC2 dropped it
      // (the handoff's reading 1) and this expected none.
      expect(owner.mailingState, 'CO');
      expect(owner.mailingStreet, isNull);
      expect(owner.mailingCity, isNull);
      expect(owner.mailingZip, isNull);
    });

    testWidgets('S04-27 AC1: "co" in lower case and " CO " with spaces count '
        'too', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      for (final state in ['co', ' CO ']) {
        await typeIn(tester, 'State', state, index: 1);
        expect(
          errorUnder(tester, 'Name', index: 1),
          "Enter the owner's name",
          reason: '"$state"',
        );
      }
    });

    for (final (name, state) in [
      ('only the prefilled "TX"', null),
      ('"tx" typed', 'tx'),
      ('" TX " typed', ' TX '),
      ('an empty State', ''),
    ]) {
      testWidgets('S04-27 AC1: a new owner card with $name shows no error and '
          'is dropped on Save, as today (S03-29 AC2)', (tester) async {
        useScreenSize(tester, height: 2600);
        final app = TestApp();
        final property = await app.properties.create(
          const PropertyFields(name: 'Home Ranch'),
        );
        await openEdit(tester, app, property);
        await tapVisible(tester, find.text('Add owner'));
        if (state != null) await typeIn(tester, 'State', state, index: 1);
        expect(errorUnder(tester, 'Name', index: 1), isNull);
        await saveForm(tester);
        expect(find.text('Edit property'), findsNothing);
        expect(await app.owners.getForProperty(property.id), isEmpty);
      });
    }

    testWidgets('S04-27 AC1: Remove owner on a card with only State "CO" '
        'lets Save go on, with the card dropped', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'State', 'CO', index: 1);
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      await tapVisible(tester, find.text('Remove owner'));
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      expect(await app.owners.getForProperty(property.id), isEmpty);
    });
  });

  group('S04-27 AC2: asking again after "unavailable"', () {
    testWidgets('S04-27 AC2: with the lookup turning available after '
        '"unavailable" and no user action, no request is made', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.fail(_query);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [_query]);

      // The signal comes back; nothing the user does.
      app.addressLookup.answer(_query, _three);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 10));
      }
      await tester.pumpAndSettle();
      expect(_queries(app), [_query]);
      expect(find.text(_heading), findsNothing);
    });

    testWidgets('S04-27 AC2: the same with the whole lookup unavailable '
        'and then available again', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer(_query, _three);
      await openAdd(tester, app);
      app.addressLookup.available = false;
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [_query]);
      app.addressLookup.available = true;
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(_queries(app), [_query]);
      expect(find.text(_heading), findsNothing);
    });

    testWidgets("S04-27 AC2: when the user's typing ends on the same text, "
        'the query is asked once more, and its answer shows', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.fail(_query);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [_query]);

      app.addressLookup.answer(_query, _three);
      // A key off and back on, then a pause: the same text.
      await _enter(tester, 'Street address', '1234 County Road 10');
      await _enter(tester, 'Street address', '1234 County Road 102');
      await tester.pump(lookupPause - const Duration(milliseconds: 1));
      expect(_queries(app), [_query]);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(_queries(app), [_query, _query]);
      expect(find.text(_heading), findsOneWidget);
      expect(_row(_llanoLine), findsOneWidget);
    });

    testWidgets('S04-27 AC2: when the user returns to an address field '
        'without changing it, the query is asked once more after '
        'lookupPause, and its answer shows', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.fail(_query);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [_query]);

      app.addressLookup.answer(_query, _three);
      await _focus(tester, 'Name');
      await tester.pump(const Duration(seconds: 5));
      expect(_queries(app), [_query], reason: 'Name is not an address field');
      await _focus(tester, 'Street address');
      await tester.pump(lookupPause - const Duration(milliseconds: 1));
      expect(_queries(app), [_query]);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(_queries(app), [_query, _query]);
      expect(_row(_llanoLine), findsOneWidget);
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
    });

    testWidgets('S04-27 AC2: returning to City or to the State and ZIP row '
        'asks too, and the list shows under the field returned to', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.fail(_query);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      app.addressLookup.answer(_query, _three);

      await _focus(tester, 'ZIP');
      await _pausePast(tester);
      expect(_queries(app), [_query, _query]);
      final list = tester.getRect(_list);
      expect(list.top, greaterThan(tester.getRect(textField('ZIP')).bottom));
      expect(list.top, greaterThan(tester.getRect(textField('City')).bottom));
    });

    testWidgets('S04-27 AC2: each request has one user action behind it: an '
        '"unavailable" answer to a re-ask asks nothing by itself, and the '
        'next return asks once more', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.fail(_query);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await _focus(tester, 'Name');
      await _focus(tester, 'Street address');
      await _pausePast(tester);
      expect(_queries(app), [_query, _query]);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(_queries(app), [_query, _query], reason: 'no loop');

      await _focus(tester, 'Name');
      await _focus(tester, 'City');
      await _pausePast(tester);
      expect(_queries(app), [_query, _query, _query]);
      expect(find.text(_heading), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final (name, answer) in [
      ('got suggestions', _three),
      ('got no match', const <LookupPlace>[]),
    ]) {
      testWidgets('S04-27 AC2: a query that $name isn\'t asked again by '
          'returning to the field (S04-3 AC2, unchanged)', (tester) async {
        useScreenSize(tester, height: 2400);
        final app = _lookupApp();
        app.addressLookup.answer(_query, answer);
        await openAdd(tester, app);
        await _enter(tester, 'Street address', '1234 County Road 102');
        await _pausePast(tester);
        expect(_queries(app), [_query]);
        for (final field in ['Name', 'Street address', 'City', 'ZIP']) {
          await _focus(tester, field);
          await _pausePast(tester);
        }
        expect(_queries(app), [_query]);
        // Nor when typing ends on the same text.
        await _enter(tester, 'Street address', '1234 County Road 10');
        await _enter(tester, 'Street address', '1234 County Road 102');
        await _pausePast(tester);
        expect(_queries(app), [_query]);
      });
    }

    testWidgets('S04-27 AC2: an "unavailable" answer arriving while the user '
        'pauses again on the same text: that pause is the action, so it is '
        'asked once more when the request returns', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.fail(_query);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(lookup.heldQueries, [_query]);
      // Typed off and back on while it runs, and paused.
      await _enter(tester, 'Street address', '1234 County Road 10');
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [_query], reason: 'one request at a time');
      // The fake reads its answer when released: the first is
      // "unavailable", the second has the places.
      lookup.release(_query);
      await tester.pumpAndSettle();
      expect(_queries(app), [_query, _query]);
      lookup.answer(_query, _three);
      lookup.release(_query);
      await tester.pumpAndSettle();
      expect(_row(_llanoLine), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(app), [_query, _query]);
    });

    testWidgets("S04-27 AC2: an owner card's mailing address follows the "
        'same rule, with no box', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = _lookupApp();
      const owner = 'PO Box 12, TX';
      app.addressLookup.fail(owner);
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Street or PO box', 'PO Box 12');
      await _pausePast(tester);
      expect(_queries(app), [owner]);
      app.addressLookup.answer(owner, const [
        LookupPlace(
          streetName: 'PO Box 12',
          city: 'Llano',
          state: 'Texas',
          postalCode: '78643',
          countryCode: 'US',
        ),
      ]);
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(app), [owner]);
      await _focus(tester, 'Name', index: 1);
      await _focus(tester, 'Street or PO box');
      await _pausePast(tester);
      expect(_queries(app), [owner, owner]);
      expect(app.addressLookup.requests.last.within, isNull);
      expect(find.text('PO Box 12, Llano, TX 78643'), findsOneWidget);
    });
  });

  group('S04-27 AC4: the focused field above a list that goes', () {
    const keyboard = 280.0;
    const keyboardTop = 640 - keyboard;
    final street = textField('Street address');
    final city = textField('City');

    ScrollPosition form(WidgetTester tester) => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(SingleChildScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;

    double roomTop(WidgetTester tester) =>
        tester.getRect(find.byType(AppBar)).bottom;

    bool inRoom(WidgetTester tester, Rect rect) =>
        rect.top >= roomTop(tester) - 0.01 && rect.bottom <= keyboardTop + 0.01;

    /// QA's R8d.1 probe up to the tap: at 360 x 640 dp with a 280 dp
    /// keyboard, a three-row list under Street address, "Llan" typed in
    /// City, then, before the pause ends, the form dragged down so Street
    /// address shows 40 dp under the app bar, and Street address tapped.
    Future<TestApp> probe(WidgetTester tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      tester.view.viewInsets = FakeViewPadding(
        bottom: keyboard * tester.view.devicePixelRatio,
      );
      final app = _lookupApp();
      app.addressLookup.answer(_query, _three);
      await openAdd(tester, app);
      await tester.ensureVisible(street);
      await tester.pumpAndSettle();
      await tester.showKeyboard(street);
      await tester.pumpAndSettle();
      await tester.enterText(street, '1234 County Road 102');
      await tester.pumpAndSettle();
      await _pausePast(tester);
      expect(_list, findsOneWidget);
      expect(
        tester.getRect(_list).top,
        greaterThan(tester.getRect(street).bottom),
      );

      await tester.showKeyboard(city);
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      await tester.enterText(city, 'Llan');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      // Dragged down: Street address 40 dp under the app bar.
      final position = form(tester);
      position.jumpTo(
        position.pixels + tester.getRect(street).top - roomTop(tester) - 40,
      );
      await tester.pump();
      final rect = tester.getRect(street);
      await tester.tapAt(Offset(rect.left + 40, rect.center.dy));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(_hasFocus(tester, street), isTrue);
      expect(_hasFocus(tester, city), isFalse);
      expect(_list, findsOneWidget, reason: 'the pause has not ended');
      expect(inRoom(tester, tester.getRect(street)), isTrue);
      return app;
    }

    testWidgets('S04-27 AC4: when the list goes at the pause\'s end, Street '
        'address stays where it was on screen with its focus', (tester) async {
      final app = await probe(tester);
      final before = tester.getRect(street);
      await tester.pump(lookupPause);
      expect(_list, findsNothing);
      expect(tester.getRect(street).top, moreOrLessEquals(before.top));
      await tester.pumpAndSettle();
      expect(tester.getRect(street).top, moreOrLessEquals(before.top));
      expect(_hasFocus(tester, street), isTrue);
      expect(inRoom(tester, tester.getRect(street)), isTrue);
      // City's query was asked, and its answer (none) changes nothing.
      expect(_queries(app).last, '1234 County Road 102, Llan, TX');
      expect(textIn(tester, 'City'), 'Llan');
    });

    testWidgets('S04-27 AC4: when the list goes on a pick, Street address '
        'stays where it was on screen with its focus', (tester) async {
      await probe(tester);
      final before = tester.getRect(street);
      final row = tester.getRect(_row(_llanoLine));
      expect(inRoom(tester, row), isTrue);
      await tester.tapAt(row.center);
      await tester.pump();
      expect(_list, findsNothing);
      expect(tester.getRect(street).top, moreOrLessEquals(before.top));
      await tester.pumpAndSettle();
      expect(tester.getRect(street).top, moreOrLessEquals(before.top));
      expect(_hasFocus(tester, street), isTrue);
      expect(textIn(tester, 'City'), 'Llano');
    });

    testWidgets('S04-27 AC4: with no field focused, the correction keys on '
        'the part last edited, as before: City stays where it was', (
      tester,
    ) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      tester.view.viewInsets = FakeViewPadding(
        bottom: keyboard * tester.view.devicePixelRatio,
      );
      final app = _lookupApp();
      app.addressLookup.answer(_query, _three);
      await openAdd(tester, app);
      await tester.ensureVisible(street);
      await tester.pumpAndSettle();
      await tester.showKeyboard(street);
      await tester.enterText(street, '1234 County Road 102');
      await _pausePast(tester);
      expect(_list, findsOneWidget);
      await tester.showKeyboard(city);
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      await tester.enterText(city, 'Llan');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(_hasFocus(tester, city), isFalse);
      expect(_list, findsOneWidget);
      final before = tester.getRect(city);
      await tester.pump(lookupPause);
      expect(_list, findsNothing);
      expect(tester.getRect(city).top, moreOrLessEquals(before.top));
    });
  });
}
