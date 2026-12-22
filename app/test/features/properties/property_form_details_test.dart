// S03-29 AC8 to AC12 and AC14: the property form's details for TPWD's
// forms (O16): Additional counties, where the property is, High fence, and
// owner cards.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _fenceAdvice =
    "TPWD's wildlife management plan form asks you to describe a partial high "
    'fence.';

Finder fenceSegment(String label) => find.descendant(
  of: find.byKey(const ValueKey('high-fence')),
  matching: find.text(label),
);

Set<HighFence> fenceSelected(WidgetTester tester) => tester
    .widget<SegmentedButton<HighFence>>(
      find.byKey(const ValueKey('high-fence')),
    )
    .selected;

Finder chipOf(String fips) => find.byKey(ValueKey('additional-county-$fips'));

/// The owner card names, as typed, in order (the property's Name is first).
List<String> ownerNames(WidgetTester tester) {
  final count = find.widgetWithText(TextFormField, 'Name').evaluate().length;
  return [for (var i = 1; i < count; i++) textIn(tester, 'Name', index: i)];
}

Future<Property> stored(TestApp app, String id) async =>
    (await app.properties.getById(id))!;

void main() {
  group('S03-29 AC8: the form\'s new fields', () {
    testWidgets('S03-29 AC8: "Additional counties" chips with a remove '
        'button, "Add county" without the County and the counties chosen, and '
        'its helper', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      expect(find.text('Additional counties'), findsOneWidget);
      expect(
        // 2026-12-21 (S09-4, R3): shortened.
        find.text('Counties besides the one above.'),
        findsOneWidget,
      );
      await pickCounty(tester, 'Llano', 'Llano County');
      // Below the County. 2026-12-21 (S09-4, R3): in the Land card, so
      // above the "Appraisal district" card (it was below the County's
      // district section until then).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('property-form-land')),
          matching: find.text('Additional counties'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Additional counties')).dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('property-form-propertyDistrict')),
              )
              .dy,
        ),
      );

      await tapVisible(tester, find.text('Add county'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Search counties'),
        'Llano',
      );
      await tester.pumpAndSettle();
      expect(find.text('No county matches that name.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Search counties'),
        'Burnet',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Burnet County').last);
      await tester.pumpAndSettle();
      expect(chipOf(burnetFips), findsOneWidget);
      expect(find.byTooltip('Remove Burnet County'), findsOneWidget);

      await addAdditionalCounty(tester, 'San Saba', 'San Saba County');
      expect(chipOf(sanSabaFips), findsOneWidget);
      // Burnet is chosen already: not listed again.
      await tapVisible(tester, find.text('Add county'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Search counties'),
        'Burnet',
      );
      await tester.pumpAndSettle();
      expect(find.text('No county matches that name.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapVisible(tester, find.byTooltip('Remove Burnet County'));
      expect(chipOf(burnetFips), findsNothing);
      expect(chipOf(sanSabaFips), findsOneWidget);
    });

    testWidgets('S03-29 AC8: "Where the property is" after Ecoregion, with '
        'the address (State prefilled "TX"), "Location" and "Legal '
        'description" with their helpers; "High fence" with none chosen, '
        'tapping the chosen one clears it; "High fence note"', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      expect(find.text('Where the property is'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Where the property is')).dy,
        greaterThan(tester.getTopLeft(ecoregionDropdown()).dy),
      );
      for (final label in ['Street address', 'City', 'ZIP']) {
        expect(textIn(tester, label), '', reason: label);
      }
      expect(textIn(tester, 'State'), 'TX');
      expect(
        // 2026-12-21 (S09-4, R3): shortened.
        find.text(
          'Directions from the nearest town, or a 911 or gate address.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('As on your deed or appraisal records.'),
        findsOneWidget,
      );
      // Location and Legal description take several lines.
      for (final label in ['Location', 'Legal description']) {
        final editable = tester.widget<EditableText>(
          find.descendant(
            of: textField(label),
            matching: find.byType(EditableText),
          ),
        );
        expect(editable.maxLines, isNull, reason: label);
      }

      for (final label in ['Yes', 'No', 'Partial']) {
        expect(fenceSegment(label), findsOneWidget, reason: label);
      }
      expect(fenceSelected(tester), isEmpty);
      await tapVisible(tester, fenceSegment('Yes'));
      expect(fenceSelected(tester), {HighFence.yes});
      await tapVisible(tester, fenceSegment('Partial'));
      expect(fenceSelected(tester), {HighFence.partial});
      await tapVisible(tester, fenceSegment('Partial'));
      expect(fenceSelected(tester), isEmpty);
      expect(textField('High fence note'), findsOneWidget);
    });

    testWidgets('S03-29 AC8: "Owners" is a card per owner with Name, Street '
        'or PO box, City, State ("TX" on a new card), ZIP and Phone, "Remove '
        'owner", and "Move up" on every card but the first; "Add owner" adds '
        'an empty card', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      expect(find.text('Owners'), findsOneWidget);
      expect(find.text('Remove owner'), findsNothing);
      await tapVisible(tester, find.text('Add owner'));
      // 2026-12-21 (S09-4): the owner cards inside the Owners card.
      final card = find.descendant(
        of: find.byKey(const ValueKey('property-form-propertyOwners-fields')),
        matching: find.byType(Card),
      );
      expect(card, findsOneWidget);
      for (final label in [
        'Name',
        'Street or PO box',
        'City',
        'State',
        'ZIP',
        'Phone',
      ]) {
        expect(
          find.descendant(
            of: card,
            matching: find.widgetWithText(TextFormField, label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      expect(textIn(tester, 'State', index: 1), 'TX');
      expect(find.text('Remove owner'), findsOneWidget);
      expect(find.text('Move up'), findsNothing);
      await tapVisible(tester, find.text('Add owner'));
      final cards = find.descendant(
        of: find.byKey(const ValueKey('property-form-propertyOwners-fields')),
        matching: find.byType(Card),
      );
      expect(cards, findsNWidgets(2));
      expect(find.text('Remove owner'), findsNWidgets(2));
      expect(
        find.descendant(of: cards.last, matching: find.text('Move up')),
        findsOneWidget,
      );
      expect(find.text('Move up'), findsOneWidget);
    });
  });

  group('S03-29 AC9: errors and saving', () {
    testWidgets('S03-29 AC9: each new field shows its message as the user '
        'types, and Save does nothing while any shows', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      final cases = <(String, String, String)>[
        ('Street address', 'S' * 201, 'Use 200 characters or fewer'),
        ('City', 'C' * 101, 'Use 100 characters or fewer'),
        ('State', 'Tex', 'Use a 2-letter state code, such as TX'),
        (
          'ZIP',
          '7864',
          'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234',
        ),
        ('Location', 'L' * 501, 'Use 500 characters or fewer'),
        ('Legal description', 'D' * 10001, 'Use 10,000 characters or fewer'),
        ('High fence note', 'H' * 501, 'Use 500 characters or fewer'),
      ];
      for (final (label, bad, message) in cases) {
        await typeIn(tester, label, bad);
        expect(errorUnder(tester, label), message, reason: label);
        await saveForm(tester);
        expect(appBarText('Add property'), findsOneWidget, reason: label);
        expect(await app.properties.getAll(), isEmpty, reason: label);
        await typeIn(tester, label, label == 'State' ? 'TX' : '');
        expect(errorUnder(tester, label), isNull, reason: label);
      }

      await tapVisible(tester, find.text('Add owner'));
      final ownerCases = <(String, String, String)>[
        ('Street or PO box', 'S' * 201, 'Use 200 characters or fewer'),
        ('Phone', '1' * 31, 'Use 30 characters or fewer'),
      ];
      for (final (label, bad, message) in ownerCases) {
        await typeIn(tester, label, bad);
        expect(errorUnder(tester, label), message, reason: label);
        await typeIn(tester, label, '');
      }
      await typeIn(tester, 'City', 'C' * 101, index: 1);
      expect(
        errorUnder(tester, 'City', index: 1),
        'Use 100 characters or fewer',
      );
      await typeIn(tester, 'State', 'ZZ', index: 1);
      expect(
        errorUnder(tester, 'State', index: 1),
        'Use a 2-letter state code, such as TX',
      );
      await typeIn(tester, 'ZIP', 'ABCDE', index: 1);
      expect(
        errorUnder(tester, 'ZIP', index: 1),
        'Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234',
      );
      await typeIn(tester, 'Name', 'O' * 101, index: 1);
      expect(
        errorUnder(tester, 'Name', index: 1),
        'Use 100 characters or fewer',
      );
      await saveForm(tester);
      expect(await app.properties.getAll(), isEmpty);
    });

    testWidgets('S03-29 AC9: a property with only a name saves as before', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(saved.name, 'Home Ranch');
      final fields = PropertyFields.of(saved);
      expect(fields.additionalCounties, isEmpty);
      expect(saved.additionalCounties, '[]');
      for (final value in [
        saved.addressStreet,
        saved.addressCity,
        saved.addressState,
        saved.addressZip,
        saved.locationDescription,
        saved.legalDescription,
        saved.highFence,
        saved.highFenceNote,
        saved.mapPoint,
      ]) {
        expect(value, isNull);
      }
      expect(await app.owners.getForProperty(saved.id), isEmpty);
      expect(await app.accounts.getForProperty(saved.id), isEmpty);
    });

    testWidgets('S03-29 AC9: an owner with State "CO" and ZIP "80202-1234" '
        'saves', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', 'Jane Doe', index: 1);
      await typeIn(tester, 'Street or PO box', '1600 Broadway');
      await typeIn(tester, 'City', 'Denver', index: 1);
      await typeIn(tester, 'State', 'CO', index: 1);
      await typeIn(tester, 'ZIP', '80202-1234', index: 1);
      await typeIn(tester, 'Phone', '(303) 555-0100 ext. 4');
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      final [owner] = await app.owners.getForProperty(saved.id);
      expect(
        (
          owner.name,
          owner.mailingStreet,
          owner.mailingCity,
          owner.mailingState,
          owner.mailingZip,
          owner.phone,
        ),
        (
          'Jane Doe',
          '1600 Broadway',
          'Denver',
          'CO',
          '80202-1234',
          '(303) 555-0100 ext. 4',
        ),
      );
      expect(saved.owners, ['Jane Doe']);
    });
  });

  group('S03-29 AC10: owner cards', () {
    testWidgets('S03-29 AC10: a card with every field blank is dropped; one '
        'with only "City" shows "Enter the owner\'s name"', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await tapVisible(tester, find.text('Add owner'));
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'City', 'Llano', index: 2);
      expect(errorUnder(tester, 'Name', index: 2), "Enter the owner's name");
      expect(errorUnder(tester, 'Name', index: 1), isNull);
      await saveForm(tester);
      expect(await app.properties.getAll(), isEmpty);
      await typeIn(tester, 'City', '', index: 2);
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(await app.owners.getForProperty(saved.id), isEmpty);
      expect(saved.owners, isEmpty);
    });

    testWidgets('S03-29 AC10: "Move up" on the second card puts it first, and '
        'after Save Property details lists it first', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty(
        'Home Ranch',
        owners: ['Jane Doe', 'John Doe'],
      );
      await openDetails(tester, app, property);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      expect(ownerNames(tester), ['Jane Doe', 'John Doe']);
      await tapVisible(tester, find.text('Move up'));
      expect(ownerNames(tester), ['John Doe', 'Jane Doe']);
      await saveForm(tester);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('John Doe')).dy,
        lessThan(tester.getTopLeft(find.text('Jane Doe')).dy),
      );
      expect((await stored(app, property.id)).owners, ['John Doe', 'Jane Doe']);
    });

    testWidgets('S03-29 AC10: "Remove owner" then Save soft-deletes that '
        'owner, and the remaining owners keep their ids', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty(
        'Home Ranch',
        owners: ['Jane Doe', 'John Doe', 'Pat Roe'],
      );
      final [jane, john, pat] = await app.owners.getForProperty(property.id);
      await openEdit(tester, app, property);
      await tapVisible(tester, find.text('Remove owner').at(1));
      expect(ownerNames(tester), ['Jane Doe', 'Pat Roe']);
      await saveForm(tester);
      final live = await app.owners.getForProperty(property.id);
      expect([for (final o in live) o.id], [jane.id, pat.id]);
      final all = await app.db.select(app.db.propertyOwners).get();
      expect(all.singleWhere((o) => o.id == john.id).deletedAt, isNotNull);
      expect((await stored(app, property.id)).owners, ['Jane Doe', 'Pat Roe']);
    });
  });

  testWidgets('S03-29 AC11: Burnet County in Additional counties leaves them '
      'when County becomes Burnet County; clearing County leaves them as they '
      'are', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    await openAdd(tester, app);
    await pickCounty(tester, 'Llano', 'Llano County');
    await addAdditionalCounty(tester, 'Burnet', 'Burnet County');
    await addAdditionalCounty(tester, 'San Saba', 'San Saba County');
    await pickCounty(tester, 'Burnet', 'Burnet County');
    expect(countyFieldText(tester), 'Burnet County');
    expect(chipOf(burnetFips), findsNothing);
    expect(chipOf(sanSabaFips), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Clear county'));
    expect(countyFieldText(tester), 'Choose county');
    expect(chipOf(sanSabaFips), findsOneWidget);
    await typeIn(tester, 'Name', 'Home Ranch');
    await saveForm(tester);
    final saved = (await app.properties.getAll()).single;
    expect(PropertyFields.of(saved).additionalCounties, [sanSabaFips]);
    expect(saved.countyFips, isNull);
  });

  group('S03-29 AC12: saved values show again', () {
    testWidgets('S03-29 AC12: every field shows what was saved; "tx" shows as '
        '"TX" and "786431234" as "78643-1234"', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      await pickCounty(tester, 'Llano', 'Llano County');
      await addAdditionalCounty(tester, 'Burnet', 'Burnet County');
      await typeIn(tester, 'Street address', '  1234  County Road 102 ');
      await typeIn(tester, 'City', 'Llano');
      await typeIn(tester, 'State', 'tx');
      await typeIn(tester, 'ZIP', '786431234');
      await typeIn(tester, 'Location', '12 miles north of Llano\non SH 16');
      await typeIn(tester, 'Legal description', 'Abstract 123');
      await tapVisible(tester, fenceSegment('Partial'));
      await typeIn(tester, 'High fence note', 'East side only');
      await tapVisible(tester, find.text('Add owner'));
      await typeIn(tester, 'Name', ' Jane  Doe ', index: 1);
      await typeIn(tester, 'Street or PO box', 'PO Box 12');
      await typeIn(tester, 'City', 'Llano', index: 1);
      await typeIn(tester, 'State', 'tx', index: 1);
      await typeIn(tester, 'ZIP', '786431234', index: 1);
      await typeIn(tester, 'Phone', '325-555-0100');
      await saveForm(tester);

      final saved = (await app.properties.getAll()).single;
      await tapHomeMenu(tester, 'Edit property');
      expect(textIn(tester, 'Street address'), '1234 County Road 102');
      expect(textIn(tester, 'City'), 'Llano');
      expect(textIn(tester, 'State'), 'TX');
      expect(textIn(tester, 'ZIP'), '78643-1234');
      expect(textIn(tester, 'Location'), '12 miles north of Llano\non SH 16');
      expect(textIn(tester, 'Legal description'), 'Abstract 123');
      expect(fenceSelected(tester), {HighFence.partial});
      expect(textIn(tester, 'High fence note'), 'East side only');
      expect(chipOf(burnetFips), findsOneWidget);
      expect(ownerNames(tester), ['Jane Doe']);
      expect(textIn(tester, 'Street or PO box'), 'PO Box 12');
      expect(textIn(tester, 'City', index: 1), 'Llano');
      expect(textIn(tester, 'State', index: 1), 'TX');
      expect(textIn(tester, 'ZIP', index: 1), '78643-1234');
      expect(textIn(tester, 'Phone'), '325-555-0100');
      expect(saved.addressZip, '78643-1234');
      expect(saved.addressState, 'TX');
    });

    testWidgets('S03-29 AC12: an address with only the prefilled "TX" is '
        'stored as no address, and the form shows "TX" again', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      await openAdd(tester, app);
      await typeIn(tester, 'Name', 'Home Ranch');
      expect(textIn(tester, 'State'), 'TX');
      await saveForm(tester);
      final saved = (await app.properties.getAll()).single;
      expect(saved.addressState, isNull);
      await tapHomeMenu(tester, 'Edit property');
      expect(textIn(tester, 'State'), 'TX');
      // An address outside the US: State cleared, nothing blocks it.
      await typeIn(tester, 'Street address', '10 Downing St');
      await typeIn(tester, 'City', 'London');
      await typeIn(tester, 'State', '');
      await saveForm(tester);
      final abroad = (await app.properties.getById(saved.id))!;
      expect(
        (abroad.addressStreet, abroad.addressCity, abroad.addressState),
        ('10 Downing St', 'London', null),
      );
    });
  });

  testWidgets('S03-29 AC14: "Partial" with an empty note shows AC7\'s advice '
      'under "High fence note", and Save still works', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    await openAdd(tester, app);
    await typeIn(tester, 'Name', 'Home Ranch');
    expect(find.text(_fenceAdvice), findsNothing);
    await tapVisible(tester, fenceSegment('Partial'));
    expect(find.text(_fenceAdvice), findsOneWidget);
    expect(
      find.descendant(
        of: textField('High fence note'),
        matching: find.text(_fenceAdvice),
      ),
      findsOneWidget,
    );
    expect(find.text('Recommendation'), findsOneWidget);
    await typeIn(tester, 'High fence note', 'East side');
    expect(find.text(_fenceAdvice), findsNothing);
    await typeIn(tester, 'High fence note', '');
    expect(find.text(_fenceAdvice), findsOneWidget);
    await saveForm(tester);
    final saved = (await app.properties.getAll()).single;
    expect(saved.highFence, HighFence.partial);
    expect(saved.highFenceNote, isNull);
  });

  testWidgets('S03-29 AC8 (S02-7): the owner repeat rule blocks, as before', (
    tester,
  ) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: const PropertyFields(name: 'Home Ranch'),
      owners: const [OwnerFields(name: 'Jane Doe')],
    );
    await openEdit(tester, app, property);
    await tapVisible(tester, find.text('Add owner'));
    await typeIn(tester, 'Name', 'JANE  DOE', index: 2);
    expect(
      errorUnder(tester, 'Name', index: 2),
      'This owner is already listed',
    );
    await saveForm(tester);
    expect(appBarText('Edit property'), findsOneWidget);
    expect((await stored(app, property.id)).owners, ['Jane Doe']);
  });
}
