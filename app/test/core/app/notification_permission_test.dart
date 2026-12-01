// S03-5 AC9: the notification permission is asked for once, and the
// Reminders screen says when notifications are off.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/features/settings/reminders_screen.dart';

import '../../support/reminder_helpers.dart';
import '../../support/test_app.dart';

/// Hilltop Ranch, current, with an active plan.
Future<TestApp> _withPlan() async {
  final app = TestApp();
  final property = await app.addProperty('Hilltop Ranch');
  await app.setLastProperty(property.id);
  await app.addPlan(
    property.id,
    practices: [practiceFields('Water bars', Activity.erosionControl)],
  );
  return app;
}

Finder _tryAgain() =>
    find.widgetWithText(TextButton, notificationsTryAgainLabel);

void main() {
  group('S03-5 AC9: the permission is asked for once', () {
    testWidgets('S03-5 AC9: Home with an active plan asks once and sets '
        'reminders.permissionAsked', (tester) async {
      final app = await _withPlan();
      expect(
        await app.settings.getValue(SettingKeys.remindersPermissionAsked),
        isNull,
      );
      await app.pump(tester);
      expect(app.notifications.permissionRequests, 1);
      expect(
        await app.settings.getValue(SettingKeys.remindersPermissionAsked),
        'true',
      );
      expect(SettingKeys.remindersPermissionAsked, 'reminders.permissionAsked');

      // Home again, and the app started again on the same database.
      await tester.tap(find.text('Entries'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await app.pump(tester);
      expect(app.notifications.permissionRequests, 1);
    });

    testWidgets('S03-5 AC9: a refusal is not asked again', (tester) async {
      final app = await _withPlan();
      app.notifications.grant = false;
      await app.pump(tester);
      expect(app.notifications.permissionRequests, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await app.pump(tester);
      expect(app.notifications.permissionRequests, 1);
    });

    testWidgets('S03-5 AC9: Home without an active plan doesn\'t ask', (
      tester,
    ) async {
      final app = TestApp();
      final property = await app.addProperty('Hilltop Ranch');
      await app.setLastProperty(property.id);
      await app.pump(tester);
      expect(find.text('Hilltop Ranch'), findsWidgets);
      expect(app.notifications.permissionRequests, 0);
      expect(
        await app.settings.getValue(SettingKeys.remindersPermissionAsked),
        isNull,
      );

      // The plan is saved: Home now shows it, and asks.
      await app.addPlan(
        property.id,
        practices: [practiceFields('Water bars', Activity.erosionControl)],
      );
      await tester.pumpAndSettle();
      expect(app.notifications.permissionRequests, 1);
    });

    test('S03-5 AC9: a restore clears reminders.permissionAsked (Q97)', () {
      expect(
        SettingKeys.clearedByRestore,
        contains(SettingKeys.remindersPermissionAsked),
      );
    });
  });

  group('S03-5 AC9: the Reminders screen when notifications are off', () {
    testWidgets('S03-5 AC9: shows the message and "Try again", which asks '
        'again', (tester) async {
      final app = await _withPlan();
      await app.pump(tester);
      app.notifications
        ..enabled = false
        ..grant = false;
      await openReminders(tester);
      expect(find.text(notificationsOffText), findsOneWidget);
      expect(
        notificationsOffText,
        'Notifications are off for Wildlife Plan Tracker. Turn them on in '
        'Android Settings, under Apps.',
      );
      expect(_tryAgain(), findsOneWidget);
      final before = app.notifications.permissionRequests;

      await tester.tap(_tryAgain());
      await tester.pumpAndSettle();
      expect(app.notifications.permissionRequests, before + 1);
      expect(
        find.text(notificationsOffText),
        findsOneWidget,
        reason: 'refused',
      );

      app.notifications.grant = true;
      await tester.tap(_tryAgain());
      await tester.pumpAndSettle();
      expect(app.notifications.permissionRequests, before + 2);
      expect(find.text(notificationsOffText), findsNothing, reason: 'allowed');
    });

    testWidgets('S03-5 AC9: checked again when the app comes back from '
        'Android\'s settings', (tester) async {
      final app = await _withPlan();
      await app.pump(tester);
      app.notifications.enabled = false;
      await openReminders(tester);
      expect(find.text(notificationsOffText), findsOneWidget);

      app.notifications.enabled = true;
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text(notificationsOffText), findsNothing);
    });

    testWidgets('S03-5 AC9: no message while notifications are on, or when '
        'the phone can\'t tell', (tester) async {
      final app = await _withPlan();
      await app.pump(tester);
      await openReminders(tester);
      expect(find.text(notificationsOffText), findsNothing);
      expect(_tryAgain(), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      app.notifications.enabled = null;
      await openReminders(tester);
      expect(find.text(notificationsOffText), findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets('S03-5 AC9: the message passes the tap target and contrast '
          'guidelines (${dark ? 'dark' : 'light'} theme)', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final handle = tester.ensureSemantics();
        final app = await _withPlan();
        app.notifications
          ..enabled = false
          ..grant = false;
        await tester.pumpWidget(
          ProviderScope(
            overrides: app.overrides,
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await openReminders(tester);
        expect(find.text(notificationsOffText), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });
}
