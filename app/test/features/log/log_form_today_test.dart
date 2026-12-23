// S03-24 follow-up (D03-40, D03-41, D03-60, QA observation 42): the "Log
// work" form keeps its year when "today" moves on and its property when
// another becomes current, closes after Save however it was opened, and
// saves once; the Entry screen's view follows "today".
//
// Local wall-clock times are turned into instants with `localAt`, so these
// tests read the same in UTC and with TZ=America/Chicago.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/today.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/features/log/entry_providers.dart';

import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import 'log_work_test.dart' show dateText, saveForm, storedEntries;

/// The UTC instant of a local wall-clock time.
DateTime localAt(int y, int m, int d, [int h = 0, int min = 0, int s = 0]) =>
    DateTime(y, m, d, h, min, s).toUtc();

/// The phone goes to the background.
void _pause(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

/// The phone comes back to the foreground.
void _resume(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  group('S03-24 AC2 D03-40: the log form keeps its year', () {
    testWidgets('S03-24 AC2 D03-40: a form open when the phone sleeps past '
        'New Year (plan ending 2026) keeps what was typed after the resume '
        'and saves the Dec 31, 2026 entry', (tester) async {
      useTallScreen(tester);
      final (app, _, [brush]) = await appWithPlan(
        [practiceFields('Brush management', Activity.habitatControl)],
        endYear: 2026,
        now: localAt(2026, 12, 31, 22),
      );
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '7');
      await tester.enterText(field('Notes'), 'North pasture');

      _pause(tester);
      app.now = localAt(2027, 1, 2, 8);
      _resume(tester);
      await tester.pumpAndSettle();

      expect(
        find.text("This practice isn't in your plan for 2027."),
        findsNothing,
      );
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('North pasture'), findsOneWidget);
      await saveForm(tester);
      final entry = (await storedEntries(app)).single;
      expect(entry.startDate, DateTime.utc(2026, 12, 31));
      expect(entry.amount, 7);
      expect(entry.notes, 'North pasture');
      expect(appBarText('Log work'), findsNothing);
    });

    testWidgets('S03-24 AC2 D03-40 and AC4 D03-41: B\'s form opened with go '
        'and date=today, left open over midnight on Dec 31 (B\'s plan ending '
        '2026), saves the Dec 31, 2026 entry for B and goes to B\'s Home', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp(
        now: localAt(2026, 12, 31, 23, 59, 30),
      );
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        endYear: 2026,
        practices: [
          practiceFields('Nest box setup', Activity.supplementalShelter),
        ],
      );
      await app.pump(tester);
      await goTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      expect(appBarText('Log work'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '3');

      app.now = localAt(2027, 1, 1, 0, 0, 5);
      await tester.pump(const Duration(seconds: 35));
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);

      await saveForm(tester);
      expect(tester.takeException(), isNull);
      final entry = (await storedEntries(app)).single;
      expect(entry.propertyId, creek.id);
      expect(entry.propertyId, isNot(home.id));
      expect(entry.startDate, DateTime.utc(2026, 12, 31));
      expect(entry.amount, 3);
      expect(appBarText('Log work'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
    });
  });

  group('S03-24 AC4 D03-41: the log form closes after Save, once', () {
    // A guard: the first tap disables Save before anything is awaited.
    testWidgets('S03-24 AC4 D03-41: Save tapped twice at once saves one '
        'entry', (tester) async {
      useTallScreen(tester);
      final (app, _, added) = await scheduleApp();
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(added.first.practiceKey));
      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.tap(save);
      await tester.tap(save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await storedEntries(app), hasLength(1));
      expect(appBarText('Log work'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
    });

    testWidgets('S03-24 AC4 D03-41: a form opened with go (as a notification '
        'opens it) can\'t save twice: Save tapped again after the first save '
        'finished stores nothing more', (tester) async {
      useTallScreen(tester);
      final (app, home, added) = await scheduleApp();
      await app.pump(tester);
      await goTo(
        tester,
        AppRoutes.logPractice(
          added.first.practiceKey,
          propertyId: home.id,
          dateToday: true,
        ),
      );
      final save = find.widgetWithText(FilledButton, 'Save');
      await tester.tap(save);
      await tester.pumpAndSettle();
      // Before the fix, the first save threw "There is nothing to pop" here
      // and left the form open; the test goes on to the second tap.
      final firstError = tester.takeException();
      if (save.evaluate().isNotEmpty) {
        await tester.tap(save, warnIfMissed: false);
        await tester.pumpAndSettle();
        tester.takeException();
      }
      expect(await storedEntries(app), hasLength(1));
      expect(firstError, isNull);
      expect(locationOf(tester), AppRoutes.home);
    });

    testWidgets('S03-24 AC4 D03-41: "Edit entry" opened with go for another '
        'property\'s entry closes after Save to Home for that property', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        practices: [
          practiceFields('Nest box setup', Activity.supplementalShelter),
        ],
      );
      final logged = await app.logWork(
        propertyId: creek.id,
        practice: nestBox,
        date: DateTime.utc(2026, 12, 1),
        amount: 2,
      );
      await app.pump(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await goTo(tester, AppRoutes.editEntry(logged.id));
      expect(appBarText('Edit entry'), findsOneWidget);
      await tester.enterText(field('Acres'), '4');
      await saveForm(tester);

      expect(tester.takeException(), isNull);
      final entry = (await storedEntries(app)).single;
      expect(entry.amount, 4);
      expect(appBarText('Edit entry'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(appBarText(home.name), findsNothing);
    });
  });

  group('S03-24 AC4 D03-60: the log form keeps its property', () {
    testWidgets('S03-24 AC4 D03-60: A\'s unplanned-work form opened with go, '
        'under B\'s pushed log route (which makes B current), saves for A '
        'and closes to A\'s Home', (tester) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        practices: [
          practiceFields('Nest box setup', Activity.supplementalShelter),
        ],
      );
      await app.pump(tester);
      // A's form, opened on its own (no property in the route: the current
      // one, A).
      await goTo(tester, AppRoutes.logUnplannedWork(Activity.erosionControl));
      await tester.enterText(field('What was done'), 'Water bars on A');

      // B's route is pushed on top and saved: B is now current.
      await pushTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      await saveForm(tester);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      expect(find.text('Water bars on A'), findsOneWidget);

      // A's form is saved: for A, and it can't pop, so A's Home opens.
      await saveForm(tester);
      expect(tester.takeException(), isNull);
      final entries = await storedEntries(app);
      final unplanned = entries.singleWhere((e) => e.practiceKey == null);
      expect(unplanned.propertyId, home.id);
      expect(unplanned.description, 'Water bars on A');
      expect(
        entries.singleWhere((e) => e.practiceKey != null).propertyId,
        creek.id,
      );
      expect(appBarText('Log work'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
      expect(appBarText(home.name), findsOneWidget);
    });

    // A guard: "Edit entry" takes its property from the saved entry.
    testWidgets('S03-24 AC4 D03-60: "Edit entry" for A\'s entry, under B\'s '
        'pushed log route, keeps its typing and updates A\'s entry', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, home, added) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        practices: [
          practiceFields('Nest box setup', Activity.supplementalShelter),
        ],
      );
      final logged = await app.logWork(
        propertyId: home.id,
        practice: added.first,
        date: DateTime.utc(2026, 12, 1),
        amount: 2,
      );
      await app.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(logged.id));
      await tester.enterText(field('Notes'), 'Edited on A');

      await pushTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(appBarText('Edit entry'), findsOneWidget);
      expect(find.text('Edited on A'), findsOneWidget);

      await saveForm(tester);
      expect(tester.takeException(), isNull);
      final entry = (await storedEntries(app)).single;
      expect(entry.id, logged.id);
      expect(entry.propertyId, home.id);
      expect(entry.notes, 'Edited on A');
      expect(appBarText('Edit entry'), findsNothing);
    });
  });

  group('S03-24 AC2 (QA observation 42): the Entry screen follows today', () {
    test('S03-24 AC2: the Entry screen\'s view is rebuilt when today moves '
        'on at New Year', () async {
      final (app, property, [brush]) = await appWithPlan([
        practiceFields('Brush management', Activity.habitatControl),
      ], now: localAt(2026, 12, 31, 23, 59));
      addTearDown(app.db.close);
      final logged = await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 12, 31),
        amount: 5,
      );
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final provider = entryViewProvider(logged.id);
      var builds = 0;
      container.listen(provider, (_, _) => builds++);
      for (var i = 0; i < 200; i++) {
        if (container.read(provider).hasValue) break;
        await Future<void>.delayed(Duration.zero);
      }
      expect(container.read(provider).requireValue?.entry.id, logged.id);

      builds = 0;
      app.now = localAt(2027, 1, 1, 0, 0, 1);
      container.read(todayProvider.notifier).refresh();
      await Future<void>.delayed(Duration.zero);
      expect(builds, greaterThan(0));
      expect(container.read(provider).requireValue?.entry.id, logged.id);
    });
  });
}
