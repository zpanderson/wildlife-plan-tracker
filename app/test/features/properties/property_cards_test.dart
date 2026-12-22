// S09-3 (ux-review.md R1, R2): Property details in cards (Land, Appraisal
// district, Owners, Annual report, Documents, Map), each hiding its unset
// rows behind one "Add …" link, and no "Saved imagery" (it is in the map's
// "Layers"). S09-4 (R3): the property form in the same cards, Land open
// and the others folding, open when they hold something, remembered on the
// phone, and all opened when Save finds an error; explanations shortened.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/property_location.dart'
    show unpickedCountyHelper;
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/widgets/section_card.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

/// Whether the property form's fold [form] shows its fields.
bool _open(WidgetTester tester, String form) => tester
    .widget<Visibility>(
      find.ancestor(
        of: find.byKey(
          ValueKey('property-form-$form-fields'),
          skipOffstage: false,
        ),
        matching: find.byType(Visibility, skipOffstage: false),
      ),
    )
    .visible;

void main() {
  test('S09-3 R1: the "Add …" link names one or two unset rows, else counts '
      'them', () {
    expect(addMissingLabel(const []), isNull);
    expect(addMissingLabel(const ['Ecoregion']), 'Add ecoregion');
    expect(
      addMissingLabel(const ['Ecoregion', 'Legal description']),
      'Add ecoregion and legal description',
    );
    expect(addMissingLabel(const ['A', 'B', 'C']), 'Add 3 more details');
  });

  group('S09-3: Property details', () {
    testWidgets('S09-3 R1, R2: six cards in order; unset rows hidden behind '
        'one "Add …" per card, never "Not set"; no "Saved imagery"', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = TestApp();
      final property = await app.addProperty(
        'Home Ranch',
        totalAcres: 640,
        wildlifeAcres: 600,
      );
      await openDetails(tester, app, property);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      final keys = [
        'details-card-land',
        'details-district',
        'details-card-owners',
        'details-annual-report',
        'details-card-documents',
        'details-card-map',
      ];
      for (var i = 1; i < keys.length; i++) {
        expect(
          tester.getTopLeft(find.byKey(ValueKey(keys[i]))).dy,
          greaterThan(tester.getTopLeft(find.byKey(ValueKey(keys[i - 1]))).dy),
          reason: keys[i],
        );
      }
      for (final title in [
        landHeading,
        appraisalDistrictHeading,
        ownersHeading,
        annualReportHeading,
        mapHeading,
      ]) {
        expect(
          find.descendant(
            of: find.byType(SectionCard),
            matching: find.text(title),
          ),
          findsWidgets,
          reason: title,
        );
      }
      expect(find.text(notSetLabel), findsNothing);
      expect(find.text('Saved imagery'), findsNothing);
      expect(find.text('Clear saved imagery'), findsNothing);
      // Land: the acres show; the unset rows are one link.
      expect(find.text('640 acres'), findsOneWidget);
      final landLink = find.byKey(const ValueKey('details-add-$landHeading'));
      expect(landLink, findsOneWidget);
      expect(
        find.descendant(of: landLink, matching: find.textContaining('Add ')),
        findsOneWidget,
      );
      expect(find.text(legalDescriptionLabel), findsNothing);
      expect(
        find.byKey(ValueKey('details-add-$ownersHeading')),
        findsOneWidget,
      );
      expect(find.text(addOwnersLabel), findsOneWidget);
      expect(tester.getSize(landLink).height, greaterThanOrEqualTo(48));

      await tester.tap(landLink);
      await tester.pumpAndSettle();
      expect(find.byType(PropertyFormScreen), findsOneWidget);
    });

    testWidgets('S09-3 R1: a set row shows with its label; the link names '
        'only what is left', (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = TestApp();
      final property = await app.seedProperty(
        const PropertyFields(
          name: 'Home Ranch',
          county: 'Llano',
          totalAcres: 640,
          wildlifeAcres: 600,
          ecoregion: 'Edwards Plateau',
          addressStreet: '1 Ranch Rd',
          addressCity: 'Llano',
          addressState: 'TX',
          addressZip: '78643',
          locationDescription: 'North of town',
        ),
        owners: const ['Pat Roe'],
      );
      await openDetails(tester, app, property);
      expect(find.text(legalDescriptionLabel), findsNothing);
      expect(find.text('North of town'), findsOneWidget);
      expect(find.text('Pat Roe'), findsOneWidget);
      expect(find.text(addOwnersLabel), findsNothing);
      // Legal description and high fence are left.
      expect(find.text('Add legal description and high fence'), findsOneWidget);
    });
  });

  group('S09-4: the property form', () {
    testWidgets('S09-4 R3: Add property: Land, with the name, open; Appraisal '
        'district, Owners and Annual report fold, closed; a fold opened '
        'stays open on this phone', (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = TestApp(moreDetailsOpen: false);
      await openAdd(tester, app);
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('property-form-land')), findsOneWidget);
      expect(field(totalAcresLabel), findsOneWidget);
      for (final form in [
        'propertyDistrict',
        'propertyOwners',
        'propertyReport',
      ]) {
        expect(_open(tester, form), isFalse, reason: form);
        final toggle = find.byKey(ValueKey('property-form-$form-toggle'));
        expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
      }
      expect(find.text(addOwnerLabel), findsNothing);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('property-form-propertyOwners-toggle')),
      );
      expect(_open(tester, 'propertyOwners'), isTrue);
      expect(find.text(addOwnerLabel), findsOneWidget);
      expect(await app.settings.getValue('moreDetails.propertyOwners'), 'true');
    });

    testWidgets('S09-4 R3: Edit property with owners opens with "Owners" '
        'open', (tester) async {
      final app = TestApp(moreDetailsOpen: false);
      final property = await app.addProperty(
        'Home Ranch',
        owners: const ['Pat Roe'],
      );
      await openEdit(tester, app, property);
      expect(_open(tester, 'propertyOwners'), isTrue);
      expect(_open(tester, 'propertyReport'), isFalse);
    });

    testWidgets('S09-4 R3: Save with an error in a closed card opens every '
        'card and saves nothing', (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final app = TestApp(moreDetailsOpen: false);
      final property = await app.addProperty(
        'Home Ranch',
        owners: const ['Pat Roe'],
      );
      await openEdit(tester, app, property);
      final name = find.widgetWithText(TextFormField, 'Pat Roe');
      await tester.enterText(name, 'P' * 101);
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.byKey(const ValueKey('property-form-propertyOwners-toggle')),
      );
      expect(_open(tester, 'propertyOwners'), isFalse);
      await saveForm(tester);
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      for (final form in [
        'propertyDistrict',
        'propertyOwners',
        'propertyReport',
      ]) {
        expect(_open(tester, form), isTrue, reason: form);
      }
      final owners = await app.owners.getForProperty(property.id);
      expect(owners.single.name, 'Pat Roe');
    });

    test('S09-4 R3: the explanations are one short line', () {
      for (final text in [
        unpickedCountyHelper,
        additionalCountiesHelper,
        locationHelper,
        legalDescriptionHelper,
      ]) {
        expect(text.length, lessThanOrEqualTo(60), reason: text);
      }
    });
  });
}
