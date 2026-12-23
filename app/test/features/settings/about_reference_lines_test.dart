// S04-17 AC9 (D39): About's "Data sources" credits the U.S. Census Bureau
// for the state outline and county lines, from the bundled file's own
// source; a test fails if the file is bundled and the row is missing.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/app/app_licenses.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart'
    show linkOpenerProvider;
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines_provider.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import '../../support/test_app.dart' show FakeLinkOpener;
import 'about_screen_test.dart'
    show
        fixtureCatalog,
        fixtureDirectory,
        fixtureEcoregions,
        fixtureLayers,
        linkButton,
        texts,
        useTallScreen;
import '../../support/plan_answer_fixtures.dart' show planForm;

const censusRow =
    'State outline and county lines: U.S. Census Bureau, 2023 cartographic '
    'boundary files';
const censusLink = 'https://www2.census.gov/geo/tiger/GENZ2023/shp/';

/// About on fixture data for the other files, and [referenceLines] for
/// the state and county lines: the bundled asset when null.
Future<void> pumpAbout(
  WidgetTester tester, {
  required FakeLinkOpener opener,
  FutureOr<ReferenceLinesData> Function()? referenceLines,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        countyDirectoryProvider.overrideWith((ref) => fixtureDirectory),
        ecoregionDataProvider.overrideWith((ref) => fixtureEcoregions),
        catalogProvider.overrideWith((ref) => fixtureCatalog),
        baseLayersProvider.overrideWith((ref) => fixtureLayers),
        if (referenceLines != null)
          referenceLinesProvider.overrideWith((ref) => referenceLines()),
        planFormProvider.overrideWith((ref) => planForm),
        linkOpenerProvider.overrideWithValue(opener),
      ],
      child: MaterialApp(
        theme: lightTheme,
        darkTheme: darkTheme,
        home: const AboutScreen(),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

void main() {
  group('S04-17 AC9: About credits the Census Bureau', () {
    testWidgets('S04-17 AC9 (D39): with the bundled asset, "Data sources" has '
        'its row, built from the asset\'s source: the name, "Retrieved Dec 5, '
        '2026" and the Bureau\'s link, which opens through openLink; the test '
        'fails if the asset is bundled and the row is missing', (tester) async {
      useTallScreen(tester);
      // The asset is bundled: assets/map/ is declared and the file is there.
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- assets/map/'),
      );
      final asset = File(referenceLinesAssetPath);
      expect(asset.existsSync(), isTrue);
      final source =
          (jsonDecode(asset.readAsStringSync()) as Map)['source'] as Map;
      expect(source['name'], censusRow);
      expect(source['url'], censusLink);

      final opener = FakeLinkOpener();
      // The real provider: the bundled asset, read from the app's assets.
      await pumpAbout(tester, opener: opener);
      final all = texts(tester);
      final row = all.indexOf(censusRow);
      expect(row, greaterThan(all.indexOf(dataSourcesHeading)));
      expect(all.sublist(row, row + 3), [
        censusRow,
        'Retrieved Dec 5, 2026',
        censusLink,
      ]);
      // After the imagery's row, before the map icons' credits.
      expect(row, greaterThan(all.indexOf('Fixture imagery credit')));
      expect(row, lessThan(all.indexWhere((t) => t.startsWith('Map icons'))));
      await tester.tap(linkButton(censusLink));
      await tester.pumpAndSettle();
      expect(opener.opened, [Uri.parse(censusLink)]);
      expect(find.textContaining("couldn't be loaded"), findsNothing);
    });

    testWidgets('S04-17 AC9: while the file loads, its row shows the loading '
        'bar the other rows show', (tester) async {
      useTallScreen(tester);
      final reading = Completer<ReferenceLinesData>();
      await pumpAbout(
        tester,
        opener: FakeLinkOpener(),
        referenceLines: () => reading.future,
        settle: false,
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text(censusRow), findsNothing);
      final all = texts(tester);
      // In its place: after the imagery's row, before the icons' credits.
      final bar = tester.getRect(find.byType(LinearProgressIndicator));
      expect(
        bar.top,
        greaterThan(tester.getRect(find.text('Fixture imagery credit')).top),
      );
      expect(
        bar.top,
        lessThan(
          tester
              .getRect(
                find.text(all.firstWhere((t) => t.startsWith('Map icons'))),
              )
              .top,
        ),
      );
      reading.complete(
        parseReferenceLines(File(referenceLinesAssetPath).readAsStringSync()),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text(censusRow), findsOneWidget);
    });

    testWidgets('S04-17 AC9: when the file can\'t be read, the row says "The '
        'state and county lines couldn\'t be loaded."; the others still '
        'show', (tester) async {
      useTallScreen(tester);
      await pumpAbout(
        tester,
        opener: FakeLinkOpener(),
        referenceLines: () => throw const FormatException('broken'),
      );
      expect(
        find.text("The state and county lines couldn't be loaded."),
        findsOneWidget,
      );
      expect(
        referenceLinesFailedMessage,
        "The state and county lines couldn't be loaded.",
      );
      expect(find.text(censusRow), findsNothing);
      expect(find.text('Fixture imagery credit'), findsOneWidget);
      expect(find.text('Fixture Comptroller directory'), findsOneWidget);
    });

    testWidgets('S04-17 AC9: the row doesn\'t say "public domain", and '
        'nothing is added to the "Licenses" page', (tester) async {
      useTallScreen(tester);
      await pumpAbout(tester, opener: FakeLinkOpener());
      expect(find.text(censusRow), findsOneWidget);
      expect(
        texts(tester).where((t) => t.toLowerCase().contains('public domain')),
        isEmpty,
      );
      registerAppLicenses();
      final entries = await tester.runAsync(
        () => LicenseRegistry.licenses.toList(),
      );
      expect(entries, isNotEmpty);
      for (final entry in entries!) {
        final text = [
          ...entry.packages,
          for (final p in entry.paragraphs) p.text,
        ].join(' ');
        expect(text, isNot(contains('Census')));
      }
    });
  });
}
