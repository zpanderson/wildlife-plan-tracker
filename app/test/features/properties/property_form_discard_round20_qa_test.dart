// QA round 20 (S04-22): the property form's "Discard changes?" (D31) at the
// edges the criteria imply: a stored ecoregion that matches nothing, slow
// lists, Sprint 1 rows the form fills in, values put back, the address's
// point, blank owner cards and account rows, and the address lookups after
// "Discard" or "Keep editing", from Back and from a notification.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/fixture_ecoregions.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/test_app.dart';
import 'property_form_discard_test.dart' show fullProperty, openFullEdit;

Finder get propertyForm => find.byType(PropertyFormScreen);

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// A Home route notification for [propertyId].
String homePayload(String propertyId) => notificationPayload(
  route: '/home?propertyId=$propertyId',
  fireAt: DateTime.utc(2026, 12, 10, 8),
);

/// Opens Edit property of [property] by its route, over Home.
Future<void> pushEdit(
  WidgetTester tester,
  TestApp app,
  Property property,
) async {
  useScreenSize(tester, height: 3000);
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await pushTo(tester, AppRoutes.editProperty(property.id));
  expect(appBarText('Edit property'), findsOneWidget);
}

void main() {
  group('QA S04-22 AC1: snapshots taken after the values load', () {
    testWidgets('QA S04-22 AC1: a stored ecoregion text that matches nothing '
        'in the list (the list already loaded) is no change; choosing an '
        'ecoregion is one', (tester) async {
      final app = TestApp();
      final property = await app.addProperty(
        'Home Ranch',
        ecoregion: 'Coastal Moon Prairie',
      );
      await pushEdit(tester, app, property);
      expect(ecoregionValue(tester), '', reason: 'shown as "Not set"');
      expect(hasChanges(tester), isFalse);
      await chooseEcoregion(tester, 'Trans-Pecos');
      expect(hasChanges(tester), isTrue);
      await systemBackSettled(tester);
      await discardChanges(tester);
      expect(propertyForm, findsNothing);
      expect(
        (await app.properties.getById(property.id))!.ecoregion,
        'Coastal Moon Prairie',
      );
    });

    testWidgets('QA S04-22 AC1: a stored ecoregion text that matches nothing, '
        'with the list loading after the form opened, is no change; both '
        'ways back close with no dialog', (tester) async {
      final data = Completer<EcoregionData>();
      final app = TestApp(ecoregionData: () => data.future);
      final property = await app.addProperty(
        'Home Ranch',
        ecoregion: 'Coastal Moon Prairie',
      );
      await pushEdit(tester, app, property);
      expect(find.text('Coastal Moon Prairie'), findsOneWidget);
      expect(hasChanges(tester), isFalse);
      data.complete(fixtureEcoregionData());
      await tester.pumpAndSettle();
      expect(ecoregionValue(tester), '');
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('QA S04-22 AC1: a change made while the ecoregion list still '
        'loads stays a change once the list loads and matches the stored '
        'text', (tester) async {
      final data = Completer<EcoregionData>();
      final app = TestApp(ecoregionData: () => data.future);
      final property = await app.addProperty(
        'Home Ranch',
        ecoregion: 'edwards plateau',
      );
      await pushEdit(tester, app, property);
      await typeIn(tester, 'Total acres', '640');
      expect(hasChanges(tester), isTrue);
      data.complete(fixtureEcoregionData());
      await tester.pumpAndSettle();
      expect(ecoregionValue(tester), 'edwards_plateau');
      expect(hasChanges(tester), isTrue);
      // Putting the acres back leaves only the match, which isn't the
      // user's.
      await typeIn(tester, 'Total acres', '');
      expect(hasChanges(tester), isFalse);
    });

    testWidgets('QA S04-22 AC1: the county list loading after the form opened '
        'is no change, with accounts in two counties', (tester) async {
      final directory = Completer<CountyDirectory>();
      final app = TestApp(countyDirectory: () => directory.future);
      final property = await fullProperty(app);
      await pushEdit(tester, app, property);
      expect(hasChanges(tester), isFalse);
      directory.complete(directoryWithSuggestion());
      await tester.pumpAndSettle();
      expect(hasChanges(tester), isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('QA S04-22 AC1: a Sprint 1 account stored with no county, '
        'which the form presets to the County, and an owner stored with no '
        'mailing State, open with no change', (tester) async {
      final app = TestApp();
      final property = await app.seedProperty(
        const PropertyFields(
          name: 'Home Ranch',
          county: 'Llano',
          countyFips: llanoFips,
        ),
      );
      await app.seedAccounts(property.id, const [
        AccountFields(number: 'R1001'),
      ]);
      await app.seedOwners(property.id, const [
        OwnerFields(name: 'Jane Doe', mailingCity: 'Llano'),
      ]);
      await pushEdit(tester, app, property);
      expect(textIn(tester, 'Account number'), 'R1001');
      expect(textIn(tester, 'Name', index: 1), 'Jane Doe');
      expect(textIn(tester, 'State', index: 1), '');
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });
  });

  group('QA S04-22 AC1: values put back, and what Save drops', () {
    testWidgets('QA S04-22 AC1: the address moved (its point goes) and typed '
        'back as it was (its point comes back) is no change', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await typeIn(tester, 'City', 'Kingsland');
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, 'City', 'Llano');
      expect(hasChanges(tester), isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('QA S04-22 AC1: a suggestion picked with the same address '
        'text and the same point as stored is no change', (tester) async {
      final app = TestApp()..addressLookup.available = true;
      final property = await fullProperty(app);
      // The point fullProperty stores.
      app.addressLookup.answer('1234 County Road 10, Llano, TX 78643', const [
        LookupPlace(
          streetNumber: '1234',
          streetName: 'County Road 102',
          city: 'Llano',
          state: 'TX',
          postalCode: '78643',
          countryCode: 'US',
          latitude: 30.750912,
          longitude: -98.675401,
        ),
      ]);
      await openFullEdit(tester, app, property);
      await typeIn(tester, 'Street address', '1234 County Road 10');
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.text('1234 County Road 102, Llano, TX 78643'),
      );
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('QA S04-22 AC1: a blank owner card added on Edit, its State '
        'cleared, is no change; another State alone is one (S04-27 AC1: Save '
        'keeps such a card)', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await tapVisible(tester, find.text('Add owner'));
      expect(textIn(tester, 'State', index: 3), 'TX');
      expect(hasChanges(tester), isFalse);
      await typeIn(tester, 'State', '', index: 3);
      expect(hasChanges(tester), isFalse);
      await typeIn(tester, 'State', 'OK', index: 3);
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, 'State', 'TX', index: 3);
      expect(hasChanges(tester), isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('QA S04-22 AC1: an account row added with only spaces, which '
        'Save drops, is no change; a number in it is one', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await tapVisible(tester, find.text('Add account number'));
      await typeIn(tester, 'Account number', '   ', index: 2);
      expect(hasChanges(tester), isFalse);
      await typeIn(tester, 'Account number', 'R3003', index: 2);
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, 'Account number', '', index: 2);
      expect(hasChanges(tester), isFalse);
    });

    testWidgets('QA S04-22 AC1: an owner card removed and the same owner typed '
        'into a new card is still a change (a new owner row would be saved)', (
      tester,
    ) async {
      final app = TestApp();
      final property = await app.addProperty('Home Ranch', owners: ['Jane']);
      await pushEdit(tester, app, property);
      await tapVisible(tester, find.text('Remove owner'));
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane', index: 1);
      expect(hasChanges(tester), isTrue);
    });

    testWidgets('QA S04-22 AC1: two owner cards moved up and back is no '
        'change', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await tapVisible(tester, find.text('Move up'));
      expect(hasChanges(tester), isTrue);
      expect(textIn(tester, 'Name', index: 1), 'John Doe');
      await tapVisible(tester, find.text('Move up'));
      expect(textIn(tester, 'Name', index: 1), 'Jane Doe');
      expect(hasChanges(tester), isFalse);
    });
  });

  group('QA S04-22 AC5: the address lookups after the question', () {
    testWidgets('QA S04-22 AC5 (S04-3 AC6): "Discard" from a notification '
        'during the pause asks no lookup afterwards', (tester) async {
      final app = TestApp()..addressLookup.available = true;
      final property = await fullProperty(app);
      final creek = await app.addProperty('Creek Place');
      await openFullEdit(tester, app, property);
      await tester.enterText(textField('Street address'), '99 County Road 7');
      await tester.pump();
      app.notifications.tap(homePayload(creek.id));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await discardChanges(tester);
      expect(propertyForm, findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, isEmpty);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('QA S04-22 AC5 (S04-3 AC6): an owner card\'s mailing address '
        'typed, then Back and "Discard" during the pause, asks no lookup', (
      tester,
    ) async {
      final app = TestApp()..addressLookup.available = true;
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await tester.enterText(
        textField('Street or PO box', index: 1),
        '700 Ranch Road',
      );
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await discardChanges(tester);
      expect(propertyForm, findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, isEmpty);
    });

    testWidgets('QA S04-22 AC5: "Keep editing" leaves the lookups on: the '
        'paused query is still asked', (tester) async {
      final app = TestApp()..addressLookup.available = true;
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await tester.enterText(textField('Street address'), '99 County Road 7');
      await tester.pump();
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await keepEditing(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(app.addressLookup.requests, hasLength(1));
      expect(propertyForm, findsOneWidget);
    });
  });
}
