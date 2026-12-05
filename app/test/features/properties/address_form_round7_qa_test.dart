// QA round 7 (v0.4.0) for S04-27, through the whole app with
// `FakeAddressLookup` (never a network or the real geocoder):
// - AC1: "Tex" counts as a value with the State's own error; an owner saved
//   earlier, with its name cleared and State "CO", is no longer dropped
//   silently; and Q182 as built.
// - AC2: what counts as returning (the developer's readings 3 and 4): State
//   to ZIP isn't, Street to City is, another address's field isn't this
//   one's; the app going to the background and back asks nothing; a return
//   while the first request runs; and Save during a return's pause.
// - AC4: the case no test reached: a focused field below the list in
//   another address (an owner card under the physical address's list)
//   keeps D04-7's and D04-8's correction.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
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

/// The query asked for the street below, with State "TX".
const _query = '1234 County Road 102, TX';

Finder get _list => find.byKey(const ValueKey('address-suggestions'));

TestApp _lookupApp() => TestApp()..addressLookup.available = true;

List<String> _queries(TestApp app) => [
  for (final request in app.addressLookup.requests) request.query,
];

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

Future<void> _pausePast(WidgetTester tester) async {
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

bool _hasFocus(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;

/// Add property with the street typed and its lookup "unavailable".
Future<TestApp> _unavailableStreet(WidgetTester tester) async {
  useScreenSize(tester, height: 2400);
  final app = _lookupApp();
  app.addressLookup.fail(_query);
  await openAdd(tester, app);
  await _enter(tester, 'Street address', '1234 County Road 102');
  await _pausePast(tester);
  expect(_queries(app), [_query]);
  return app;
}

void main() {
  group('QA S04-27 AC1', () {
    testWidgets('QA S04-27 AC1 (reading 2): an owner card with only State '
        '"Tex" asks for a name and shows the State\'s own error; a name '
        'alone doesn\'t let it save', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'State', 'Tex', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await saveForm(tester);
      expect(errorUnder(tester, 'State', index: 1), isNotNull);
      expect(find.text('Edit property'), findsOneWidget);

      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      expect(await app.owners.getForProperty(property.id), isEmpty);
    });

    testWidgets('QA S04-27 AC1: an owner saved earlier, its name cleared and '
        'only State "CO" left, asks for a name instead of being dropped on '
        'Save', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await app.owners.setOwners(property.id, const [
        OwnerFields(name: 'Jane Roe'),
      ]);
      await openEdit(tester, app, property);
      await typeIn(tester, 'Name', '', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      await typeIn(tester, 'State', 'CO', index: 1);
      expect(errorUnder(tester, 'Name', index: 1), "Enter the owner's name");
      await saveForm(tester);
      expect(find.text('Edit property'), findsOneWidget);
      expect(
        (await app.owners.getForProperty(property.id)).single.name,
        'Jane Roe',
      );
    });

    // Changed on 2026-12-05 for S04-40 AC7 (O39, the owner's answer to
    // Q182): it pinned reading 1 (the State dropped, no mailing address at
    // all); an owner card now keeps a State typed on its own, so the owner
    // is saved with mailing State "CO" and no street, city or ZIP.
    testWidgets('QA S04-27 AC1 (reading 1 replaced by S04-40, O39): a name '
        'and only State "CO" saves the owner with mailing State "CO" and no '
        'street, city or ZIP', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Roe', index: 1);
      await typeIn(tester, 'State', 'CO', index: 1);
      await saveForm(tester);
      expect(find.text('Edit property'), findsNothing);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.name, 'Jane Roe');
      expect(owner.mailingStreet, isNull);
      expect(owner.mailingCity, isNull);
      expect(owner.mailingState, 'CO');
      expect(owner.mailingZip, isNull);
    });
  });

  group('QA S04-27 AC2: what counts as returning', () {
    testWidgets('QA S04-27 AC2 (reading 3): Street to State is a return and '
        'asks; State to ZIP and back is not; ZIP to City is', (tester) async {
      final app = await _unavailableStreet(tester);
      await _focus(tester, 'State');
      await _pausePast(tester);
      expect(_queries(app), hasLength(2), reason: 'Street to State');
      await _focus(tester, 'ZIP');
      await _pausePast(tester);
      await _focus(tester, 'State');
      await _pausePast(tester);
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(app), hasLength(2), reason: 'within State and ZIP');
      await _focus(tester, 'City');
      await _pausePast(tester);
      expect(_queries(app), hasLength(3), reason: 'ZIP to City');
      expect(_queries(app).toSet(), {_query});
    });

    testWidgets('QA S04-27 AC2 (reading 4): a re-asked list shows under '
        'City when City is the part returned to, and nowhere else', (
      tester,
    ) async {
      final app = await _unavailableStreet(tester);
      app.addressLookup.answer(_query, _three);
      await _focus(tester, 'City');
      await _pausePast(tester);
      expect(_list, findsOneWidget);
      final list = tester.getRect(_list);
      expect(list.top, greaterThan(tester.getRect(textField('City')).bottom));
      expect(list.bottom, lessThan(tester.getRect(textField('State')).top));
      expect(find.text(_llanoLine), findsOneWidget);
    });

    testWidgets("QA S04-27 AC2: focus into an owner card's address is not a "
        "return to the physical address: only that address's own fields "
        'ask it again', (tester) async {
      useScreenSize(tester, height: 2600);
      final app = _lookupApp();
      app.addressLookup.fail(_query);
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_queries(app), [_query]);
      for (final label in ['Street or PO box', 'City', 'ZIP']) {
        // The owner card's City and ZIP are the second of their labels.
        await _focus(tester, label, index: label == 'Street or PO box' ? 0 : 1);
        await _pausePast(tester);
      }
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(app), [_query]);
      await _focus(tester, 'City');
      await _pausePast(tester);
      expect(_queries(app), [_query, _query]);
    });

    testWidgets('QA S04-27 AC2: the app going to the background and coming '
        'back, with the signal back too, asks nothing; the next return '
        'does', (tester) async {
      final app = await _unavailableStreet(tester);
      app.addressLookup.answer(_query, _three);
      final binding = tester.binding;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
        await tester.pump(const Duration(seconds: 2));
      }
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(_queries(app), [_query]);
      expect(find.text(_heading), findsNothing);
      expect(_hasFocus(tester, textField('Street address')), isTrue);

      await _focus(tester, 'Name');
      await _focus(tester, 'Street address');
      await _pausePast(tester);
      expect(_queries(app), [_query, _query]);
      expect(find.text(_llanoLine), findsOneWidget);
    });

    testWidgets('QA S04-27 AC2: a return while the first request is still '
        'running asks nothing once it comes back "unavailable"; the next '
        'return asks once', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup
        ..fail(_query)
        ..holding = true;
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await tester.pump(lookupPause);
      expect(lookup.heldQueries, [_query]);
      await _focus(tester, 'Name');
      await _focus(tester, 'City');
      await tester.pump(lookupPause);
      lookup.release(_query);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 1));
      expect(_queries(app), [_query]);

      lookup.holding = false;
      await _focus(tester, 'Name');
      await _focus(tester, 'City');
      await _pausePast(tester);
      expect(_queries(app), [_query, _query]);
    });

    testWidgets('QA S04-27 AC2: Save during a return\'s pause asks nothing '
        'after it (NFR-15: Save never waits on a lookup)', (tester) async {
      final app = await _unavailableStreet(tester);
      await typeIn(tester, 'Name', 'Home Ranch');
      await _focus(tester, 'Street address');
      expect(_queries(app), [_query]);
      await saveForm(tester);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Add property'), findsNothing);
      expect(_queries(app), [_query]);
    });
  });

  group('QA S04-27 AC4: the focused field below the list', () {
    const keyboard = 280.0;
    final street = textField('Street address');
    final city = textField('City');
    final ownerStreet = textField('Street or PO box');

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

    testWidgets('QA S04-27 AC4 (reading 6): with an owner card\'s "Street or '
        'PO box" focused, below the physical address\'s list, the '
        'correction applies when the list goes: the focused field stays '
        'where it was on screen, with its focus', (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      tester.view.viewInsets = FakeViewPadding(
        bottom: keyboard * tester.view.devicePixelRatio,
      );
      final app = _lookupApp();
      app.addressLookup.answer(_query, _three);
      final property = await app.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await tester.pumpAndSettle();

      // A three-row list under Street address.
      await tester.ensureVisible(street);
      await tester.pumpAndSettle();
      await tester.showKeyboard(street);
      await tester.pumpAndSettle();
      await tester.enterText(street, '1234 County Road 102');
      await tester.pumpAndSettle();
      await _pausePast(tester);
      expect(_list, findsOneWidget);
      expect(_queries(app), [_query]);

      // "Llan" typed in City, then, before the pause ends, the owner's
      // street tapped, below the list.
      await tester.showKeyboard(city);
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      await tester.enterText(city, 'Llan');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(ownerStreet);
      await tester.pump();
      final target = tester.getRect(ownerStreet);
      await tester.tapAt(Offset(target.left + 40, target.center.dy));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(_hasFocus(tester, ownerStreet), isTrue);
      expect(_hasFocus(tester, city), isFalse);
      expect(_list, findsOneWidget, reason: 'the pause has not ended');
      final listHeight = tester.getRect(_list).height;
      final listBottom = tester.getRect(_list).bottom;
      final before = tester.getRect(ownerStreet);
      expect(before.top, greaterThan(listBottom), reason: 'below the list');
      expect(before.top, greaterThanOrEqualTo(56));
      expect(before.bottom, lessThanOrEqualTo(640 - keyboard));
      // Without the correction the field would move up by the list's
      // height: the form is scrolled further than that.
      expect(listHeight, greaterThan(100));
      expect(form(tester).pixels, greaterThan(listHeight));

      // Frame by frame until the pause ends and the list goes: the field
      // never moves, on the frame the list goes included.
      for (var i = 0; i < 40 && _list.evaluate().isNotEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getRect(ownerStreet).top, moreOrLessEquals(before.top));
      }
      expect(_list, findsNothing);
      await tester.pumpAndSettle();
      expect(tester.getRect(ownerStreet).top, moreOrLessEquals(before.top));
      expect(_hasFocus(tester, ownerStreet), isTrue);
      expect(_queries(app).last, '1234 County Road 102, Llan, TX');
    });
  });
}
