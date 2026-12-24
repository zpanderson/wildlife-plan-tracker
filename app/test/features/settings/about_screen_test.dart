// S03-20: the About screen.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart'
    show WildlifePlanTrackerApp, darkTheme, lightTheme;
import 'package:wildlife_plan_tracker/core/app_version.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/ecoregion.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';
import 'package:wildlife_plan_tracker/core/map/reference_lines_provider.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';
import 'package:wildlife_plan_tracker/core/widgets/open_link.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';

import '../../support/fake_map_surface.dart' show diskBaseLayers;
import '../../support/fixture_ecoregions.dart' show diskCountyDirectory;
import '../../support/test_app.dart';
import '../../support/plan_answer_fixtures.dart' show planForm;

// Fixture data: none of it is the bundled files' text, so the screen is
// shown to read whatever the files say.
final fixtureDirectory = CountyDirectory(
  version: 1,
  updated: DateTime.utc(2026, 11, 29),
  source: DirectorySource(
    name: 'Fixture Comptroller directory',
    url: 'https://comptroller.texas.gov/fixture/directory/',
    retrievedOn: DateTime.utc(2026, 11, 29),
  ),
  counties: const [],
);

final fixtureEcoregions = EcoregionData(
  version: 1,
  updated: DateTime.utc(2026, 11, 30),
  sources: [
    EcoregionSource(
      id: 'fixture_96_354',
      name: 'Fixture guidelines 96-354',
      url: 'https://comptroller.texas.gov/fixture/96-354.pdf',
      retrievedOn: DateTime.utc(2026, 11, 27),
    ),
    EcoregionSource(
      id: 'fixture_tpwd',
      name: 'Fixture TPWD planning guidelines',
      url: 'https://tpwd.texas.gov/fixture/guidelines.pdf',
      retrievedOn: DateTime.utc(2026, 11, 26),
    ),
  ],
  ecoregions: const [],
);

const fixtureCatalogSource =
    'Fixture catalog checked against the TPWD fixture guide '
    '(https://tpwd.texas.gov/fixture/guide/) and form PWD-0 '
    '(https://tpwd.texas.gov/fixture/pwd-0.pdf), retrieved 2026-11-25.';

final fixtureCatalog = Catalog(
  version: 1,
  updated: '2026-11-25',
  source: fixtureCatalogSource,
  practices: const [],
);

final fixtureLayers = BaseLayers(
  format: 1,
  version: 1,
  layers: [
    BaseLayer(
      id: 'fixture',
      name: 'Fixture imagery',
      tileUrl: 'https://tiles.example/{z}/{y}/{x}',
      minZoom: 0,
      maxNativeZoom: 16,
      tileSize: 256,
      attribution: 'Fixture imagery credit',
      attributionUrl: 'https://tiles.example/credit',
      source: 'https://tiles.example/service?f=json',
      retrieved: DateTime.utc(2026, 11, 24),
    ),
  ],
);

/// The reference lines file's source (S04-17 AC9), on fixture data.
final fixtureReferenceLines = ReferenceLinesData(
  format: 1,
  version: 1,
  source: ReferenceSource(
    name: 'Fixture state and county lines',
    url: 'https://lines.example/2023/',
    retrieved: DateTime.utc(2026, 11, 23),
    license: 'Fixture terms',
  ),
  maxZoom: 10,
  counties: const [],
  lines: [],
);

/// The annual report form's file (S06-2 AC8), on fixture data.
final fixtureForm = FormDefinition(
  format: 1,
  version: 1,
  form: 'fixture',
  number: 'FIX 1',
  revision: '01/22',
  source: FormSource(
    name: 'Fixture agency: Fixture report',
    publisher: 'Fixture agency',
    title: 'Fixture report',
    code: 'FIX-1',
    url: 'https://forms.example/fixture.doc',
    sha256: 'a' * 64,
    retrieved: DateTime.utc(2026, 11, 22),
    credit: 'Information courtesy Fixture agency © 2022',
    terms: 'Fixture terms',
  ),
  logo: const FormLogo(
    asset: 'assets/forms/fixture.png',
    sha256: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
    width: 10,
    height: 10,
    from: 'Fixture picture',
    credit: 'Artwork courtesy Fixture agency © 2022',
  ),
  catalogNotOnForm: const [],
  parts: const [],
);

/// Pumps the About screen alone on fixture data, with [opener] for links.
/// Each `fail…` flag makes that file fail to load.
Future<void> pumpAbout(
  WidgetTester tester, {
  required FakeLinkOpener opener,
  bool failCounties = false,
  bool failEcoregions = false,
  bool failCatalog = false,
  bool failLayers = false,
  bool failReferenceLines = false,
  bool failForm = false,
}) async {
  Future<T> load<T>(bool fail, T value) => fail
      ? Future.error(const FormatException('broken'))
      : Future.value(value);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        countyDirectoryProvider.overrideWith(
          (ref) => load(failCounties, fixtureDirectory),
        ),
        ecoregionDataProvider.overrideWith(
          (ref) => load(failEcoregions, fixtureEcoregions),
        ),
        catalogProvider.overrideWith(
          (ref) => load(failCatalog, fixtureCatalog),
        ),
        baseLayersProvider.overrideWith(
          (ref) => load(failLayers, fixtureLayers),
        ),
        referenceLinesProvider.overrideWith(
          (ref) => load(failReferenceLines, fixtureReferenceLines),
        ),
        formDefinitionProvider.overrideWith(
          (ref) => load(failForm, fixtureForm),
        ),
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

// Changed on 2026-12-08 (S06-2 AC8): 5,600 px tall, as About has one more
// row (the annual report form), so the whole list is still built.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 5600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// The link button showing [url].
Finder linkButton(String url) => find.widgetWithText(TextButton, url);

/// The text of every [Text] in the screen's list, in order.
List<String> texts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: find.byType(ListView), matching: find.byType(Text)),
  ))
    ?text.data,
];

Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Opens the AppBar's overflow menu and taps "About".
Future<void> openAboutFromMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('About'));
  await tester.pumpAndSettle();
}

/// Pumps the whole app on a tall screen, with `base_layer.json` read from
/// disk so the test needs no asset I/O.
Future<void> pumpApp(WidgetTester tester, TestApp app) async {
  useTallScreen(tester);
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
}

/// The route the About screen is shown at.
String location(WidgetTester tester) =>
    GoRouterState.of(tester.element(find.byType(AboutScreen))).uri.toString();

void main() {
  group('Opening About (AC1)', () {
    testWidgets(
      'S03-20 AC1: the Properties tab\'s overflow menu has "About", which opens /about outside the shell',
      (tester) async {
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        await pumpApp(tester, app);
        await tester.tap(navTab('Properties'));
        await tester.pumpAndSettle();

        await openAboutFromMenu(tester);
        expect(find.byType(AboutScreen), findsOneWidget);
        expect(location(tester), '/about');
        expect(find.byType(NavigationBar), findsNothing);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('About'),
          ),
          findsOneWidget,
        );

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(AboutScreen), findsNothing);
        expect(find.byType(NavigationBar), findsOneWidget);
      },
    );

    testWidgets(
      'S03-20 AC1: Home\'s overflow menu has "About" beside "Property details" and "Reminders"',
      (tester) async {
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        await pumpApp(tester, app);

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        expect(find.text('Property details'), findsOneWidget);
        expect(find.text('Reminders'), findsOneWidget);
        expect(find.text('About'), findsOneWidget);
        await tester.tap(find.text('About'));
        await tester.pumpAndSettle();
        expect(find.byType(AboutScreen), findsOneWidget);
        expect(location(tester), '/about');
      },
    );

    testWidgets(
      'S03-20 AC1: with no property, Home\'s menu opens About, which works',
      (tester) async {
        final app = TestApp();
        await pumpApp(tester, app);
        // S09-10 (2026-12-21; I2): Home's first run is the welcome.
        expect(find.byKey(const ValueKey('home-welcome')), findsOneWidget);

        await openAboutFromMenu(tester);
        expect(find.byType(AboutScreen), findsOneWidget);
        expect(find.text('Wildlife Plan Tracker'), findsOneWidget);
        expect(find.text(formatAppVersion(appVersion)), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Name, version and "Important" (AC2)', () {
    testWidgets(
      'S04-29 AC3: About\'s imagery sentence reads "Map imagery you view or save is kept on this phone, up to 500 MB, until you clear it in Property details."',
      (tester) async {
        useTallScreen(tester);
        await pumpAbout(tester, opener: FakeLinkOpener());
        expect(
          find.text(
            'Map imagery you view or save is kept on this phone, up to '
            '500 MB, until you clear it in Property details.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Map imagery you view is'), findsNothing);
      },
    );

    testWidgets(
      'S03-20 AC2, S04-3 AC7: the app\'s name, its real version and exactly the seven "Important" paragraphs',
      (tester) async {
        useTallScreen(tester);
        await pumpAbout(tester, opener: FakeLinkOpener());

        expect(find.text('Wildlife Plan Tracker'), findsOneWidget);
        expect(find.text(formatAppVersion(appVersion)), findsOneWidget);
        // The real version, as pubspec.yaml gives it (AC4).
        expect(appVersion, isNot(isEmpty));

        final all = texts(tester);
        final start = all.indexOf('Important');
        final end = all.indexOf('Data sources');
        expect(start, greaterThan(0));
        expect(all.sublist(start + 1, end), [
          "Wildlife Plan Tracker isn't affiliated with or endorsed by the "
              'Texas Parks and Wildlife Department (TPWD).',
          "Using it doesn't guarantee that your appraisal district will "
              'approve your wildlife management plan, annual report or '
              'wildlife valuation.',
          'You are responsible for what you submit to your appraisal '
              "district. Check it against your plan, TPWD's guidelines and "
              "your district's requirements.",
          "The app doesn't give tax or legal advice.",
          'Showing or saving map imagery tells the imagery provider, the USGS '
              'National Map, roughly which area the map shows. Nothing else '
              'is sent.',
          // "view or save" since S04-29 AC3 (2026-12-04).
          'Map imagery you view or save is kept on this phone, up to 500 MB, '
              'until you clear it in Property details.',
          // S04-3 AC7: the address lookup's paragraph.
          'When you type an address with signal, it is sent to Google '
              "through this phone's address lookup, to suggest matching "
              'addresses. Nothing else is sent.',
          // S14-8 (O96, D98): what reading a scan sends comes last.
          'Reading a scan of your plan happens on your phone. It uses '
              "Google's text recognition, which sends Google usage "
              'statistics but never your plan.',
        ]);
        // "500 MB" follows the tile store's constant.
        expect(maxTileStoreBytes, 500 * 1000 * 1000);
      },
    );
  });

  group('Data sources (AC3)', () {
    testWidgets(
      'S03-20 AC3: each source from the files, with its name, "Retrieved <date>" and its links, in order',
      (tester) async {
        useTallScreen(tester);
        await pumpAbout(tester, opener: FakeLinkOpener());

        final all = texts(tester);
        expect(all.sublist(all.indexOf('Data sources') + 1), [
          'Fixture Comptroller directory',
          'Retrieved Nov 29, 2026',
          'https://comptroller.texas.gov/fixture/directory/',
          'Fixture guidelines 96-354',
          'Retrieved Nov 27, 2026',
          'https://comptroller.texas.gov/fixture/96-354.pdf',
          'Fixture TPWD planning guidelines',
          'Retrieved Nov 26, 2026',
          'https://tpwd.texas.gov/fixture/guidelines.pdf',
          fixtureCatalogSource,
          'Retrieved Nov 25, 2026',
          'https://tpwd.texas.gov/fixture/guide/',
          'https://tpwd.texas.gov/fixture/pwd-0.pdf',
          // Changed on 2026-12-08 (S06-2 AC8, D39): the annual report
          // form's row, from its file, after the catalog's: its name, its
          // publisher, its date, its link and its two credit lines.
          'Fixture report (FIX-1, 01/22) and TPWD\'s logo as the form prints '
              'it',
          'Fixture agency',
          'Retrieved Nov 22, 2026',
          'https://forms.example/fixture.doc',
          'Information courtesy Fixture agency © 2022',
          'Artwork courtesy Fixture agency © 2022',
          // Changed on 2026-12-23 (S14-4, Q304): the plan form's row, from
          // the app's own file, after the report form's: its wording is
          // carried as data to read filled copies by.
          'Wildlife Management Plan (PWD-885, 07/08)',
          'Texas Parks and Wildlife Department',
          'Retrieved Dec 8, 2026',
          'https://tpwd.texas.gov/publications/pwdforms/media/'
              'pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.doc',
          'Information courtesy Texas Parks and Wildlife Department © 2008',
          'Fixture imagery credit',
          'Retrieved Nov 24, 2026',
          'https://tiles.example/credit',
          'https://tiles.example/service?f=json',
          // Changed on 2026-12-05 (S04-17 AC9, D39): the state outline and
          // county lines' row, from its file, after the imagery's.
          'Fixture state and county lines',
          'Retrieved Nov 23, 2026',
          'https://lines.example/2023/',
          // S04-6 AC9: the map icons' credits end the list, with no date;
          // S04-6 AC10: the "Licenses" row follows.
          'Map icons by Delapouite, Lorc, Caro Asercion, Sbed and Skoll, '
              'game-icons.net, CC BY 3.0',
          'https://game-icons.net/',
          'https://creativecommons.org/licenses/by/3.0/',
          'Map icons by Pictogrammers, Material Design Icons, Apache 2.0',
          'https://pictogrammers.com/library/mdi/',
          'https://www.apache.org/licenses/LICENSE-2.0',
          'Licenses',
        ]);
      },
    );

    testWidgets('S03-20 AC3: a link opens through openLink\'s opener', (
      tester,
    ) async {
      useTallScreen(tester);
      final opener = FakeLinkOpener();
      await pumpAbout(tester, opener: opener);

      for (final url in [
        'https://comptroller.texas.gov/fixture/directory/',
        'https://tpwd.texas.gov/fixture/guidelines.pdf',
        'https://tpwd.texas.gov/fixture/pwd-0.pdf',
        'https://tiles.example/credit',
      ]) {
        await tester.tap(linkButton(url));
        await tester.pumpAndSettle();
      }
      expect(opener.opened, [
        Uri.parse('https://comptroller.texas.gov/fixture/directory/'),
        Uri.parse('https://tpwd.texas.gov/fixture/guidelines.pdf'),
        Uri.parse('https://tpwd.texas.gov/fixture/pwd-0.pdf'),
        Uri.parse('https://tiles.example/credit'),
      ]);
    });

    testWidgets(
      'S03-20 AC3: offline, a link shows openLink\'s offline message',
      (tester) async {
        useTallScreen(tester);
        final opener = FakeLinkOpener()..result = LinkOpenResult.offline;
        await pumpAbout(tester, opener: opener);

        await tester.tap(linkButton('https://tiles.example/credit'));
        await tester.pumpAndSettle();
        expect(find.text(LinkMessages.offline), findsOneWidget);
        expect(find.text(LinkMessages.copyLink), findsOneWidget);
      },
    );

    testWidgets(
      'S03-20 AC3: a file that can\'t be loaded says so in its row; the others still show',
      (tester) async {
        useTallScreen(tester);
        await pumpAbout(
          tester,
          opener: FakeLinkOpener(),
          failCounties: true,
          failCatalog: true,
        );
        expect(
          find.text("The county list couldn't be loaded."),
          findsOneWidget,
        );
        expect(
          find.text("The practice catalog couldn't be loaded."),
          findsOneWidget,
        );
        expect(find.text('Fixture guidelines 96-354'), findsOneWidget);
        expect(find.text('Fixture imagery credit'), findsOneWidget);
      },
    );

    testWidgets(
      'S03-20 AC3: an ecoregion list or imagery file that can\'t be loaded says so in its row; the others still show',
      (tester) async {
        useTallScreen(tester);
        await pumpAbout(
          tester,
          opener: FakeLinkOpener(),
          failEcoregions: true,
          failLayers: true,
        );
        expect(
          find.text("The ecoregion list couldn't be loaded."),
          findsOneWidget,
        );
        expect(
          find.text("The map imagery source couldn't be loaded."),
          findsOneWidget,
        );
        expect(find.text('Fixture Comptroller directory'), findsOneWidget);
        expect(find.text(fixtureCatalogSource), findsOneWidget);
      },
    );

    testWidgets(
      'S03-20 AC3: with the bundled files, the rows show the Comptroller\'s directory, the ecoregion sources, the catalog\'s TPWD documents and the USGS credit',
      (tester) async {
        final app = TestApp();
        await pumpApp(tester, app);
        await openAboutFromMenu(tester);

        final directory = diskCountyDirectory();
        expect(find.text(directory.source.name), findsOneWidget);
        expect(find.text(directory.source.url), findsOneWidget);
        expect(
          find.textContaining('USGS The National Map: Orthoimagery'),
          findsOneWidget,
        );
        expect(
          find.text(
            'https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Texas Parks and Wildlife'), findsWidgets);
        expect(find.textContaining('Retrieved '), findsWidgets);
        expect(find.textContaining("couldn't be loaded"), findsNothing);
      },
    );
  });

  group('Accessibility (AC5)', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'S03-20 AC5: About meets the tap-target and contrast guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          useTallScreen(tester);
          await pumpAbout(tester, opener: FakeLinkOpener());
          await expectGuidelines(tester, 'About');
        },
      );

      testWidgets(
        'S03-20 AC5: About scrolls on a 320 x 568 screen to its last link (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          tester.view.physicalSize = const Size(640, 1136);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          final opener = FakeLinkOpener();
          await pumpAbout(tester, opener: opener);
          expect(tester.takeException(), isNull);

          final last = linkButton('https://tiles.example/service?f=json');
          expect(last.hitTestable(), findsNothing);
          await tester.scrollUntilVisible(
            last,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(last);
          await tester.pumpAndSettle();
          expect(opener.opened, [
            Uri.parse('https://tiles.example/service?f=json'),
          ]);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
