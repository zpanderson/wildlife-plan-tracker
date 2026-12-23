// QA, Sprint 3 round 5: S03-24 re-check after D03-40 (the "Log work" form
// keeps the year it opened with) and D03-41 (the form closes after Save
// however it was opened, and saves once), and QA observation 42 (the Entry
// screen follows "today").
//
// Local wall-clock times are turned into instants with `localAt`, so these
// tests read the same in UTC and with TZ=America/Chicago. The test in the
// "Central time" group uses fixed UTC instants and runs only in Central
// time.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';
import 'log_work_test.dart' show dateText, saveForm, storedEntries;

/// The UTC instant of a local wall-clock time.
DateTime localAt(int y, int m, int d, [int h = 0, int min = 0, int s = 0]) =>
    DateTime(y, m, d, h, min, s).toUtc();

final bool _central = Platform.environment['TZ'] == 'America/Chicago';

const _user = 'local:test-user';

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

/// Midnight passes while the app is in front: the midnight timer, set at
/// most a minute before, runs.
Future<void> _midnight(WidgetTester tester, TestApp app) async {
  app.now = localAt(2027, 1, 1, 0, 0, 5);
  await tester.pump(const Duration(minutes: 1, seconds: 5));
  await tester.pumpAndSettle();
}

/// The phone sleeps past New Year and the app resumes on Jan 3.
Future<void> _resumeDaysLater(WidgetTester tester, TestApp app) async {
  _pause(tester);
  app.now = localAt(2027, 1, 3, 8);
  await tester.pump();
  _resume(tester);
  await tester.pumpAndSettle();
}

typedef _Crossing = Future<void> Function(WidgetTester, TestApp);

const _crossings = <String, _Crossing>{
  'at midnight': _midnight,
  'on a resume days later': _resumeDaysLater,
};

/// A log entry repository whose writes can fail (with an [Exception], as
/// a disk error would) or wait for [gate].
class _GatedEntries extends LogEntryRepository {
  _GatedEntries(super.db, {required super.clock, required super.currentUserId});

  /// The number of writes that fail before one succeeds.
  int failures = 0;

  /// When set, each write waits for it.
  Completer<void>? gate;

  int adds = 0;
  int updates = 0;

  Future<void> _before() async {
    if (failures > 0) {
      failures--;
      throw Exception('disk full');
    }
    final wait = gate;
    if (wait != null) await wait.future;
  }

  @override
  Future<LogEntry> add(EntryFields fields) async {
    adds++;
    await _before();
    return super.add(fields);
  }

  @override
  Future<LogEntry> update(String id, EntryFields fields) async {
    updates++;
    await _before();
    return super.update(id, fields);
  }
}

/// Pumps the app with [entries] as the log entry repository.
Future<_GatedEntries> _pumpGated(WidgetTester tester, TestApp app) async {
  final entries = _GatedEntries(
    app.db,
    clock: app.clock,
    currentUserId: () async => _user,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        currentUserIdProvider.overrideWithValue(() async => _user),
        logEntryRepositoryProvider.overrideWithValue(entries),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return entries;
}

Finder get _save => find.widgetWithText(FilledButton, 'Save');

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_save).onPressed != null;

/// "Creek Place" (B) with a plan of "Nest box setup" (Jan–Feb window).
Future<(Property, PlannedPractice)> _creek(TestApp app, {int? endYear}) async {
  final creek = await app.addProperty('Creek Place');
  final (_, [nestBox]) = await app.addPlan(
    creek.id,
    endYear: endYear,
    practices: [windowed('Nest box setup', Activity.supplementalShelter, 1, 2)],
  );
  return (creek, nestBox);
}

void main() {
  group('QA S03-24 AC2 D03-40: the log form keeps its year', () {
    for (final MapEntry(key: moment, value: cross) in _crossings.entries) {
      testWidgets('QA S03-24 AC2 D03-40: a planned practice\'s form (plan with '
          'no end) crossing New Year $moment keeps its date and typing and '
          'saves the Dec 31, 2026 entry', (tester) async {
        useTallScreen(tester);
        final (app, _, [brush]) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
        ], now: localAt(2026, 12, 31, 23, 59, 30));
        await app.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
        expect(dateText(tester, 'Date'), 'Dec 31, 2026');
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '7');
        await tester.enterText(field('Notes'), 'North pasture');

        await cross(tester, app);
        expect(appBarText('Log work'), findsOneWidget);
        expect(dateText(tester, 'Date'), 'Dec 31, 2026');
        expect(find.text('North pasture'), findsOneWidget);
        await saveForm(tester);
        expect(tester.takeException(), isNull);
        final entry = (await storedEntries(app)).single;
        expect(entry.startDate, DateTime.utc(2026, 12, 31));
        expect(entry.amount, 7);
        expect(entry.notes, 'North pasture');
        expect(appBarText('Log work'), findsNothing);
      });

      testWidgets('QA S03-24 AC2 D03-40: a practice that version 2 drops from '
          'Jan 1, 2027 keeps its form $moment, and Save stores the Dec 31, 2026 '
          'entry under version 1', (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, spotlight]) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
          practiceFields('Spotlight counts', Activity.census),
        ], now: localAt(2026, 12, 31, 23, 59, 0));
        // Work logged, so the edit is saved as a new version (S02-12 AC7).
        await app.logWork(
          propertyId: property.id,
          practice: spotlight,
          date: DateTime.utc(2026, 12, 1),
          amount: 1,
        );
        final draft = await app.plans.startEdit(property.id);
        final copy = (await app.plans.getPractices(draft.id))
            .singleWhere((p) => p.practiceKey == brush.practiceKey);
        await app.plans.deletePractice(copy.id);
        final edit = await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2027, 1, 1),
          changeNote: 'Dropped brush',
        );
        expect(edit.inPlace, isFalse);
        await app.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
        expect(appBarText('Log work'), findsOneWidget);
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '9');

        await cross(tester, app);
        expect(
          find.text("This practice isn't in your plan for 2027."),
          findsNothing,
        );
        expect(appBarText('Log work'), findsOneWidget);
        expect(dateText(tester, 'Date'), 'Dec 31, 2026');
        await saveForm(tester);
        expect(tester.takeException(), isNull);
        final entry = (await storedEntries(app))
            .singleWhere((e) => e.practiceKey == brush.practiceKey);
        expect(entry.startDate, DateTime.utc(2026, 12, 31));
        expect(entry.amount, 9);
        expect(entry.planVersionId, brush.planVersionId);
        expect(appBarText('Log work'), findsNothing);
      });

      testWidgets('QA S03-24 AC2 D03-40: a date=today form (plan ending 2026) '
          'crossing New Year $moment saves the Dec 31, 2026 entry', (
        tester,
      ) async {
        useTallScreen(tester);
        final (app, _, [brush]) = await appWithPlan(
          [practiceFields('Brush management', Activity.habitatControl)],
          endYear: 2026,
          now: localAt(2026, 12, 31, 23, 59, 30),
        );
        await app.pump(tester);
        await pushTo(
          tester,
          AppRoutes.logPractice(brush.practiceKey, dateToday: true),
        );
        expect(dateText(tester, 'Date'), 'Dec 31, 2026');
        await typeANumber(tester);
        await tester.enterText(field('Acres'), '4');

        await cross(tester, app);
        expect(appBarText('Log work'), findsOneWidget);
        expect(dateText(tester, 'Date'), 'Dec 31, 2026');
        await saveForm(tester);
        expect(tester.takeException(), isNull);
        final entry = (await storedEntries(app)).single;
        expect(entry.startDate, DateTime.utc(2026, 12, 31));
        expect(entry.amount, 4);
      });

      testWidgets('QA S03-24 AC2 D03-40: unplanned work\'s form crossing New '
          'Year $moment keeps "What was done" and saves on Dec 31, 2026', (
        tester,
      ) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(
          [practiceFields('Brush management', Activity.habitatControl)],
          endYear: 2026,
          now: localAt(2026, 12, 31, 23, 59, 30),
        );
        await app.pump(tester);
        await pushTo(
          tester,
          AppRoutes.logUnplannedWork(Activity.erosionControl),
        );
        await tester.enterText(field('What was done'), 'Water bars');

        await cross(tester, app);
        expect(find.text('Water bars'), findsOneWidget);
        await saveForm(tester);
        expect(tester.takeException(), isNull);
        final entry = (await storedEntries(app)).single;
        expect(entry.startDate, DateTime.utc(2026, 12, 31));
        expect(entry.description, 'Water bars');
        expect(entry.activity, Activity.erosionControl);
      });

      testWidgets('QA S03-24 AC2 D03-40: "Edit entry" (plan ending 2026) '
          'crossing New Year $moment keeps the change and updates the Dec 31, '
          '2026 entry', (tester) async {
        useTallScreen(tester);
        final (app, property, [brush]) = await appWithPlan(
          [practiceFields('Brush management', Activity.habitatControl)],
          endYear: 2026,
          now: localAt(2026, 12, 31, 23, 59, 0),
        );
        final logged = await app.logWork(
          propertyId: property.id,
          practice: brush,
          date: DateTime.utc(2026, 12, 31),
          amount: 2,
        );
        await app.pump(tester);
        await pushTo(tester, AppRoutes.entry(logged.id));
        await pushTo(tester, AppRoutes.editEntry(logged.id));
        expect(appBarText('Edit entry'), findsOneWidget);
        await tester.enterText(field('Acres'), '6');

        await cross(tester, app);
        expect(appBarText('Edit entry'), findsOneWidget);
        expect(dateText(tester, 'Date'), 'Dec 31, 2026');
        await saveForm(tester);
        expect(tester.takeException(), isNull);
        final entry = (await storedEntries(app)).single;
        expect(entry.id, logged.id);
        expect(entry.amount, 6);
        expect(entry.startDate, DateTime.utc(2026, 12, 31));
        // Back on the Entry screen it came from.
        expect(appBarText('Edit entry'), findsNothing);
        expect(locationOf(tester), AppRoutes.entry(logged.id));
      });
    }

    testWidgets('QA S03-24 AC2 D03-40: after a resume on Jan 3, the date '
        'picker of a form opened on Dec 31 ends on Jan 3, 2027, and a picked '
        'Jan 2, 2027 is saved as picked (form and repository agree)', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, [brush]) = await appWithPlan([
        practiceFields('Brush management', Activity.habitatControl),
      ], now: localAt(2026, 12, 31, 23, 59, 30));
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      await _resumeDaysLater(tester, app);
      await tester.tap(find.byKey(const ValueKey('date-Date')));
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.lastDate, DateTime(2027, 1, 3));
      expect(picker.initialDate, DateTime(2026, 12, 31));
      // Forward to January, then the 2nd.
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(dateText(tester, 'Date'), 'Jan 2, 2027');
      await saveForm(tester);
      expect(tester.takeException(), isNull);
      expect(
        (await storedEntries(app)).single.startDate,
        DateTime.utc(2027, 1, 2),
      );
    });

    testWidgets('QA S03-24 AC2 D03-40: a form opened just after midnight on '
        'Jan 1, 2027, with the phone\'s clock then corrected back to Dec 31, '
        'refuses Save with "Date can\'t be in the future", as the repository '
        'would, and saves once the clock reaches Jan 1 again', (tester) async {
      useTallScreen(tester);
      final (app, property, [brush]) = await appWithPlan([
        practiceFields('Brush management', Activity.habitatControl),
      ], now: localAt(2027, 1, 1, 0, 0, 30));
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      expect(dateText(tester, 'Date'), 'Jan 1, 2027');
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '3');

      app.now = localAt(2026, 12, 31, 23, 58);
      await saveForm(tester);
      expect(tester.takeException(), isNull);
      expect(find.text("Date can't be in the future"), findsOneWidget);
      expect(await storedEntries(app), isEmpty);
      // The repository, at the same clock, refuses the same date.
      await expectLater(
        app.entries.add(
          EntryFields(
            propertyId: property.id,
            practiceKey: brush.practiceKey,
            activity: brush.activity,
            startDate: DateTime.utc(2027, 1, 1),
            amount: 3,
            unit: brush.unit,
          ),
        ),
        throwsArgumentError,
      );
      expect(await storedEntries(app), isEmpty);
      expect(_saveEnabled(tester), isTrue);

      app.now = localAt(2027, 1, 1, 0, 1);
      await saveForm(tester);
      expect(tester.takeException(), isNull);
      expect(
        (await storedEntries(app)).single.startDate,
        DateTime.utc(2027, 1, 1),
      );
    });
  });

  group('QA S03-24 AC2 D03-40: Central time', () {
    testWidgets('QA S03-24 AC2 D03-40 (Central): a form opened at 11:59 PM '
        'on Dec 31 (05:59 UTC on Jan 1) shows Dec 31, 2026, survives local '
        'midnight (06:00 UTC) and a resume on Jan 3, and saves Dec 31, 2026', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, [brush]) = await appWithPlan(
        [practiceFields('Brush management', Activity.habitatControl)],
        endYear: 2026,
        now: DateTime.utc(2027, 1, 1, 5, 59, 30),
      );
      await app.pump(tester);
      expect(appBarText('2026'), findsOneWidget);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '5');

      app.now = DateTime.utc(2027, 1, 1, 6, 0, 5);
      await tester.pump(const Duration(seconds: 35));
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      _pause(tester);
      app.now = DateTime.utc(2027, 1, 3, 14);
      _resume(tester);
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Dec 31, 2026');

      await saveForm(tester);
      expect(tester.takeException(), isNull);
      final entry = (await storedEntries(app)).single;
      expect(entry.startDate, DateTime.utc(2026, 12, 31));
      expect(entry.amount, 5);
      // Home under it has moved on to 2027.
      expect(appBarText('2027'), findsOneWidget);
    }, skip: !_central);
  });

  group('QA S03-24 AC2 (observation 42): the Entry screen follows today', () {
    testWidgets('QA S03-24 AC2: an Entry screen open at midnight on Dec 30 '
        'shows "Retired" once version 2 (from Dec 31) is in effect, with no '
        'loading frame and the same scroll position', (tester) async {
      useTallScreen(tester);
      final (app, property, [brush, _]) = await appWithPlan([
        practiceFields('Brush management', Activity.habitatControl),
        practiceFields('Spotlight counts', Activity.census),
      ], now: localAt(2026, 12, 30, 23, 59, 30));
      final logged = await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 12, 10),
        amount: 5,
      );
      final draft = await app.plans.startEdit(property.id);
      final copy = (await app.plans.getPractices(draft.id))
          .singleWhere((p) => p.practiceKey == brush.practiceKey);
      await app.plans.deletePractice(copy.id);
      final edit = await app.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 12, 31),
        changeNote: 'Dropped brush',
      );
      expect(edit.inPlace, isFalse);
      await _pumpGated(tester, app);
      await pushTo(tester, AppRoutes.entry(logged.id));
      expect(find.text('Brush management'), findsWidgets);
      expect(find.text('Retired'), findsNothing);
      final list = find.byType(Scrollable).last;
      final before = tester.state<ScrollableState>(list).position.pixels;

      app.now = localAt(2026, 12, 31, 0, 0, 5);
      await tester.pump(const Duration(seconds: 30));
      // Every frame until it settles: the details stay on screen.
      for (var i = 0; i < 20; i++) {
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Brush management'), findsWidgets);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(find.text('Retired'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.entry(logged.id));
      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable).last)
            .position
            .pixels,
        before,
      );
    });

    testWidgets('QA S03-24 AC2: an Entry screen for a Dec 31, 2026 entry '
        'crossing New Year (midnight, then a resume) never shows a loading '
        'frame and stays open', (tester) async {
      useTallScreen(tester);
      final (app, property, [brush]) = await appWithPlan(
        [practiceFields('Brush management', Activity.habitatControl)],
        endYear: 2026,
        now: localAt(2026, 12, 31, 23, 59, 30),
      );
      final logged = await app.logWork(
        propertyId: property.id,
        practice: brush,
        date: DateTime.utc(2026, 12, 31),
        amount: 5,
      );
      await _pumpGated(tester, app);
      await pushTo(tester, AppRoutes.entry(logged.id));
      final texts = _visibleTexts(tester);
      app.now = localAt(2027, 1, 1, 0, 0, 5);
      await tester.pump(const Duration(seconds: 30));
      for (var i = 0; i < 10; i++) {
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pump(const Duration(milliseconds: 16));
      }
      _pause(tester);
      app.now = localAt(2027, 1, 3, 8);
      _resume(tester);
      for (var i = 0; i < 10; i++) {
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(locationOf(tester), AppRoutes.entry(logged.id));
      // A past year's entry reads the same as before New Year.
      expect(_visibleTexts(tester), texts);
    });
  });

  group('QA S03-24 AC4 D03-41: Save once, then close', () {
    testWidgets('QA S03-24 AC4 D03-41: three taps while a slow save runs '
        'store one entry; Save is disabled from the first tap until the form '
        'closes (pushed form: back to Home)', (tester) async {
      useTallScreen(tester);
      final (app, _, added) = await scheduleApp();
      final entries = await _pumpGated(tester, app);
      entries.gate = Completer<void>();
      await pushTo(tester, AppRoutes.logPractice(added.first.practiceKey));
      await tester.tap(_save);
      await tester.pump();
      expect(_saveEnabled(tester), isFalse);
      await tester.tap(_save, warnIfMissed: false);
      await tester.tap(_save, warnIfMissed: false);
      await tester.pump();
      expect(_saveEnabled(tester), isFalse);
      entries.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(entries.adds, 1);
      expect(await storedEntries(app), hasLength(1));
      expect(appBarText('Log work'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(
        find.text('Entry saved'),
        findsNothing,
        reason: 'pushTo does not await the result as Home does',
      );
    });

    testWidgets('QA S03-24 AC4 D03-41: a triple tap on B\'s form opened with '
        'go (S03-5 AC8\'s route) stores one entry for B and opens B\'s Home', (
      tester,
    ) async {
      useTallScreen(tester);
      // QA round 9 (2026-12-18): the clock at 3 PM local time, so today is
      // Dec 10 in every zone (`dec10`, 3 PM UTC, is Dec 11 in
      // Australia/Sydney).
      final (app, home, _) = await scheduleApp(now: localMoment(2026, 12, 10));
      final (creek, nestBox) = await _creek(app);
      final entries = await _pumpGated(tester, app);
      entries.gate = Completer<void>();
      routerOf(tester).go(
        '/log/new?propertyId=${creek.id}'
        '&practiceKey=${nestBox.practiceKey}&date=today',
      );
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Nest box setup'), findsWidgets);
      for (var i = 0; i < 3; i++) {
        await tester.tap(_save, warnIfMissed: false);
      }
      await tester.pump();
      entries.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(entries.adds, 1);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(saved.startDate, DateTime.utc(2026, 12, 10));
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(appBarText(home.name), findsNothing);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });

    testWidgets('QA S03-24 AC4 D03-41: S03-5 AC8\'s route opened with push '
        'over A\'s Home stores one entry for B and goes back to Home, now '
        'showing B', (tester) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      final (creek, nestBox) = await _creek(app);
      await app.pump(tester);
      expect(appBarText(home.name), findsOneWidget);
      await pushTo(
        tester,
        '/log/new?propertyId=${creek.id}'
        '&practiceKey=${nestBox.practiceKey}&date=today',
      );
      expect(appBarText('Log work'), findsOneWidget);
      await tester.tap(_save);
      await tester.tap(_save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });

    for (final opened in ['push', 'go']) {
      testWidgets('QA S03-24 AC4 D03-41: a failed save (opened with $opened) '
          'shows "The entry couldn\'t be saved.", enables Save again, and the '
          'retry stores one entry and closes', (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await scheduleApp();
        final (creek, nestBox) = await _creek(app);
        final entries = await _pumpGated(tester, app);
        entries.failures = 1;
        final route = AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        );
        if (opened == 'push') {
          unawaited(routerOf(tester).push<Object?>(route));
        } else {
          routerOf(tester).go(route);
        }
        await tester.pumpAndSettle();
        await tester.enterText(field('How many times'), '2');
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text("The entry couldn't be saved."), findsOneWidget);
        expect(appBarText('Log work'), findsOneWidget);
        expect(_saveEnabled(tester), isTrue);
        expect(await storedEntries(app), isEmpty);
        expect(find.text('2'), findsOneWidget, reason: 'the typing stays');

        await tester.tap(_save);
        await tester.tap(_save, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(entries.adds, 2);
        final saved = (await storedEntries(app)).single;
        expect(saved.propertyId, creek.id);
        expect(saved.amount, 2);
        expect(appBarText('Log work'), findsNothing);
        expect(locationOf(tester), AppRoutes.home);
        expect(appBarText('Creek Place'), findsOneWidget);
      });
    }

    testWidgets('QA S03-24 AC4 D03-41: "Edit entry" opened with go, saved '
        'with nothing changed, writes nothing and opens Home for the '
        'entry\'s property', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      final (creek, nestBox) = await _creek(app);
      final logged = await app.logWork(
        propertyId: creek.id,
        practice: nestBox,
        date: DateTime.utc(2026, 12, 1),
        amount: 2,
      );
      final entries = await _pumpGated(tester, app);
      routerOf(tester).go(AppRoutes.editEntry(logged.id));
      await tester.pumpAndSettle();
      expect(appBarText('Edit entry'), findsOneWidget);
      await tester.tap(_save);
      await tester.tap(_save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(entries.updates, 1);
      final entry = (await storedEntries(app)).single;
      expect(entry.updatedAt, logged.updatedAt);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('QA S03-24 AC4 D03-41: "Edit entry" opened with go, with a '
        'failed save then a retry, updates the entry once and opens Home for '
        'its property', (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      final (creek, nestBox) = await _creek(app);
      final logged = await app.logWork(
        propertyId: creek.id,
        practice: nestBox,
        date: DateTime.utc(2026, 12, 1),
        amount: 2,
      );
      final entries = await _pumpGated(tester, app);
      entries.failures = 1;
      routerOf(tester).go(AppRoutes.editEntry(logged.id));
      await tester.pumpAndSettle();
      await tester.enterText(field('How many times'), '5');
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(find.text("The entry couldn't be saved."), findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      await tester.tap(_save);
      await tester.tap(_save, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(entries.updates, 2);
      expect((await storedEntries(app)).single.amount, 5);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('QA S03-24 AC4 D03-41: a form with validation errors keeps '
        'Save enabled, so it can be fixed and saved', (tester) async {
      useTallScreen(tester);
      final (app, _, added) = await scheduleApp();
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(added.first.practiceKey));
      await typeANumber(tester);
      await tester.enterText(field('Acres'), '-1');
      await saveForm(tester);
      expect(appBarText('Log work'), findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(await storedEntries(app), isEmpty);
      await tester.enterText(field('Acres'), '1');
      await saveForm(tester);
      expect((await storedEntries(app)).single.amount, 1);
      expect(appBarText('Log work'), findsNothing);
    });
  });

  group('QA S03-24 AC4 D03-60: a form under an outside route', () {
    testWidgets('QA S03-24 AC4 D03-60: A\'s unplanned-work form, under B\'s '
        'pushed log route (S03-5 AC8), still saves its entry for A', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, home, _) = await scheduleApp();
      final (creek, nestBox) = await _creek(app);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.erosionControl));
      await tester.enterText(field('What was done'), 'Water bars on A');

      // A notification for B is tapped and pushes B's form; it is saved.
      await pushTo(
        tester,
        AppRoutes.logPractice(
          nestBox.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      await saveForm(tester);
      expect(appBarText('Log work'), findsOneWidget, reason: "A's form");
      expect(find.text('Water bars on A'), findsOneWidget);

      await saveForm(tester);
      final unplanned = (await storedEntries(app))
          .singleWhere((e) => e.practiceKey == null);
      expect(unplanned.propertyId, home.id);
    });

    testWidgets('QA S03-24 AC4 D03-60: A\'s planned-practice form, under B\'s '
        'pushed log route, keeps what was typed', (tester) async {
      useTallScreen(tester);
      final (app, home, added) = await scheduleApp();
      final (creek, nestBox) = await _creek(app);
      await app.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(added.first.practiceKey));
      await tester.enterText(field('Notes'), 'Typed on A');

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
      expect(find.textContaining("isn't in your plan"), findsNothing);
      expect(find.text('Typed on A'), findsOneWidget);
      await saveForm(tester);
      final entry = (await storedEntries(app)).single;
      expect(entry.propertyId, home.id);
      expect(entry.practiceKey, added.first.practiceKey);
    });
  });
}

/// Every `Text` on screen, in tree order.
List<String?> _visibleTexts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
];
