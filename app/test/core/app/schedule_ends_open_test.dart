// S04-20 AC4: the app opened from the last notification schedules the next
// 90 days, as on any open, and the last notification moves to the new
// horizon's end. The phone's notifications are a fake (TestApp).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/planned_notification.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/schedule_ends.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import '../../support/test_app.dart';

void main() {
  testWidgets('S04-20 AC4: opened from the last notification, the app '
      'shows Home, schedules the next 90 days and moves the last '
      'notification to the new horizon\'s end', (tester) async {
    useTallScreen(tester);
    final (app, property, _) = await appWithPlan([
      practiceFields('Water bars', Activity.erosionControl),
    ], now: DateTime.utc(2026, 11, 29, 16));

    Future<void> start() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: const AppStartUp(child: WildlifePlanTrackerApp()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }

    Future<void> close() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    }

    /// Today + 90 days at 8:00 AM, on the phone's wall clock.
    DateTime horizonEndAt8() {
      final end = horizonEnd(wallClock(app.now.toLocal()), 90);
      return DateTime.utc(end.year, end.month, end.day, 8);
    }

    // An open on Nov 29 schedules the reminders and the last notification.
    await start();
    final first = app.notifications.held[scheduleEndsId]!;
    expect(first.fireAt, horizonEndAt8());
    await close();

    // The app isn't opened for 90 days. On the last day, the last
    // notification fires; everything before it has fired too, so the
    // phone holds nothing.
    app.now = app.notifications.instants[scheduleEndsId]!.add(
      const Duration(minutes: 5),
    );
    for (final id in [...app.notifications.held.keys]) {
      if (!app.notifications.instants[id]!.isAfter(app.now)) {
        app.notifications.held.remove(id);
        app.notifications.instants.remove(id);
      }
    }
    expect(app.notifications.held, isEmpty);

    // Its tap starts the app.
    app.notifications
      ..launch = first.payload
      ..clearCalls();
    await start();
    expect(app.notifications.launch, isNull, reason: 'taken');
    expect(locationOf(tester), '/home');
    expect(appBarText('Home Ranch'), findsOneWidget);

    // The next 90 days are scheduled, as on any open.
    final keys = app.notifications.held.values.map((r) => r.key).toSet();
    final today = wallClock(app.now.toLocal());
    final nextMonth = DateTime.utc(today.year, today.month + 1);
    expect(
      keys,
      contains(
        '${property.id}|monthlyPlan|${nextMonth.year}-'
        '${nextMonth.month.toString().padLeft(2, '0')}',
      ),
    );
    // The last notification moved to the new horizon's end, the only one.
    final moved = app.notifications.held[scheduleEndsId]!;
    expect(moved.fireAt, horizonEndAt8());
    expect(moved.fireAt.isAfter(first.fireAt), isTrue);
    expect(
      app.notifications.held.values.where((r) => r.key == scheduleEndsKey),
      hasLength(1),
    );

    await close();
    await app.db.close();
  });
}
