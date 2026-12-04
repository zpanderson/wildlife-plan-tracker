// QA round 16, S04-19 AC6 (triage R3.2): what a notification's Home route
// closes. `closeRootPopups` closes the root navigator's popups; a menu a
// tab opens on its own branch's navigator (Home's menu, the year menu)
// isn't on the root navigator (QA round 16, observation 61).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';

String _payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

void main() {
  testWidgets(
    'QA S04-19 AC6 (round 16 observation 61, as built): Home\'s menu, open '
    'on the Home branch\'s navigator, stays open over B\'s Home after a '
    'Home tap; choosing from it then acts on B',
    (tester) async {
      useTallScreen(tester);
      final (app, _, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      await app.addPlan(
        creek.id,
        practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
      );
      await app.pump(tester);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      expect(find.text('Reminders'), findsOneWidget);

      app.notifications.tap(_payload('/home?propertyId=${creek.id}'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      // The menu is still open, over B's Home.
      expect(find.text('Reminders'), findsOneWidget);
      final viewPlan = find.text('View plan');
      expect(viewPlan, findsOneWidget);
      await tester.tap(viewPlan);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Fence repair'), findsWidgets);
    },
  );
}
