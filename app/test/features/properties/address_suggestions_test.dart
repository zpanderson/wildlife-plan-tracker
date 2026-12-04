// S04-3: address suggestions in the property form (O24, O25, D23; design
// 4.1, 4.2), through the whole app with `FakeAddressLookup`: the pause, one
// request at a time per address, the list, the pick and Save.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

import '../../support/discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _notice =
    'With signal, the address you type is sent to Google to suggest matches.';
const _heading = 'Suggested addresses, from Google';
const _hide = 'Hide suggestions';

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
final _llanoPoint = GeoPoint(30.750912, -98.675401);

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

/// The query Add property asks for a street, with State prefilled "TX".
String _addQuery(String street) => '$street, TX';

/// An app whose address lookup is available.
TestApp _lookupApp() => TestApp()..addressLookup.available = true;

/// Types [text] into [label]'s [index]th field, as one change, with no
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

List<String> _queries(TestApp app) => [
  for (final request in app.addressLookup.requests) request.query,
];

/// A property in Llano with a stored address (and optionally its point),
/// and two owners with mailing addresses.
Future<Property> _seedWithAddress(TestApp app, {GeoPoint? point}) =>
    app.propertyService.save(
      fields: PropertyFields(
        name: 'Home Ranch',
        addressStreet: '1234 County Road 102',
        addressCity: 'Llano',
        addressState: 'TX',
        addressZip: '78643',
        addressPoint: point,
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
          mailingStreet: '500 Main St',
          mailingCity: 'Austin',
          mailingState: 'TX',
          mailingZip: '78701',
        ),
      ],
      accounts: const [],
    );

Finder get _list => find.byKey(const ValueKey('address-suggestions'));

Finder _row(String line) =>
    find.ancestor(of: find.text(line), matching: find.byType(ListTile));

Future<Property> _stored(TestApp app, String id) async =>
    (await app.properties.getById(id))!;

void main() {
  group('S04-3 AC1: asked after the pause', () {
    testWidgets('S04-3 AC1: typing "1234 County Road 102" one key at a time '
        'and pausing asks exactly one query, 1 second after the last key, '
        'with the Texas box', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      await openAdd(tester, app);
      const street = '1234 County Road 102';
      for (var length = 1; length <= street.length; length++) {
        await _enter(tester, 'Street address', street.substring(0, length));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(app.addressLookup.requests, isEmpty);
      // 300 ms of the pause have passed since the last key.
      await tester.pump(const Duration(milliseconds: 699));
      expect(app.addressLookup.requests, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(_queries(app), [_addQuery(street)]);
      expect(app.addressLookup.requests.single.within, texasLookupBounds);
      await tester.pump(const Duration(seconds: 5));
      expect(app.addressLookup.requests, hasLength(1));
    });

    testWidgets('S04-3 AC1: a change to the city, the state or the ZIP each '
        'asks again after its pause', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await _enter(tester, 'City', 'Llano');
      await _pausePast(tester);
      await _enter(tester, 'State', 'tx ');
      await _pausePast(tester);
      await _enter(tester, 'State', 'TX');
      await _enter(tester, 'ZIP', '78643');
      await _pausePast(tester);
      expect(_queries(app), [
        '1234 County Road 102, TX',
        '1234 County Road 102, Llano, TX',
        // "tx " gives the same query as "TX": not asked again (AC2).
        '1234 County Road 102, Llano, TX 78643',
      ]);
      for (final request in app.addressLookup.requests) {
        expect(request.within, texasLookupBounds);
      }
    });

    testWidgets("S04-3 AC1: an owner card's mailing address asks the same "
        'way, with no box', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Name', 'Jane Doe', index: 1);
      await _pausePast(tester);
      // The name isn't part of the address: nothing asked.
      expect(app.addressLookup.requests, isEmpty);
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      await _enter(tester, 'City', 'Austin', index: 1);
      await _pausePast(tester);
      await _enter(tester, 'ZIP', '78701', index: 1);
      await _pausePast(tester);
      await _enter(tester, 'State', 'NM', index: 1);
      await _pausePast(tester);
      expect(_queries(app), [
        '500 Main Street, TX',
        '500 Main Street, Austin, TX',
        '500 Main Street, Austin, TX 78701',
        '500 Main Street, Austin, NM 78701',
      ]);
      for (final request in app.addressLookup.requests) {
        expect(request.within, isNull);
      }
    });

    testWidgets('S04-3 AC1: a street too short for lookupQuery asks '
        'nothing', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      await openAdd(tester, app);
      for (final street in ['CR 10', 'CountyRoad102', '12 E']) {
        await _enter(tester, 'Street address', street);
        await _pausePast(tester);
      }
      await _enter(tester, 'City', 'Llano');
      await _enter(tester, 'ZIP', '78643');
      await _pausePast(tester);
      expect(app.addressLookup.requests, isEmpty);
    });

    testWidgets('S04-3 AC1: a street over 200 or a city over 100 '
        'user-perceived characters asks nothing; at the limits it asks', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      await openAdd(tester, app);
      final street200 = '1 ${'é' * 198}';
      final street201 = '1 ${'é' * 199}';
      await _enter(tester, 'Street address', street201);
      await _pausePast(tester);
      expect(app.addressLookup.requests, isEmpty);
      await _enter(tester, 'Street address', street200);
      await _pausePast(tester);
      expect(_queries(app), ['$street200, TX']);

      await _enter(tester, 'Street address', '1234 County Road 102');
      await _enter(tester, 'City', 'C' * 101);
      await _pausePast(tester);
      expect(app.addressLookup.requests, hasLength(1));
      await _enter(tester, 'City', 'C' * 100);
      await _pausePast(tester);
      expect(_queries(app).last, '1234 County Road 102, ${'C' * 100}, TX');
      expect(app.addressLookup.requests, hasLength(2));
    });
  });

  group('S04-3 AC2: what is never asked', () {
    testWidgets('S04-3 AC2: opening Add property asks nothing; isAvailable is '
        'asked once', (tester) async {
      final app = _lookupApp();
      await openAdd(tester, app);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, isEmpty);
      expect(app.addressLookup.availabilityChecks, 1);
    });

    testWidgets('S04-3 AC2: opening Edit property with a stored physical '
        'address and owners with mailing addresses asks nothing', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await _seedWithAddress(app);
      await openEdit(tester, app, property);
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(textIn(tester, 'Street or PO box', index: 1), '500 Main St');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, isEmpty);
      expect(app.addressLookup.availabilityChecks, 1);
    });

    testWidgets('S04-3 AC2: a query equal to the last one asked is not asked '
        'again', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      // Typed away and back within the pause.
      await _enter(tester, 'Street address', '1234 County Road 1023');
      await tester.pump(const Duration(milliseconds: 500));
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      // Spaces only: the same query.
      await _enter(tester, 'Street address', '  1234  County Road 102 ');
      await _pausePast(tester);
      expect(_queries(app), ['1234 County Road 102, TX']);
    });

    testWidgets('S04-3 AC2: the address a picked suggestion just filled in '
        'is not asked, even once retyped', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer(_addQuery('1234 County Road 102'), [_llano]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_llanoLine));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, hasLength(1));
      // Away and back to the filled-in address within the pause.
      await _enter(tester, 'ZIP', '7864');
      await _enter(tester, 'ZIP', '78643');
      await _pausePast(tester);
      expect(app.addressLookup.requests, hasLength(1));
      // Another change is asked.
      await _enter(tester, 'ZIP', '78639');
      await _pausePast(tester);
      expect(_queries(app).last, '1234 County Road 102, Llano, TX 78639');
    });
  });

  group('S04-3 AC3: one request at a time per address', () {
    testWidgets('S04-3 AC3: a later query waits for the one running; the '
        "first one's places are ignored, and only the current answer's "
        'suggestions show', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      const first = '1234 County Ro, TX';
      const second = '1234 County Road 102, TX';
      lookup.answer(first, [_kingsland]);
      lookup.answer(second, [_llano]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Ro');
      await _pausePast(tester);
      expect(_queries(app), [first]);

      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      // Nothing more while the first runs.
      expect(_queries(app), [first]);

      lookup.release(first);
      await tester.pumpAndSettle();
      expect(_queries(app), [first, second]);
      expect(find.text(_kingslandLine), findsNothing);
      expect(find.text(_heading), findsNothing);

      lookup.release(second);
      await tester.pumpAndSettle();
      expect(find.text(_llanoLine), findsOneWidget);
      expect(find.text(_kingslandLine), findsNothing);
      expect(app.addressLookup.requests, hasLength(2));
    });

    testWidgets('S04-3 AC3: an answer that comes back after the user typed '
        'on, before the pause ends, is ignored; the pause then asks', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Ro, TX', [_kingsland]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Ro');
      await _pausePast(tester);
      await _enter(tester, 'Street address', '1234 County Road 102');
      lookup.release('1234 County Ro, TX');
      await tester.pump();
      expect(find.text(_kingslandLine), findsNothing);
      expect(app.addressLookup.requests, hasLength(1));
      await _pausePast(tester);
      expect(_queries(app).last, '1234 County Road 102, TX');
    });

    testWidgets('S04-3 AC3: the physical address and an owner card each have '
        'their own request', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Road 102, TX', [_llano]);
      lookup.answer('500 Main Street, TX', const [
        LookupPlace(
          streetNumber: '500',
          streetName: 'Main Street',
          city: 'Austin',
          state: 'Texas',
          postalCode: '78701',
          countryCode: 'US',
          latitude: 30.27,
          longitude: -97.74,
        ),
      ]);
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      // Both run at once: the owner's didn't wait for the property's.
      expect(lookup.heldQueries, [
        '1234 County Road 102, TX',
        '500 Main Street, TX',
      ]);
      lookup.releaseAll();
      await tester.pumpAndSettle();
      expect(find.text(_llanoLine), findsOneWidget);
      expect(find.text('500 Main Street, Austin, TX 78701'), findsOneWidget);
      expect(find.text(_heading), findsNWidgets(2));
    });
  });

  group('S04-3 AC4: the list', () {
    testWidgets('S04-3 AC4: suggestions show under the physical address, '
        'headed, one 48 dp row each; a tap fills street, city, state and ZIP '
        'and closes the list; the fields can be edited afterwards', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer(_addQuery('1234 county rd 102'), [
        _llano,
        _buchanan,
      ]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 county rd 102');
      await _pausePast(tester);

      expect(_list, findsOneWidget);
      expect(find.text(_heading), findsOneWidget);
      expect(
        find.descendant(of: _list, matching: find.byType(ListTile)),
        findsNWidgets(2),
      );
      for (final line in [_llanoLine, _buchananLine]) {
        expect(tester.getSize(_row(line)).height, greaterThanOrEqualTo(48));
      }
      // Under the address: under Street address, which was typed in, above
      // City (changed for D04-5; it was below ZIP, above Location).
      final listRect = tester.getRect(_list);
      expect(
        listRect.top,
        greaterThan(tester.getRect(textField('Street address')).bottom),
      );
      expect(listRect.bottom, lessThan(tester.getRect(textField('City')).top));

      await tapVisible(tester, _row(_buchananLine));
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(textIn(tester, 'City'), 'Buchanan Dam');
      expect(textIn(tester, 'State'), 'TX');
      expect(textIn(tester, 'ZIP'), '78609');
      expect(_list, findsNothing);
      expect(find.text(_heading), findsNothing);

      await typeIn(tester, 'City', 'Buchanan Dam West');
      expect(textIn(tester, 'City'), 'Buchanan Dam West');
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-3 AC4: "Hide suggestions" closes the list with nothing '
        'filled; it is 48 dp', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer(_addQuery('1234 County Road 102'), [_llano]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      final close = find.byTooltip(_hide);
      expect(close, findsOneWidget);
      // Its tap target, the button with its padding.
      final size = tester.getSize(
        find.ancestor(of: close, matching: find.byType(IconButton)),
      );
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await tapVisible(tester, close);
      expect(_list, findsNothing);
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(textIn(tester, 'City'), '');
      expect(textIn(tester, 'State'), 'TX');
      expect(textIn(tester, 'ZIP'), '');
      // Hidden stays hidden for the same query.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(app.addressLookup.requests, hasLength(1));
    });

    testWidgets("S04-3 AC4: an owner card's suggestions show under that "
        "card's address, and a tap fills the card's fields only", (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer('500 Main Street, TX', const [
        LookupPlace(
          streetNumber: '500',
          streetName: 'Main Street',
          city: 'Austin',
          state: 'Texas',
          postalCode: '78701',
          countryCode: 'US',
        ),
      ]);
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Name', 'Jane Doe', index: 1);
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      // Under the card's street, which was typed in, above its City
      // (changed for D04-5; it was below the card's ZIP, above Phone).
      final listRect = tester.getRect(_list);
      expect(
        listRect.top,
        greaterThan(tester.getRect(textField('Street or PO box')).bottom),
      );
      expect(
        listRect.bottom,
        lessThan(tester.getRect(textField('City', index: 1)).top),
      );

      await tapVisible(tester, _row('500 Main Street, Austin, TX 78701'));
      expect(textIn(tester, 'Street or PO box'), '500 Main Street');
      expect(textIn(tester, 'City', index: 1), 'Austin');
      expect(textIn(tester, 'State', index: 1), 'TX');
      expect(textIn(tester, 'ZIP', index: 1), '78701');
      expect(textIn(tester, 'Street address'), '');
      expect(textIn(tester, 'City'), '');
      expect(_list, findsNothing);
    });

    testWidgets("S04-3 AC4: a pick clears the fields' errors, since a "
        "suggestion passes the form's checks", (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer('1234 County Road 102, TX 7864', [_llano]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _enter(tester, 'ZIP', '7864');
      expect(errorUnder(tester, 'ZIP'), isNotNull);
      await _pausePast(tester);
      await tapVisible(tester, _row(_llanoLine));
      expect(textIn(tester, 'ZIP'), '78643');
      expect(errorUnder(tester, 'ZIP'), isNull);
    });
  });

  group('S04-3 AC5: Save', () {
    testWidgets('S04-3 AC5: a picked suggestion with a point is saved with '
        'its address and address_point; Property details says "From the '
        'address (approximate)"', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await app.addProperty('Home Ranch');
      app.addressLookup.answer('1234 County Road 102, TX', [_llano]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_llanoLine));
      await saveForm(tester);

      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, '1234 County Road 102');
      expect(saved.addressCity, 'Llano');
      expect(saved.addressState, 'TX');
      expect(saved.addressZip, '78643');
      expect(saved.addressPoint, toGeoJson(PointGeometry(_llanoPoint)));
      expect(saved.mapPoint, isNull);
      expect(saved.boundary, isNull);

      await tapHomeMenu(tester, 'Property details');
      expect(find.text('From the address (approximate)'), findsOneWidget);
    });

    testWidgets('S04-3 AC5: Add property with a picked suggestion stores the '
        "address's point", (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer('1234 County Road 102, TX', [_llano]);
      await openAdd(tester, app);
      await _enter(tester, 'Name', 'Home Ranch');
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_llanoLine));
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(saved.addressZip, '78643');
      expect(saved.addressPoint, toGeoJson(PointGeometry(_llanoPoint)));
    });

    testWidgets("S04-3 AC5: with the property's stored address and point, a "
        'hand edit to another ZIP stores no address point', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await _seedWithAddress(app, point: _llanoPoint);
      expect(property.addressPoint, isNotNull);
      await openEdit(tester, app, property);
      await _enter(tester, 'ZIP', '78609');
      await _pausePast(tester);
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressZip, '78609');
      expect(saved.addressPoint, isNull);
    });

    testWidgets('S04-3 AC5: a pick followed by a hand edit to another town is '
        'decided by addressPointOnSave: no point', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await app.addProperty('Home Ranch');
      app.addressLookup.answer('1234 County Road 102, TX', [_llano]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_llanoLine));
      await _enter(tester, 'City', 'Mason');
      await _enter(tester, 'ZIP', '76856');
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressCity, 'Mason');
      expect(saved.addressPoint, isNull);
    });

    testWidgets("S04-3 AC5: a pick on an owner card stores the owner's "
        'mailing address and no point anywhere', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await app.addProperty('Home Ranch');
      app.addressLookup.answer('500 Main Street, TX', const [
        LookupPlace(
          streetNumber: '500',
          streetName: 'Main Street',
          city: 'Austin',
          state: 'Texas',
          postalCode: '78701',
          countryCode: 'US',
          latitude: 30.27,
          longitude: -97.74,
        ),
      ]);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Name', 'Jane Doe', index: 1);
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      await tapVisible(tester, _row('500 Main Street, Austin, TX 78701'));
      await saveForm(tester);

      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.name, 'Jane Doe');
      expect(owner.mailingStreet, '500 Main Street');
      expect(owner.mailingCity, 'Austin');
      expect(owner.mailingState, 'TX');
      expect(owner.mailingZip, '78701');
      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, isNull);
      expect(saved.addressPoint, isNull);
      expect(saved.mapPoint, isNull);
      expect(saved.boundary, isNull);
    });

    testWidgets('S04-3 AC5: map_point and the boundary are never changed by '
        'a pick', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final created = await app.addProperty('Home Ranch');
      await app.properties.setMapPoint(created.id, GeoPoint(30.75, -98.67));
      final property = await app.properties.setBoundary(
        created.id,
        AreaGeometry.ring([
          GeoPoint(30.00, -98.00),
          GeoPoint(30.00, -97.99),
          GeoPoint(30.01, -97.99),
          GeoPoint(30.01, -98.00),
        ]),
      );
      app.addressLookup.answer('1234 County Road 102, TX', [_llano]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_llanoLine));
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressPoint, toGeoJson(PointGeometry(_llanoPoint)));
      expect(saved.mapPoint, property.mapPoint);
      expect(saved.boundary, property.boundary);
    });
  });

  group('S04-3 AC6: nothing ever blocks', () {
    testWidgets('S04-3 AC6: with the lookup unavailable, typing asks nothing '
        'and shows nothing', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp();
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(app.addressLookup.requests, isEmpty);
      expect(find.text(_heading), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      await _enter(tester, 'Name', 'Home Ranch');
      await saveForm(tester);
      expect(
        (await app.properties.getAll()).single.addressStreet,
        '1234 County Road 102',
      );
    });

    for (final (name, setUp) in <(String, void Function(TestApp))>[
      ('returning nothing', (app) {}),
      ('failing', (app) => app.addressLookup.fail('1234 County Road 102, TX')),
      ('never answering', (app) => app.addressLookup.holding = true),
      (
        'returning only places that are dropped',
        (app) => app.addressLookup.answer('1234 County Road 102, TX', const [
          LookupPlace(streetName: 'Calle 5', countryCode: 'MX'),
        ]),
      ),
    ]) {
      testWidgets('S04-3 AC6: a lookup $name shows no suggestions and no '
          'message, and the fields work as before', (tester) async {
        useScreenSize(tester, height: 2400);
        final app = _lookupApp();
        setUp(app);
        await openAdd(tester, app);
        await _enter(tester, 'Street address', '1234 County Road 102');
        await _pausePast(tester);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        expect(app.addressLookup.requests, hasLength(1));
        expect(find.text(_heading), findsNothing);
        expect(_list, findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
        await typeIn(tester, 'City', 'Llano');
        expect(textIn(tester, 'City'), 'Llano');
      });
    }

    testWidgets('S04-3 AC6: Save with a request in flight saves at once with '
        'what is typed, and the answer arriving afterwards changes nothing', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Road 102, Llano, TX 78643', [_buchanan]);
      final property = await app.addProperty('Home Ranch');
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _enter(tester, 'City', 'Llano');
      await _enter(tester, 'ZIP', '78643');
      await _pausePast(tester);
      expect(lookup.heldQueries, ['1234 County Road 102, Llano, TX 78643']);

      await saveForm(tester);
      // Saved and closed while the lookup still runs.
      expect(find.text('Edit property'), findsNothing);
      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, '1234 County Road 102');
      expect(saved.addressCity, 'Llano');
      expect(saved.addressZip, '78643');
      expect(saved.addressPoint, isNull);

      lookup.releaseAll();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(_buchananLine), findsNothing);
      final after = await _stored(app, property.id);
      expect(after.updatedAt, saved.updatedAt);
      expect(after.addressCity, 'Llano');
      expect(after.addressPoint, isNull);
      expect(lookup.requests, hasLength(1));
    });

    testWidgets('S04-3 AC6: Save during the pause saves at once and asks '
        'nothing afterwards', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await app.addProperty('Home Ranch');
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await saveForm(tester);
      expect(
        (await _stored(app, property.id)).addressStreet,
        '1234 County Road 102',
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, isEmpty);
    });

    testWidgets('S04-3 AC6: leaving the form during the pause asks nothing', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await app.addProperty('Home Ranch');
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      // Changed on 2026-12-04 (S04-22 AC1, AC5): Back on a changed form now
      // asks "Discard changes?"; "Discard" leaves the form.
      await pageBackDiscarding(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(app.addressLookup.requests, isEmpty);
    });
  });

  group('S04-3 AC7: the notice', () {
    testWidgets('S04-3 AC7: with the lookup available, the notice shows under '
        "the physical address and under each owner card's address", (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await _seedWithAddress(app);
      await openEdit(tester, app, property);
      expect(find.text(_notice), findsNWidgets(3));
      final notices = find.text(_notice);
      final first = tester.getRect(notices.at(0));
      expect(first.top, greaterThan(tester.getRect(textField('ZIP')).bottom));
      expect(first.bottom, lessThan(tester.getRect(textField('Location')).top));
      for (var owner = 0; owner < 2; owner++) {
        final rect = tester.getRect(notices.at(owner + 1));
        expect(
          rect.top,
          greaterThan(
            tester.getRect(textField('ZIP', index: owner + 1)).bottom,
          ),
        );
        expect(
          rect.bottom,
          lessThan(tester.getRect(textField('Phone', index: owner)).top),
        );
      }
      // A new owner card has it too.
      await tapVisible(tester, find.text('Add owner'));
      expect(find.text(_notice), findsNWidgets(4));
    });

    testWidgets("S04-3 AC7: with the lookup unavailable, the notice doesn't "
        'show', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = TestApp();
      final property = await _seedWithAddress(app);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      expect(find.text(_notice), findsNothing);
      expect(app.addressLookup.availabilityChecks, 1);
    });
  });

  group('S04-3 AC8: small screens, large text, both themes', () {
    for (final brightness in Brightness.values) {
      testWidgets('S04-3 AC8: three suggestions at 320 dp with 2.0x text '
          '(${brightness.name}): nothing overflows, every row and the close '
          'button can be reached, and the guidelines pass', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        useScreenSize(tester, width: 320, height: 568);
        final app = _lookupApp();
        final property = await app.addProperty('Home Ranch');
        app.addressLookup.answer('1234 County Road 102, TX', [
          _llano,
          _buchanan,
          _kingsland,
        ]);
        await openEdit(tester, app, property);
        await _enter(tester, 'Street address', '1234 County Road 102');
        await _pausePast(tester);
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(of: _list, matching: find.byType(ListTile)),
          findsNWidgets(3),
        );

        final close = find.byTooltip(_hide);
        await tester.ensureVisible(close);
        await tester.pumpAndSettle();
        expect(close.hitTestable(), findsOneWidget);
        await meetsGuidelines(tester, 'the list, from its heading');
        for (final line in [_llanoLine, _buchananLine, _kingslandLine]) {
          await tester.ensureVisible(_row(line));
          await tester.pumpAndSettle();
          expect(_row(line).hitTestable(), findsOneWidget);
          expect(tester.getSize(_row(line)).height, greaterThanOrEqualTo(48));
          await meetsGuidelines(tester, line);
        }
        expect(tester.takeException(), isNull);

        // The close button still works from here.
        await tapVisible(tester, close);
        expect(_list, findsNothing);
      });

      testWidgets('D04-5 AC6: S04-3 AC8 with the list under the State and ZIP '
          'row, three suggestions at 320 dp with 2.0x text '
          '(${brightness.name}): nothing overflows, every row and the close '
          'button can be reached, and the guidelines pass', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        useScreenSize(tester, width: 320, height: 568);
        final app = _lookupApp();
        final property = await app.addProperty('Home Ranch');
        app.addressLookup.answer('1234 County Road 102, TX 78643', [
          _llano,
          _buchanan,
          _kingsland,
        ]);
        await openEdit(tester, app, property);
        await _enter(tester, 'Street address', '1234 County Road 102');
        await _pausePast(tester);
        expect(_list, findsNothing);
        await _enter(tester, 'ZIP', '78643');
        await _pausePast(tester);
        expect(tester.takeException(), isNull);
        final listRect = tester.getRect(_list);
        expect(
          listRect.top,
          greaterThan(tester.getRect(textField('ZIP')).bottom),
        );
        expect(
          listRect.bottom,
          lessThan(tester.getRect(find.text(_notice)).top),
        );
        expect(
          find.descendant(of: _list, matching: find.byType(ListTile)),
          findsNWidgets(3),
        );

        final close = find.byTooltip(_hide);
        await tester.ensureVisible(close);
        await tester.pumpAndSettle();
        expect(close.hitTestable(), findsOneWidget);
        await meetsGuidelines(tester, 'the list, from its heading');
        for (final line in [_llanoLine, _buchananLine, _kingslandLine]) {
          await tester.ensureVisible(_row(line));
          await tester.pumpAndSettle();
          expect(_row(line).hitTestable(), findsOneWidget);
          expect(tester.getSize(_row(line)).height, greaterThanOrEqualTo(48));
          await meetsGuidelines(tester, line);
        }
        expect(tester.takeException(), isNull);
        await tapVisible(tester, close);
        expect(_list, findsNothing);
      });
    }
  });
}

Future<void> meetsGuidelines(WidgetTester tester, String reason) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: reason,
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: reason,
    );
  } finally {
    handle.dispose();
  }
}
