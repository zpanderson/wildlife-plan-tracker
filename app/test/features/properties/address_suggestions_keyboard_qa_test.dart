// QA (round 8b) for D04-5: the list under the field typed in, with a 280 dp
// keyboard at 360 x 640 dp and Roboto, as in the developer's
// `address_suggestions_keyboard_test.dart`. Here the field is placed where
// the phone's own caret scroll leaves it (no test scroll), and the cases
// the developer's tests don't reach: a list going away above the field the
// user is typing in (D04-7), the owner card's other parts, the caret, typing
// on during the reveal, and the end of the form.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import '../map/map_overlays_layout_test.dart' show useLargeText;

const _keyboard = 280.0;
const _keyboardTop = 640 - _keyboard;
const _heading = 'Suggested addresses, from Google';
const _hide = 'Hide suggestions';

const _alpha = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Llano',
  state: 'Texas',
  postalCode: '78643',
  countryCode: 'US',
  latitude: 30.75,
  longitude: -98.67,
);
const _alphaLine = '1234 County Road 102, Llano, TX 78643';
const _beta = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Buchanan Dam',
  state: 'TX',
  postalCode: '78609',
  countryCode: 'US',
  latitude: 30.74,
  longitude: -98.42,
);
const _gamma = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102A',
  city: 'Kingsland',
  state: 'Texas',
  postalCode: '78639',
  countryCode: 'US',
  latitude: 30.66,
  longitude: -98.44,
);
const _gammaLine = '1234 County Road 102A, Kingsland, TX 78639';
const _three = [_alpha, _beta, _gamma];

Finder get _list => find.byKey(const ValueKey('address-suggestions'));

Finder _row(String line) =>
    find.ancestor(of: find.text(line), matching: find.byType(ListTile));

ScrollPosition _form(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

double _roomTop(WidgetTester tester) =>
    tester.getRect(find.byType(AppBar)).bottom;

bool _inRoom(WidgetTester tester, Rect rect) =>
    rect.top >= _roomTop(tester) - 0.01 && rect.bottom <= _keyboardTop + 0.01;

EditableText _editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

Future<TestApp> _phone(WidgetTester tester, {double scale = 1}) async {
  await useLargeText(tester, phone: const Size(360, 640), scale: scale);
  tester.view.viewInsets = FakeViewPadding(
    bottom: _keyboard * tester.view.devicePixelRatio,
  );
  return TestApp()..addressLookup.available = true;
}

/// Taps [field] and types [text] as the user does: the phone's own caret
/// scroll places the field, with no test scroll.
Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.showKeyboard(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

/// Street address typed with the field at the top: its three-row list
/// shows under it.
Future<void> _streetList(WidgetTester tester, TestApp app) async {
  final lookup = app.addressLookup;
  final street = textField('Street address');
  await tester.ensureVisible(street);
  await tester.pumpAndSettle();
  await _type(tester, street, '1234 County Road 102');
  await tester.pump(lookupPause);
  if (lookup.holding) lookup.releaseAll();
  await tester.pumpAndSettle();
  expect(_list, findsOneWidget);
  expect(tester.getRect(_list).top, greaterThan(tester.getRect(street).bottom));
}

void main() {
  group('QA D04-5 AC4 D04-7: a list going away above the field typed in', () {
    for (final (label, index, scale) in [
      ('City', 0, 1.0),
      ('ZIP', 0, 1.0),
      ('City', 0, 1.15),
    ]) {
      testWidgets('QA D04-5 AC4 D04-7: with a three-row list under Street '
          'address, typing in $label at ${scale}x text keeps $label in view '
          'when the pause ends and that list goes, while the next answer is '
          'on its way and after it brings nothing', (tester) async {
        final app = await _phone(tester, scale: scale);
        app.addressLookup
          ..holding = true
          ..answer('1234 County Road 102, TX', _three);
        await openAdd(tester, app);
        await _streetList(tester, app);
        final field = textField(label, index: index);
        await _type(tester, field, label == 'City' ? 'Llano' : '78643');
        expect(_inRoom(tester, tester.getRect(field)), isTrue);
        await tester.pump(lookupPause);
        await tester.pumpAndSettle();
        expect(_list, findsNothing);
        expect(
          _inRoom(tester, tester.getRect(field)),
          isTrue,
          reason: 'while the answer is on its way: ${tester.getRect(field)}',
        );
        app.addressLookup.releaseAll();
        await tester.pumpAndSettle();
        expect(
          _inRoom(tester, tester.getRect(field)),
          isTrue,
          reason: 'after an answer with nothing: ${tester.getRect(field)}',
        );
      }, skip: true); // D04-7
    }

    testWidgets("QA D04-5 AC4 D04-7: the same for an owner card's City under "
        "a list on the card's street", (tester) async {
      final app = await _phone(tester);
      app.addressLookup
        ..holding = true
        ..answer('1234 County Road 102, TX', _three);
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      final ownerStreet = textField('Street or PO box');
      await tester.ensureVisible(ownerStreet);
      await tester.pumpAndSettle();
      await _type(tester, ownerStreet, '1234 County Road 102');
      await tester.pump(lookupPause);
      app.addressLookup.releaseAll();
      await tester.pumpAndSettle();
      expect(_list, findsOneWidget);
      final ownerCity = textField('City', index: 1);
      await _type(tester, ownerCity, 'Llano');
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(_inRoom(tester, tester.getRect(ownerCity)), isTrue);
    }, skip: true); // D04-7

    testWidgets('QA D04-5 today (D04-7): with a three-row list under Street '
        'address, City typed in where the caret scroll leaves it (y 281 to '
        '337) is moved to y 25 to 81, under the app bar, when the pause ends; '
        'with no list in the next answer it stays there', (tester) async {
      final app = await _phone(tester);
      app.addressLookup
        ..holding = true
        ..answer('1234 County Road 102, TX', _three);
      await openAdd(tester, app);
      await _streetList(tester, app);
      final city = textField('City');
      await _type(tester, city, 'Llano');
      expect(tester.getRect(city).top, moreOrLessEquals(281, epsilon: 2));
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(tester.getRect(city).top, lessThan(_roomTop(tester)));
      expect(tester.getRect(city).top, moreOrLessEquals(25, epsilon: 2));
      app.addressLookup.releaseAll();
      await tester.pumpAndSettle();
      expect(tester.getRect(city).top, lessThan(_roomTop(tester)));
      // The caret and focus are where they were.
      expect(_editable(tester, city).focusNode.hasFocus, isTrue);
      expect(_editable(tester, city).controller.selection.baseOffset, 5);
    });
  });

  group('QA D04-5 AC2: the list moving to the field typed in', () {
    testWidgets('QA D04-5 AC2: from a three-row list under Street address to '
        "City's own answer, with City where the caret scroll leaves it: City, "
        'the heading and the first row end in view, one list only', (
      tester,
    ) async {
      final app = await _phone(tester);
      app.addressLookup
        ..answer('1234 County Road 102, TX', [_gamma, _beta])
        ..answer('1234 County Road 102, Llano, TX', _three);
      await openAdd(tester, app);
      await _streetList(tester, app);
      final city = textField('City');
      await _type(tester, city, 'Llano');
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      expect(_list, findsOneWidget);
      expect(find.text(_heading), findsOneWidget);
      expect(
        tester.getRect(_list).top,
        greaterThan(tester.getRect(city).bottom),
      );
      expect(_inRoom(tester, tester.getRect(city)), isTrue);
      expect(_inRoom(tester, tester.getRect(_row(_alphaLine))), isTrue);
      expect(_editable(tester, city).focusNode.hasFocus, isTrue);
    });
  });

  group("QA D04-5 AC3: an owner card's City and State and ZIP", () {
    for (final (label, index, text, query) in [
      ('City', 1, 'Llano', '1234 County Road 102, Llano, TX'),
      ('ZIP', 1, '78643', '1234 County Road 102, TX 78643'),
    ]) {
      testWidgets("QA D04-5 AC3: typing in an owner card's $label shows the "
          'list under it (City) or under the State and ZIP row, with the '
          'field, the heading and the first row in view', (tester) async {
        final app = await _phone(tester);
        app.addressLookup.answer(query, _three);
        await openAdd(tester, app);
        await tapVisible(tester, find.text('Add owner'));
        final ownerStreet = textField('Street or PO box');
        await tester.ensureVisible(ownerStreet);
        await tester.pumpAndSettle();
        await _type(tester, ownerStreet, '1234 County Road 102');
        await tester.pump(lookupPause);
        await tester.pumpAndSettle();
        expect(_list, findsNothing);
        final field = textField(label, index: index);
        await _type(tester, field, text);
        await tester.pump(lookupPause);
        await tester.pumpAndSettle();
        expect(_list, findsOneWidget);
        expect(
          tester.getRect(_list).top,
          greaterThan(tester.getRect(field).bottom),
        );
        if (label == 'City') {
          expect(
            tester.getRect(_list).bottom,
            lessThan(tester.getRect(textField('State', index: 1)).top),
          );
        } else {
          expect(
            tester.getRect(_list).top,
            greaterThan(tester.getRect(textField('State', index: 1)).bottom),
          );
          expect(
            tester.getRect(_list).bottom,
            lessThan(tester.getRect(textField('Phone')).top),
          );
        }
        expect(_inRoom(tester, tester.getRect(field)), isTrue);
        expect(_inRoom(tester, tester.getRect(_row(_alphaLine))), isTrue);
        expect(_editable(tester, field).focusNode.hasFocus, isTrue);
      });
    }
  });

  group('QA D04-5 AC4: focus, caret and typing on', () {
    testWidgets('QA D04-5 AC4: the reveal leaves focus, the caret and the '
        'text as they were; typing on during its 200 ms animation throws '
        'nothing and the field stays in view', (tester) async {
      final app = await _phone(tester);
      app.addressLookup.answer('1234 County Road 102, TX', _three);
      await openAdd(tester, app);
      final street = textField('Street address');
      await tester.ensureVisible(street);
      await tester.pumpAndSettle();
      await _type(tester, street, '1234 County Road 102');
      // Street address low, its bottom at the keyboard, before the pause
      // ends: the reveal must scroll.
      final position = _form(tester);
      position.jumpTo(
        position.pixels + tester.getRect(street).bottom - _keyboardTop,
      );
      await tester.pump();
      final before = position.pixels;
      final editable = _editable(tester, street);
      editable.controller.selection = const TextSelection.collapsed(offset: 4);
      await tester.pump(lookupPause);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // Mid-animation: the user types on.
      expect(_list, findsOneWidget);
      expect(position.pixels, greaterThan(before));
      expect(position.isScrollingNotifier.value, isTrue);
      expect(_editable(tester, street).controller.selection.baseOffset, 4);
      expect(_editable(tester, street).focusNode.hasFocus, isTrue);
      await tester.enterText(street, '1234 County Road 1023');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_inRoom(tester, tester.getRect(street)), isTrue);
      expect(_editable(tester, street).focusNode.hasFocus, isTrue);
      expect(_form(tester).pixels, greaterThan(before));
      expect(_inRoom(tester, tester.getRect(_row(_alphaLine))), isTrue);
      // The list stays while the user types on (S04-3 handoff item 1).
      expect(_list, findsOneWidget);
    });
  });

  testWidgets("QA D04-5 (developer's choice 4): a pick of the last row with "
      'the form scrolled to its end lets Flutter clamp the offset; the fields '
      'above the list slide down into view and "Add owner" stays put', (
    tester,
  ) async {
    final app = await _phone(tester);
    app.addressLookup.answer('1234 County Road 102, TX 78643', _three);
    await openAdd(tester, app);
    await tapVisible(tester, find.text('Add owner'));
    await tapVisible(tester, find.text('Add owner'));
    final street = textField('Street or PO box', index: 1);
    await tester.ensureVisible(street);
    await tester.pumpAndSettle();
    await _type(tester, street, '1234 County Road 102');
    final zip = textField('ZIP', index: 2);
    await tester.ensureVisible(zip);
    await tester.pumpAndSettle();
    await _type(tester, zip, '78643');
    await tester.pump(lookupPause);
    await tester.pumpAndSettle();
    expect(_list, findsOneWidget);
    final position = _form(tester);
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
    final addOwner = tester.getRect(find.text('Add owner'));
    expect(tester.getRect(zip).bottom, lessThan(_roomTop(tester)));
    await tester.tap(find.text(_gammaLine));
    await tester.pumpAndSettle();
    expect(_list, findsNothing);
    expect(find.byTooltip(_hide), findsNothing);
    expect(tester.getRect(find.text('Add owner')), addOwner);
    expect(tester.getRect(zip).bottom, greaterThan(_roomTop(tester)));
    expect(tester.takeException(), isNull);
  });
}
