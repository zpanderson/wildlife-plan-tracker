import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/today.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_list.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

/// The UTC instant of a local wall-clock time, so a test reads the same in
/// UTC and in Central time.
DateTime localAt(int y, int m, int d, [int h = 0, int min = 0, int s = 0]) =>
    DateTime(y, m, d, h, min, s).toUtc();

/// A container whose clock reads [now] each time it is called.
ProviderContainer clockContainer(DateTime Function() now) {
  final container = ProviderContainer(
    overrides: [clockProvider.overrideWithValue(now)],
  );
  addTearDown(container.dispose);
  return container;
}

/// The value of [provider] once its streams have delivered, kept alive by a
/// listener for the rest of the test.
Future<T> settled<T>(
  ProviderContainer container,
  ProviderListenable<AsyncValue<T>> provider,
) async {
  container.listen(provider, (_, _) {});
  for (var i = 0; i < 200; i++) {
    final AsyncValue<T> value = container.read(provider);
    if (value case AsyncError(:final error)) throw error;
    if (value.hasValue) return value.requireValue;
    await Future<void>.delayed(Duration.zero);
  }
  fail('$provider never had a value');
}

/// Shows todayProvider's date as "yyyy-mm-dd".
class _TodayText extends ConsumerWidget {
  const _TodayText();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return Text(today.toIso8601String().substring(0, 10));
  }
}

void main() {
  group('S03-24 AC2: todayProvider', () {
    test(
      'S03-24 AC2: gives the phone\'s local date as a date-only UTC value',
      () {
        // 9 pm on Nov 30 local is already Dec 1 in UTC in Texas.
        final container = clockContainer(() => localAt(2026, 11, 30, 21));
        expect(container.read(todayProvider), DateTime.utc(2026, 11, 30));
        expect(container.read(todayProvider).isUtc, isTrue);
      },
    );

    test('S03-24 AC2: reads the clock once, and again on refresh (resume and midnight)', () {
      var now = localAt(2026, 11, 30, 23, 59);
      final container = clockContainer(() => now);
      final seen = <DateTime>[];
      container.listen(todayProvider, (_, next) => seen.add(next));
      expect(container.read(todayProvider), DateTime.utc(2026, 11, 30));

      now = localAt(2026, 12, 1, 0, 1);
      // Nothing has asked yet: still the date it read.
      expect(container.read(todayProvider), DateTime.utc(2026, 11, 30));

      container.read(todayProvider.notifier).refresh();
      expect(container.read(todayProvider), DateTime.utc(2026, 12, 1));
      expect(seen, [DateTime.utc(2026, 12, 1)]);

      // A refresh on the same date tells no one.
      now = localAt(2026, 12, 1, 9);
      container.read(todayProvider.notifier).refresh();
      expect(seen, [DateTime.utc(2026, 12, 1)]);
    });

    test('S03-24 AC2: the time to the next local midnight', () {
      expect(
        untilLocalMidnight(() => localAt(2026, 11, 30, 23)),
        const Duration(hours: 1),
      );
      expect(
        untilLocalMidnight(() => localAt(2026, 12, 31, 23, 59, 30)),
        const Duration(seconds: 30),
      );
      expect(
        untilLocalMidnight(() => localAt(2026, 6, 1)),
        // A day, give or take an hour where the zone changes (none in June).
        const Duration(days: 1),
      );
    });
  });

  group('S03-24 AC2: the selected year follows today', () {
    test('S03-24 AC2: the current year follows New Year', () {
      var now = localAt(2026, 12, 31, 23, 59);
      final container = clockContainer(() => now);
      container.listen(selectedYearProvider, (_, _) {});
      expect(container.read(selectedYearProvider), 2026);

      now = localAt(2027, 1, 1, 0, 0, 1);
      container.read(todayProvider.notifier).refresh();
      expect(container.read(selectedYearProvider), 2027);
    });

    test('S03-24 AC2: a past year the user picked stays picked', () {
      var now = localAt(2027, 12, 31, 23, 59);
      final container = clockContainer(() => now);
      container.listen(selectedYearProvider, (_, _) {});
      container.read(selectedYearProvider.notifier).select(2026);

      now = localAt(2028, 1, 1, 0, 0, 1);
      container.read(todayProvider.notifier).refresh();
      expect(container.read(selectedYearProvider), 2026);
    });

    test('S03-24 AC2: the current year picked again follows too', () {
      var now = localAt(2026, 12, 31, 23, 59);
      final container = clockContainer(() => now);
      container.listen(selectedYearProvider, (_, _) {});
      container.read(selectedYearProvider.notifier)
        ..select(2025)
        ..select(2026);

      now = localAt(2027, 1, 1, 0, 0, 1);
      container.read(todayProvider.notifier).refresh();
      expect(container.read(selectedYearProvider), 2027);
    });
  });

  group('S03-24 AC2: the dashboard and the plan providers follow today', () {
    test('S03-24 AC2: at New Year, 2026 becomes a past year on the dashboard, the year list gains 2027, and the plan providers rebuild', () async {
      final app = TestApp(now: localAt(2026, 12, 31, 23, 59));
      addTearDown(app.db.close);
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      await app.addPlan(
        property.id,
        practices: [
          practiceFields('Brush management', Activity.habitatControl),
        ],
      );
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final key = (propertyId: property.id, year: 2026);

      await settled<List<Property>>(container, propertiesProvider);
      var dashboard = await settled<YearDashboard>(
        container,
        yearDashboardProvider(key),
      );
      expect(dashboard.threeOfSeven!.isCurrentYear, isTrue);
      expect(dashboard.threeOfSeven!.isPastYear, isFalse);
      await settled<YearPlanView>(container, yearPlanProvider(key));
      await settled<List<EntryRow>>(container, entryRowsProvider(key));
      var planBuilds = 0;
      var rowBuilds = 0;
      container
        ..listen(yearPlanProvider(key), (_, _) => planBuilds++)
        ..listen(entryRowsProvider(key), (_, _) => rowBuilds++);
      container.listen(selectableYearsProvider, (_, _) {});
      for (var i = 0; i < 50; i++) {
        if (container.read(selectableYearsProvider) != null) break;
        await Future<void>.delayed(Duration.zero);
      }
      expect(container.read(selectableYearsProvider), [2026]);
      expect(container.read(shownYearProvider), 2026);

      app.now = localAt(2027, 1, 1, 0, 0, 1);
      container.read(todayProvider.notifier).refresh();
      await Future<void>.delayed(Duration.zero);

      dashboard = container.read(yearDashboardProvider(key)).requireValue;
      expect(dashboard.threeOfSeven!.isCurrentYear, isFalse);
      expect(dashboard.threeOfSeven!.isPastYear, isTrue);
      expect(container.read(selectableYearsProvider), [2027, 2026]);
      expect(container.read(shownYearProvider), 2027);
      expect(planBuilds, greaterThan(0));
      expect(rowBuilds, greaterThan(0));
    });
  });

  group('S03-24 AC2: TodayUpdater', () {
    testWidgets('S03-24 AC2: today moves on at local midnight', (tester) async {
      var now = localAt(2026, 12, 31, 23, 59);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [clockProvider.overrideWithValue(() => now)],
          child: const TodayUpdater(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: _TodayText(),
            ),
          ),
        ),
      );
      expect(find.text('2026-12-31'), findsOneWidget);

      now = localAt(2026, 12, 31, 23, 59, 59);
      await tester.pump(const Duration(seconds: 59));
      expect(find.text('2026-12-31'), findsOneWidget);

      now = localAt(2027, 1, 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('2027-01-01'), findsOneWidget);

      // And again the next midnight, a day later.
      now = localAt(2027, 1, 2);
      await tester.pump(const Duration(days: 1));
      await tester.pump();
      expect(find.text('2027-01-02'), findsOneWidget);
    });

    testWidgets('S03-24 AC2: today is read again when the app resumes', (
      tester,
    ) async {
      var now = localAt(2026, 12, 31, 10);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [clockProvider.overrideWithValue(() => now)],
          child: const TodayUpdater(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: _TodayText(),
            ),
          ),
        ),
      );
      expect(find.text('2026-12-31'), findsOneWidget);

      // The phone slept past midnight; its timer didn't run.
      void moveTo(List<AppLifecycleState> states) {
        for (final state in states) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      moveTo(const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      now = localAt(2027, 1, 1, 8);
      await tester.pump();
      expect(find.text('2026-12-31'), findsOneWidget);

      moveTo(const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
      expect(find.text('2027-01-01'), findsOneWidget);
    });

    testWidgets(
      'S03-24 AC2: Home\'s year moves to the new year at midnight on Dec 31',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(
          fourPractices(),
          now: localAt(2026, 12, 31, 23, 59, 50),
        );
        await app.pump(tester);
        expect(appBarText('2026'), findsOneWidget);

        app.now = localAt(2027, 1, 1, 0, 0, 5);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        expect(appBarText('2027'), findsOneWidget);
        expect(appBarText('2026'), findsNothing);
      },
    );
  });
}
