// QA probes for S01-1: per-tab stacks, redirects, unknown locations, live
// theme switching and the NFR-5 touch-target and contrast defaults.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entries_screen.dart';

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

Finder appBarTitle(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

int selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(NavigationBar)));

Future<void> tapTab(WidgetTester tester, String label) async {
  await tester.tap(navTab(label));
  await tester.pumpAndSettle();
}

Route<void> detailRoute(String title) => MaterialPageRoute<void>(
  builder: (_) => Scaffold(appBar: AppBar(title: Text(title))),
);

void main() {
  testWidgets('QA S01-1 AC5: Entries keeps its own stack, separate from Home', (
    tester,
  ) async {
    await pumpApp(tester);

    await tapTab(tester, 'Entries');
    final entriesNavigator = Navigator.of(
      tester.element(find.byType(EntriesScreen)),
    );
    final homeNavigator = Navigator.of(
      tester.element(find.byType(HomeScreen, skipOffstage: false)),
    );
    expect(entriesNavigator, isNot(same(homeNavigator)));

    entriesNavigator.push(detailRoute('Entries detail'));
    await tester.pumpAndSettle();
    expect(appBarTitle('Entries detail'), findsOneWidget);

    // Home is untouched by the push on Entries.
    await tapTab(tester, 'Home');
    expect(appBarTitle('Home'), findsOneWidget);
    expect(appBarTitle('Entries detail'), findsNothing);

    // Properties starts at its own first screen.
    await tapTab(tester, 'Properties');
    expect(appBarTitle('Properties'), findsOneWidget);

    // Back on Entries, the pushed screen is still on top.
    await tapTab(tester, 'Entries');
    expect(selectedTab(tester), 1);
    expect(appBarTitle('Entries detail'), findsOneWidget);
  });

  testWidgets(
    'QA S01-1 AC5: with a router sub-route, re-tapping the open tab returns to its first screen and other tabs keep theirs',
    (tester) async {
      // The app has no sub-routes yet, so this puts the production AppShell
      // and screens in a router of the same shape plus /home/detail.
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => AppShell(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRoutes.home,
                    builder: (_, _) => const HomeScreen(),
                    routes: [
                      GoRoute(
                        path: 'detail',
                        builder: (_, _) => Scaffold(
                          appBar: AppBar(title: const Text('Home detail')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRoutes.entries,
                    builder: (_, _) => const EntriesScreen(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRoutes.properties,
                    builder: (_, _) =>
                        const Scaffold(body: Text('Properties body')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      // HomeScreen reads the database since S01-7: give it an in-memory one.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(newTestDatabase())],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/home/detail');
      await tester.pumpAndSettle();
      expect(appBarTitle('Home detail'), findsOneWidget);

      // Switching away and back keeps the Home branch on its detail page.
      await tapTab(tester, 'Entries');
      await tapTab(tester, 'Home');
      expect(appBarTitle('Home detail'), findsOneWidget);

      // Tapping Home while it is open goes back to Home's first screen.
      await tapTab(tester, 'Home');
      expect(appBarTitle('Home detail'), findsNothing);
      expect(appBarTitle('Home'), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.home,
      );
    },
  );

  testWidgets('QA S01-1 AC4: the root location / redirects to Home', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapTab(tester, 'Properties');

    routerOf(tester).go('/');
    await tester.pumpAndSettle();

    expect(selectedTab(tester), 0);
    expect(appBarTitle('Home'), findsOneWidget);
  });

  testWidgets(
    'QA S01-1 AC7: unknown nested and deep locations also show Page not found',
    (tester) async {
      await pumpApp(tester);
      final router = routerOf(tester);

      for (final location in [
        '/home/nope',
        '/entries/123',
        '/Home',
        '/a/b/c',
      ]) {
        router.go(location);
        await tester.pumpAndSettle();
        expect(find.text('Page not found'), findsOneWidget, reason: location);
        expect(
          find.widgetWithText(FilledButton, 'Go to Home'),
          findsOneWidget,
          reason: location,
        );
        router.go(AppRoutes.home);
        await tester.pumpAndSettle();
        expect(appBarTitle('Home'), findsOneWidget, reason: location);
      }
    },
  );

  testWidgets(
    'QA S01-1 AC7: Go to Home from a bad location reached on Properties selects Home',
    (tester) async {
      await pumpApp(tester);
      await tapTab(tester, 'Properties');

      routerOf(tester).go('/nope');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Go to Home'));
      await tester.pumpAndSettle();

      expect(selectedTab(tester), 0);
      expect(appBarTitle('Home'), findsOneWidget);
      expect(appBarTitle('Properties'), findsNothing);
    },
  );

  testWidgets(
    'QA S01-1 AC6: the theme follows a platform brightness change while running',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpApp(tester);
      expect(
        Theme.of(tester.element(find.byType(HomeScreen))).brightness,
        Brightness.light,
      );

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(HomeScreen))).brightness,
        Brightness.dark,
      );
      expect(
        Theme.of(tester.element(find.byType(HomeScreen))).colorScheme,
        // 2026-12-21 (S08-1, Q288): the seed's scheme with the advice amber
        // as its tertiary roles.
        appColorScheme(Brightness.dark),
      );
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S01-1 NFR-5: shell meets tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await pumpApp(tester);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        for (final label in ['Home', 'Entries', 'Map', 'Properties']) {
          final size = tester.getSize(
            find.ancestor(
              of: navTab(label),
              matching: find.byType(NavigationDestination),
            ),
          );
          expect(size.height, greaterThanOrEqualTo(48), reason: label);
          expect(size.width, greaterThanOrEqualTo(48), reason: label);
        }
        semantics.dispose();
      },
    );
  }
}
