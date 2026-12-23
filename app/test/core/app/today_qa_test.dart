// QA, Sprint 3 round 3: S03-24 AC2 ("today" moves on at midnight and on
// resume) and AC4 (outside routes name their property), through the app.
//
// Local wall-clock times are turned into instants with `localAt`, so these
// tests read the same in UTC and with TZ=America/Chicago. The tests in the
// "Central time" group use fixed UTC instants and run only in Central time.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/today.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../features/log/log_work_test.dart'
    show dateText, saveForm, storedEntries;
import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

/// The UTC instant of a local wall-clock time.
DateTime localAt(int y, int m, int d, [int h = 0, int min = 0, int s = 0]) =>
    DateTime(y, m, d, h, min, s).toUtc();

final bool _central = Platform.environment['TZ'] == 'America/Chicago';

/// The phone goes to the background, then comes back.
void _pause(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void _resume(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

Finder _yearMenuItem(int year) =>
    find.widgetWithText(PopupMenuItem<int>, '$year');

void main() {
  group('QA S03-24 AC2: today in the app', () {
    testWidgets('QA S03-24 AC2: Home resumed five days later, across New '
        'Year, shows 2027, and a new entry defaults to the new today', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, added) = await appWithPlan(
        fourPractices(),
        now: localAt(2026, 12, 29, 10),
      );
      await app.pump(tester);
      expect(appBarText('2026'), findsOneWidget);

      _pause(tester);
      app.now = localAt(2027, 1, 3, 9);
      await tester.pump();
      expect(appBarText('2026'), findsOneWidget);
      _resume(tester);
      await tester.pumpAndSettle();
      expect(appBarText('2027'), findsOneWidget);
      expect(appBarText('2026'), findsNothing);

      await pushTo(tester, AppRoutes.logPractice(added.first.practiceKey));
      expect(dateText(tester, 'Date'), 'Jan 3, 2027');
    });

    testWidgets('QA S03-24 AC2: a past year picked on Home stays picked at '
        'midnight on Dec 31, and the year menu then offers 2027', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(
        fourPractices(),
        startYear: 2025,
        now: localAt(2026, 12, 31, 23, 59, 50),
      );
      await app.pump(tester);
      await chooseYear(tester, 2025);
      expect(appBarText('2025'), findsOneWidget);

      app.now = localAt(2027, 1, 1, 0, 0, 5);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(appBarText('2025'), findsOneWidget);

      await tester.tap(yearButton());
      await tester.pumpAndSettle();
      expect(_yearMenuItem(2027), findsOneWidget);
      expect(_yearMenuItem(2026), findsOneWidget);
      expect(_yearMenuItem(2025), findsOneWidget);
    });

    testWidgets('QA S03-24 AC2: the midnight timer keeps going after a '
        'resume: Jan 1, then Jan 2 at the next midnight', (tester) async {
      var now = localAt(2026, 12, 31, 22);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [clockProvider.overrideWithValue(() => now)],
          child: const TodayUpdater(child: _TodayText()),
        ),
      );
      expect(find.text('2026-12-31'), findsOneWidget);
      _pause(tester);
      now = localAt(2027, 1, 1, 23, 59);
      _resume(tester);
      await tester.pump();
      expect(find.text('2027-01-01'), findsOneWidget);
      now = localAt(2027, 1, 2, 0, 0, 1);
      await tester.pump(const Duration(minutes: 1, seconds: 1));
      await tester.pump();
      expect(find.text('2027-01-02'), findsOneWidget);
    });
  });

  group('QA S03-24 AC2: the log form when today moves on', () {
    Future<(TestApp, String)> openFormAt(
      WidgetTester tester, {
      int? endYear,
      bool dateToday = false,
    }) async {
      useTallScreen(tester);
      final (app, _, added) = await appWithPlan(
        [practiceFields('Brush management', Activity.habitatControl)],
        endYear: endYear,
        now: localAt(2026, 12, 31, 23, 59, 30),
      );
      await app.pump(tester);
      final key = added.single.practiceKey;
      await pushTo(tester, AppRoutes.logPractice(key, dateToday: dateToday));
      expect(appBarText('Log work'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '12');
      await tester.enterText(field('Notes'), 'East pasture');
      return (app, key);
    }

    Future<void> expectDec31EntrySaved(TestApp app, WidgetTester tester) async {
      final entries = await storedEntries(app);
      expect(entries, hasLength(1), reason: 'the entry typed on Dec 31');
      expect(entries.single.startDate, DateTime.utc(2026, 12, 31));
      expect(entries.single.amount, 12);
      expect(entries.single.notes, 'East pasture');
      expect(appBarText('Log work'), findsNothing);
    }

    testWidgets('QA S03-24 AC2: a form left open over midnight on Dec 31 '
        '(plan from 2026, no end) keeps what was typed and saves a Dec 31, '
        '2026 entry', (tester) async {
      final (app, _) = await openFormAt(tester);
      app.now = localAt(2027, 1, 1, 0, 0, 5);
      await tester.pump(const Duration(seconds: 35));
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');
      await saveForm(tester);
      await expectDec31EntrySaved(app, tester);
    });

    testWidgets('QA S03-24 AC2 D03-40: a form left open over midnight on '
        'Dec 31 (plan ending 2026) keeps what was typed and saves a Dec 31, '
        '2026 entry', (tester) async {
      final (app, _) = await openFormAt(tester, endYear: 2026);
      app.now = localAt(2027, 1, 1, 0, 0, 5);
      await tester.pump(const Duration(seconds: 35));
      await tester.pumpAndSettle();
      expect(
        find.text("This practice isn't in your plan for 2027."),
        findsNothing,
      );
      expect(appBarText('Log work'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');
      await saveForm(tester);
      await expectDec31EntrySaved(app, tester);
    });

    testWidgets('QA S03-24 AC2: Save tapped just after midnight on Dec 31 '
        '(plan ending 2026, before the timer runs) saves the Dec 31, 2026 '
        'entry', (tester) async {
      final (app, _) = await openFormAt(tester, endYear: 2026);
      app.now = localAt(2027, 1, 1, 0, 0, 1);
      await saveForm(tester);
      await expectDec31EntrySaved(app, tester);
    });

    testWidgets('QA S03-24 AC2 D03-40: a form from the schedule '
        '(date=today) left open over midnight on Dec 31 (plan ending 2026) '
        'saves the Dec 31, 2026 entry', (tester) async {
      final (app, _) = await openFormAt(tester, endYear: 2026, dateToday: true);
      app.now = localAt(2027, 1, 1, 0, 0, 5);
      await tester.pump(const Duration(seconds: 35));
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      await saveForm(tester);
      await expectDec31EntrySaved(app, tester);
    });

    testWidgets('QA S03-24 AC2: the date picker opened after midnight '
        '(before the timer runs) ends at the new today', (tester) async {
      final (app, _) = await openFormAt(tester);
      app.now = localAt(2027, 1, 1, 0, 0, 1);
      await tester.tap(find.byKey(const ValueKey('date-Date')));
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.lastDate, DateTime(2027, 1, 1));
    });

    testWidgets('QA S03-24 AC2: with the clock set back a day while the form '
        'is open, Save shows "Date can\'t be in the future" and nothing is '
        'saved, as the repository would refuse it', (tester) async {
      final (app, _) = await openFormAt(tester);
      app.now = localAt(2026, 12, 30, 12);
      await saveForm(tester);
      expect(find.text("Date can't be in the future"), findsOneWidget);
      expect(appBarText('Log work'), findsOneWidget);
      expect(await storedEntries(app), isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S03-24 AC4: routes that name their property', () {
    testWidgets('QA S03-24 AC4: a route naming the current property opens '
        'its form and the property stays current', (tester) async {
      useTallScreen(tester);
      final (app, home, added) = await scheduleApp();
      await app.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(added.first.practiceKey, propertyId: home.id),
      );
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Prescribed burning'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
    });

    testWidgets('QA S03-24 AC4: unplanned work with propertyId=B is B\'s '
        'form, and its entry is saved for B', (tester) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      await app.addPlan(
        creek.id,
        practices: [
          windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
        ],
      );
      await app.pump(tester);
      await pushTo(
        tester,
        '/log/new?propertyId=${creek.id}'
        '&activity=${Activity.erosionControl.name}',
      );
      expect(appBarText('Log work'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      await tester.enterText(field('What was done'), 'Water bars');
      await saveForm(tester);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(saved.propertyId, isNot(home.id));
      expect(saved.activity, Activity.erosionControl);
    });

    testWidgets('QA S03-24 AC4: B\'s form with date=today is for today\'s '
        'year even when A showed a past year', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp(startYear: 2025);
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        startYear: 2025,
        practices: [
          windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
        ],
      );
      await app.pump(tester);
      await chooseYear(tester, 2025);
      await pushTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      expect(appBarText('Log work'), findsOneWidget);
      // QA Sprint 8 round 3 (2026-12-21): today as the clock reads in this
      // zone (test_dates.dart): `dec10` is Dec 11 in Sydney.
      expect(dateText(tester, 'Date'), localDateText(dec10));
    });

    testWidgets('QA S03-24 AC4 D03-41: B\'s form opened with go (as a '
        'notification opens it) saves one entry and then leaves the form', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      final (_, [nestBox]) = await app.addPlan(
        creek.id,
        practices: [
          windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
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
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await storedEntries(app), hasLength(1));
      expect(appBarText('Log work'), findsNothing);
    });

    testWidgets('QA S03-24 AC4: an unknown property id with no practice key '
        'still goes Home', (tester) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      await app.pump(tester);
      await goTo(tester, '/log/new?propertyId=nope');
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
    });
  });

  group('QA S03-24 AC2: Central time', () {
    testWidgets('QA S03-24 AC2 (Central): Home shows 2026 at 11:59 PM on '
        'Dec 31 (05:59 UTC on Jan 1) and 2027 after local midnight (06:00 '
        'UTC)', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await appWithPlan(
        fourPractices(),
        now: DateTime.utc(2027, 1, 1, 5, 59, 50),
      );
      await app.pump(tester);
      expect(appBarText('2026'), findsOneWidget);
      app.now = DateTime.utc(2027, 1, 1, 6, 0, 5);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(appBarText('2027'), findsOneWidget);
    }, skip: !_central);

    test('QA S03-24 AC2 (Central): the time to local midnight on Dec 31 '
        'and on the days the clocks change', () {
      // 11:59:50 PM CST on Dec 31.
      expect(
        untilLocalMidnight(() => DateTime.utc(2027, 1, 1, 5, 59, 50)),
        const Duration(seconds: 10),
      );
      // Clocks go forward on Mar 14, 2027 (a 23-hour day) and back on
      // Nov 7, 2027 (a 25-hour day).
      expect(
        untilLocalMidnight(() => localAt(2027, 3, 14)),
        const Duration(hours: 23),
      );
      expect(
        untilLocalMidnight(() => localAt(2027, 11, 7)),
        const Duration(hours: 25),
      );
    }, skip: _central ? null : 'Runs only with TZ=America/Chicago');
  });
}

/// Shows todayProvider's date as "yyyy-mm-dd".
class _TodayText extends ConsumerWidget {
  const _TodayText();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Directionality(
    textDirection: TextDirection.ltr,
    child: Text(ref.watch(todayProvider).toIso8601String().substring(0, 10)),
  );
}
