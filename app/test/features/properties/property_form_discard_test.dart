// S04-22 AC1, AC5, AC6 and AC7 on the property form (D31): "Discard
// changes?" through S04-19's guard, Add and Edit, with a snapshot of every
// input Save writes, owner cards and accounts included.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart'
    show propertySaveFailedMessage;

import '../../support/discard_helpers.dart';
import '../../support/fixture_ecoregions.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf, pushTo;
import '../../support/test_app.dart';

Finder get propertyForm => find.byType(PropertyFormScreen);

/// "Home Ranch" with every input the form has filled in: the County and an
/// additional county, the annual report, acres, the ecoregion, the address
/// and its point, the descriptions, the high fence, two accounts (one per
/// county) and two owners with mailing addresses and phones.
Future<Property> fullProperty(TestApp app) => app.propertyService.save(
  fields: PropertyFields(
    name: 'Home Ranch',
    county: 'Llano',
    countyFips: llanoFips,
    totalAcres: 1250,
    wildlifeAcres: 800,
    ecoregion: 'Edwards Plateau',
    ecoregionKey: 'edwards_plateau',
    reportRequired: ReportRequirement.required,
    reportDue: MonthDay(4, 30),
    additionalCounties: const [burnetFips],
    addressStreet: '1234 County Road 102',
    addressCity: 'Llano',
    addressState: 'TX',
    addressZip: '78643',
    addressPoint: GeoPoint(30.750912, -98.675401),
    locationDescription: 'North of the river',
    legalDescription: 'Abstract 12',
    highFence: HighFence.partial,
    highFenceNote: 'East side only',
  ),
  owners: const [
    OwnerFields(
      name: 'Jane Doe',
      mailingStreet: 'PO Box 12',
      mailingCity: 'Llano',
      mailingState: 'TX',
      mailingZip: '78643',
      phone: '325-555-0100',
    ),
    OwnerFields(
      name: 'John Doe',
      mailingStreet: '500 Main St',
      mailingCity: 'Austin',
      mailingState: 'TX',
      mailingZip: '78701',
    ),
  ],
  accounts: const [
    AccountFields(number: 'R1001', countyFips: llanoFips),
    AccountFields(number: 'R2002', countyFips: burnetFips),
  ],
);

/// Opens Edit property of [property] on a tall screen.
Future<void> openFullEdit(
  WidgetTester tester,
  TestApp app,
  Property property,
) async {
  useScreenSize(tester, height: 3000);
  await openEdit(tester, app, property);
  expect(appBarText('Edit property'), findsOneWidget);
}

/// Opens Add property on a tall screen.
Future<void> openTallAdd(WidgetTester tester, TestApp app) async {
  useScreenSize(tester, height: 3000);
  await openAdd(tester, app);
  expect(appBarText('Add property'), findsOneWidget);
}

/// Taps [label] in the segmented button keyed [key].
Future<void> tapSegment(WidgetTester tester, String key, String label) =>
    tapVisible(
      tester,
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.text(label),
      ),
    );

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

void main() {
  group('S04-22 AC1: opened and closed with nothing changed, no dialog', () {
    for (final (name, back) in backs) {
      testWidgets('S04-22 AC1: Add property with only its prefilled "TX", '
          'then $name', (tester) async {
        final app = TestApp();
        await openTallAdd(tester, app);
        expect(textIn(tester, 'State'), 'TX');
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(propertyForm, findsNothing);
      });

      testWidgets('S04-22 AC1: Edit property opened with every input filled '
          'in (owners, accounts, counties, the address and its point) '
          'registers nothing; then $name', (tester) async {
        final app = TestApp();
        final property = await fullProperty(app);
        await openFullEdit(tester, app, property);
        expect(textIn(tester, 'Name'), 'Home Ranch');
        expect(textIn(tester, 'Phone'), '325-555-0100');
        expect(textIn(tester, 'Account number', index: 1), 'R2002');
        expect(find.text('Burnet County'), findsWidgets);
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(propertyForm, findsNothing);
      });
    }

    testWidgets('S04-22 AC1: a stored ecoregion text matched to the list '
        '(S02-6 AC9) is no change', (tester) async {
      final app = TestApp();
      final property = await app.addProperty(
        'Home Ranch',
        ecoregion: 'edwards plateau',
      );
      await openFullEdit(tester, app, property);
      expect(ecoregionValue(tester), 'edwards_plateau');
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('S04-22 AC1: a stored ecoregion text matched only once the '
        'list loads, after the form opened, is no change; choosing another '
        'ecoregion and then the matched one again is none either', (
      tester,
    ) async {
      final data = Completer<EcoregionData>();
      final app = TestApp(ecoregionData: () => data.future);
      final property = await app.addProperty(
        'Home Ranch',
        ecoregion: 'edwards plateau',
      );
      useScreenSize(tester, height: 3000);
      await app.setLastProperty(property.id);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.editProperty(property.id));
      // The list is loading: the stored text shows, with no dropdown.
      expect(find.text('edwards plateau'), findsOneWidget);
      expect(ecoregionDropdown(), findsNothing);
      expect(hasChanges(tester), isFalse);
      data.complete(fixtureEcoregionData());
      await tester.pumpAndSettle();
      expect(ecoregionValue(tester), 'edwards_plateau');
      expect(hasChanges(tester), isFalse);
      await chooseEcoregion(tester, 'Trans-Pecos');
      expect(hasChanges(tester), isTrue);
      await chooseEcoregion(tester, 'Edwards Plateau');
      expect(hasChanges(tester), isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });
  });

  group('S04-22 AC1: every input is in the snapshot', () {
    // Each change on Add property, by itself, registers the form.
    final changes = <(String, Future<void> Function(WidgetTester))>[
      ('Name', (t) => typeIn(t, 'Name', 'Home Ranch')),
      ('County', (t) => pickCounty(t, 'Llano', 'Llano County')),
      (
        'Additional counties',
        (t) => addAdditionalCounty(t, 'Burnet', 'Burnet County'),
      ),
      ('Report required', (t) => tapSegment(t, 'report-required', 'Yes')),
      ('Due date', (t) => chooseInDropdown(t, find.text('Month').first, 'Apr')),
      ('Total acres', (t) => typeIn(t, 'Total acres', '1250')),
      ('Wildlife acres', (t) => typeIn(t, 'Wildlife acres', '800')),
      ('Ecoregion', (t) => chooseEcoregion(t, 'Edwards Plateau')),
      ('Street address', (t) => typeIn(t, 'Street address', '1 Main St')),
      ('City', (t) => typeIn(t, 'City', 'Llano')),
      ('State', (t) => typeIn(t, 'State', 'OK')),
      ('ZIP', (t) => typeIn(t, 'ZIP', '78643')),
      ('Location', (t) => typeIn(t, 'Location', 'North of the river')),
      (
        'Legal description',
        (t) => typeIn(t, 'Legal description', 'Abstract 12'),
      ),
      ('High fence', (t) => tapSegment(t, 'high-fence', 'Yes')),
      (
        'High fence note',
        (t) => typeIn(t, 'High fence note', 'East side only'),
      ),
      (
        'an account added',
        (t) async {
          await tapVisible(t, find.text('Add account number'));
          await typeIn(t, 'Account number', 'R1001');
        },
      ),
      (
        'an owner card added',
        (t) async {
          await tapVisible(t, find.text('Add owner'));
          await typeIn(t, 'Name', 'Jane Doe', index: 1);
        },
      ),
    ];
    for (final (name, change) in changes) {
      testWidgets('S04-22 AC1: on Add property, $name is a change, and Back '
          'asks', (tester) async {
        final app = TestApp();
        await openTallAdd(tester, app);
        await change(tester);
        expect(hasChanges(tester), isTrue);
        await appBarBackSettled(tester);
        expect(discardChangesDialog, findsOneWidget);
        await discardChanges(tester);
        expect(propertyForm, findsNothing);
        expect(await app.properties.getAll(), isEmpty);
      });
    }

    final edits = <(String, Future<void> Function(WidgetTester))>[
      (
        'an owner card removed',
        (t) => tapVisible(t, find.text('Remove owner').last),
      ),
      ('an owner card edited', (t) => typeIn(t, 'Phone', '325-555-0199')),
      ('an owner card moved up', (t) => tapVisible(t, find.text('Move up'))),
      ("an owner card's State", (t) => typeIn(t, 'State', 'OK', index: 2)),
      (
        'an account removed',
        (t) => tapVisible(t, find.byTooltip('Remove account number').last),
      ),
      ("an account's number", (t) => typeIn(t, 'Account number', 'R1003')),
      (
        "an account's county",
        (t) => chooseInDropdown(t, accountCountyDropdown(), 'Burnet County'),
      ),
      (
        'an additional county removed',
        (t) => tapVisible(t, find.byTooltip('Remove Burnet County')),
      ),
      (
        'the address moved to another town (its point goes)',
        (t) => typeIn(t, 'City', 'Kingsland'),
      ),
    ];
    for (final (name, change) in edits) {
      testWidgets('S04-22 AC1: on Edit property, $name is a change; '
          '"Discard" leaves the database as it was', (tester) async {
        final app = TestApp();
        final property = await fullProperty(app);
        await openFullEdit(tester, app, property);
        final before = await databaseRows(app.db);
        await change(tester);
        expect(hasChanges(tester), isTrue);
        await systemBackSettled(tester);
        await discardChanges(tester);
        expect(propertyForm, findsNothing);
        expect(await databaseRows(app.db), before);
      });
    }

    testWidgets('S04-22 AC1 (reading): a blank owner card or account row, '
        'which Save drops (S03-29 AC10), is no change', (tester) async {
      final app = TestApp();
      await openTallAdd(tester, app);
      await tapVisible(tester, find.text('Add owner'));
      await tapVisible(tester, find.text('Add account number'));
      expect(textIn(tester, 'State', index: 1), 'TX');
      expect(hasChanges(tester), isFalse);
      // Typing in the new card makes it a change; clearing it again doesn't.
      await typeIn(tester, 'Name', 'Jane', index: 1);
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, 'Name', '', index: 1);
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets('S04-22 AC1: a picked address suggestion that changed the '
        'fields is a change; typing the fields back as they were is none', (
      tester,
    ) async {
      final app = TestApp()..addressLookup.available = true;
      app.addressLookup.answer('1234 County Road 102, TX', const [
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
      await openTallAdd(tester, app);
      await typeIn(tester, 'Street address', '1234 County Road 102');
      await tester.pump(lookupPause);
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.text('1234 County Road 102, Llano, TX 78643'),
      );
      expect(textIn(tester, 'City'), 'Llano');
      expect(hasChanges(tester), isTrue);
      await appBarBackSettled(tester);
      await keepEditing(tester);
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(textIn(tester, 'ZIP'), '78643');
      // Back to the opened inputs: an empty address has no point.
      await typeIn(tester, 'Street address', '');
      await typeIn(tester, 'City', '');
      await typeIn(tester, 'ZIP', '');
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
    });

    testWidgets("S04-22 AC1: the address's point is in the snapshot: a "
        'suggestion picked with the same address text but another point is a '
        'change', (tester) async {
      final app = TestApp()..addressLookup.available = true;
      final property = await fullProperty(app);
      app.addressLookup.answer('1234 County Road 10, Llano, TX 78643', const [
        LookupPlace(
          streetNumber: '1234',
          streetName: 'County Road 102',
          city: 'Llano',
          state: 'TX',
          postalCode: '78643',
          countryCode: 'US',
          latitude: 30.76,
          longitude: -98.68,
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
      // The texts are as they were opened; only the point differs.
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(textIn(tester, 'City'), 'Llano');
      expect(textIn(tester, 'State'), 'TX');
      expect(textIn(tester, 'ZIP'), '78643');
      expect(hasChanges(tester), isTrue);
      await systemBackSettled(tester);
      expect(discardChangesDialog, findsOneWidget);
      await discardChanges(tester);
      expect(
        (await app.properties.getById(property.id))!.addressPoint,
        property.addressPoint,
      );
    });
  });

  group('S04-22 AC5: the property form', () {
    testWidgets('S04-22 AC5: typing and deleting the same text, and choosing '
        'a value and the first one again, shows no dialog', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await typeIn(tester, 'Name', 'Home Ranchx');
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, 'Name', 'Home Ranch');
      await typeIn(tester, 'Phone', '');
      await typeIn(tester, 'Phone', '325-555-0100');
      await tapSegment(tester, 'high-fence', 'Yes');
      await tapSegment(tester, 'high-fence', 'Partial');
      await tapSegment(tester, 'report-required', 'Unknown');
      await tapSegment(tester, 'report-required', 'Yes');
      expect(hasChanges(tester), isFalse);
      for (final (_, back) in backs.reversed) {
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        if (propertyForm.evaluate().isEmpty) break;
      }
      expect(propertyForm, findsNothing);
    });

    for (final (name, back) in backs) {
      testWidgets('S04-22 AC5: with a change, $name asks; "Keep editing" '
          'keeps every value; "Discard" closes the form and the database is '
          'unchanged', (tester) async {
        final app = TestApp();
        final property = await fullProperty(app);
        await openFullEdit(tester, app, property);
        final before = await databaseRows(app.db);
        await typeIn(tester, 'Name', 'Creek Place');
        await typeIn(tester, 'Total acres', '1300');
        await typeIn(tester, 'Name', 'Janet Doe', index: 1);
        await typeIn(tester, 'Account number', 'R1009');
        await tapSegment(tester, 'high-fence', 'Yes');

        await back(tester);
        expect(discardChangesDialog, findsOneWidget);
        expect(find.text("What you changed here won't be saved."), findsOne);
        await keepEditing(tester);
        expect(propertyForm, findsOneWidget);
        expect(textIn(tester, 'Name'), 'Creek Place');
        expect(textIn(tester, 'Total acres'), '1300');
        expect(textIn(tester, 'Name', index: 1), 'Janet Doe');
        expect(textIn(tester, 'Account number'), 'R1009');
        expect(textIn(tester, 'Legal description'), 'Abstract 12');
        expect(hasChanges(tester), isTrue);

        await back(tester);
        await discardChanges(tester);
        expect(propertyForm, findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(await databaseRows(app.db), before);
        expect(hasChanges(tester), isFalse);
      });
    }
  });

  group('S04-22 AC6: a notification over the changed property form', () {
    testWidgets('S04-22 AC6: a notification\'s Home route asks first; "Keep '
        'editing" drops the tap; "Discard" goes on to Home with B current', (
      tester,
    ) async {
      final app = TestApp();
      final property = await fullProperty(app);
      final creek = await app.addProperty('Creek Place');
      await openFullEdit(tester, app, property);
      await typeIn(tester, 'Name', 'Home Ranch East');
      final payload = notificationPayload(
        route: '/home?propertyId=${creek.id}',
        fireAt: DateTime.utc(2026, 12, 10, 8),
      );

      app.notifications.tap(payload);
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      expect(propertyForm, findsOneWidget);
      await keepEditing(tester);
      expect(propertyForm, findsOneWidget);
      expect(textIn(tester, 'Name'), 'Home Ranch East');
      expect(
        await app.settings.getValue(SettingKeys.lastPropertyId),
        property.id,
      );

      app.notifications.tap(payload);
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(tester.takeException(), isNull);
      expect(propertyForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(locationOf(tester), '/home');
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      expect((await app.properties.getById(property.id))!.name, 'Home Ranch');
      expect(hasChanges(tester), isFalse);
    });
  });

  group('S04-22 AC7: Save', () {
    // Changed on 2026-12-05 by S04-34 AC9 (v0.4.0 observation 78): the
    // failed write reached the zone with no message. Save now catches it
    // and says "The property couldn't be saved."; nothing reaches the zone,
    // and Save can be tapped again.
    testWidgets('S04-22 AC7, S04-34 AC9: when Save fails, "The property '
        'couldn\'t be saved." shows, the form stays open with its values, '
        'Save can be tapped again, and Back still asks', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      final before = await databaseRows(app.db);
      await refuseWrites(app.db, 'properties');
      await typeIn(tester, 'Name', 'Creek Place');
      final errors = await tapCatchingErrors(
        tester,
        find.widgetWithText(FilledButton, 'Save'),
      );
      expect(errors, isEmpty, reason: 'no error goes unhandled');
      expect(find.text(propertySaveFailedMessage), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing, reason: 'Save never asks');
      expect(propertyForm, findsOneWidget);
      expect(textIn(tester, 'Name'), 'Creek Place');
      expect(hasChanges(tester), isTrue);

      // Save can be tapped again; it fails again and says so again.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(propertySaveFailedMessage), findsNothing);
      expect(
        await tapCatchingErrors(
          tester,
          find.widgetWithText(FilledButton, 'Save'),
        ),
        isEmpty,
      );
      expect(find.text(propertySaveFailedMessage), findsOneWidget);
      expect(propertyForm, findsOneWidget);
      expect(textIn(tester, 'Name'), 'Creek Place');

      await systemBackSettled(tester);
      await discardChanges(tester);
      expect(propertyForm, findsNothing);
      expect(await databaseRows(app.db), before);
    });

    testWidgets('S04-22 AC7: Save never asks: Edit saves and closes with no '
        'dialog, and the form is no longer registered', (tester) async {
      final app = TestApp();
      final property = await fullProperty(app);
      await openFullEdit(tester, app, property);
      await typeIn(tester, 'Name', 'Creek Place');
      await saveForm(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
      expect(hasChanges(tester), isFalse);
      expect((await app.properties.getById(property.id))!.name, 'Creek Place');
    });

    testWidgets('S04-22 AC7: Save never asks: Add saves and goes Home with no '
        'dialog', (tester) async {
      final app = TestApp();
      await openTallAdd(tester, app);
      await typeIn(tester, 'Name', 'Creek Place');
      await saveForm(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(propertyForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(hasChanges(tester), isFalse);
    });
  });
}
