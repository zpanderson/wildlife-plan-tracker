// QA (round 8) for S04-3: address suggestions in the property form. Cases
// the developer's `address_suggestions_test.dart` doesn't pin: no surprise
// network use (D23, NFR-7), Save and Back with a request in flight, the
// stored result after picks and hand edits (S04-2's `addressPointOnSave`),
// and the developer's open choices (handoff items 1, 2 and 5).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/properties/address_suggestions.dart';

import '../../support/discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _hide = 'Hide suggestions';

// Made-up places: none of them is anyone's address.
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
final _alphaPoint = GeoPoint(30.75, -98.67);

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
const _betaLine = '1234 County Road 102, Buchanan Dam, TX 78609';

/// A town-only place: it fills City, State and ZIP and has no point.
const _townOnly = LookupPlace(
  city: 'Llano',
  state: 'Texas',
  postalCode: '78643',
  countryCode: 'US',
  latitude: 30.76,
  longitude: -98.68,
);

TestApp _lookupApp() => TestApp()..addressLookup.available = true;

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

Future<void> _pausePast(WidgetTester tester) async {
  await tester.pump(lookupPause);
  await tester.pumpAndSettle();
}

List<String> _queries(TestApp app) => [
  for (final request in app.addressLookup.requests) request.query,
];

Finder get _list => find.byKey(const ValueKey('address-suggestions'));

Finder _row(String line) =>
    find.ancestor(of: find.text(line), matching: find.byType(ListTile));

Future<Property> _stored(TestApp app, String id) async =>
    (await app.properties.getById(id))!;

Future<Property> _seed(TestApp app, {GeoPoint? point}) =>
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
          mailingStreet: '500 Main St',
          mailingCity: 'Austin',
          mailingState: 'TX',
          mailingZip: '78701',
        ),
      ],
      accounts: const [],
    );

/// A lookup whose `find` throws, breaking `AddressLookup`'s contract.
class _ThrowingLookup implements AddressLookup {
  var finds = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<AddressLookupResult> find(String query, {GeoBounds? within}) {
    finds++;
    return Future.error(StateError('boom'));
  }
}

void main() {
  group('QA S04-3 AC2: no surprise network use', () {
    testWidgets('QA S04-3 AC2: in Edit property, edits to fields other than '
        "the addresses (Name, Total acres, Location, an owner's Name and "
        'Phone) ask nothing', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await _seed(app);
      await openEdit(tester, app, property);
      await _enter(tester, 'Name', 'Home Ranch East');
      await _pausePast(tester);
      await _enter(tester, 'Total acres', '640');
      await _pausePast(tester);
      await _enter(tester, 'Location', 'North of the river');
      await _pausePast(tester);
      await _enter(tester, 'Name', 'Jane Q. Doe', index: 1);
      await _pausePast(tester);
      await _enter(tester, 'Phone', '3255550100');
      await _pausePast(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(app.addressLookup.requests, isEmpty);
    });

    testWidgets('QA S04-3 AC2: a pick made while a pause runs (the user typed '
        'on, then tapped a row) cancels it: nothing more is asked', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer('1234 County Road 102, TX', [_alpha, _beta]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      // Typing on: the list stays while the pause runs (handoff item 1).
      await _enter(tester, 'City', 'Llan');
      await tester.pump(const Duration(milliseconds: 400));
      expect(_list, findsOneWidget);
      await tester.tap(_row(_alphaLine));
      await tester.pump();
      expect(textIn(tester, 'City'), 'Llano');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(_queries(app), ['1234 County Road 102, TX']);
      expect(_list, findsNothing);
    });

    testWidgets('QA S04-3 AC3: while one request runs, two more changes ask '
        'only the latest once it returns, never the one in between', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Road 102, Llano, TX', [_alpha]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Ro');
      await _pausePast(tester);
      await _enter(tester, 'Street address', '1234 County Road');
      await _pausePast(tester);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _enter(tester, 'City', 'Llano');
      await _pausePast(tester);
      expect(_queries(app), ['1234 County Ro, TX']);
      lookup.release('1234 County Ro, TX');
      await tester.pumpAndSettle();
      expect(_queries(app), [
        '1234 County Ro, TX',
        '1234 County Road 102, Llano, TX',
      ]);
      lookup.releaseAll();
      await tester.pumpAndSettle();
      expect(find.text(_alphaLine), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(app.addressLookup.requests, hasLength(2));
    });

    testWidgets('QA S04-3 AC3: typed away and back to the query running, its '
        'answer shows (it is current again) and nothing more is asked', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Road 102, TX', [_alpha]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await _enter(tester, 'Street address', '1234 County Road 1023');
      await _pausePast(tester);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      lookup.releaseAll();
      await tester.pumpAndSettle();
      expect(find.text(_alphaLine), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(_queries(app), ['1234 County Road 102, TX']);
    });
  });

  group('QA S04-3 AC6: Save and leaving never wait', () {
    testWidgets('QA S04-3 AC6: Back with a request in flight, then the answer: '
        'no exception, nothing saved, nothing more asked', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Road 102, TX', [_alpha]);
      lookup.answer('500 Main Street, TX', const [
        LookupPlace(
          streetNumber: '500',
          streetName: 'Main Street',
          city: 'Austin',
          state: 'Texas',
          postalCode: '78701',
          countryCode: 'US',
        ),
      ]);
      final property = await app.addProperty('Home Ranch');
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      expect(lookup.heldQueries, hasLength(2));
      // Changed on 2026-12-04 (S04-22 AC1, AC5): Back on a changed form now
      // asks "Discard changes?"; "Discard" leaves the form.
      await pageBackDiscarding(tester);
      expect(find.text('Edit property'), findsNothing);

      lookup.releaseAll();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
      expect(find.text(_alphaLine), findsNothing);
      final after = await _stored(app, property.id);
      expect(after.updatedAt, property.updatedAt);
      expect(after.addressStreet, isNull);
      expect(lookup.requests, hasLength(2));
    });

    testWidgets('QA S04-3 AC6: an owner card removed with a request in '
        'flight, then the answer: no exception; the physical address still '
        'gets suggestions', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final lookup = app.addressLookup..holding = true;
      lookup.answer('1234 County Road 102, TX', [_alpha]);
      await openAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _pausePast(tester);
      expect(lookup.heldQueries, ['500 Main Street, TX']);
      await tapVisible(tester, find.text('Remove owner'));
      expect(find.text('Street or PO box'), findsNothing);
      lookup.release('500 Main Street, TX');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      lookup.releaseAll();
      await tester.pumpAndSettle();
      expect(find.text(_alphaLine), findsOneWidget);
    });

    testWidgets("QA S04-3 AC6 (handoff item 5): a Save the form's checks "
        'refuse leaves the suggestions working; a pick then saves with its '
        'point', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer('1234 County Road 102, TX', [_alpha]);
      await openAdd(tester, app);
      // No name: Save is refused while the pause runs.
      await _enter(tester, 'Street address', '1234 County Road 102');
      await saveForm(tester);
      expect(find.text('Enter a name'), findsOneWidget);
      await _pausePast(tester);
      expect(_queries(app), ['1234 County Road 102, TX']);
      expect(find.text(_alphaLine), findsOneWidget);
      await tapVisible(tester, _row(_alphaLine));
      await _enter(tester, 'Name', 'Home Ranch');
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(saved.addressCity, 'Llano');
      expect(saved.addressPoint, toGeoJson(PointGeometry(_alphaPoint)));
    });
  });

  group('QA S04-3 AC4 (handoff items 1 and 2): the list over time', () {
    testWidgets('QA S04-3 AC4: the list stays while the user types on, and '
        'goes when the pause ends on a street too short to ask', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup.answer('1234 County Road 102, TX', [_alpha]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_list, findsOneWidget);
      await _enter(tester, 'Street address', '12 E');
      await tester.pump(const Duration(milliseconds: 999));
      expect(_list, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(_list, findsNothing);
      expect(app.addressLookup.requests, hasLength(1));
    });

    testWidgets('QA S04-3 AC4: a new query replaces the list with its own '
        'answer; one with no suggestions leaves no list', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup
        ..answer('1234 County Road 102, TX', [_alpha])
        ..answer('1234 County Road 102, Buchanan Dam, TX', [_beta]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(find.text(_alphaLine), findsOneWidget);
      await _enter(tester, 'City', 'Buchanan Dam');
      await _pausePast(tester);
      expect(find.text(_alphaLine), findsNothing);
      expect(find.text(_betaLine), findsOneWidget);
      await _enter(tester, 'City', 'Kingsland');
      await _pausePast(tester);
      expect(_list, findsNothing);
      expect(app.addressLookup.requests, hasLength(3));
    });

    testWidgets('QA S04-3 AC4: hidden suggestions stay hidden when typed away '
        'and back within the pause; another change asks and shows its own', (
      tester,
    ) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      app.addressLookup
        ..answer('1234 County Road 102, TX', [_alpha])
        ..answer('1234 County Road 102, TX 78609', [_beta]);
      await openAdd(tester, app);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, find.byTooltip(_hide));
      expect(_list, findsNothing);
      await _enter(tester, 'Street address', '1234 County Road 1020');
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      expect(_list, findsNothing);
      expect(app.addressLookup.requests, hasLength(1));
      await _enter(tester, 'ZIP', '78609');
      await _pausePast(tester);
      expect(find.text(_betaLine), findsOneWidget);
      expect(app.addressLookup.requests, hasLength(2));
    });
  });

  group('QA S04-3 AC5: the stored result', () {
    testWidgets('QA S04-3 AC5: a pick, then a hand edit to the street only '
        "(same ZIP), keeps the pick's point", (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await app.addProperty('Home Ranch');
      app.addressLookup.answer('1234 County Road 102, TX', [_alpha]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_alphaLine));
      await _enter(tester, 'Street address', '1234 County Road 102 Gate 2');
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, '1234 County Road 102 Gate 2');
      expect(saved.addressPoint, toGeoJson(PointGeometry(_alphaPoint)));
    });

    testWidgets('QA S04-3 AC5: a pick in the stored ZIP replaces the stored '
        "point with the pick's", (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final property = await _seed(app, point: GeoPoint(30.70, -98.60));
      app.addressLookup.answer('1234 County Road 10, Llano, TX 78643', [
        _alpha,
      ]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 10');
      await _pausePast(tester);
      await tapVisible(tester, _row(_alphaLine));
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, '1234 County Road 102');
      expect(saved.addressPoint, toGeoJson(PointGeometry(_alphaPoint)));
    });

    testWidgets('QA S04-3 AC5: a town-only pick (no point) back into the '
        "stored address's ZIP keeps the stored point", (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final stored = GeoPoint(30.70, -98.60);
      final property = await _seed(app, point: stored);
      app.addressLookup.answer('9 Ranch Gate Road, Llano, TX 78639', [
        _townOnly,
      ]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '9 Ranch Gate Road');
      await _enter(tester, 'ZIP', '78639');
      await _pausePast(tester);
      // The town-only place keeps the typed street, brings its ZIP and no
      // point (S04-1 AC2).
      const line = '9 Ranch Gate Road, Llano, TX 78643';
      expect(find.text(line), findsOneWidget);
      await tapVisible(tester, _row(line));
      expect(textIn(tester, 'ZIP'), '78643');
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, '9 Ranch Gate Road');
      expect(saved.addressZip, '78643');
      expect(saved.addressPoint, toGeoJson(PointGeometry(stored)));
    });

    testWidgets("QA S04-3 AC5: an owner's pick stores the mailing address and "
        "leaves the physical address's stored point as it is", (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final stored = GeoPoint(30.70, -98.60);
      final property = await _seed(app, point: stored);
      app.addressLookup.answer('500 Main Street, Austn, TX 78701', const [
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
      await _enter(tester, 'Street or PO box', '500 Main Street');
      await _enter(tester, 'City', 'Austn', index: 1);
      await _pausePast(tester);
      expect(app.addressLookup.requests.single.within, isNull);
      await tapVisible(tester, _row('500 Main Street, Austin, TX 78701'));
      expect(textIn(tester, 'City', index: 1), 'Austin');
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressStreet, '1234 County Road 102');
      expect(saved.addressPoint, toGeoJson(PointGeometry(stored)));
      expect(saved.mapPoint, isNull);
      final owner = (await app.owners.getForProperty(property.id)).single;
      expect(owner.mailingStreet, '500 Main Street');
      expect(owner.mailingCity, 'Austin');
    });

    testWidgets('QA S04-3 AC5 (D22): a pick on a property with a placed point '
        'stores the address point, keeps map_point, and Property details '
        'still says "Placed on the map"', (tester) async {
      useScreenSize(tester, height: 2400);
      final app = _lookupApp();
      final created = await app.addProperty('Home Ranch');
      final property = await app.properties.setMapPoint(
        created.id,
        GeoPoint(30.80, -98.70),
      );
      app.addressLookup.answer('1234 County Road 102, TX', [_alpha]);
      await openEdit(tester, app, property);
      await _enter(tester, 'Street address', '1234 County Road 102');
      await _pausePast(tester);
      await tapVisible(tester, _row(_alphaLine));
      await saveForm(tester);
      final saved = await _stored(app, property.id);
      expect(saved.addressPoint, toGeoJson(PointGeometry(_alphaPoint)));
      expect(saved.mapPoint, property.mapPoint);
      expect(saved.boundary, isNull);
      await tapHomeMenu(tester, 'Property details');
      expect(find.text('Placed on the map'), findsOneWidget);
      expect(find.text('From the address (approximate)'), findsNothing);
    });
  });

  group('QA S04-3 AC6: the suggester itself', () {
    testWidgets('QA S04-3 AC6: disposed with a request in flight, the answer '
        'notifies no one and nothing throws; nothing is asked after close', (
      tester,
    ) async {
      final lookup = FakeAddressLookup()..holding = true;
      lookup.answer('1234 County Road 102, TX', [_alpha]);
      final controllers = [for (var i = 0; i < 4; i++) TextEditingController()];
      final suggester = AddressSuggester(
        street: controllers[0],
        city: controllers[1],
        state: controllers[2],
        zip: controllers[3],
        keepPoints: true,
        within: texasLookupBounds,
      )..lookup = lookup;
      var notified = 0;
      suggester.addListener(() => notified++);
      controllers[0].text = '1234 County Road 102';
      controllers[2].text = 'TX';
      suggester.userEdited();
      await tester.pump(lookupPause);
      expect(lookup.heldQueries, ['1234 County Road 102, TX']);
      suggester.dispose();
      for (final controller in controllers) {
        controller.dispose();
      }
      lookup.releaseAll();
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
      expect(notified, 0);
      expect(lookup.requests, hasLength(1));
    });

    testWidgets('QA S04-3 AC6: after close, edits, picks, hides and a new '
        'lookup do nothing, and a pick made before close is still given to '
        'Save', (tester) async {
      final lookup = FakeAddressLookup();
      lookup.answer('1234 County Road 102, TX', [_alpha]);
      final controllers = [for (var i = 0; i < 4; i++) TextEditingController()];
      addTearDown(() {
        for (final controller in controllers) {
          controller.dispose();
        }
      });
      final suggester = AddressSuggester(
        street: controllers[0],
        city: controllers[1],
        state: controllers[2],
        zip: controllers[3],
        keepPoints: true,
      )..lookup = lookup;
      addTearDown(suggester.dispose);
      controllers[0].text = '1234 County Road 102';
      controllers[2].text = 'TX';
      suggester.userEdited();
      await tester.pump(lookupPause);
      await tester.pump();
      expect(suggester.suggestions, hasLength(1));
      suggester.pick(suggester.suggestions.single);
      expect(suggester.picked?.point, _alphaPoint);
      suggester.close();
      controllers[1].text = 'Mason';
      suggester
        ..userEdited()
        ..hide()
        ..lookup = FakeAddressLookup();
      await tester.pump(const Duration(seconds: 5));
      expect(lookup.requests, hasLength(1));
      expect(suggester.lookup, same(lookup));
      expect(suggester.picked?.address.city, 'Llano');
    });

    testWidgets('QA S04-3 AC6: a lookup whose find throws (against its '
        'contract) shows nothing, and the next change is still asked', (
      tester,
    ) async {
      final lookup = _ThrowingLookup();
      final controllers = [for (var i = 0; i < 4; i++) TextEditingController()];
      addTearDown(() {
        for (final controller in controllers) {
          controller.dispose();
        }
      });
      final suggester = AddressSuggester(
        street: controllers[0],
        city: controllers[1],
        state: controllers[2],
        zip: controllers[3],
        keepPoints: true,
      )..lookup = lookup;
      addTearDown(suggester.dispose);
      controllers[0].text = '1234 County Road 102';
      suggester.userEdited();
      await tester.pump(lookupPause);
      await tester.pump();
      expect(lookup.finds, 1);
      expect(suggester.suggestions, isEmpty);
      expect(tester.takeException(), isNull);
      controllers[1].text = 'Llano';
      suggester.userEdited();
      await tester.pump(lookupPause);
      await tester.pump();
      expect(lookup.finds, 2);
    });
  });
}
