// D04-5: the first suggestion in view above the keyboard. The list shows
// under the part of the address typed in (Street address, City, or the
// State and ZIP row) and the form scrolls, only as far as needed, to show
// that field down to the first row. Measured at 360 x 640 dp with a 280 dp
// keyboard (the view's bottom inset; the form's Scaffold resizes), with
// Roboto so text has real widths, as in the map's layout tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/widgets/action_bar.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import '../map/map_overlays_layout_test.dart' show useLargeText;

const _notice =
    'With signal, the address you type is sent to Google to suggest matches.';
const _heading = 'Suggested addresses, from Google';
const _hide = 'Hide suggestions';

/// The keyboard's height.
const _keyboard = 280.0;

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
const _buchananLine = '1234 County Road 102, Buchanan Dam, TX 78609';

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
const _kingslandLine = '1234 County Road 102A, Kingsland, TX 78639';

const _three = [_llano, _buchanan, _kingsland];

Finder get _list => find.byKey(const ValueKey('address-suggestions'));

Finder _row(String line) =>
    find.ancestor(of: find.text(line), matching: find.byType(ListTile));

/// The close button's tap target.
Finder get _hideButton =>
    find.ancestor(of: find.byTooltip(_hide), matching: find.byType(IconButton));

/// The form's scrolling (its one `SingleChildScrollView`).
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

/// The bottom of the form's app bar: the top of the room.
double _roomTop(WidgetTester tester) =>
    tester.getRect(find.byType(AppBar)).bottom;

/// Whether [rect] lies wholly between the app bar and the Save bar on the
/// keyboard.
bool _inRoom(WidgetTester tester, Rect rect) =>
    rect.top >= _roomTop(tester) - 0.01 &&
    rect.bottom <= _roomBottom(tester) + 0.01;

/// Where the field typed in starts.
enum _Start {
  /// Just under the app bar.
  top,

  /// Its bottom at the keyboard's top, where the phone leaves a field it
  /// scrolls into view.
  low,
}

/// The phone at 360 x 640 dp with [scale] text in Roboto and a 280 dp
/// keyboard, the lookup available and three suggestions for [answers]'s
/// queries.
Future<TestApp> _phone(
  WidgetTester tester, {
  double height = 640,
  double scale = 1,
  Brightness brightness = Brightness.light,
  Map<String, List<LookupPlace>> answers = const {},
}) async {
  await useLargeText(
    tester,
    phone: Size(360, height),
    scale: scale,
    brightness: brightness,
  );
  tester.view.viewInsets = FakeViewPadding(
    bottom: _keyboard * tester.view.devicePixelRatio,
  );
  final app = TestApp()..addressLookup.available = true;
  for (final MapEntry(:key, :value) in answers.entries) {
    app.addressLookup.answer(key, value);
  }
  return app;
}

/// Scrolls the form, with no animation, so that [field] starts at [start],
/// and checks it got there.
Future<void> _place(WidgetTester tester, Finder field, _Start start) async {
  final position = _form(tester);
  final rect = tester.getRect(field);
  final delta = switch (start) {
    _Start.top => rect.top - _roomTop(tester),
    _Start.low => rect.bottom - _roomBottom(tester),
  };
  position.jumpTo(position.pixels + delta);
  await tester.pump();
  final placed = tester.getRect(field);
  switch (start) {
    case _Start.top:
      expect(placed.top, moreOrLessEquals(_roomTop(tester)));
    case _Start.low:
      expect(placed.bottom, moreOrLessEquals(_roomBottom(tester)));
  }
}

/// Types [text] in [field] as the user does (focus, then the text, and the
/// field's own caret scroll), then, before the pause ends, scrolls the form
/// so that [field] starts at [start]. Returns the form's scroll offset
/// there; the pause then passes and the answer shows.
Future<double> _typeAt(
  WidgetTester tester,
  Finder field,
  String text,
  _Start start,
) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.showKeyboard(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
  await _place(tester, field, start);
  final offset = _form(tester).pixels;
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
  return offset;
}

/// The heading "Suggested addresses, from Google" with "Hide suggestions".
Rect _headingRect(WidgetTester tester) => tester
    .getRect(find.text(_heading))
    .expandToInclude(tester.getRect(_hideButton));

/// Expects [field], the heading with "Hide suggestions" and the whole first
/// row between the app bar and the keyboard.
void _expectInRoom(WidgetTester tester, Finder field, String where) {
  expect(
    _inRoom(tester, tester.getRect(field)),
    isTrue,
    reason: '$where: the field typed in',
  );
  expect(
    _inRoom(tester, _headingRect(tester)),
    isTrue,
    reason: '$where: the heading',
  );
  expect(
    _inRoom(tester, tester.getRect(_row(_llanoLine))),
    isTrue,
    reason: '$where: the first row',
  );
}

/// Expects the one list directly under [above] and above [below].
void _expectListBetween(WidgetTester tester, Finder above, Finder below) {
  expect(_list, findsOneWidget);
  final list = tester.getRect(_list);
  expect(list.top, greaterThan(tester.getRect(above).bottom));
  expect(list.bottom, lessThan(tester.getRect(below).top));
}

bool _hasFocus(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .focusNode
    .hasFocus;

void main() {
  final street = textField('Street address');
  final city = textField('City');
  final state = textField('State');
  final zip = textField('ZIP');

  group('D04-5 AC1: Street address', () {
    for (final start in _Start.values) {
      testWidgets('D04-5 AC1: at 360 x 640 dp, 1.0x text and a 280 dp '
          'keyboard, typing in Street address (${start.name}) shows the list '
          'directly under it, above City, with Street address, the heading '
          'and the whole first row between the app bar and the keyboard; '
          'Street address keeps its focus', (tester) async {
        final app = await _phone(
          tester,
          answers: {'1234 County Road 102, TX': _three},
        );
        await openAdd(tester, app);
        await _typeAt(tester, street, '1234 County Road 102', start);
        expect(tester.takeException(), isNull);
        _expectListBetween(tester, street, city);
        expect(
          find.descendant(of: _list, matching: find.byType(ListTile)),
          findsNWidgets(3),
        );
        _expectInRoom(tester, street, 'Street address, ${start.name}');
        expect(_hasFocus(tester, street), isTrue);
        // The notice stays under the State and ZIP row (S04-3 AC7).
        expect(
          tester.getRect(find.text(_notice)).top,
          greaterThan(tester.getRect(zip).bottom),
        );
      });
    }
  });

  group('D04-5 AC2: City, State and ZIP', () {
    // Street address first, with no suggestions for it, then the part.
    for (final (label, text, query) in [
      ('City', 'Llano', '1234 County Road 102, Llano, TX'),
      ('State', 'NM', '1234 County Road 102, NM'),
      ('ZIP', '78643', '1234 County Road 102, TX 78643'),
    ]) {
      for (final start in _Start.values) {
        testWidgets('D04-5 AC2: typing in $label (${start.name}) shows the '
            'list under ${label == 'City' ? 'City, above the State and ZIP '
                      'row' : 'the State and ZIP row'}, with $label, the '
            'heading and the whole first row between the app bar and the '
            'keyboard', (tester) async {
          final app = await _phone(tester, answers: {query: _three});
          await openAdd(tester, app);
          await _typeAt(tester, street, '1234 County Road 102', start);
          expect(_list, findsNothing);
          final field = textField(label);
          await _typeAt(tester, field, text, start);
          expect(tester.takeException(), isNull);
          if (label == 'City') {
            _expectListBetween(tester, city, state);
            expect(
              tester.getRect(_list).bottom,
              lessThan(tester.getRect(zip).top),
            );
          } else {
            _expectListBetween(tester, zip, find.text(_notice));
            expect(
              tester.getRect(_list).top,
              greaterThan(tester.getRect(state).bottom),
            );
          }
          _expectInRoom(tester, field, '$label, ${start.name}');
          expect(_hasFocus(tester, field), isTrue);
        });
      }
    }

    testWidgets('D04-5 AC2: a list under Street address stays there while '
        "the user types in City; the next answer's list shows under City "
        'and none is left under Street address', (tester) async {
      final app = await _phone(
        tester,
        answers: {
          '1234 County Road 102, TX': [_kingsland],
          '1234 County Road 102, Llano, TX': _three,
        },
      );
      await openAdd(tester, app);
      await _typeAt(tester, street, '1234 County Road 102', _Start.top);
      _expectListBetween(tester, street, city);
      expect(find.text(_kingslandLine), findsOneWidget);

      await tester.showKeyboard(city);
      await tester.enterText(city, 'Llano');
      await tester.pump(const Duration(milliseconds: 500));
      // Still where it was while the pause runs (S04-3 handoff item 1).
      _expectListBetween(tester, street, city);

      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      _expectListBetween(tester, city, state);
      expect(find.text(_heading), findsOneWidget);
      expect(find.text(_llanoLine), findsOneWidget);
      _expectInRoom(tester, city, 'City, after Street address');
      expect(_hasFocus(tester, city), isTrue);
    });
  });

  group("D04-5 AC3: an owner card's street", () {
    for (final start in _Start.values) {
      testWidgets("D04-5 AC3: typing in an owner card's street "
          '(${start.name}) shows the list directly under it, with the field, '
          'the heading and the whole first row between the app bar and the '
          'keyboard', (tester) async {
        final app = await _phone(
          tester,
          answers: {'1234 County Road 102, TX': _three},
        );
        await openAdd(tester, app);
        await tapVisible(tester, find.text('Add owner'));
        final ownerStreet = textField('Street or PO box');
        await _typeAt(tester, ownerStreet, '1234 County Road 102', start);
        expect(tester.takeException(), isNull);
        _expectListBetween(tester, ownerStreet, textField('City', index: 1));
        _expectInRoom(tester, ownerStreet, 'owner street, ${start.name}');
        expect(_hasFocus(tester, ownerStreet), isTrue);
        expect(app.addressLookup.requests.single.within, isNull);
      });
    }
  });

  group('D04-5 AC4: scrolling only as far as needed', () {
    testWidgets('D04-5 AC4: with Street address, the heading and the first '
        "row already visible, the list's arrival doesn't change the scroll "
        'offset', (tester) async {
      final app = await _phone(
        tester,
        answers: {'1234 County Road 102, TX': _three},
      );
      await openAdd(tester, app);
      final offset = await _typeAt(
        tester,
        street,
        '1234 County Road 102',
        _Start.top,
      );
      expect(_list, findsOneWidget);
      expect(_form(tester).pixels, offset);
      _expectInRoom(tester, street, 'already visible');
    });

    testWidgets('D04-5 AC4: with Street address low, the form scrolls just '
        "enough: the first row's bottom ends at the keyboard's top", (
      tester,
    ) async {
      final app = await _phone(
        tester,
        answers: {'1234 County Road 102, TX': _three},
      );
      await openAdd(tester, app);
      final offset = await _typeAt(
        tester,
        street,
        '1234 County Road 102',
        _Start.low,
      );
      expect(_form(tester).pixels, greaterThan(offset));
      expect(
        tester.getRect(_row(_llanoLine)).bottom,
        moreOrLessEquals(_roomBottom(tester), epsilon: 0.5),
      );
      _expectInRoom(tester, street, 'low');
    });

    testWidgets("D04-5 AC4: a pick doesn't scroll the form", (tester) async {
      final app = await _phone(
        tester,
        answers: {'1234 County Road 102, TX': _three},
      );
      await openAdd(tester, app);
      await _typeAt(tester, street, '1234 County Road 102', _Start.low);
      final offset = _form(tester).pixels;
      // The first row, the one above the keyboard.
      await tester.tap(_row(_llanoLine));
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(textIn(tester, 'City'), 'Llano');
      expect(_form(tester).pixels, offset);
    });

    testWidgets('D04-5 AC4: "Hide suggestions" doesn\'t scroll the form', (
      tester,
    ) async {
      final app = await _phone(
        tester,
        answers: {'1234 County Road 102, TX': _three},
      );
      await openAdd(tester, app);
      await _typeAt(tester, street, '1234 County Road 102', _Start.low);
      final offset = _form(tester).pixels;
      await tester.tap(_hideButton);
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(_form(tester).pixels, offset);
    });

    testWidgets("D04-5 AC4: an answer with no suggestions doesn't scroll the "
        'form, nor does one that takes a list away', (tester) async {
      final app = await _phone(
        tester,
        answers: {'1234 County Road 102, TX': _three},
      );
      await openAdd(tester, app);
      // No suggestions for this street: nothing shows, nothing scrolls.
      final offset = await _typeAt(
        tester,
        street,
        '1234 County Road 1020',
        _Start.low,
      );
      expect(app.addressLookup.requests, hasLength(1));
      expect(_list, findsNothing);
      expect(_form(tester).pixels, offset);

      // A list, then an answer with none: the list goes, nothing scrolls.
      await _typeAt(tester, street, '1234 County Road 102', _Start.low);
      expect(_list, findsOneWidget);
      await tester.enterText(street, '1234 County Road 1021');
      await tester.pumpAndSettle();
      final before = _form(tester).pixels;
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, hasLength(3));
      expect(_list, findsNothing);
      expect(_form(tester).pixels, before);
    });

    testWidgets('D04-5 AC4: a later answer replacing the list scrolls only if '
        'needed, and the field typed in stays in view', (tester) async {
      final app = await _phone(
        tester,
        answers: {
          '1234 County Road 102, TX': [_kingsland],
          '1234 County Road 102, TX 78643': _three,
        },
      );
      await openAdd(tester, app);
      await _typeAt(tester, street, '1234 County Road 102', _Start.top);
      expect(find.text(_kingslandLine), findsOneWidget);
      await _typeAt(tester, zip, '78643', _Start.low);
      _expectListBetween(tester, zip, find.text(_notice));
      _expectInRoom(tester, zip, 'ZIP, replacing');
      expect(
        tester.getRect(_row(_llanoLine)).bottom,
        moreOrLessEquals(_roomBottom(tester), epsilon: 0.5),
      );
    });
  });

  group('D04-7: a list going away above the field typed in', () {
    testWidgets('D04-7: when the pause ends on City and the list under '
        'Street address goes, City stays exactly where it was on screen, '
        'with its focus and caret, and after an answer with nothing', (
      tester,
    ) async {
      final app = await _phone(
        tester,
        answers: {'1234 County Road 102, TX': _three},
      );
      app.addressLookup.holding = true;
      await openAdd(tester, app);
      await tester.ensureVisible(street);
      await tester.pumpAndSettle();
      await tester.showKeyboard(street);
      await tester.enterText(street, '1234 County Road 102');
      await tester.pump(lookupPause);
      app.addressLookup.releaseAll();
      await tester.pumpAndSettle();
      _expectListBetween(tester, street, city);

      await tester.showKeyboard(city);
      await tester.pumpAndSettle();
      await tester.enterText(city, 'Llano');
      await tester.pumpAndSettle();
      final before = tester.getRect(city);
      expect(_inRoom(tester, before), isTrue);
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(tester.getRect(city).top, moreOrLessEquals(before.top));
      app.addressLookup.releaseAll();
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(tester.getRect(city).top, moreOrLessEquals(before.top));
      expect(_hasFocus(tester, city), isTrue);
      final editable = tester.widget<EditableText>(
        find.descendant(of: city, matching: find.byType(EditableText)),
      );
      expect(editable.controller.selection.baseOffset, 5);
    });

    for (final action in ['pick', 'hide']) {
      testWidgets('D04-8 and D04-5 AC4: a $action in the list under Street '
          'address while City is being typed in leaves City where it was on '
          'screen, with its focus and caret, and Street address back in '
          'view above it', (tester) async {
        final app = await _phone(
          tester,
          // 2026-12-21 (S08-2, L1): 73 dp taller, the height of the Save
          // bar now on the keyboard, so the room is as it was and the list
          // is still partly under the app bar.
          height: 640 + 73,
          answers: {'1234 County Road 102, TX': _three},
        );
        await openAdd(tester, app);
        await _typeAt(tester, street, '1234 County Road 102', _Start.top);
        // City tapped and typed in: the caret scroll leaves it above the
        // keyboard, with the list above it partly under the app bar.
        await tester.showKeyboard(city);
        await tester.pumpAndSettle(const Duration(milliseconds: 50));
        await tester.enterText(city, 'Llan');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle(const Duration(milliseconds: 50));
        expect(_list, findsOneWidget);
        final before = tester.getRect(city);
        expect(_inRoom(tester, before), isTrue);
        final target = action == 'pick' ? _row(_llanoLine) : _hideButton;
        // Tapped where it shows below the app bar, as the user would.
        final rect = tester.getRect(target);
        expect(rect.bottom, greaterThan(_roomTop(tester) + 8));
        await tester.tapAt(Offset(rect.center.dx, rect.bottom - 8));
        await tester.pump();
        expect(_list, findsNothing);
        expect(tester.getRect(city).top, moreOrLessEquals(before.top));
        await tester.pumpAndSettle();
        expect(tester.getRect(city).top, moreOrLessEquals(before.top));
        expect(_hasFocus(tester, city), isTrue);
        expect(_inRoom(tester, tester.getRect(street)), isTrue);
        expect(textIn(tester, 'Street address'), '1234 County Road 102');
        final editable = tester.widget<EditableText>(
          find.descendant(of: city, matching: find.byType(EditableText)),
        );
        if (action == 'pick') {
          expect(editable.controller.text, 'Llano');
        } else {
          expect(editable.controller.text, 'Llan');
          expect(editable.controller.selection.baseOffset, 4);
        }
      });
    }
  });

  group('D04-5 AC5: 2.0x text', () {
    for (final start in _Start.values) {
      testWidgets('D04-5 AC5: at 360 x 640 dp with 2.0x text and the '
          'keyboard (${start.name}), Street address stays wholly visible at '
          "the room's top and the heading's top is above the keyboard; the "
          'rows are reached by scrolling', (tester) async {
        final app = await _phone(
          tester,
          scale: 2,
          answers: {'1234 County Road 102, TX': _three},
        );
        await openAdd(tester, app);
        await _typeAt(tester, street, '1234 County Road 102', start);
        expect(tester.takeException(), isNull);
        _expectListBetween(tester, street, city);
        final field = tester.getRect(street);
        expect(_inRoom(tester, field), isTrue);
        expect(field.top, moreOrLessEquals(_roomTop(tester), epsilon: 0.5));
        expect(
          tester.getRect(find.text(_heading)).top,
          lessThan(_roomBottom(tester)),
        );
        expect(_hasFocus(tester, street), isTrue);
        for (final line in [_llanoLine, _buchananLine, _kingslandLine]) {
          await tester.ensureVisible(_row(line));
          await tester.pumpAndSettle();
          expect(_row(line).hitTestable(), findsOneWidget);
          expect(_inRoom(tester, tester.getRect(_row(line))), isTrue);
        }
      });
    }
  });

  group('D04-5 measured: 1.15x text (Android\'s "Large")', () {
    for (final start in _Start.values) {
      testWidgets('D04-5 AC1 at 1.15x (${start.name}): Street address, the '
          'heading and the whole first row also fit above the keyboard', (
        tester,
      ) async {
        final app = await _phone(
          tester,
          scale: 1.15,
          answers: {'1234 County Road 102, TX': _three},
        );
        await openAdd(tester, app);
        await _typeAt(tester, street, '1234 County Road 102', start);
        _expectListBetween(tester, street, city);
        _expectInRoom(tester, street, '1.15x, ${start.name}');
      });
    }
  });

  testWidgets('D04-5 AC1 in the dark theme (low): the same place', (
    tester,
  ) async {
    final app = await _phone(
      tester,
      brightness: Brightness.dark,
      answers: {'1234 County Road 102, TX': _three},
    );
    await openAdd(tester, app);
    await _typeAt(tester, street, '1234 County Road 102', _Start.low);
    _expectListBetween(tester, street, city);
    _expectInRoom(tester, street, 'dark, low');
  });
}
