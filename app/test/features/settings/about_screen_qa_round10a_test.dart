// QA round 10a, S03-20: the About screen on the bundled data files (not
// fixtures): every link from the files opens through openLink with the
// exact address; 2.0x text at 320 x 568 in both themes, with no overflow,
// 48 dp link targets and the guidelines; the menus; and the imagery limit
// following the tile store's constant.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show WildlifePlanTrackerApp;
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/domain/about_texts.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_credits.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';
import 'package:wildlife_plan_tracker/core/widgets/open_link.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import '../../support/fake_map_surface.dart' show diskBaseLayers;
import '../../support/fixture_ecoregions.dart' show diskCountyDirectory;
import '../../support/plan_answer_fixtures.dart' show planForm;
import '../../support/test_app.dart';

/// The bundled ecoregion file, read from disk.
EcoregionData _diskEcoregions() => parseEcoregionData(
  File('assets/catalog/ecoregions.json').readAsStringSync(),
  knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
);

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

/// Every address the bundled files give, in the screen's order.
List<String> _bundledLinks() {
  final counties = _json('assets/catalog/counties.json');
  final ecoregions = _json('assets/catalog/ecoregions.json');
  final layer =
      (_json('assets/map/base_layer.json')['layers']! as List).first
          as Map<String, Object?>;
  return [
    (counties['source']! as Map)['url'] as String,
    for (final s in ecoregions['sources']! as List) (s as Map)['url'] as String,
    'https://tpwd.texas.gov/landwater/land/private/agricultural_land/',
    'https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/',
    'https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf',
    // Changed on 2026-12-08 (S06-2 AC8, D39): TPWD's annual report form's
    // row, from its file, after the catalog's.
    (_json('assets/forms/pwd_888.json')['source']! as Map)['url'] as String,
    // Changed on 2026-12-23 (S14-4, Q304): TPWD's plan form's row, from its
    // file, after the report form's; the PDF is the catalog's link above.
    planForm.sources.first.url,
    layer['attributionUrl']! as String,
    layer['source']! as String,
    // Changed on 2026-12-05 (S04-17 AC9, D39): the state outline and county
    // lines' row, from their file.
    (_json('assets/map/reference_lines.json')['source']! as Map)['url']
        as String,
    // S04-6 AC9: the map icons' credits, from the bundled library.
    for (final credit in symbolCredits()) ...[
      credit.home!.toString(),
      credit.licenseLink!.toString(),
    ],
  ];
}

Future<TestApp> _pumpApp(
  WidgetTester tester, {
  FakeLinkOpener? opener,
  bool withProperty = true,
}) async {
  final app = TestApp(
    linkOpener: opener ?? FakeLinkOpener(),
    ecoregionData: _diskEcoregions,
  );
  if (withProperty) {
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        baseLayersProvider.overrideWith((ref) => diskBaseLayers()),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> _openAbout(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('About'));
  await tester.pumpAndSettle();
  expect(find.byType(AboutScreen), findsOneWidget);
}

Finder _link(String url) => find.widgetWithText(TextButton, url);

Future<void> _expectGuidelines(WidgetTester tester, String reason) async {
  for (final guideline in [androidTapTargetGuideline, textContrastGuideline]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(guideline), reason: reason);
    } finally {
      handle.dispose();
    }
  }
}

void main() {
  group('QA S03-20 (round 10a)', () {
    testWidgets('QA S03-20 AC3: on the bundled files, every link from the '
        'files is shown once, in order, and opens through openLink with its '
        'exact address; each row has its own "Retrieved" date', (tester) async {
      tester.view.physicalSize = const Size(1080, 9600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final opener = FakeLinkOpener();
      await _pumpApp(tester, opener: opener);
      await _openAbout(tester);

      final links = _bundledLinks();
      // 19 since S04-17 AC9 (2026-12-05): the Census Bureau's link; 20
      // since S06-2 AC8 (2026-12-08): the annual report form's; 21
      // since S14-4 (2026-12-23): the plan form's.
      expect(links, hasLength(21));
      final shown = [
        for (final b in tester.widgetList<TextButton>(
          find.descendant(
            of: find.byType(AboutScreen),
            matching: find.byType(TextButton),
          ),
        ))
          ((b.child! as Text).data!),
      ];
      expect(shown, links);
      for (final url in links) {
        await tester.tap(_link(url));
        await tester.pumpAndSettle();
      }
      expect(opener.opened, [for (final url in links) Uri.parse(url)]);

      // Each file's own date: the county list Nov 29, the ecoregion
      // sources and the catalog Nov 30, the imagery Dec 1.
      expect(find.text('Retrieved Nov 29, 2026'), findsOneWidget);
      expect(find.text('Retrieved Nov 30, 2026'), findsNWidgets(9));
      expect(find.text('Retrieved Dec 1, 2026'), findsOneWidget);
      // S04-17 AC9 (2026-12-05): the state and county lines, Dec 5.
      expect(find.text('Retrieved Dec 5, 2026'), findsOneWidget);
      // S06-2 AC8 (2026-12-08): the annual report form, Dec 7.
      expect(find.text('Retrieved Dec 7, 2026'), findsOneWidget);
      // S14-4 (2026-12-23): the plan form, Dec 8.
      expect(find.text('Retrieved Dec 8, 2026'), findsOneWidget);
      expect(find.textContaining("couldn't be loaded"), findsNothing);
    });

    testWidgets('QA S03-20 AC3: a link that can\'t open shows openLink\'s '
        'message (no app can open it)', (tester) async {
      final opener = FakeLinkOpener()..result = LinkOpenResult.noApp;
      tester.view.physicalSize = const Size(1080, 9600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await _pumpApp(tester, opener: opener);
      await _openAbout(tester);
      await tester.tap(_link(_bundledLinks().first));
      await tester.pumpAndSettle();
      expect(find.text(LinkMessages.noApp), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('QA S03-20 AC5: 2.0x text on a 320 x 568 screen '
          '(${brightness.name}), bundled data: no overflow, every link 48 dp '
          'and reachable by scrolling, and the guidelines at each screenful', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = const Size(640, 1136);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final opener = FakeLinkOpener();
        await _pumpApp(tester, opener: opener, withProperty: false);
        await _openAbout(tester);
        expect(tester.takeException(), isNull);

        final scrollable = find
            .descendant(
              of: find.byType(AboutScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        for (final url in _bundledLinks()) {
          await tester.scrollUntilVisible(
            _link(url),
            150,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          final size = tester.getSize(_link(url));
          expect(size.height, greaterThanOrEqualTo(48), reason: url);
          expect(size.width, greaterThanOrEqualTo(48), reason: url);
          final rect = tester.getRect(_link(url));
          expect(rect.left, greaterThanOrEqualTo(0), reason: url);
          expect(rect.right, lessThanOrEqualTo(320), reason: url);
          await _expectGuidelines(tester, url);
          await tester.tap(_link(url));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: url);
        }
        // 19 since S04-17 AC9 (2026-12-05): the Census Bureau's link; 20
        // since S06-2 AC8 (2026-12-08): the annual report form's; 21
        // since S14-4 (2026-12-23): the plan form's.
        expect(opener.opened, hasLength(21));
        // The last paragraph of "Important" and the imagery credit were
        // passed on the way down.
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('QA S03-20 AC1: Home\'s no-property menu lists Reminders, '
        'Backup and restore and About; About opens with no property and '
        'Back returns to Home', (tester) async {
      tester.view.physicalSize = const Size(1080, 4800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await _pumpApp(tester, withProperty: false);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      final items = [
        for (final item in tester.widgetList<PopupMenuItem<Object?>>(
          find.byWidgetPredicate((w) => w is PopupMenuItem),
        ))
          ((item.child! as Text).data!),
      ];
      expect(items, ['Reminders', 'Backup and restore', 'About']);
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsOneWidget);
      expect(
        find.text(
          // "view or save" since S04-29 AC3 (2026-12-04).
          'Map imagery you view or save is kept on this phone, up to '
          '500 MB, until you clear it in Property details.',
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsNothing);
      // S09-10 (2026-12-21; I2): Home's first run is the welcome.
      expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);
    });

    test('QA S03-20 AC2: the imagery paragraph follows the limit it is given; '
        'the screen passes the tile store\'s constant', () {
      expect(maxTileStoreBytes, 500000000);
      // The imagery paragraph is the sixth: S04-3 AC7 adds the address
      // lookup's after it.
      expect(
        importantParagraphs(maxImageryBytes: maxTileStoreBytes)[5],
        // "view or save" since S04-29 AC3 (2026-12-04).
        'Map imagery you view or save is kept on this phone, up to 500 MB, '
        'until you clear it in Property details.',
      );
      for (final (bytes, text) in [
        (250000000, '250 MB'),
        (1500000000, '1,500 MB'),
        (2500000, '2.5 MB'),
      ]) {
        expect(
          importantParagraphs(maxImageryBytes: bytes)[5],
          contains('up to $text,'),
        );
      }
      // The screen's source passes the constant, not a number.
      final screen = File('lib/features/settings/about_screen.dart')
          .readAsStringSync();
      expect(screen, contains('maxImageryBytes: maxTileStoreBytes'));
    });
  });
}
