// S03-5 AC8: a tapped notification, or the one that started the app, opens
// its route. The phone's notifications are a fake (TestApp.notifications).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';

import '../../features/log/log_work_test.dart'
    show dateText, saveForm, storedEntries;
import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';

/// A notification's payload for [route], as the scheduler stores it.
String payloadFor(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

/// Home Ranch (current, the schedule plan) and Creek Place (Nest box setup,
/// Jan–Feb, and Fence repair, year-round), on 2026-12-10.
Future<(TestApp, Property, Property, PlannedPractice)> _twoProperties() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  final (_, [_, fence]) = await app.addPlan(
    creek.id,
    practices: [
      windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
      windowed('Fence repair', Activity.habitatControl, 1, 12),
    ],
  );
  return (app, home, creek, fence);
}

void main() {
  group('S03-5 AC8: tapping a notification opens its route', () {
    testWidgets('S03-5 AC8: the monthly notification\'s route opens B\'s '
        'Agenda for December 2026, over Home', (tester) async {
      useTallScreen(tester);
      final (app, _, creek, _) = await _twoProperties();
      await app.pump(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);

      app.notifications.tap(
        payloadFor('/schedule?propertyId=${creek.id}&month=2026-12'),
      );
      await tester.pumpAndSettle();
      expect(appBarText('Agenda'), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('January 2027'), findsOneWidget);
      expect(find.text('Fence repair'), findsWidgets);
      expect(find.text('Prescribed burning'), findsNothing);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);

      // Pushed over Home: the AppBar's back button leads to Home, now B's.
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('S03-5 AC8: the notification that started the app opens its '
        'route after the first frame', (tester) async {
      useTallScreen(tester);
      final (app, _, creek, _) = await _twoProperties();
      app.notifications.launch = payloadFor(
        '/schedule?propertyId=${creek.id}&month=2026-12',
      );
      await app.pump(tester);
      expect(appBarText('Agenda'), findsOneWidget);
      expect(find.text('December 2026'), findsOneWidget);
      expect(locationOf(tester), contains('propertyId=${creek.id}'));
      expect(app.notifications.launch, isNull, reason: 'taken once');

      // System Back leads to Home rather than closing the app (obs. 61).
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('S03-5 AC8: a practice chore\'s route opens the log form for '
        'that practice with today\'s date, and its save shows "Entry saved" '
        'on Home', (tester) async {
      useTallScreen(tester);
      final (app, _, creek, fence) = await _twoProperties();
      await app.pump(tester);

      // The route S03-3 plans for a chore linked to Fence repair.
      final route = AppRoutes.logPractice(
        fence.practiceKey,
        propertyId: creek.id,
        dateToday: true,
      );
      expect(
        route,
        '/log/new?propertyId=${creek.id}&practiceKey=${fence.practiceKey}'
        '&date=today',
      );
      app.notifications.tap(payloadFor(route));
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Fence repair'), findsWidgets);
      expect(dateText(tester, 'Date'), 'Dec 10, 2026');
      expect(find.byType(BackButton), findsOneWidget, reason: 'obs. 61');

      await saveForm(tester);
      final saved = (await storedEntries(app)).single;
      expect(saved.propertyId, creek.id);
      expect(saved.practiceKey, fence.practiceKey);
      expect(saved.startDate, DateTime.utc(2026, 12, 10));
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.text('Entry saved'), findsOneWidget, reason: 'obs. 60');
    });

    testWidgets('S03-5 AC8: Back from the chore\'s form leads to the screen '
        'under it, with nothing saved', (tester) async {
      useTallScreen(tester);
      final (app, _, creek, fence) = await _twoProperties();
      await app.pump(tester);
      app.notifications.tap(
        payloadFor(
          AppRoutes.logPractice(
            fence.practiceKey,
            propertyId: creek.id,
            dateToday: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(appBarText('Log work'), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await storedEntries(app), isEmpty);
      expect(find.text('Entry saved'), findsNothing);
    });

    testWidgets('S03-5 AC8: a custom chore\'s route /home?propertyId=B makes '
        'B current and shows Home, each time it is tapped', (tester) async {
      useTallScreen(tester);
      final (app, home, creek, _) = await _twoProperties();
      await app.pump(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);

      final route = '/home?propertyId=${creek.id}';
      app.notifications.tap(payloadFor(route));
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), creek.id);

      // The user switches back to A; the same notification route again
      // makes B current again.
      await app.setLastProperty(home.id);
      await tester.pumpAndSettle();
      expect(appBarText('Home Ranch'), findsOneWidget);
      app.notifications.tap(payloadFor(route));
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('S03-5 AC8: a custom chore\'s route for a deleted or unknown '
        'property shows Home for the current one', (tester) async {
      final (app, _, _, _) = await _twoProperties();
      await app.pump(tester);
      app.notifications.tap(payloadFor('/home?propertyId=no-such-property'));
      await tester.pumpAndSettle();
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
    });

    testWidgets('S03-5 AC8: a payload with no route is ignored', (
      tester,
    ) async {
      final (app, _, _, _) = await _twoProperties();
      await app.pump(tester);
      app.notifications
        ..tap('')
        ..tap('not json')
        ..tap('{"route":"https://example.com/"}');
      await tester.pumpAndSettle();
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
    });
  });
}
