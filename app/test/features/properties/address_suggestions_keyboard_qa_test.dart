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
import 'package:wildlife_plan_tracker/core/widgets/action_bar.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import '../map/map_overlays_layout_test.dart' show useLargeText;

const _keyboard = 280.0;

/// See [_phone].
const _barRoom = 640.0 + 73;

/// The bottom of the room: the top of the form's Save bar, which rides on
/// the keyboard (2026-12-21, S08-2, L1: Save moved from the app bar to a
/// bar above the keyboard; until then the room ended at the keyboard's
/// top).
double _roomBottom(WidgetTester tester) {
  final bar = tester.getRect(
    find.descendant(
      of: find.byType(BottomActionBar),
      matching: find.byKey(const ValueKey('bottom-action-bar')),
    ),
  );
  final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
  expect(bar.bottom, moreOrLessEquals(screen - _keyboard));
  return bar.top;
}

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
const _betaLine = '1234 County Road 102, Buchanan Dam, TX 78609';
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
    rect.top >= _roomTop(tester) - 0.01 &&
    rect.bottom <= _roomBottom(tester) + 0.01;

EditableText _editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

/// The phone, [height] dp tall. [_barRoom] is 640 plus the Save bar's
/// 73 dp (2026-12-21, S08-2, L1): the room above the bar is then as it was
/// above the keyboard, for the cases that need the list partly under the
/// app bar.
Future<TestApp> _phone(
  WidgetTester tester, {
  double scale = 1,
  double height = 640,
}) async {
  await useLargeText(tester, phone: Size(360, height), scale: scale);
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

/// The EditableText inside [field]: the line the user types on, without
/// the field's helper or error text.
Finder _text(Finder field) =>
    find.descendant(of: field, matching: find.byType(EditableText));

/// Street address typed (no answer for it), then City: City's own
/// three-row list shows under City. Returns City.
Future<Finder> _cityList(WidgetTester tester, TestApp app) async {
  app.addressLookup.answer('1234 County Road 102, Llano, TX', _three);
  final street = textField('Street address');
  await tester.ensureVisible(street);
  await tester.pumpAndSettle();
  await _type(tester, street, '1234 County Road 102');
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
  expect(_list, findsNothing);
  final city = textField('City');
  await _type(tester, city, 'Llano');
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
  expect(_list, findsOneWidget);
  expect(tester.getRect(_list).top, greaterThan(tester.getRect(city).bottom));
  expect(
    tester.getRect(_list).bottom,
    lessThan(tester.getRect(textField('State')).top),
  );
  return city;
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
      });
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
        position.pixels + tester.getRect(street).bottom - _roomBottom(tester),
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
    // 2026-12-21 (S09-4): the annual report's card is after the owners'
    // now. Folded, and with 140 dp more room for its height, the list's
    // last row shows at the form's end as before.
    final app = await _phone(tester, height: _barRoom + 140);
    app.addressLookup.answer('1234 County Road 102, TX 78643', _three);
    await openAdd(tester, app);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('property-form-propertyReport-toggle')),
    );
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

  group('QA D04-7 (round 8c): the fix', () {
    for (final (label, index, scale, owner) in [
      ('City', 0, 1.0, false),
      ('City', 0, 1.15, false),
      ('ZIP', 0, 1.15, false),
      ('City', 1, 1.15, true),
    ]) {
      final where = owner ? "an owner card's $label" : label;
      testWidgets('QA D04-7: at ${scale}x text, $where stays exactly where '
          'it was on every frame from the pause ending through the list '
          'going and an answer with nothing; focus and a caret mid-text '
          'are untouched', (tester) async {
        final app = await _phone(tester, scale: scale);
        app.addressLookup
          ..holding = true
          ..answer('1234 County Road 102, TX', _three);
        await openAdd(tester, app);
        if (owner) {
          await tapVisible(tester, find.text('Add owner'));
          final ownerStreet = textField('Street or PO box');
          await tester.ensureVisible(ownerStreet);
          await tester.pumpAndSettle();
          await _type(tester, ownerStreet, '1234 County Road 102');
          await tester.pump(lookupPause);
          app.addressLookup.releaseAll();
          await tester.pumpAndSettle();
          expect(_list, findsOneWidget);
        } else {
          await _streetList(tester, app);
        }
        final field = textField(label, index: index);
        await _type(tester, field, label == 'City' ? 'Llano' : '78643');
        _editable(tester, field).controller.selection =
            const TextSelection.collapsed(offset: 2);
        await tester.pump();
        final before = tester.getRect(field);
        expect(_inRoom(tester, before), isTrue);
        // Frame by frame, 16 ms apart, through the frame the pause ends in
        // and 20 frames after it.
        expect(_list, findsOneWidget);
        var framesAfter = -1;
        for (var frame = 0; frame < 100 && framesAfter < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (framesAfter >= 0 || _list.evaluate().isEmpty) framesAfter++;
          expect(
            tester.getRect(field).top,
            moreOrLessEquals(before.top),
            reason: 'frame $frame',
          );
        }
        expect(_list, findsNothing);
        expect(framesAfter, 20);
        app.addressLookup.releaseAll();
        await tester.pump();
        expect(tester.getRect(field).top, moreOrLessEquals(before.top));
        await tester.pumpAndSettle();
        expect(tester.getRect(field).top, moreOrLessEquals(before.top));
        expect(_editable(tester, field).focusNode.hasFocus, isTrue);
        expect(_editable(tester, field).controller.selection.baseOffset, 2);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('QA D04-7: the correction is the list with its space: the '
        'content above the list moves down by it, so Street address comes '
        'back into view above City', (tester) async {
      final app = await _phone(tester);
      app.addressLookup
        ..holding = true
        ..answer('1234 County Road 102, TX', _three);
      await openAdd(tester, app);
      await _streetList(tester, app);
      final street = textField('Street address');
      final city = textField('City');
      await _type(tester, city, 'Llano');
      final listAndSpace =
          tester.getRect(city).top - tester.getRect(street).bottom;
      final streetBefore = tester.getRect(street);
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      final gap = tester.getRect(city).top - tester.getRect(street).bottom;
      expect(
        tester.getRect(street).top - streetBefore.top,
        moreOrLessEquals(listAndSpace - gap),
      );
      expect(_inRoom(tester, tester.getRect(street)), isTrue);
      app.addressLookup.releaseAll();
      await tester.pumpAndSettle();
    });

    for (final (action, scale) in [
      ('pick', 1.0),
      ('pick', 1.15),
      ('hide', 1.0),
    ]) {
      testWidgets('QA D04-7 D04-8: a $action in the list under Street address '
          'while City is being typed in, at ${scale}x text, leaves City in '
          'view', (tester) async {
        final app = await _phone(tester, scale: scale, height: _barRoom);
        app.addressLookup.answer('1234 County Road 102, TX', _three);
        await openAdd(tester, app);
        await _streetList(tester, app);
        final city = textField('City');
        await _type(tester, city, 'Llan');
        expect(_list, findsOneWidget);
        final target = action == 'pick'
            ? _row(_alphaLine)
            : find.ancestor(
                of: find.byTooltip(_hide),
                matching: find.byType(IconButton),
              );
        // Tapped where it shows below the app bar, as the user would.
        final rect = tester.getRect(target);
        expect(rect.bottom, greaterThan(_roomTop(tester) + 8));
        await tester.tapAt(Offset(rect.center.dx, rect.bottom - 8));
        await tester.pumpAndSettle();
        expect(_list, findsNothing);
        expect(
          _inRoom(tester, tester.getRect(city)),
          isTrue,
          reason: 'City at ${tester.getRect(city)}',
        );
      });
    }
  });

  group('QA D04-8 (round 8d): a pick or hide in a list above the field typed '
      'in', () {
    for (final (label, owner, scale) in [
      ('City', false, 1.0),
      ('City', false, 1.15),
      ('ZIP', false, 1.0),
      ('ZIP', false, 1.15),
      ('City', true, 1.0),
      ('City', true, 1.15),
      ('ZIP', true, 1.0),
      ('ZIP', true, 1.15),
    ]) {
      for (final action in ['pick', 'hide']) {
        final where = owner ? "an owner card's $label" : label;
        testWidgets('QA D04-8: at ${scale}x text, a $action in the list on the '
            'street while $where is being typed in leaves $where exactly '
            'where it was on every frame, with its focus, its text and its '
            'caret, and the street back in view above it', (tester) async {
          final app = await _phone(tester, scale: scale, height: _barRoom);
          app.addressLookup.answer('1234 County Road 102, TX', _three);
          await openAdd(tester, app);
          final Finder street;
          if (owner) {
            await tapVisible(tester, find.text('Add owner'));
            street = textField('Street or PO box');
            await tester.ensureVisible(street);
            await tester.pumpAndSettle();
            await _type(tester, street, '1234 County Road 102');
            await tester.pump(lookupPause);
            await tester.pumpAndSettle();
          } else {
            street = textField('Street address');
            await _streetList(tester, app);
          }
          expect(_list, findsOneWidget);
          final field = textField(label, index: owner ? 1 : 0);
          final typed = label == 'City' ? 'Llan' : '7864';
          await _type(tester, field, typed);
          expect(_list, findsOneWidget);
          expect(_inRoom(tester, tester.getRect(_text(field))), isTrue);
          _editable(tester, field).controller.selection =
              const TextSelection.collapsed(offset: 2);
          await tester.pump();
          final roomTop = _roomTop(tester);
          // The target where the user sees it: the first row showing below
          // the app bar, or the X; when the X is under the app bar, the user
          // first drags the form down to show it.
          Finder target;
          var dragged = false;
          if (action == 'pick') {
            target = [_alphaLine, _betaLine, _gammaLine]
                .map(_row)
                .firstWhere((row) => tester.getRect(row).bottom > roomTop + 8);
          } else {
            target = find.ancestor(
              of: find.byTooltip(_hide),
              matching: find.byType(IconButton),
            );
            final x = tester.getRect(target);
            if (x.bottom <= roomTop + 8) {
              dragged = true;
              await tester.drag(
                find.byType(SingleChildScrollView).first,
                // 24 dp more for the drag's touch slop.
                Offset(0, roomTop + 40 - x.top),
              );
              await tester.pumpAndSettle();
              expect(tester.getRect(target).top, greaterThan(roomTop));
              expect(_list, findsOneWidget);
            }
          }
          final before = tester.getRect(field);
          final rect = tester.getRect(target);
          await tester.tapAt(Offset(rect.center.dx, rect.bottom - 8));
          for (var frame = 0; frame < 20; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(_list, findsNothing);
            expect(
              tester.getRect(field).top,
              moreOrLessEquals(before.top),
              reason: 'frame $frame',
            );
          }
          await tester.pumpAndSettle();
          expect(tester.getRect(field).top, moreOrLessEquals(before.top));
          final editable = _editable(tester, field);
          expect(editable.focusNode.hasFocus, isTrue);
          if (action == 'pick') {
            expect(editable.controller.text, isNot(typed));
            expect(
              editable.controller.selection.baseOffset,
              editable.controller.text.length,
            );
          } else {
            expect(editable.controller.text, typed);
            expect(editable.controller.selection.baseOffset, 2);
          }
          if (!dragged) {
            expect(_inRoom(tester, tester.getRect(_text(field))), isTrue);
            expect(
              _inRoom(tester, tester.getRect(street)),
              isTrue,
              reason: 'street at ${tester.getRect(street)}',
            );
          }
          expect(_editable(tester, street).controller.text, startsWith('1234'));
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('QA D04-8: a pick in the list under City while ZIP is being '
        'typed in (before the pause ends) leaves ZIP where it was', (
      tester,
    ) async {
      final app = await _phone(tester);
      await openAdd(tester, app);
      final city = await _cityList(tester, app);
      expect(tester.getRect(_list).top, greaterThan(tester.getRect(city).top));
      final zip = textField('ZIP');
      await _type(tester, zip, '7864');
      expect(_list, findsOneWidget);
      final before = tester.getRect(zip);
      final row = [_alphaLine, _betaLine, _gammaLine]
          .map(_row)
          .firstWhere(
            (row) => tester.getRect(row).bottom > _roomTop(tester) + 8,
          );
      final rect = tester.getRect(row);
      await tester.tapAt(Offset(rect.center.dx, rect.bottom - 8));
      await tester.pump();
      expect(_list, findsNothing);
      expect(tester.getRect(zip).top, moreOrLessEquals(before.top));
      await tester.pumpAndSettle();
      expect(tester.getRect(zip).top, moreOrLessEquals(before.top));
      expect(_editable(tester, zip).focusNode.hasFocus, isTrue);
    });

    for (final action in ['pick', 'hide']) {
      testWidgets("QA D04-8: a $action in City's own list while City is "
          "being typed in (the list isn't above it) doesn't scroll the form "
          'on any frame', (tester) async {
        final app = await _phone(tester);
        await openAdd(tester, app);
        final city = await _cityList(tester, app);
        final target = action == 'pick'
            ? _row(_alphaLine)
            : find.ancestor(
                of: find.byTooltip(_hide),
                matching: find.byType(IconButton),
              );
        final rect = tester.getRect(target);
        expect(_inRoom(tester, rect), isTrue);
        final offset = _form(tester).pixels;
        await tester.tapAt(rect.center);
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_list, findsNothing);
          expect(_form(tester).pixels, offset, reason: 'frame $frame');
        }
        await tester.pumpAndSettle();
        expect(_form(tester).pixels, offset);
        expect(_editable(tester, city).focusNode.hasFocus, isTrue);
      });
    }
  });
}
