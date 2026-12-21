import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';

import 'support/test_app.dart';

Future<void> pumpApp(WidgetTester tester) async {
  // Home reads the database since S01-7, so tests use an in-memory one.
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(newTestDatabase())],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The title of the AppBar that is currently on screen.
Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

void main() {
  testWidgets(
    'S01-1 AC4 (changed by S03-8 AC1): NavigationBar shows Home, Entries, Map and Properties with Home selected',
    (tester) async {
      await pumpApp(tester);

      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      final labels = bar.destinations
          .cast<NavigationDestination>()
          .map((d) => d.label)
          .toList();
      expect(labels, ['Home', 'Entries', 'Map', 'Properties']);
      expect(bar.selectedIndex, 0);
      expect(appBarTitle('Home'), findsOneWidget);
    },
  );

  testWidgets(
    'S01-1 AC5: tabs show Entries and Properties, and Home keeps its earlier state',
    (tester) async {
      await pumpApp(tester);

      // Give Home some navigation state: push a screen onto its own stack.
      final homeNavigator = Navigator.of(
        tester.element(find.byType(HomeScreen)),
      );
      homeNavigator.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              Scaffold(appBar: AppBar(title: const Text('Home detail'))),
        ),
      );
      await tester.pumpAndSettle();
      expect(appBarTitle('Home detail'), findsOneWidget);

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(appBarTitle('Entries'), findsOneWidget);
      expect(appBarTitle('Home detail'), findsNothing);
      expect(selectedTab(tester), 1);

      await tester.tap(navTab('Properties'));
      await tester.pumpAndSettle();
      expect(appBarTitle('Properties'), findsOneWidget);
      expect(appBarTitle('Entries'), findsNothing);
      // The fourth tab since S03-8 AC1 added Map before it.
      expect(selectedTab(tester), 3);

      await tester.tap(navTab('Home'));
      await tester.pumpAndSettle();
      expect(selectedTab(tester), 0);
      expect(appBarTitle('Home detail'), findsOneWidget);
      expect(appBarTitle('Properties'), findsNothing);

      // The same Home navigator (and its stack) survived the tab switches.
      expect(
        Navigator.of(
          tester.element(find.byType(HomeScreen, skipOffstage: false)),
        ),
        same(homeNavigator),
      );

      // Going back on the Home stack shows the Home screen underneath.
      homeNavigator.pop();
      await tester.pumpAndSettle();
      expect(appBarTitle('Home'), findsOneWidget);
    },
  );

  testWidgets('S01-1 AC6: light platform brightness gives a light theme', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester);

    final context = tester.element(find.byType(HomeScreen));
    expect(Theme.of(context).brightness, Brightness.light);
    expect(Theme.of(context).useMaterial3, isTrue);
  });

  testWidgets('S01-1 AC6: dark platform brightness gives a dark theme', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester);

    final context = tester.element(find.byType(HomeScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).useMaterial3, isTrue);
  });

  testWidgets(
    'S01-1 AC6: both themes are Material 3 from the same seed and follow the system',
    (tester) async {
      await pumpApp(tester);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(app.theme!.useMaterial3, isTrue);
      expect(app.darkTheme!.useMaterial3, isTrue);
      // 2026-12-21 (S08-1, Q288): the schemes are the seed's, with the
      // tertiary roles replaced by the advice amber; every other role is
      // still the seed's (test/core/app/app_theme_test.dart pins that).
      for (final (scheme, brightness) in [
        (app.theme!.colorScheme, Brightness.light),
        (app.darkTheme!.colorScheme, Brightness.dark),
      ]) {
        final seed = ColorScheme.fromSeed(
          seedColor: appSeedColor,
          brightness: brightness,
        );
        expect(scheme, appColorScheme(brightness));
        expect(scheme.brightness, brightness);
        expect(scheme.primary, seed.primary);
        expect(scheme.secondary, seed.secondary);
        expect(scheme.surface, seed.surface);
        expect(scheme.error, seed.error);
      }
      expect(app.theme!.materialTapTargetSize, MaterialTapTargetSize.padded);
    },
  );

  testWidgets(
    'S01-1 AC7: an unknown location shows Page not found and Go to Home opens Home',
    (tester) async {
      await pumpApp(tester);

      GoRouter.of(tester.element(find.byType(HomeScreen))).go('/nope');
      await tester.pumpAndSettle();

      expect(find.text('Page not found'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      final goHome = find.widgetWithText(FilledButton, 'Go to Home');
      expect(goHome, findsOneWidget);

      await tester.tap(goHome);
      await tester.pumpAndSettle();

      expect(find.text('Page not found'), findsNothing);
      expect(appBarTitle('Home'), findsOneWidget);
      expect(selectedTab(tester), 0);
    },
  );
}
