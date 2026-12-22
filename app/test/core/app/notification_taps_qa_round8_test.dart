// QA round 8, S03-5 AC8: tapping a notification while the app shows other
// screens (another tab, a pushed screen, an open form), two taps in a row,
// a cold start from a chore's notification, and a report reminder's route
// (S03-1's screen, not built yet). The phone's notifications are a fake
// (TestApp.notifications); a tap while the app runs in the foreground and
// one while it is in the background both reach the app through the
// plugin's response callback, the fake's `tap`.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';

import '../../features/log/log_work_test.dart' show saveForm, storedEntries;
import '../../support/discard_helpers.dart';
import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';

String _payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

/// Home Ranch (current, the schedule plan) and Creek Place (Fence repair,
/// year-round), on 2026-12-10.
Future<(TestApp, Property, Property, PlannedPractice)> _ranches() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  final (_, [fence]) = await app.addPlan(
    creek.id,
    practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
  );
  return (app, home, creek, fence);
}

String _agendaRoute(Property p) => '/schedule?propertyId=${p.id}&month=2026-12';

String _choreRoute(Property p, PlannedPractice practice) =>
    AppRoutes.logPractice(
      practice.practiceKey,
      propertyId: p.id,
      dateToday: true,
    );

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('QA S03-5 AC8: taps over other screens', () {
    testWidgets('QA S03-5 AC8: a tap while the Entries tab shows opens the '
        'Agenda over it, and Back returns to Entries', (tester) async {
      useTallScreen(tester);
      final (app, _, creek, _) = await _ranches();
      await app.pump(tester);
      await _tapTab(tester, 'Entries');
      expect(appBarText('Entries'), findsOneWidget);

      app.notifications.tap(_payload(_agendaRoute(creek)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Agenda'), findsOneWidget);
      expect(find.text('Fence repair'), findsWidgets);
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(appBarText('Entries'), findsOneWidget);
    });

    testWidgets('QA S03-5 AC8: a tap while a pushed screen (Reminders) is '
        'open opens the log form over it; Back returns to Reminders', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, creek, fence) = await _ranches();
      await app.pump(tester);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();
      expect(appBarText('Reminders'), findsOneWidget);

      app.notifications.tap(_payload(_choreRoute(creek, fence)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Fence repair'), findsWidgets);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(appBarText('Reminders'), findsOneWidget);
    });

    testWidgets('QA S03-5 AC8: a chore form saved over Reminders returns '
        'there with no "Entry saved" on Home, and saves for its property', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, creek, fence) = await _ranches();
      await app.pump(tester);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reminders'));
      await tester.pumpAndSettle();

      app.notifications.tap(_payload(_choreRoute(creek, fence)));
      await tester.pumpAndSettle();
      await saveForm(tester);
      expect(appBarText('Reminders'), findsOneWidget);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(saved.practiceKey, fence.practiceKey);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Entry saved'), findsNothing);
    });

    testWidgets('QA S03-5 AC8: two notifications tapped in a row stack; Back '
        'unwinds them to Home', (tester) async {
      useTallScreen(tester);
      final (app, home, creek, fence) = await _ranches();
      await app.pump(tester);
      app.notifications.tap(_payload(_agendaRoute(home)));
      await tester.pumpAndSettle();
      expect(appBarText('Agenda'), findsOneWidget);
      app.notifications.tap(_payload(_choreRoute(creek, fence)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Log work'), findsOneWidget);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(appBarText('Agenda'), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
    });

    testWidgets('QA S03-5 AC8: the same Agenda notification tapped twice '
        'opens two Agendas without an error', (tester) async {
      useTallScreen(tester);
      final (app, home, _, _) = await _ranches();
      await app.pump(tester);
      final payload = _payload(_agendaRoute(home));
      app.notifications.tap(payload);
      await tester.pumpAndSettle();
      app.notifications.tap(payload);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Agenda'), findsOneWidget);
    });
  });

  group('QA S03-5 AC8: a cold start from a chore\'s notification', () {
    testWidgets('QA S03-5 AC8: the launch payload opens the log form dated '
        'today; Save shows "Entry saved" on Home, for the chore\'s property', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, creek, fence) = await _ranches();
      app.notifications.launch = _payload(_choreRoute(creek, fence));
      await app.pump(tester);
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Fence repair'), findsWidgets);
      expect(find.byType(BackButton), findsOneWidget);
      await saveForm(tester);
      expect(find.text('Entry saved'), findsOneWidget);
      expect(appBarText('Creek Place'), findsOneWidget);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(saved.startDate, DateTime.utc(2026, 12, 10));
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);
    });

    testWidgets('QA S03-5 AC8: a launch payload for a deleted property '
        'leaves the app on Home for the current one', (tester) async {
      useTallScreen(tester);
      final (app, _, creek, fence) = await _ranches();
      await (app.db.update(app.db.properties)
            ..where((p) => p.id.equals(creek.id)))
          .write(PropertiesCompanion(deletedAt: Value(DateTime.utc(2026))));
      app.notifications.launch = _payload(_choreRoute(creek, fence));
      await app.pump(tester);
      expect(tester.takeException(), isNull);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await storedEntries(app), isEmpty);
    });
  });

  group('QA S03-5 AC8: a custom chore tapped while a form is open', () {
    // Updated for S04-19 (D31, 2026-12-04): observation 121 is fixed, so
    // the tap asks "Discard changes?" first; "Discard" goes on as before.
    testWidgets('QA S03-5 AC8 (observation 121, S04-19): /home?'
        'propertyId=B asks "Discard changes?" over an open log form with '
        'typed notes; "Discard" replaces the stack and closes it', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, home, creek, _) = await _ranches();
      final homePractices = await app.plans.getSavedPractices(home.id);
      await app.pump(tester);
      unawaited(
        routerOf(tester).push(
          AppRoutes.logPractice(
            homePractices.first.practiceKey,
            propertyId: home.id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      final notes = find.widgetWithText(TextField, 'Notes');
      await tester.ensureVisible(notes);
      await tester.enterText(notes, 'Half done, back tomorrow');
      await tester.pump();

      app.notifications.tap(_payload('/home?propertyId=${creek.id}'));
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      await discardChanges(tester);
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(appBarText('Log work'), findsNothing);
      expect(find.text('Half done, back tomorrow'), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(await storedEntries(app), isEmpty);
    });
  });

  // Updated at the merge with S03-1 (2026-12-01): the route now opens
  // S03-1's Property details screen instead of "Page not found".
  group('QA S03-5: a report reminder\'s route (S03-1)', () {
    testWidgets('QA S03-5 (for S03-1): /properties/<id> is pushed and shows '
        'Property details with a way back', (tester) async {
      useTallScreen(tester);
      final (app, home, _, _) = await _ranches();
      await app.pump(tester);
      app.notifications.tap(_payload('/properties/${home.id}'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Page not found'), findsNothing);
      // Property details is titled with the property's name and lists its
      // fields (S03-1 AC4). 2026-12-21 (S09-3, R1): in cards, the unset
      // ones behind each card's "Add …" link.
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(find.text('Land'), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(appBarText('Home Ranch'), findsOneWidget);
    });
  });
}
