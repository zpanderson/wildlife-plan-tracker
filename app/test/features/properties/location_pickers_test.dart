// S02-6: the county, appraisal district and ecoregion pickers on the
// property form and the wizard's property step, with the bundled county
// directory and fixture ecoregion data (not the real values).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/features/properties/county_picker_screen.dart';

import '../../support/fixture_ecoregions.dart';
import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

const notInDirectoryText =
    'Not in the directory. Check with your appraisal district.';
const unpickedHelper =
    'Choose your county from the list to fill in the appraisal district.';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// The "Add property" form of an app with no properties.
Future<TestApp> openAddForm(WidgetTester tester, {TestApp? app}) async {
  useTallScreen(tester);
  final testApp = app ?? TestApp();
  await testApp.pump(tester);
  await tapVisible(tester, find.widgetWithText(FilledButton, 'Add property'));
  expect(appBarText('Add property'), findsOneWidget);
  return testApp;
}

/// The "Edit property" form for [fields].
Future<(TestApp, Property)> openEditForm(
  WidgetTester tester,
  PropertyFields fields, {
  TestApp? app,
}) async {
  useTallScreen(tester);
  final testApp = app ?? TestApp();
  final property = await testApp.properties.create(fields);
  await testApp.setLastProperty(property.id);
  await testApp.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  expect(appBarText('Edit property'), findsOneWidget);
  return (testApp, property);
}

Future<void> save(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(TextButton, 'Save'));

Finder districtSection() => find.byKey(const ValueKey('district-section'));

Finder inDistrict(String text) =>
    find.descendant(of: districtSection(), matching: find.text(text));

void main() {
  group('County and appraisal district', () {
    testWidgets(
      'S02-6 AC1: County reads "Choose county" and opens "Choose county" with all 254 in search order; "lla" leaves Llano County',
      (tester) async {
        await openAddForm(tester);
        expect(countyFieldText(tester), 'Choose county');

        await tapVisible(tester, countyField());
        expect(appBarText('Choose county'), findsOneWidget);
        expect(
          find.widgetWithText(TextField, 'Search counties'),
          findsOneWidget,
        );
        final list = tester.widget<ListView>(find.byType(ListView));
        final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
        expect(delegate.childCount, 254);
        final order = diskCountyDirectory().search('');
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byKey(ValueKey('county-${order.first.fips}')),
                  matching: find.byType(Text),
                ),
              )
              .data,
          'Anderson County',
        );

        await tester.enterText(
          find.widgetWithText(TextField, 'Search counties'),
          'lla',
        );
        await tester.pumpAndSettle();
        expect(find.byType(ListTile), findsOneWidget);
        expect(find.text('Llano County'), findsOneWidget);
        await tester.tap(find.text('Llano County'));
        await tester.pumpAndSettle();

        expect(appBarText('Add property'), findsOneWidget);
        expect(countyFieldText(tester), 'Llano County');
      },
    );

    testWidgets(
      'S02-6 AC2: a picked county shows its district from the directory, with the source line, and no text field',
      (tester) async {
        await openAddForm(tester);
        await pickCounty(tester, 'llano', 'Llano County');

        final llano = diskCountyDirectory().byFips('48299')!.appraisalDistrict;
        expect(districtSection(), findsOneWidget);
        expect(inDistrict('Appraisal district'), findsOneWidget);
        expect(inDistrict('Llano Appraisal District'), findsOneWidget);
        expect(inDistrict(llano.website!), findsOneWidget);
        expect(inDistrict(llano.phone!), findsOneWidget);
        expect(inDistrict(llano.address!), findsOneWidget);
        expect(
          inDistrict(
            "From the Texas Comptroller's directory, retrieved Nov 29, 2026. "
            "The directory doesn't list the district's own name, so it is "
            'named after the county.',
          ),
          findsOneWidget,
        );
        expect(field('Appraisal district'), findsNothing);
        expect(find.textContaining('fficial'), findsNothing);
      },
    );

    testWidgets(
      'S02-6 AC2: a value the directory lacks, such as Motley County\'s website, says so',
      (tester) async {
        await openAddForm(tester);
        await pickCounty(tester, 'motley', 'Motley County');
        expect(inDistrict('Motley Appraisal District'), findsOneWidget);
        expect(inDistrict(notInDirectoryText), findsOneWidget);
      },
    );

    testWidgets('S02-6 AC2: picking the same county again changes nothing', (
      tester,
    ) async {
      await openAddForm(tester);
      await pickCounty(tester, 'llano', 'Llano County');
      await chooseEcoregion(tester, 'Blackland Prairies');
      await pickCounty(tester, 'llano', 'Llano County');
      expect(ecoregionValue(tester), 'blackland_prairies');
      expect(countyFieldText(tester), 'Llano County');
    });

    testWidgets(
      'S02-6 AC3: "Clear county" clears the county and district and keeps the ecoregion',
      (tester) async {
        final (app, property) = await openEditForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'Llano County',
            countyFips: '48299',
            appraisalDistrict: 'Llano Appraisal District',
            appraisalDistrictWebsite: 'http://www.llanocad.net',
            appraisalDistrictPhone: '(325) 247-3065',
            appraisalDistrictAddress:
                '103 E. Sandstone St., Llano, TX 78643-2039',
            ecoregion: 'Edwards Plateau',
            ecoregionKey: 'edwards_plateau',
          ),
        );
        expect(countyFieldText(tester), 'Llano County');

        await tapVisible(tester, find.byTooltip('Clear county'));
        expect(countyFieldText(tester), 'Choose county');
        expect(districtSection(), findsNothing);
        expect(ecoregionValue(tester), 'edwards_plateau');

        await save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, isNull);
        expect(saved.countyFips, isNull);
        expect(saved.appraisalDistrict, isNull);
        expect(saved.appraisalDistrictWebsite, isNull);
        expect(saved.appraisalDistrictPhone, isNull);
        expect(saved.appraisalDistrictAddress, isNull);
        expect(saved.ecoregion, 'Edwards Plateau');
        expect(saved.ecoregionKey, 'edwards_plateau');
      },
    );

    testWidgets(
      'S02-6 AC4: Save stores the county, its FIPS code, the district (null where missing) and the ecoregion',
      (tester) async {
        final app = await openAddForm(tester);
        await tester.enterText(field('Name'), 'Motley Ranch');
        await pickCounty(tester, 'motley', 'Motley County');
        await chooseEcoregion(tester, 'South Texas Plains');
        await save(tester);

        final motley = diskCountyDirectory().byFips('48345')!.appraisalDistrict;
        final saved = (await app.properties.getAll()).single;
        expect(saved.county, 'Motley County');
        expect(saved.countyFips, '48345');
        expect(saved.appraisalDistrict, 'Motley Appraisal District');
        expect(saved.appraisalDistrictWebsite, isNull);
        expect(saved.appraisalDistrictPhone, motley.phone);
        expect(saved.appraisalDistrictAddress, motley.address);
        expect(saved.ecoregion, 'South Texas Plains');
        expect(saved.ecoregionKey, 'south_texas_plains');
      },
    );

    testWidgets('S02-6 AC4: the wizard\'s Next stores the same values', (
      tester,
    ) async {
      useTallScreen(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch', totalAcres: 1250);
      await app.setLastProperty(property.id);
      final draft = await app.plans.getOrCreateDraft(property.id);
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(importStep: Value(2)),
      );
      await app.pump(tester);
      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);

      await pickCounty(tester, 'travis', 'Travis County');
      await tapVisible(
        tester,
        find.widgetWithText(ActionChip, 'Blackland Prairies'),
      );
      await tester.enterText(field('Plan start year'), '2026');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.county, 'Travis County');
      expect(saved.countyFips, '48453');
      expect(saved.appraisalDistrict, 'Travis Appraisal District');
      expect(saved.appraisalDistrictWebsite, isNotNull);
      expect(saved.ecoregion, 'Blackland Prairies');
      expect(saved.ecoregionKey, 'blackland_prairies');
    });

    testWidgets(
      'S02-6 AC5: Sprint 1 county and district text show with the helper, the picker opens with the text, and picking replaces the district',
      (tester) async {
        final (app, property) = await openEditForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'llano',
            appraisalDistrict: 'Llano CAD',
          ),
        );
        expect(countyFieldText(tester), 'llano');
        expect(find.text(unpickedHelper), findsNWidgets(2));
        expect(inDistrict('Llano CAD'), findsOneWidget);

        await tapVisible(tester, countyField());
        expect(appBarText('Choose county'), findsOneWidget);
        final search = tester.widget<TextField>(
          find.widgetWithText(TextField, 'Search counties'),
        );
        expect(search.controller!.text, 'llano');
        expect(find.text('Llano County'), findsOneWidget);
        await tester.tap(find.text('Llano County'));
        await tester.pumpAndSettle();

        expect(inDistrict('Llano CAD'), findsNothing);
        expect(inDistrict('Llano Appraisal District'), findsOneWidget);
        expect(find.text(unpickedHelper), findsNothing);
        await save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'Llano County');
        expect(saved.appraisalDistrict, 'Llano Appraisal District');
      },
    );

    testWidgets('S02-6 AC5: saving without picking keeps both Sprint 1 texts', (
      tester,
    ) async {
      final (app, property) = await openEditForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          county: 'llano',
          appraisalDistrict: 'Llano CAD',
        ),
      );
      await tester.enterText(field('Name'), 'Hill Ranch');
      await save(tester);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.name, 'Hill Ranch');
      expect(saved.county, 'llano');
      expect(saved.countyFips, isNull);
      expect(saved.appraisalDistrict, 'Llano CAD');
    });
  });

  group('Ecoregion', () {
    testWidgets(
      'S02-6 AC6: a dropdown of "Not set" and the ecoregions in file order; choosing one stores its name and key',
      (tester) async {
        final app = await openAddForm(tester);
        expect(ecoregionValue(tester), '');
        final dropdown = tester.widget<DropdownButton<String>>(
          ecoregionDropdown(),
        );
        expect(
          [for (final item in dropdown.items!) item.value],
          ['', 'edwards_plateau', 'blackland_prairies', 'south_texas_plains'],
        );
        expect(find.text('Not set'), findsOneWidget);

        await chooseEcoregion(tester, 'Blackland Prairies');
        await tester.enterText(field('Name'), 'Home Ranch');
        await save(tester);
        final saved = (await app.properties.getAll()).single;
        expect(saved.ecoregion, 'Blackland Prairies');
        expect(saved.ecoregionKey, 'blackland_prairies');
      },
    );

    testWidgets(
      'S02-6 AC7: Llano County sets its one ecoregion, with "Suggested for Llano County"',
      (tester) async {
        await openAddForm(tester);
        await pickCounty(tester, 'llano', 'Llano County');
        expect(ecoregionValue(tester), 'edwards_plateau');
        expect(find.text('Suggested for Llano County'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-6 AC7: Travis County keeps one of its two ecoregions, otherwise "Not set", and offers both as chips',
      (tester) async {
        await openAddForm(tester);
        await chooseEcoregion(tester, 'Edwards Plateau');
        await pickCounty(tester, 'travis', 'Travis County');
        expect(ecoregionValue(tester), 'edwards_plateau');
        expect(
          find.text(
            'Travis County spans more than one ecoregion. Choose the one your '
            'plan follows.',
          ),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(ActionChip, 'Edwards Plateau'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(ActionChip, 'Blackland Prairies'),
          findsOneWidget,
        );
        await tapVisible(
          tester,
          find.widgetWithText(ActionChip, 'Blackland Prairies'),
        );
        expect(ecoregionValue(tester), 'blackland_prairies');

        // From an ecoregion that isn't Travis County's: "Not set".
        await tapVisible(tester, find.byTooltip('Clear county'));
        await chooseEcoregion(tester, 'South Texas Plains');
        await pickCounty(tester, 'travis', 'Travis County');
        expect(ecoregionValue(tester), '');
      },
    );

    testWidgets(
      'S02-6 AC7: a county with no ecoregions in the data leaves Ecoregion as it is',
      (tester) async {
        await openAddForm(tester);
        await chooseEcoregion(tester, 'South Texas Plains');
        await pickCounty(tester, 'loving', 'Loving County');
        expect(ecoregionValue(tester), 'south_texas_plains');
        expect(find.textContaining('Suggested for'), findsNothing);
      },
    );

    testWidgets(
      'S02-6 AC8: an ecoregion that isn\'t the county\'s can be chosen and saved, with a helper',
      (tester) async {
        final app = await openAddForm(tester);
        await tester.enterText(field('Name'), 'Home Ranch');
        await pickCounty(tester, 'travis', 'Travis County');
        await chooseEcoregion(tester, 'South Texas Plains');
        expect(
          find.text("Not one of Travis County's ecoregions in TPWD's list."),
          findsOneWidget,
        );
        await save(tester);
        final saved = (await app.properties.getAll()).single;
        expect(saved.ecoregionKey, 'south_texas_plains');
      },
    );

    testWidgets('S02-6 AC9: Sprint 1 text matching a name is selected', (
      tester,
    ) async {
      final (app, property) = await openEditForm(
        tester,
        const PropertyFields(name: 'Home Ranch', ecoregion: 'edwards plateau '),
      );
      expect(ecoregionValue(tester), 'edwards_plateau');
      await save(tester);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Edwards Plateau');
      expect(saved.ecoregionKey, 'edwards_plateau');
    });

    testWidgets(
      'S02-6 AC9: other Sprint 1 text selects nothing, shows a helper, and is kept unless one is chosen',
      (tester) async {
        final (app, property) = await openEditForm(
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
        await save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Hill Country');
        expect(saved.ecoregionKey, isNull);
      },
    );
  });

  group('Both', () {
    testWidgets(
      'S02-6 AC10: when the county list fails, the field says so and the form still saves',
      (tester) async {
        final app = TestApp(
          countyDirectory: () =>
              Future<CountyDirectory>.error(const FormatException('broken')),
        );
        final (_, property) = await openEditForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            county: 'Llano County',
            countyFips: '48299',
            appraisalDistrict: 'Llano Appraisal District',
          ),
          app: app,
        );
        expect(
          find.text("The county list couldn't be loaded."),
          findsOneWidget,
        );
        await tester.enterText(field('Name'), 'Renamed Ranch');
        await save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.name, 'Renamed Ranch');
        expect(saved.county, 'Llano County');
        expect(saved.countyFips, '48299');
        expect(saved.appraisalDistrict, 'Llano Appraisal District');
      },
    );

    testWidgets(
      'S02-6 AC10: when the ecoregion list fails, the field says so and the form still saves',
      (tester) async {
        final app = TestApp(
          ecoregionData: () =>
              Future<EcoregionData>.error(const FormatException('broken')),
        );
        final (_, property) = await openEditForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Edwards Plateau',
            ecoregionKey: 'edwards_plateau',
          ),
          app: app,
        );
        expect(
          find.text("The ecoregion list couldn't be loaded."),
          findsOneWidget,
        );
        await pickCounty(tester, 'mason', 'Mason County');
        await save(tester);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'Mason County');
        expect(saved.ecoregion, 'Edwards Plateau');
        expect(saved.ecoregionKey, 'edwards_plateau');
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'S02-6 AC11: the form, the property step and "Choose county" meet the tap-target and contrast guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          Future<void> check(String screen) async {
            for (final guideline in [
              androidTapTargetGuideline,
              textContrastGuideline,
            ]) {
              final handle = tester.ensureSemantics();
              try {
                await expectLater(
                  tester,
                  meetsGuideline(guideline),
                  reason: screen,
                );
              } finally {
                handle.dispose();
              }
            }
          }

          final app = TestApp();
          final (_, property) = await openEditForm(
            tester,
            const PropertyFields(
              name: 'Home Ranch',
              county: 'llano',
              appraisalDistrict: 'Llano CAD',
              ecoregion: 'Hill Country',
            ),
            app: app,
          );
          await check('Edit property, Sprint 1 text');
          await pickCounty(tester, 'travis', 'Travis County');
          await check('Edit property, Travis County');

          await tapVisible(tester, countyField());
          await check('Choose county');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          final draft = await app.plans.getOrCreateDraft(property.id);
          await app.plans.updateDraft(
            draft.id,
            const PlanVersionsCompanion(importStep: Value(2)),
          );
          await tester.pumpAndSettle();
          await tapVisible(tester, find.text('Continue'));
          expect(find.text('Step 2 of 5: Property'), findsOneWidget);
          await pickCounty(tester, 'llano', 'Llano County');
          await check('Property step');
        },
      );
    }
  });

  testWidgets(
    'S02-6: the picker can also be opened on its own and pops the chosen county',
    (tester) async {
      final app = TestApp();
      await app.pump(tester);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      final result = CountyPickerScreen.open(navigator.context, query: 'zav');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zavala County'));
      await tester.pumpAndSettle();
      expect((await result)?.fips, '48507');
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'D02-4: "The ecoregion list couldn\'t be loaded." meets the contrast guideline (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final app = TestApp(
          ecoregionData: () =>
              Future<EcoregionData>.error(const FormatException('missing')),
        );
        await openEditForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Edwards Plateau',
          ),
          app: app,
        );
        expect(
          find.text("The ecoregion list couldn't be loaded."),
          findsOneWidget,
        );
        final handle = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      },
    );
  }

  testWidgets(
    'D02-5: a saved ecoregion key the data doesn\'t have shows "Not set" with the saved name, and Save keeps it',
    (tester) async {
      final (app, property) = await openEditForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          ecoregion: 'Llano Uplift',
          ecoregionKey: 'llano_uplift',
        ),
      );
      expect(tester.takeException(), isNull);
      expect(ecoregionValue(tester), '');
      expect(
        find.text(
          'Saved as "Llano Uplift". Choose an ecoregion from the list.',
        ),
        findsOneWidget,
      );
      await tester.enterText(field('Name'), 'Hill Ranch');
      await save(tester);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.name, 'Hill Ranch');
      expect(saved.ecoregion, 'Llano Uplift');
      expect(saved.ecoregionKey, 'llano_uplift');
    },
  );

  testWidgets(
    'D02-5: a renamed key whose name is still in the list selects that ecoregion',
    (tester) async {
      final (app, property) = await openEditForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          ecoregion: 'Edwards Plateau',
          ecoregionKey: 'old_edwards_key',
        ),
      );
      expect(ecoregionValue(tester), 'edwards_plateau');
      await save(tester);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregionKey, 'edwards_plateau');
    },
  );
}
