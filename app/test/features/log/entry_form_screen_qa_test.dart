// QA's tests of the entry form (`entry_form_screen.dart`), filed by unit
// (T1). Helpers come only from `test/support/` (T2).
//
// QA Sprint 5 round 1 (2026-12-05), S05-19: the form's session (D42) and
// S04-47 AC1 after a saved entry, in the frame between the session's
// `leave()` and the route's pop.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';

/// A new form's position request that answers only when the test says.
class _HeldLocation implements EntryLocation {
  final answers = <Completer<LoggedFix?>>[];

  @override
  Future<LoggedFix?> request() {
    final answer = Completer<LoggedFix?>();
    answers.add(answer);
    return answer.future;
  }
}

String _payloadFor(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

FormGuards _guardsOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

Finder get _logForm => find.byType(EntryFormScreen, skipOffstage: false);

String _agendaOf(Property creek) =>
    '/schedule?propertyId=${creek.id}&month=2026-12';

/// Log work for Home Ranch's first practice, pushed over Home; Save
/// tapped and waiting for the position; then the position comes and the
/// write lands with no frame pumped, so the form has left (`leave()`) and
/// waits for the next frame to pop. Returns the registry.
Future<FormGuards> _savedNotYetPopped(
  WidgetTester tester,
  TestApp app,
  Property home,
  _HeldLocation location,
) async {
  await app.pump(tester);
  final practices = await app.plans.getSavedPractices(home.id);
  await pushTo(
    tester,
    AppRoutes.logPractice(practices.first.practiceKey, propertyId: home.id),
  );
  expect(_logForm, findsOneWidget);
  await tester.tap(find.widgetWithText(TextButton, 'Save'));
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  final guards = _guardsOf(tester);
  expect(guards.isSaving, isTrue, reason: 'Save waits for the position');
  location.answers.single.complete(null);
  for (var i = 0; i < 20 && guards.isSaving; i++) {
    await tester.idle();
  }
  expect(guards.isSaving, isFalse, reason: 'the save has ended');
  expect(_logForm, findsOneWidget, reason: 'not popped yet');
  expect(
    await app.entries.getForYear(home.id, 2026),
    hasLength(1),
    reason: 'the entry is written',
  );
  return guards;
}

/// Log work for Home Ranch's first practice, pushed over Home, with Notes
/// typed; Back, then "Discard": the discard runs and the form closes,
/// waiting for the next frame to pop (no frame is pumped after the tap).
/// Returns the registry.
Future<FormGuards> _discardedNotYetPopped(
  WidgetTester tester,
  TestApp app,
  Property home,
) async {
  await app.pump(tester);
  final practices = await app.plans.getSavedPractices(home.id);
  await pushTo(
    tester,
    AppRoutes.logPractice(practices.first.practiceKey, propertyId: home.id),
  );
  final notes = find.widgetWithText(TextFormField, 'Notes');
  await tester.ensureVisible(notes);
  await tester.pumpAndSettle();
  await tester.enterText(notes, 'Burned the east unit');
  await tester.pump();
  final guards = _guardsOf(tester);
  expect(guards.count, 1, reason: 'changed');
  await tester.pageBack();
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Discard'),
    ),
  );
  for (var i = 0; i < 20 && guards.count > 0; i++) {
    await tester.idle();
  }
  expect(guards.count, 0, reason: 'the form has closed');
  expect(_logForm, findsOneWidget, reason: 'not popped yet');
  return guards;
}

/// Home Ranch (current, the schedule plan) and Creek Place (Fence repair,
/// year-round), on 2026-12-10, with the position held.
Future<(TestApp, Property, Property, _HeldLocation)> _ranches() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  await app.addPlan(
    creek.id,
    practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
  );
  final location = _HeldLocation();
  app.entryLocation = location;
  return (app, home, creek, location);
}

void main() {
  group('QA S05-19 (round 1): a saved entry form between its leave() and '
      'its pop (S04-47 AC1)', () {
    testWidgets(
      'QA S05-19 (D05-1): Log work pushed over Home, saved after a wait for '
      'the position; an Agenda reminder tapped before the frame that pops '
      'the form is dropped, the form closes and Home shows',
      (tester) async {
        final (app, home, creek, location) = await _ranches();
        await _savedNotYetPopped(tester, app, home, location);
        app.notifications.tap(_payloadFor(_agendaOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing, reason: 'the form closed');
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
          reason: 'the dropped reminder makes nothing current',
        );
        expect(await app.entries.getForYear(home.id, 2026), hasLength(1));
      },
      skip: true, // D05-1
    );

    testWidgets('QA S05-19 (D05-1, as built): the same: the registry lets the '
        "reminder's route be pushed, and the form's pop closes it instead of "
        'the form: the saved form stays and Creek Place has become current; '
        "Back then closes the form onto Creek Place's Home", (tester) async {
      final (app, home, creek, location) = await _ranches();
      final guards = await _savedNotYetPopped(tester, app, home, location);
      expect(guards.mayPush, isTrue, reason: 'as built');
      app.notifications.tap(_payloadFor(_agendaOf(creek)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Agenda'), findsNothing, reason: 'popped at once');
      expect(_logForm, findsOneWidget, reason: 'the saved form stays');
      expect(appBarText('Log work'), findsOneWidget);
      expect(await app.entries.getForYear(home.id, 2026), hasLength(1));

      // Back closes it with no question: the session has left.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      // The Agenda's route made its property current before it was popped.
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
      expect(await app.entries.getForYear(home.id, 2026), hasLength(1));
    });
    testWidgets(
      'QA S05-19 (D05-1): Log work changed, Back and "Discard"; an Agenda '
      'reminder tapped before the frame that pops the form is dropped, the '
      'form closes and Home shows (S04-47 AC4, reading 2)',
      (tester) async {
        final (app, home, creek, _) = await _ranches();
        await _discardedNotYetPopped(tester, app, home);
        app.notifications.tap(_payloadFor(_agendaOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing, reason: 'the form closed');
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
        );
        expect(await app.entries.getForYear(home.id, 2026), isEmpty);
      },
      skip: true, // D05-1
    );

    testWidgets("QA S05-19 (D05-1, as built): the same after Back's "
        "\"Discard\": the reminder's route is pushed and popped in the "
        "form's place; the discarded form stays, Back closes it at once, and "
        'Creek Place has become current', (tester) async {
      final (app, home, creek, _) = await _ranches();
      final guards = await _discardedNotYetPopped(tester, app, home);
      expect(guards.mayPush, isTrue, reason: 'as built');
      app.notifications.tap(_payloadFor(_agendaOf(creek)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Agenda'), findsNothing, reason: 'popped at once');
      expect(appBarText('Log work'), findsOneWidget, reason: 'stays');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await app.entries.getForYear(home.id, 2026), isEmpty);
    });
  });
}
