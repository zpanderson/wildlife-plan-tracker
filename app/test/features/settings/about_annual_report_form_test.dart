// S06-2 AC8: About's row for TPWD's annual report form and its logo, built
// from the form's file, and the row when the file can't be loaded.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import '../../support/fake_map_surface.dart' show diskBaseLayers;
import '../../support/fixture_ecoregions.dart'
    show diskCountyDirectory, fixtureEcoregionData;
import '../../support/test_app.dart';
import '../../support/plan_answer_fixtures.dart' show planForm;

final bundled = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

const formUrl =
    'https://tpwd.texas.gov/publications/pwdforms/media/'
    'pwd_888_w7000_wildlife_management_appraisal_report.doc';

Future<void> pumpAbout(
  WidgetTester tester, {
  required Future<FormDefinition> Function() form,
  required FakeLinkOpener opener,
}) async {
  tester.view.physicalSize = const Size(1080, 6400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        catalogProvider.overrideWith((ref) => diskCatalog()),
        countyDirectoryProvider.overrideWith((ref) => diskCountyDirectory()),
        ecoregionDataProvider.overrideWith((ref) => fixtureEcoregionData()),
        baseLayersProvider.overrideWith((ref) => diskBaseLayers()),
        formDefinitionProvider.overrideWith((ref) => form()),
        planFormProvider.overrideWith((ref) => planForm),
        linkOpenerProvider.overrideWithValue(opener),
      ],
      child: MaterialApp(
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: ThemeMode.system,
        home: const AboutScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The texts of the form's row, in order.
List<String> formRow(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(const ValueKey('about-annual-report-form')),
      matching: find.byType(Text),
    ),
  ))
    ?text.data,
];

void main() {
  testWidgets('S06-2 AC8: About\'s data sources list the annual report form '
      '"and TPWD\'s logo as the form prints it", with TPWD\'s name, the '
      'retrieved date, the link and both credit lines, from the form\'s '
      'file; the link opens through openLink', (tester) async {
    final opener = FakeLinkOpener();
    await pumpAbout(tester, form: () async => bundled, opener: opener);
    expect(formRow(tester), [
      'Wildlife Management Annual Report (PWD-888, 07/08) and TPWD\'s logo '
          'as the form prints it',
      'Texas Parks and Wildlife Department',
      'Retrieved Dec 7, 2026',
      formUrl,
      'Information courtesy Texas Parks and Wildlife Department © 2008',
      'Artwork courtesy Texas Parks and Wildlife Department © 2008',
    ]);
    await tester.tap(find.widgetWithText(TextButton, formUrl));
    await tester.pumpAndSettle();
    expect(opener.opened, [Uri.parse(formUrl)]);
  });

  testWidgets('S06-2 AC8: with no logo entry in the file, the row names no '
      'logo and shows the wording\'s credit alone', (tester) async {
    final noLogo = FormDefinition(
      format: bundled.format,
      version: bundled.version,
      form: bundled.form,
      number: bundled.number,
      revision: bundled.revision,
      source: bundled.source,
      logo: null,
      catalogNotOnForm: bundled.catalogNotOnForm,
      parts: bundled.parts,
    );
    await pumpAbout(tester, form: () async => noLogo, opener: FakeLinkOpener());
    expect(formRow(tester), [
      'Wildlife Management Annual Report (PWD-888, 07/08)',
      'Texas Parks and Wildlife Department',
      'Retrieved Dec 7, 2026',
      formUrl,
      'Information courtesy Texas Parks and Wildlife Department © 2008',
    ]);
  });

  testWidgets('S06-2 AC8: when the form\'s file can\'t be loaded, the row '
      'shows "The annual report form couldn\'t be loaded."', (tester) async {
    await pumpAbout(
      tester,
      form: () => Future.error(const FormatException('broken')),
      opener: FakeLinkOpener(),
    );
    expect(
      find.text("The annual report form couldn't be loaded."),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('about-annual-report-form')),
      findsNothing,
    );
    expect(find.textContaining('Artwork courtesy'), findsNothing);
  });

  testWidgets('S06-2 AC8: the row comes right after the practice catalog\'s', (
    tester,
  ) async {
    await pumpAbout(
      tester,
      form: () async => bundled,
      opener: FakeLinkOpener(),
    );
    final links = [
      for (final b in tester.widgetList<TextButton>(find.byType(TextButton)))
        if (b.child case Text(:final data?)) data,
    ];
    const catalogLast =
        'https://tpwd.texas.gov/publications/pwdforms/media/'
        'pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf';
    expect(links.indexOf(formUrl), links.indexOf(catalogLast) + 1);
    final imagery = diskBaseLayers().defaultLayer.attributionUrl;
    // Changed on 2026-12-23 (S14-4, Q304): the plan form's row, with its one
    // link, is between the report form's and the imagery's.
    expect(links[links.indexOf(formUrl) + 1], endsWith('mgmt_plan.doc'));
    expect(links.indexOf(imagery), links.indexOf(formUrl) + 2);
  });
}
