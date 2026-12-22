// QA tests for S02-6: the county, appraisal district and ecoregion pickers,
// on the property form and on the wizard's property step. The county
// directory is the bundled file (read from disk); the ecoregion data is the
// fixture in test/support/fixture_ecoregions.dart (not the real values),
// except where a test makes the ecoregion data fail to load. (Those tests
// used the real provider while ecoregions.json didn't exist; S02-2 now ships
// it, so the missing file is simulated.)
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/month_day.dart';
import 'package:wildlife_plan_tracker/core/domain/report_requirement.dart';

import '../../support/fixture_ecoregions.dart';
import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

// 2026-12-21 (S09-4, R3): shortened.
const _unpickedHelper = 'Pick it from the list to fill in the district.';
const _notInDirectory =
    'Not in the directory. Check with your appraisal district.';
const _sourceLine =
    "From the Texas Comptroller's directory, retrieved Nov 29, 2026. The "
    "directory doesn't list the district's own name, so it is named after the "
    'county.';
const _ecoregionFailed = "The ecoregion list couldn't be loaded.";
const _countyFailed = "The county list couldn't be loaded.";

void _tallScreen(WidgetTester tester, {double width = 1080}) {
  tester.view.physicalSize = Size(width, 2600);
  tester.view.devicePixelRatio = width < 1080 ? 1 : 2;
  addTearDown(tester.view.reset);
}

Finder _district() => find.byKey(const ValueKey('district-section'));
Finder _inDistrict(String text) =>
    find.descendant(of: _district(), matching: find.text(text));
Finder _chip(String label) => find.widgetWithText(ActionChip, label);

Future<void> _save(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> _next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

/// The app's overrides with the ecoregion data failing to load, as it did
/// while `assets/catalog/ecoregions.json` didn't exist.
List<Override> _realEcoregions(TestApp app) => [
  for (final o in app.overrides)
    if (o.origin != ecoregionDataProvider) o,
  ecoregionDataProvider.overrideWith(
    (ref) => Future<EcoregionData>.error(
      Exception('Unable to load asset: "$ecoregionDataAssetPath".'),
    ),
  ),
];

Future<void> _pumpReal(WidgetTester tester, TestApp app) async {
  // rootBundle caches the load's future, which belongs to the test that
  // started it; a later test would wait on it forever in its own fake-async
  // zone. Each test starts its own load.
  rootBundle.evict(ecoregionDataAssetPath);
  addTearDown(() => rootBundle.evict(ecoregionDataAssetPath));
  await tester.pumpWidget(
    ProviderScope(
      overrides: _realEcoregions(app),
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The edit form for a property with [fields].
Future<(TestApp, Property)> _editForm(
  WidgetTester tester,
  PropertyFields fields, {
  TestApp? app,
  bool realEcoregions = false,
}) async {
  _tallScreen(tester);
  final testApp = app ?? TestApp();
  final property = await testApp.properties.create(fields);
  await testApp.setLastProperty(property.id);
  if (realEcoregions) {
    await _pumpReal(tester, testApp);
  } else {
    await testApp.pump(tester);
  }
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  expect(appBarText('Edit property'), findsOneWidget);
  return (testApp, property);
}

/// The wizard's step 2 for a property with [fields].
Future<(TestApp, Property)> _propertyStep(
  WidgetTester tester,
  PropertyFields fields, {
  TestApp? app,
  bool realEcoregions = false,
  double width = 1080,
}) async {
  _tallScreen(tester, width: width);
  final testApp = app ?? TestApp();
  final property = await testApp.properties.create(fields);
  await testApp.setLastProperty(property.id);
  final draft = await testApp.plans.getOrCreateDraft(property.id);
  await testApp.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(importStep: Value(2), startYear: Value(2026)),
  );
  if (realEcoregions) {
    await _pumpReal(tester, testApp);
  } else {
    await testApp.pump(tester);
  }
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  return (testApp, property);
}

Future<void> _checkGuidelines(WidgetTester tester, String screen) async {
  for (final guideline in [androidTapTargetGuideline, textContrastGuideline]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(guideline), reason: screen);
    } finally {
      handle.dispose();
    }
  }
}

void main() {
  final directory = diskCountyDirectory();

  group('County and appraisal district', () {
    testWidgets(
      'QA S02-6 AC1: on the property step, "Choose county" lists all 254 in search("") order, and "lla" leaves Llano County',
      (tester) async {
        await _propertyStep(tester, const PropertyFields(name: 'Home Ranch'));
        expect(countyFieldText(tester), 'Choose county');
        await tapVisible(tester, countyField());
        expect(appBarText('Choose county'), findsOneWidget);

        final listFinder = find.byType(ListView);
        final list = tester.widget<ListView>(listFinder);
        final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
        final context = tester.element(listFinder);
        final expected = directory.search('');
        expect(delegate.childCount, 254);
        for (var i = 0; i < 254; i++) {
          final tile = delegate.builder(context, i)! as ListTile;
          expect(
            tile.key,
            ValueKey('county-${expected[i].fips}'),
            reason: '$i',
          );
          expect((tile.title! as Text).data, expected[i].displayName);
        }
        // Spot checks of the order (S02-1 AC6).
        final names = [for (final c in expected) c.displayName];
        expect(
          names.indexOf('El Paso County'),
          lessThan(names.indexOf('Ellis County')),
        );
        expect(
          names.indexOf('La Salle County'),
          lessThan(names.indexOf('Lamar County')),
        );
        expect(
          names.indexOf('Maverick County'),
          lessThan(names.indexOf('McCulloch County')),
        );

        await tester.enterText(
          find.widgetWithText(TextField, 'Search counties'),
          'lla',
        );
        await tester.pumpAndSettle();
        expect(find.byType(ListTile), findsOneWidget);
        await tester.tap(find.text('Llano County'));
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect(countyFieldText(tester), 'Llano County');
      },
    );

    testWidgets(
      'QA S02-6 AC1: the search ignores case, padding and " county"; no match says so; Back picks nothing',
      (tester) async {
        _tallScreen(tester);
        final app = TestApp();
        await app.pump(tester);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Add property'),
        );
        await tapVisible(tester, countyField());
        final search = find.widgetWithText(TextField, 'Search counties');

        for (final (text, expected) in [
          ('  LLANO county ', ['Llano County']),
          (
            'san',
            [
              'San Augustine County',
              'San Jacinto County',
              'San Patricio County',
              'San Saba County',
            ],
          ),
          ('hogg', ['Jim Hogg County']),
        ]) {
          await tester.enterText(search, text);
          await tester.pumpAndSettle();
          expect(
            [
              for (final t in tester.widgetList<ListTile>(
                find.byType(ListTile),
              ))
                (t.title! as Text).data,
            ],
            expected,
            reason: text,
          );
        }
        await tester.enterText(search, 'Llano Co.');
        await tester.pumpAndSettle();
        expect(find.byType(ListTile), findsNothing);
        expect(find.text('No county matches that name.'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(appBarText('Add property'), findsOneWidget);
        expect(countyFieldText(tester), 'Choose county');
        expect(_district(), findsNothing);
      },
    );

    testWidgets(
      'QA S02-6 AC2: on the property step, the picked county\'s district shows read-only with the source line',
      (tester) async {
        await _propertyStep(tester, const PropertyFields(name: 'Home Ranch'));
        await pickCounty(tester, 'llano', 'Llano County');
        final llano = directory.byFips('48299')!.appraisalDistrict;
        for (final text in [
          'Appraisal district',
          'Name',
          'Llano Appraisal District',
          'Website',
          llano.website!,
          'Phone',
          llano.phone!,
          'Address',
          llano.address!,
          _sourceLine,
        ]) {
          expect(_inDistrict(text), findsOneWidget, reason: text);
        }
        expect(field('Appraisal district'), findsNothing);
        expect(
          find.descendant(of: _district(), matching: find.byType(EditableText)),
          findsNothing,
        );
        expect(
          find.textContaining(RegExp('official', caseSensitive: false)),
          findsNothing,
        );
      },
    );

    testWidgets(
      'QA S02-6 AC2: Randall shows its own built name for the office it shares with Potter, and re-picking changes nothing',
      (tester) async {
        _tallScreen(tester);
        final app = TestApp();
        await app.pump(tester);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Add property'),
        );
        await pickCounty(tester, 'potter', 'Potter County');
        expect(_inDistrict('Potter Appraisal District'), findsOneWidget);
        await pickCounty(tester, 'randall', 'Randall County');
        expect(_inDistrict('Randall Appraisal District'), findsOneWidget);
        expect(_inDistrict('Potter Appraisal District'), findsNothing);
        expect(
          _inDistrict('P.O. Box 7190, Amarillo, TX 79114-7190'),
          findsOneWidget,
        );

        // Re-picking Randall after choosing an ecoregion keeps everything.
        await chooseEcoregion(tester, 'South Texas Plains');
        await pickCounty(tester, 'randall', 'Randall County');
        expect(_inDistrict('Randall Appraisal District'), findsOneWidget);
        expect(ecoregionValue(tester), 'south_texas_plains');
      },
    );

    testWidgets(
      'QA S02-6 AC2 AC4: on the property step, Motley\'s missing website says so, and Next stores null for it',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(name: 'Home Ranch'),
        );
        await pickCounty(tester, 'motley', 'Motley County');
        expect(_inDistrict(_notInDirectory), findsOneWidget);
        await _next(tester);

        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final saved = (await app.properties.getById(property.id))!;
        final motley = directory.byFips('48345')!.appraisalDistrict;
        expect(saved.county, 'Motley County');
        expect(saved.countyFips, '48345');
        expect(saved.appraisalDistrict, 'Motley Appraisal District');
        expect(saved.appraisalDistrictWebsite, isNull);
        expect(saved.appraisalDistrictPhone, motley.phone);
        expect(saved.appraisalDistrictAddress, motley.address);
      },
    );

    testWidgets(
      'QA S02-6 AC3: on the property step, "Clear county" clears the county and district and keeps the ecoregion; Next stores that',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'Travis County',
            countyFips: '48453',
            appraisalDistrict: 'Travis Appraisal District',
            appraisalDistrictWebsite: 'http://www.traviscad.org/',
            appraisalDistrictPhone: '(512) 834-9317',
            appraisalDistrictAddress: 'P.O. Box 149012, Austin, TX 78714-9012',
            ecoregion: 'Blackland Prairies',
            ecoregionKey: 'blackland_prairies',
          ),
        );
        // S02-6 AC7 changed on 2026-11-29: no chips for the county (Q81).
        expect(find.byType(ActionChip), findsNothing);
        await tapVisible(tester, find.byTooltip('Clear county'));
        expect(countyFieldText(tester), 'Choose county');
        expect(_district(), findsNothing);
        expect(_chip('Blackland Prairies'), findsNothing);
        expect(ecoregionValue(tester), 'blackland_prairies');
        expect(find.byTooltip('Clear county'), findsNothing);
        await _next(tester);

        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, isNull);
        expect(saved.countyFips, isNull);
        expect(saved.appraisalDistrict, isNull);
        expect(saved.appraisalDistrictWebsite, isNull);
        expect(saved.appraisalDistrictPhone, isNull);
        expect(saved.appraisalDistrictAddress, isNull);
        expect(saved.ecoregion, 'Blackland Prairies');
        expect(saved.ecoregionKey, 'blackland_prairies');
      },
    );

    testWidgets(
      'QA S02-6 AC5: on the property step, Sprint 1 text shows with the helper and opens the picker; Next without picking keeps both texts',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'llano',
            appraisalDistrict: 'Llano CAD',
          ),
        );
        expect(countyFieldText(tester), 'llano');
        expect(find.text(_unpickedHelper), findsNWidgets(2));
        expect(_inDistrict('Llano CAD'), findsOneWidget);

        await tapVisible(tester, countyField());
        final search = tester.widget<TextField>(
          find.widgetWithText(TextField, 'Search counties'),
        );
        expect(search.controller!.text, 'llano');
        expect(find.byType(ListTile), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(countyFieldText(tester), 'llano');

        await _next(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'llano');
        expect(saved.countyFips, isNull);
        expect(saved.appraisalDistrict, 'Llano CAD');
      },
    );

    testWidgets(
      'QA S02-6 AC5: a Sprint 1 district with no county shows with the helper, and picking a county replaces it',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            appraisalDistrict: 'Llano CAD',
          ),
        );
        expect(countyFieldText(tester), 'Choose county');
        expect(_inDistrict('Llano CAD'), findsOneWidget);
        expect(_inDistrict(_unpickedHelper), findsOneWidget);
        await pickCounty(tester, 'mason', 'Mason County');
        expect(_inDistrict('Llano CAD'), findsNothing);
        expect(_inDistrict('Mason Appraisal District'), findsOneWidget);
        await _save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.appraisalDistrict, 'Mason Appraisal District');
        expect(saved.countyFips, '48319');
      },
    );
  });

  group('Ecoregion', () {
    testWidgets(
      // Changed on 2026-11-29 (S02-6 AC7, Q81): the county suggests nothing,
      // even though the fixture lists Llano's and Travis's ecoregions.
      'QA S02-6 AC7: on the property step, picking Llano, then Travis, then Loving keeps the ecoregion, with no helper or chips',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(name: 'Home Ranch'),
        );
        await pickCounty(tester, 'llano', 'Llano County');
        expect(ecoregionValue(tester), '');
        expect(find.textContaining('Suggested for'), findsNothing);
        expect(find.byType(ActionChip), findsNothing);
        await chooseEcoregion(tester, 'Edwards Plateau');

        await pickCounty(tester, 'travis', 'Travis County');
        expect(ecoregionValue(tester), 'edwards_plateau');
        expect(find.textContaining('Suggested for'), findsNothing);
        expect(
          find.textContaining('spans more than one ecoregion'),
          findsNothing,
        );
        expect(find.byType(ActionChip), findsNothing);

        await pickCounty(tester, 'loving', 'Loving County');
        expect(ecoregionValue(tester), 'edwards_plateau');
        expect(find.byType(ActionChip), findsNothing);
        expect(find.textContaining('Suggested for'), findsNothing);
        expect(find.textContaining('Not one of'), findsNothing);

        await _next(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'Loving County');
        expect(saved.ecoregion, 'Edwards Plateau');
        expect(saved.ecoregionKey, 'edwards_plateau');
      },
    );

    testWidgets(
      // Changed on 2026-11-29 (S02-6 AC7, Q81).
      'QA S02-6 AC7: from Travis with Blackland Prairies chosen, picking Llano keeps Blackland Prairies',
      (tester) async {
        _tallScreen(tester);
        final app = TestApp();
        await app.pump(tester);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Add property'),
        );
        await pickCounty(tester, 'travis', 'Travis County');
        expect(ecoregionValue(tester), '');
        expect(_chip('Blackland Prairies'), findsNothing);
        await chooseEcoregion(tester, 'Blackland Prairies');
        expect(ecoregionValue(tester), 'blackland_prairies');
        await pickCounty(tester, 'llano', 'Llano County');
        expect(ecoregionValue(tester), 'blackland_prairies');
        expect(find.textContaining('Suggested for'), findsNothing);
      },
    );

    testWidgets(
      // Changed on 2026-11-29 (S02-6 AC8): no helper compares the ecoregion
      // with the county.
      'QA S02-6 AC8: Llano County with Blackland Prairies chosen shows no helper comparing them, and saves it',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'Llano County',
            countyFips: '48299',
            appraisalDistrict: 'Llano Appraisal District',
            ecoregion: 'Edwards Plateau',
            ecoregionKey: 'edwards_plateau',
          ),
        );
        expect(find.textContaining('Suggested for'), findsNothing);
        await chooseEcoregion(tester, 'Blackland Prairies');
        expect(find.textContaining('Not one of'), findsNothing);
        expect(find.textContaining('Suggested for'), findsNothing);
        await _save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Blackland Prairies');
        expect(saved.ecoregionKey, 'blackland_prairies');
      },
    );

    testWidgets(
      'QA S02-6 AC6: choosing "Not set" clears the name and the key',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Edwards Plateau',
            ecoregionKey: 'edwards_plateau',
          ),
        );
        await chooseEcoregion(tester, 'Not set');
        expect(ecoregionValue(tester), '');
        await _save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, isNull);
        expect(saved.ecoregionKey, isNull);
      },
    );

    for (final text in [
      'EDWARDS PLATEAU',
      '  Edwards Plateau',
      'edwards plateau\t',
    ]) {
      testWidgets(
        'QA S02-6 AC9: Sprint 1 text "${text.replaceAll('\t', r'\t')}" selects Edwards Plateau on the property step',
        (tester) async {
          final (app, property) = await _propertyStep(
            tester,
            PropertyFields(name: 'Home Ranch', ecoregion: text),
          );
          expect(ecoregionValue(tester), 'edwards_plateau');
          expect(find.textContaining('Saved as'), findsNothing);
          await _next(tester);
          final saved = (await app.properties.getById(property.id))!;
          expect(saved.ecoregion, 'Edwards Plateau');
          expect(saved.ecoregionKey, 'edwards_plateau');
        },
      );
    }

    testWidgets(
      'QA S02-6 AC9: on the property step, "Hill Country" selects nothing, shows the helper, and Next keeps the text with no key',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(name: 'Home Ranch', ecoregion: 'Hill Country'),
        );
        expect(ecoregionValue(tester), '');
        expect(
          find.text(
            'Saved as "Hill Country". Choose an ecoregion from the list.',
          ),
          findsOneWidget,
        );
        await _next(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Hill Country');
        expect(saved.ecoregionKey, isNull);
      },
    );

    // Today DropdownButton asserts: "There should be exactly one item with
    // [DropdownButton]'s value: llano_uplift." (a red error box in a debug
    // build). The data file can change without an app release.
    testWidgets(
      'QA S02-6 D02-5: a saved key the data doesn\'t have (a later data file renamed it) still shows the form',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Llano Uplift',
            ecoregionKey: 'llano_uplift',
          ),
        );
        expect(tester.takeException(), isNull);
        expect(appBarText('Edit property'), findsOneWidget);
        await tester.enterText(field('Name'), 'Hill Ranch');
        await _save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.name, 'Hill Ranch');
        expect(saved.ecoregion, 'Llano Uplift');
      },
    );

    testWidgets(
      // Changed on 2026-11-29 (S02-6 AC7, Q81): picking a county no longer
      // sets the ecoregion, so the Sprint 1 text and its helper stay.
      'QA S02-6 AC9: picking a county keeps unmatched Sprint 1 text and its helper',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(name: 'Home Ranch', ecoregion: 'Hill Country'),
        );
        await pickCounty(tester, 'llano', 'Llano County');
        expect(ecoregionValue(tester), '');
        expect(
          find.text(
            'Saved as "Hill Country". Choose an ecoregion from the list.',
          ),
          findsOneWidget,
        );
        await _save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Hill Country');
        expect(saved.ecoregionKey, isNull);
      },
    );
  });

  group('Both', () {
    testWidgets(
      'QA S02-6 AC10: on the property step, a failed county list says so and Next still saves the other fields and the saved county',
      (tester) async {
        final app = TestApp(
          countyDirectory: () =>
              Future<CountyDirectory>.error(const FormatException('broken')),
        );
        final (_, property) = await _propertyStep(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'Llano County',
            countyFips: '48299',
            appraisalDistrict: 'Llano Appraisal District',
          ),
          app: app,
        );
        expect(find.text(_countyFailed), findsOneWidget);
        // The field can't open the picker while the list is missing.
        await tester.tap(countyField());
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect(appBarText('Choose county'), findsNothing);

        await tester.enterText(field('Total acres'), '640');
        await _next(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.totalAcres, 640);
        expect(saved.county, 'Llano County');
        expect(saved.countyFips, '48299');
        expect(saved.appraisalDistrict, 'Llano Appraisal District');
      },
    );

    testWidgets(
      'QA S02-6 AC10: on the property step, a failed ecoregion list says so and Next keeps the saved ecoregion',
      (tester) async {
        final app = TestApp(
          ecoregionData: () =>
              Future<EcoregionData>.error(const FormatException('broken')),
        );
        final (_, property) = await _propertyStep(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Edwards Plateau',
            ecoregionKey: 'edwards_plateau',
          ),
          app: app,
        );
        expect(find.text(_ecoregionFailed), findsOneWidget);
        expect(find.text('Edwards Plateau'), findsOneWidget);
        await pickCounty(tester, 'llano', 'Llano County');
        await tester.enterText(field('Wildlife acres'), '');
        await _next(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'Llano County');
        expect(saved.ecoregion, 'Edwards Plateau');
        expect(saved.ecoregionKey, 'edwards_plateau');
      },
    );

    testWidgets(
      'QA S02-6 AC10 (ecoregions.json missing): the form says the list couldn\'t be loaded and Save keeps the text',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(name: 'Home Ranch', ecoregion: 'Hill Country'),
          realEcoregions: true,
        );
        expect(find.text(_ecoregionFailed), findsOneWidget);
        expect(find.text('Hill Country'), findsOneWidget);
        expect(ecoregionDropdown(), findsNothing);
        expect(find.textContaining('Saved as'), findsNothing);

        // Everything else works with the real county directory.
        await pickCounty(tester, 'llano', 'Llano County');
        expect(_inDistrict('Llano Appraisal District'), findsOneWidget);
        expect(find.textContaining('Suggested for'), findsNothing);
        await _save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'Llano County');
        expect(saved.ecoregion, 'Hill Country');
        expect(saved.ecoregionKey, isNull);
      },
    );

    testWidgets(
      'QA S02-6 AC10 (ecoregions.json missing): a new property on the property step shows "Not set" with the message, and Next stores no ecoregion',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(name: 'Home Ranch'),
          realEcoregions: true,
        );
        expect(find.text(_ecoregionFailed), findsOneWidget);
        expect(find.text('Not set'), findsOneWidget);
        await pickCounty(tester, 'travis', 'Travis County');
        expect(find.byType(ActionChip), findsNothing);
        await _next(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.countyFips, '48453');
        expect(saved.ecoregion, isNull);
        expect(saved.ecoregionKey, isNull);
      },
    );

    for (final brightness in Brightness.values) {
      // D02-4: the field was a disabled InputDecorator, so its helper text
      // took the disabled color: 2.33:1 (light) and 3.04:1 (dark).
      testWidgets(
        'QA S02-6 D02-4: "The ecoregion list couldn\'t be loaded." meets the contrast guideline (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );

          await _editForm(
            tester,
            const PropertyFields(
              name: 'Home Ranch',
              county: 'Llano County',
              countyFips: '48299',
              appraisalDistrict: 'Llano Appraisal District',
              ecoregion: 'Edwards Plateau',
            ),
            realEcoregions: true,
          );
          expect(find.text(_ecoregionFailed), findsOneWidget);
          await _checkGuidelines(
            tester,
            'Edit property, ecoregion list missing',
          );
        },
      );

      testWidgets(
        'QA S02-6 AC10 AC11: with the ecoregion list missing, the tap targets still pass (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _propertyStep(
            tester,
            const PropertyFields(
              name: 'Home Ranch',
              ecoregion: 'Edwards Plateau',
            ),
            realEcoregions: true,
          );
          expect(find.text(_ecoregionFailed), findsOneWidget);
          final handle = tester.ensureSemantics();
          try {
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
          } finally {
            handle.dispose();
          }
        },
      );

      testWidgets(
        'QA S02-6 AC10 AC11: the form with a failed county list meets the guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _editForm(
            tester,
            const PropertyFields(name: 'Home Ranch', county: 'llano'),
            app: TestApp(
              countyDirectory: () => Future<CountyDirectory>.error(
                const FormatException('broken'),
              ),
            ),
          );
          expect(find.text(_countyFailed), findsOneWidget);
          await _checkGuidelines(tester, 'Edit property, county list missing');
        },
      );

      testWidgets(
        // Changed on 2026-11-29 (S02-6 AC7, AC8): no chips or comparing
        // helper any more.
        'QA S02-6 AC11: the property step with Travis County and the picker with no match meet the guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _propertyStep(tester, const PropertyFields(name: 'Home Ranch'));
          await pickCounty(tester, 'travis', 'Travis County');
          expect(find.byType(ActionChip), findsNothing);
          await _checkGuidelines(tester, 'Property step, Travis County');
          await chooseEcoregion(tester, 'South Texas Plains');
          await _checkGuidelines(tester, 'Property step, an ecoregion chosen');

          await tapVisible(tester, countyField());
          await tester.enterText(
            find.widgetWithText(TextField, 'Search counties'),
            'zz',
          );
          await tester.pumpAndSettle();
          expect(find.text('No county matches that name.'), findsOneWidget);
          await _checkGuidelines(tester, 'Choose county, no match');
        },
      );
    }

    testWidgets(
      'QA S02-6: very long Sprint 1 county, district and ecoregion text wrap without overflow at 320 dp',
      (tester) async {
        final long = 'Llano and Mason and Gillespie ${'and Blanco ' * 20}'
            .trim();
        await _propertyStep(
          tester,
          PropertyFields(
            name: 'Home Ranch',
            county: long,
            appraisalDistrict: '$long Central Appraisal District',
            ecoregion: 'Hill Country ${'and Llano Uplift ' * 10}'.trim(),
          ),
          width: 320,
        );
        expect(tester.takeException(), isNull);
        expect(countyFieldText(tester), long);
        expect(find.textContaining('Saved as "Hill Country'), findsOneWidget);
        await pickCounty(tester, 'jim h', 'Jim Hogg County');
        expect(tester.takeException(), isNull);
        expect(_inDistrict('Jim Hogg Appraisal District'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S02-6 (S02-5): saving the form and the step keeps the report fields they don\'t show',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          PropertyFields(
            name: 'Home Ranch',
            reportRequired: ReportRequirement.required,
            reportDue: MonthDay(4, 30),
          ),
        );
        await tester.enterText(field('Name'), 'Hill Ranch');
        await pickCounty(tester, 'llano', 'Llano County');
        await _save(tester);
        var saved = (await app.properties.getById(property.id))!;
        expect(saved.name, 'Hill Ranch');
        expect(saved.reportRequired, ReportRequirement.required);
        expect((saved.reportDueMonth, saved.reportDueDay), (4, 30));

        final draft = await app.plans.getOrCreateDraft(property.id);
        await app.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            importStep: Value(2),
            startYear: Value(2026),
          ),
        );
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Continue'));
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tapVisible(tester, find.byTooltip('Clear county'));
        await _next(tester);
        saved = (await app.properties.getById(property.id))!;
        expect(saved.countyFips, isNull);
        expect(saved.reportRequired, ReportRequirement.required);
        expect((saved.reportDueMonth, saved.reportDueDay), (4, 30));
      },
    );
  });
}
