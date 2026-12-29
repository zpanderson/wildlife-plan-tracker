// S03-32 AC4: About's catalog row with the bundled files: version 4's
// source as its name, "Retrieved Nov 30, 2026" and its 3 links; no other
// row changes from version 3; both guidelines in both themes, and it
// scrolls on a 320 × 568 screen.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import '../../core/catalog/catalog_v4_test.dart' show v4Source;
import '../../support/fake_map_surface.dart' show diskBaseLayers;
import '../../support/fixture_ecoregions.dart'
    show diskCountyDirectory, fixtureEcoregionData;
import '../../support/test_app.dart';
import '../../support/plan_answer_fixtures.dart' show planForm;

final bundled = parseCatalog(
  File('assets/catalog/practices.json').readAsStringSync(),
);
final version3 = parseCatalog(
  File('test/core/catalog/fixtures/practices_v3.json').readAsStringSync(),
);

const links = [
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
  'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/',
  'https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf',
];

Future<void> pumpAbout(
  WidgetTester tester, {
  required Catalog catalog,
  required FakeLinkOpener opener,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        countyDirectoryProvider.overrideWith((ref) => diskCountyDirectory()),
        ecoregionDataProvider.overrideWith((ref) => fixtureEcoregionData()),
        catalogProvider.overrideWith((ref) => catalog),
        baseLayersProvider.overrideWith((ref) => diskBaseLayers()),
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

// Changed on 2026-12-05 (S04-17 AC9): 5,600 px tall, as About has one more
// row (the state and county lines), so the whole list is still built.
// Changed on 2026-12-08 (S06-2 AC8): 6,400 px, for the annual report
// form's row.
// Changed on 2026-12-23 (S14-4): 7,000 px, for the plan form's row.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 7000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

List<String> texts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: find.byType(ListView), matching: find.byType(Text)),
  ))
    ?text.data,
];

/// The catalog row's texts: its name, then what follows it in the row.
List<String> catalogRow(WidgetTester tester) {
  final all = texts(tester);
  final start = all.indexOf(v4Source);
  expect(start, isNot(-1));
  return all.sublist(start, start + 5);
}

void main() {
  testWidgets("S03-32 AC4: the catalog's row shows version 4's source as "
      'its name, "Retrieved Nov 30, 2026" and its 3 links, which open '
      'through openLink', (tester) async {
    useTallScreen(tester);
    // S06-16: version 5 keeps version 4's source; so does S08-9's version
    // 6 (2026-12-21).
    // S11-4 (2026-12-23): version 7, with the same source.
    // S12-1 (2026-12-23): version 8, and S13-2: version 9, with the same source.
    // S17-4 (2026-12-29): version 10, with the same source.
    expect(bundled.version, 10);
    expect(bundled.source, v4Source);
    final opener = FakeLinkOpener();
    await pumpAbout(tester, catalog: bundled, opener: opener);
    expect(catalogRow(tester), [v4Source, 'Retrieved Nov 30, 2026', ...links]);
    for (final url in links) {
      await tester.tap(find.widgetWithText(TextButton, url));
      await tester.pumpAndSettle();
    }
    expect(opener.opened, [for (final url in links) Uri.parse(url)]);
  });

  testWidgets('S03-32 AC4: no other row changes from version 3', (
    tester,
  ) async {
    useTallScreen(tester);
    await pumpAbout(tester, catalog: version3, opener: FakeLinkOpener());
    final before = texts(tester);
    // A fresh scope, so the catalog is read again.
    await tester.pumpWidget(const SizedBox());
    await pumpAbout(tester, catalog: bundled, opener: FakeLinkOpener());
    final after = texts(tester);
    expect(after, hasLength(before.length));
    final changed = [
      for (var i = 0; i < before.length; i++)
        if (before[i] != after[i]) (before[i], after[i]),
    ];
    expect(changed, [(version3.source, v4Source)]);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S03-32 AC4 (S03-20 AC5): with the bundled catalog, About '
        'meets the tap-target and contrast guidelines (${brightness.name})', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      useTallScreen(tester);
      await pumpAbout(tester, catalog: bundled, opener: FakeLinkOpener());
      final handle = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    });

    testWidgets('S03-32 AC4 (S03-20 AC5): with the bundled catalog, About '
        'scrolls on a 320 × 568 screen to the catalog\'s last link '
        '(${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final opener = FakeLinkOpener();
      await pumpAbout(tester, catalog: bundled, opener: opener);
      expect(tester.takeException(), isNull);
      final last = find.widgetWithText(TextButton, links.last);
      await tester.scrollUntilVisible(
        last,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(opener.opened, [Uri.parse(links.last)]);
      expect(tester.takeException(), isNull);
    });
  }
}
