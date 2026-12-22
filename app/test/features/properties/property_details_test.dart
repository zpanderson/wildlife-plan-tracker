// S03-1 AC4 to AC6 and S03-29 AC13, AC14 and AC27: the Property details
// screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';
import 'package:wildlife_plan_tracker/core/widgets/open_link.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _unknown = 'Unknown, check with your appraisal district';

/// Llano, picked from the directory, with its district.
const llanoFields = PropertyFields(
  name: 'Home Ranch',
  county: 'Llano County',
  countyFips: llanoFips,
  appraisalDistrict: 'Llano Appraisal District',
  appraisalDistrictWebsite: 'http://www.llanocad.net',
  appraisalDistrictPhone: '(325) 247-3065',
  appraisalDistrictAddress: '103 E. Sandstone St., Llano, TX 78643-2039',
  totalAcres: 1250,
  wildlifeAcres: 800,
  ecoregion: 'Edwards Plateau',
);

/// The detail row labeled [label]: its label and value texts, in order.
List<String?> detail(WidgetTester tester, String label) {
  final column = find
      .ancestor(of: find.text(label), matching: find.byType(Column))
      .first;
  return [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: column, matching: find.byType(Text)),
    ))
      text.data,
  ];
}

Finder _inside(String key, Finder finder) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: finder);

void main() {
  group('S03-1 AC4: Property details', () {
    testWidgets('S03-1 AC4: "Property details" in Home\'s menu opens '
        '/properties/<id>, titled with the name, with the property fields, '
        'the appraisal district and the annual report', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        llanoFields.copyWith(
          reportRequired: ReportRequirement.required,
          reportDue: MonthDay(4, 30),
        ),
      );
      await openDetails(tester, app, property);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      expect(appBarText('Home Ranch'), findsOneWidget);
      final state = GoRouterState.of(
        tester.element(find.byType(PropertyDetailsScreen)),
      );
      expect(state.uri.path, '/properties/${property.id}');

      expect(detail(tester, 'County'), ['County', 'Llano County']);
      expect(detail(tester, 'Total acres'), ['Total acres', '1,250 acres']);
      expect(detail(tester, 'Wildlife acres'), ['Wildlife acres', '800 acres']);
      expect(detail(tester, 'Ecoregion'), ['Ecoregion', 'Edwards Plateau']);

      expect(
        _inside('details-district', find.text('Appraisal district')),
        findsOneWidget,
      );
      for (final (label, value) in [
        ('Name', 'Llano Appraisal District'),
        ('Website', 'http://www.llanocad.net'),
        ('Phone', '(325) 247-3065'),
        ('Address', '103 E. Sandstone St., Llano, TX 78643-2039'),
      ]) {
        expect(
          _inside('details-district', find.text(value)),
          findsOneWidget,
          reason: label,
        );
      }
      // S02-6 AC2's line, since the county was picked from the directory.
      expect(
        _inside(
          'details-district',
          find.textContaining("From the Texas Comptroller's directory"),
        ),
        findsOneWidget,
      );

      expect(
        _inside('details-annual-report', find.text('Annual report')),
        findsOneWidget,
      );
      expect(detail(tester, 'Report required'), ['Report required', 'Yes']);
      expect(detail(tester, 'Due date'), ['Due date', 'Apr 30 each year']);
    });

    // 2026-12-21 (S09-3, R1): unset rows are hidden behind one "Add …"
    // link per card, where they read "Not set" or the report's "Unknown".
    testWidgets('S03-1 AC4: an empty district shows no rows and no '
        'provenance line, only its "Add …" link; unknown report values are '
        'hidden the same way, and No hides the due date', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Bare Ranch'),
      );
      await openDetails(tester, app, property);
      expect(_inside('details-district', find.text('Not set')), findsNothing);
      expect(
        _inside('details-district', find.text('Add 4 more details')),
        findsOneWidget,
      );
      expect(
        _inside(
          'details-district',
          find.textContaining("From the Texas Comptroller's directory"),
        ),
        findsNothing,
      );
      expect(find.text('Report required'), findsNothing);
      expect(find.text('Due date'), findsNothing);
      expect(find.text(_unknown), findsNothing);
      expect(
        _inside(
          'details-annual-report',
          find.text('Add report required and due date'),
        ),
        findsOneWidget,
      );
      expect(find.text('County'), findsNothing);

      await app.properties.update(
        property.id,
        PropertyFields.of(property)
            .copyWith(reportRequired: ReportRequirement.notRequired),
      );
      await tester.pumpAndSettle();
      expect(detail(tester, 'Report required'), ['Report required', 'No']);
      expect(find.text('Due date'), findsNothing);
    });

    testWidgets('S03-1 AC4: Sprint 1\'s district text shows, with no '
        'provenance line', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(
          name: 'Old Ranch',
          county: 'Llano',
          appraisalDistrict: 'Llano CAD',
        ),
      );
      await openDetails(tester, app, property);
      expect(
        _inside('details-district', find.text('Llano CAD')),
        findsOneWidget,
      );
      expect(
        _inside(
          'details-district',
          find.textContaining("From the Texas Comptroller's directory"),
        ),
        findsNothing,
      );
    });
  });

  group('S03-1 AC5: "Visit <website>"', () {
    testWidgets('S03-1 AC5: with "Report required" or "Due date" unknown and '
        'a website, the link opens through openLink; known values or no '
        'website show none', (tester) async {
      useScreenSize(tester);
      final opener = FakeLinkOpener();
      final app = TestApp(linkOpener: opener);
      final property = await app.properties.create(llanoFields);
      await openDetails(tester, app, property);
      final link = find.widgetWithText(
        TextButton,
        'Visit http://www.llanocad.net',
      );
      expect(link, findsOneWidget);
      await tapVisible(tester, link);
      expect(opener.opened, [Uri.parse('http://www.llanocad.net')]);

      // Required, due date unknown: still shown.
      await app.properties.update(
        property.id,
        llanoFields.copyWith(reportRequired: ReportRequirement.required),
      );
      await tester.pumpAndSettle();
      expect(link, findsOneWidget);

      // Both known: no link.
      await app.properties.update(
        property.id,
        llanoFields.copyWith(
          reportRequired: ReportRequirement.required,
          reportDue: MonthDay(4, 30),
        ),
      );
      await tester.pumpAndSettle();
      expect(link, findsNothing);

      // No website: no link (CAD-2).
      await app.properties.update(
        property.id,
        llanoFields.copyWith(appraisalDistrictWebsite: null),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Visit '), findsNothing);
    });

    testWidgets('S03-1 AC5: offline, the link shows openLink\'s message', (
      tester,
    ) async {
      useScreenSize(tester);
      final opener = FakeLinkOpener()..result = LinkOpenResult.offline;
      final app = TestApp(linkOpener: opener);
      final property = await app.properties.create(llanoFields);
      await openDetails(tester, app, property);
      await tapVisible(
        tester,
        find.widgetWithText(TextButton, 'Visit http://www.llanocad.net'),
      );
      expect(find.text(LinkMessages.offline), findsOneWidget);
      expect(find.text(LinkMessages.copyLink), findsOneWidget);
    });
  });

  testWidgets('S03-1 AC6: "Edit" opens the property form; after Save the '
      'details show the new values', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.properties.create(llanoFields);
    await openDetails(tester, app, property);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    expect(appBarText('Edit property'), findsOneWidget);
    await typeIn(tester, 'Total acres', '1,300');
    await typeIn(tester, 'Name', 'Hill Ranch');
    await saveForm(tester);
    expect(find.byType(PropertyDetailsScreen), findsOneWidget);
    expect(appBarText('Hill Ranch'), findsOneWidget);
    expect(detail(tester, 'Total acres'), ['Total acres', '1,300 acres']);
  });

  group('S03-29 AC13: the new fields and the owners on Property details', () {
    testWidgets('S03-29 AC13: every field filled', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.propertyService.save(
        fields: llanoFields.copyWith(
          additionalCounties: [burnetFips, sanSabaFips],
          addressStreet: '1234 County Road 102',
          addressCity: 'Llano',
          addressState: 'TX',
          addressZip: '78643',
          locationDescription: '12 miles north of Llano on SH 16',
          legalDescription: 'Abstract 123, Survey 45, Block 6',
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
            phone: '(325) 555-0100',
          ),
          OwnerFields(name: 'John Doe'),
        ],
      );
      await openDetails(tester, app, property);
      expect(detail(tester, 'Additional counties'), [
        'Additional counties',
        'Burnet County, San Saba County',
      ]);
      expect(detail(tester, 'Physical address'), [
        'Physical address',
        '1234 County Road 102, Llano, TX 78643',
      ]);
      expect(detail(tester, 'Location'), [
        'Location',
        '12 miles north of Llano on SH 16',
      ]);
      expect(detail(tester, 'Legal description'), [
        'Legal description',
        'Abstract 123, Survey 45, Block 6',
      ]);
      expect(detail(tester, 'High fence'), [
        'High fence',
        'Partial',
        'East side only',
      ]);
      expect(find.byKey(const ValueKey('high-fence-advice')), findsNothing);

      final owners = [
        for (final owner in await app.owners.getForProperty(property.id))
          [
            for (final text in tester.widgetList<Text>(
              find.descendant(
                of: find.byKey(ValueKey('owner-${owner.id}')),
                matching: find.byType(Text),
              ),
            ))
              text.data,
          ],
      ];
      // 2026-12-22 (S09-3, D09-1): John Doe's unset address and phone are
      // named in the card's "Add …" link, where they read "No mailing
      // address" and "No phone".
      expect(owners, [
        ['Jane Doe', 'PO Box 12, Llano, TX 78643', '(325) 555-0100'],
        ['John Doe'],
      ]);
      expect(
        _inside(
          'details-card-owners',
          find.text('Add mailing address and phone'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Jane Doe')).dy,
        lessThan(tester.getTopLeft(find.text('John Doe')).dy),
      );
    });

    // 2026-12-21 (S09-3, R1): nothing filled shows no rows: each card has
    // one "Add …" link instead of "None", "Not set" and "No owners listed".
    testWidgets('S03-29 AC13: nothing filled shows no empty rows, only each '
        'card\'s "Add …" link', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(name: 'Bare Ranch'),
      );
      await openDetails(tester, app, property);
      for (final label in [
        'Additional counties',
        'Physical address',
        'Location',
        'Legal description',
        'High fence',
        'Appraisal account numbers',
      ]) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(find.text('Not set'), findsNothing);
      expect(find.text('None'), findsNothing);
      expect(
        find.text('No owners listed. Add them in Edit property.'),
        findsNothing,
      );
      expect(find.text('Add owners'), findsOneWidget);
      expect(find.text('Add 8 more details'), findsOneWidget);
    });

    testWidgets('S03-29 AC13 (D16): a code the directory doesn\'t have shows '
        'as "County 48999", and the County\'s own code is left out', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.seedProperty(
        llanoFields.copyWith(
          additionalCounties: [llanoFips, '48999', burnetFips],
        ),
      );
      await openDetails(tester, app, property);
      expect(detail(tester, 'Additional counties'), [
        'Additional counties',
        'County 48999, Burnet County',
      ]);
    });
  });

  testWidgets('S03-29 AC14: "Partial" with an empty note shows AC7\'s advice '
      'under "High fence" on Property details', (tester) async {
    useScreenSize(tester);
    final app = TestApp();
    final property = await app.properties.create(
      const PropertyFields(name: 'Home Ranch', highFence: HighFence.partial),
    );
    await openDetails(tester, app, property);
    expect(detail(tester, 'High fence').take(2), ['High fence', 'Partial']);
    expect(
      find.text(
        "TPWD's wildlife management plan form asks you to describe a partial "
        'high fence.',
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('high-fence-advice'))).dy,
      greaterThan(tester.getTopLeft(find.text('Partial')).dy),
    );
  });

  group('S03-29 AC27: appraisal accounts on Property details', () {
    testWidgets('S03-29 AC27: each account in order with its county, or '
        '"None"; an account in a county that isn\'t the property\'s, or with '
        'none while the property has counties, is highlighted with advice', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.propertyService.save(
        fields: llanoFields.copyWith(additionalCounties: [sanSabaFips]),
        accounts: const [
          AccountFields(number: 'R12345', countyFips: llanoFips),
          AccountFields(number: 'R2', countyFips: burnetFips),
          AccountFields(number: 'R3'),
          AccountFields(number: 'R4', countyFips: sanSabaFips),
        ],
      );
      await openDetails(tester, app, property);
      final rows = await app.accounts.getForProperty(property.id);
      expect(find.text('R12345 · Llano County'), findsOneWidget);
      expect(find.text('R2 · Burnet County'), findsOneWidget);
      expect(find.text('R3'), findsOneWidget);
      expect(find.text('R4 · San Saba County'), findsOneWidget);
      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('R12345 · Llano County'), lessThan(top('R2 · Burnet County')));
      expect(top('R2 · Burnet County'), lessThan(top('R3')));

      expect(
        find.byKey(ValueKey('account-highlight-${rows[0].id}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey('account-highlight-${rows[3].id}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey('account-highlight-${rows[1].id}')),
        findsOneWidget,
      );
      expect(
        find.text(
          "Burnet County isn't one of this property's counties. Each account "
          "should name one of them, for its appraisal district's forms. Edit "
          'the property to choose another county, remove the account, or add '
          'Burnet County back.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('account-highlight-${rows[2].id}')),
        findsOneWidget,
      );
      expect(
        find.text(
          'This account has no county. Each account should name one of this '
          "property's counties, for its appraisal district's forms. Edit the "
          'property to choose one.',
        ),
        findsOneWidget,
      );
      expect(find.text('Recommendation'), findsNWidgets(2));
    });

    testWidgets('S03-29 AC27: after the edit wizard\'s Property step changes '
        'County from Llano to Burnet, R1 · Llano County gets the Llano '
        'advice', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.propertyService.save(
        fields: llanoFields,
        accounts: const [AccountFields(number: 'R1', countyFips: llanoFips)],
      );
      final draft = await app.importService.openDraft(property.id);
      await app.importService.savePropertyStep(
        draft!.id,
        const PropertyStepValues(
          county: 'Burnet County',
          countyFips: burnetFips,
          startYear: 2026,
        ),
      );
      await openDetails(tester, app, property);
      expect(find.text('R1 · Llano County'), findsOneWidget);
      expect(
        find.textContaining(
          "Llano County isn't one of this property's counties.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('S03-29 AC27: after the wizard picks County Llano for a '
        'Sprint 1 county, an account with no county shows "R1" with the '
        'no-county advice; Edit property presets it to Llano, and Save '
        'stores it there', (tester) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.seedProperty(
        const PropertyFields(name: 'Old Ranch', county: 'Llano'),
        accountNumbers: const ['R1'],
      );
      final draft = await app.importService.openDraft(property.id);
      await app.importService.savePropertyStep(
        draft!.id,
        const PropertyStepValues(
          county: 'Llano County',
          countyFips: llanoFips,
          startYear: 2026,
        ),
      );
      await openDetails(tester, app, property);
      expect(find.text('R1'), findsOneWidget);
      expect(
        find.textContaining(
          'This account has no county. Each account should name one of this '
          "property's counties",
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
      // One county: no dropdown, the row takes Llano.
      expect(accountCountyDropdowns(), findsNothing);
      await saveForm(tester);
      expect(find.text('R1 · Llano County'), findsOneWidget);
      expect(find.textContaining('This account has no county'), findsNothing);
      final [account] = await app.accounts.getForProperty(property.id);
      expect(account.countyFips, llanoFips);
    });
  });
}
