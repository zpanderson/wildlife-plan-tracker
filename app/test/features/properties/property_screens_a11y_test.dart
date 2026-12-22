// S03-29 AC15: the property form and Property details, with every field
// filled, three owners, two additional counties and four accounts (one in a
// county that isn't the property's, highlighted with advice), meet the
// tap-target and contrast guidelines in both themes, and scroll on a
// 320 × 568 screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _travis = '48453';

Future<(TestApp, Property)> fullProperty() async {
  final app = TestApp();
  final property = await app.propertyService.save(
    fields: PropertyFields(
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
      reportRequired: ReportRequirement.unknown,
      reportDue: MonthDay(4, 30),
      additionalCounties: const [burnetFips, sanSabaFips],
      addressStreet: '1234 County Road 102',
      addressCity: 'Llano',
      addressState: 'TX',
      addressZip: '78643-1234',
      locationDescription:
          '12 miles north of Llano on SH 16, then 3 miles east on CR 102. '
          'Gate code at the 911 address.',
      legalDescription:
          'Abstract 123, Survey 45, Block 6, being 1,250 acres more or less '
          'out of the J. Smith Survey, Llano County, Texas.',
      highFence: HighFence.partial,
      highFenceNote: 'East and north sides only, about 2 miles.',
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
      OwnerFields(
        name: 'John Doe',
        mailingStreet: '500 Main St',
        mailingCity: 'Austin',
        mailingState: 'TX',
        mailingZip: '78701-1234',
        phone: '(512) 555-0199',
      ),
      OwnerFields(name: 'Pat Roe', phone: '+44 20 7946 0958'),
    ],
    accounts: const [
      AccountFields(number: 'R12345', countyFips: llanoFips),
      AccountFields(number: 'R67890', countyFips: llanoFips),
      AccountFields(number: 'B-100', countyFips: burnetFips),
      AccountFields(number: 'T-9', countyFips: _travis),
    ],
  );
  return (app, property);
}

Future<void> meetsGuidelines(WidgetTester tester, String screen) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(
      tester,
      meetsGuideline(androidTapTargetGuideline),
      reason: screen,
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: screen,
    );
  } finally {
    handle.dispose();
  }
}

/// Scrolls the screen's scroll view to its end, and checks nothing
/// overflowed on the way.
Future<void> scrollsToEnd(WidgetTester tester, Finder last) async {
  await tester.scrollUntilVisible(
    last,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  final rect = tester.getRect(last);
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.bottom, lessThanOrEqualTo(568));
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('S03-29 AC15: the property form, filled, meets the tap-target '
        'and contrast guidelines (${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useScreenSize(tester, height: 4200);
      final (app, property) = await fullProperty();
      await openEdit(tester, app, property);
      // The account in Travis County is highlighted with its advice.
      expect(
        find.byKey(const ValueKey('account-row-highlight')),
        findsOneWidget,
      );
      expect(
        find.textContaining("County 48453 isn't one of this property's"),
        findsNothing,
      );
      expect(
        find.textContaining("Travis County isn't one of this property's"),
        findsOneWidget,
      );
      // The three owners' cards (2026-12-22, S09-4: in the Owners section,
      // which draws no card of its own).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('property-form-propertyOwners')),
          matching: find.byType(Card),
        ),
        findsNWidgets(3),
      );
      expect(
        find.text(
          "TPWD's wildlife management plan form asks you to describe a "
          'partial high fence.',
        ),
        findsNothing,
      );
      await meetsGuidelines(tester, 'form');
      // With the high fence advice too.
      await typeIn(tester, 'High fence note', '');
      await meetsGuidelines(tester, 'form with the fence advice');
    });

    testWidgets('S03-29 AC15: Property details, filled, meets the tap-target '
        'and contrast guidelines (${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useScreenSize(tester, height: 2600);
      final (app, property) = await fullProperty();
      await openDetails(tester, app, property);
      expect(find.text('T-9 · Travis County'), findsOneWidget);
      expect(find.textContaining('Visit '), findsOneWidget);
      await meetsGuidelines(tester, 'details');
    });
  }

  testWidgets('S03-29 AC15: the form and Property details scroll on a '
      '320 × 568 screen', (tester) async {
    useScreenSize(tester, width: 320, height: 568);
    final (app, property) = await fullProperty();
    await openDetails(tester, app, property);
    expect(tester.takeException(), isNull);
    await scrollsToEnd(tester, find.text('Pat Roe'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Edit'));
    expect(tester.takeException(), isNull);
    await scrollsToEnd(tester, find.text('Add owner'));
  });
}
