// S03-4 AC1 to AC4 and AC11: the Reminders screen.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/features/schedule/chores_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/reminders_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/reminder_helpers.dart';
import '../../support/test_app.dart';

const windowSwitches = [
  windowOpensLabel,
  windowMidpointLabel,
  windowClosingLabel,
];
const otherSwitches = [...windowSwitches, reportDueLabel, choresLabel];

Future<TestApp> appWithProperty() async {
  final app = TestApp();
  final property = await app.addProperty('Hilltop Ranch');
  await app.setLastProperty(property.id);
  return app;
}

/// The subtitle of the time row [key].
String timeRowText(WidgetTester tester, String key) {
  final tile = tester.widget<ListTile>(
    find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(ListTile),
    ),
  );
  return (tile.subtitle! as Text).data!;
}

void main() {
  testWidgets(
    'S03-4 AC1: "Reminders" in Home\'s menu opens /settings/reminders with the defaults and the footer',
    (tester) async {
      final app = await appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);

      expect(find.byType(RemindersScreen), findsOneWidget);
      expect(appBarText('Reminders'), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(RemindersScreen))).uri
            .toString(),
        '/settings/reminders',
      );

      // S09-9 (2026-12-21; P5): "All reminders" chosen, not a switch.
      expect(
        tester
            .widget<RadioGroup<ReminderChoice>>(
              find.byType(RadioGroup<ReminderChoice>),
            )
            .groupValue,
        ReminderChoice.all,
      );
      expect(isOn(tester, 'Monthly plan notification'), isTrue);
      expect(find.text('Day of the month'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('reminders-monthly-day')),
          matching: find.text('1st'),
        ),
        findsOneWidget,
      );
      expect(find.text('Time'), findsOneWidget);
      expect(timeRowText(tester, 'reminders-monthly-time'), '8:00 AM');

      expect(find.text('Practice windows'), findsOneWidget);
      for (final label in [
        'When a window opens',
        'Halfway through, if not started',
        '2 weeks before it closes, if not done',
      ]) {
        expect(isOn(tester, label), isTrue, reason: label);
        expect(isEnabled(tester, label), isTrue, reason: label);
      }
      expect(find.text('Reminder time'), findsOneWidget);
      expect(timeRowText(tester, 'reminders-time'), '8:00 AM');
      expect(
        isOn(tester, "Annual report: 30 and 7 days before it's due"),
        isTrue,
      );
      expect(isOn(tester, 'Chore reminders'), isTrue);
      expect(find.text('Repeating chores'), findsOneWidget);
      expect(
        find.text(
          'These settings are for this phone, and reminders work without '
          'signal. Everyone who uses the app sets their own.',
        ),
        findsOneWidget,
      );
      // Nothing is written until something changes.
      expect(await app.settings.getValue(ReminderSettingKeys.monthly), isNull);
    },
  );

  testWidgets(
    'S03-4 AC1: with no property, "Reminders" is in Home\'s menu and "Repeating chores" is disabled',
    (tester) async {
      final app = TestApp();
      await pumpTall(app, tester);
      await openReminders(tester);
      expect(find.byType(RemindersScreen), findsOneWidget);
      final chores = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Repeating chores'),
      );
      expect(chores.enabled, isFalse);
      expect(find.text(choresNeedPropertyText), findsOneWidget);
    },
  );

  testWidgets(
    'S03-4 AC1: "Repeating chores" opens the chores of the current property',
    (tester) async {
      final app = TestApp();
      final property = await app.addProperty('Hilltop Ranch');
      await app.setLastProperty(property.id);
      await pumpTall(app, tester);
      await openReminders(tester);
      await tapVisible(tester, find.text('Repeating chores'));
      expect(find.byType(ChoresScreen), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(ChoresScreen))).uri
            .toString(),
        '/properties/${property.id}/chores',
      );
    },
  );

  // S09-9 (2026-12-21; P5): the switch is the choice "Monthly summary
  // only" on the same key; the other kinds are hidden instead of disabled,
  // and keep their values.
  testWidgets(
    'S03-4 AC2 (S09-9): "Monthly summary only" turns the monthly one on and hides the others, keeping their values',
    (tester) async {
      final app = await appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);

      // Saved values to keep: monthly off, two switches off.
      await tester.tap(find.text('Monthly plan notification'));
      await tester.tap(find.text('Halfway through, if not started'));
      await tester.tap(find.text('Chore reminders'));
      await tester.pumpAndSettle();
      expect(isOn(tester, 'Monthly plan notification'), isFalse);

      await tester.tap(find.text(ReminderChoice.monthlyOnly.label));
      await tester.pumpAndSettle();
      for (final label in otherSwitches) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(
        find.byKey(const ValueKey('reminders-monthly-time')),
        findsOneWidget,
      );
      final stored = await ReminderSettings.load(app.settings);
      expect(stored.onlyMonthly, isTrue);
      expect(stored.monthly, isTrue);
      expect(stored.windowOpens, isTrue);
      expect(stored.windowMidpoint, isFalse);
      expect(stored.chores, isFalse);

      await tester.tap(find.text(ReminderChoice.all.label));
      await tester.pumpAndSettle();
      final expected = {
        windowOpensLabel: true,
        windowMidpointLabel: false,
        windowClosingLabel: true,
        reportDueLabel: true,
        choresLabel: false,
      };
      for (final MapEntry(:key, :value) in expected.entries) {
        expect(isOn(tester, key), value, reason: key);
        expect(isEnabled(tester, key), isTrue, reason: key);
      }
      expect(isOn(tester, 'Monthly plan notification'), isTrue);
      expect(isEnabled(tester, 'Monthly plan notification'), isTrue);
    },
  );

  testWidgets('S03-4 AC3: "Day of the month" offers 1st to 28th', (
    tester,
  ) async {
    final app = await appWithProperty();
    await pumpTall(app, tester);
    await openReminders(tester);
    final dropdown = tester.widget<DropdownButton<int>>(
      find.byKey(const ValueKey('reminders-monthly-day')),
    );
    expect(
      [for (final item in dropdown.items!) (item.child as Text).data],
      [for (var d = 1; d <= 28; d++) ordinalDay(d)],
    );
    expect(dropdown.items!.map((i) => i.value), [
      for (var d = 1; d <= 28; d++) d,
    ]);
    expect(dropdown.items!.first.child, isA<Text>());
    expect((dropdown.items!.last.child as Text).data, '28th');

    await tester.tap(find.byKey(const ValueKey('reminders-monthly-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15th').last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('reminders-monthly-day')),
        matching: find.text('15th'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'S03-4 AC3: a time row opens a time picker and shows the result, e.g. "6:30 PM"',
    (tester) async {
      final app = await appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);

      await pickTime(
        tester,
        find.byKey(const ValueKey('reminders-monthly-time')),
        hour: 6,
        minute: 30,
        pm: true,
      );
      expect(timeRowText(tester, 'reminders-monthly-time'), '6:30 PM');

      await pickTime(
        tester,
        find.byKey(const ValueKey('reminders-time')),
        hour: 7,
        minute: 15,
        pm: false,
      );
      expect(timeRowText(tester, 'reminders-time'), '7:15 AM');
      expect(timeRowText(tester, 'reminders-monthly-time'), '6:30 PM');
    },
  );

  testWidgets(
    'S03-4 AC4: each change is saved at once to local_settings, and pumping the app again shows the saved values',
    (tester) async {
      final app = await appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);

      await tester.tap(find.text('2 weeks before it closes, if not done'));
      await tester.pumpAndSettle();
      expect(
        await app.settings.getValue(ReminderSettingKeys.windowClosing),
        'false',
      );
      // Every key is written.
      for (final key in ReminderSettingKeys.all) {
        expect(await app.settings.getValue(key), isNotNull, reason: key);
      }

      await tester.tap(find.byKey(const ValueKey('reminders-monthly-day')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3rd').last);
      await tester.pumpAndSettle();
      expect(await app.settings.getValue(ReminderSettingKeys.monthlyDay), '3');

      await pickTime(
        tester,
        find.byKey(const ValueKey('reminders-time')),
        hour: 6,
        minute: 30,
        pm: true,
      );
      expect(await app.settings.getValue(ReminderSettingKeys.time), '18:30');

      await tester.tap(
        find.text("Annual report: 30 and 7 days before it's due"),
      );
      await tester.pumpAndSettle();
      expect(
        await app.settings.getValue(ReminderSettingKeys.reportDue),
        'false',
      );

      // The same database in a fresh app.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openReminders(tester);
      expect(isOn(tester, windowClosingLabel), isFalse);
      expect(isOn(tester, windowOpensLabel), isTrue);
      expect(isOn(tester, reportDueLabel), isFalse);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('reminders-monthly-day')),
          matching: find.text('3rd'),
        ),
        findsOneWidget,
      );
      expect(timeRowText(tester, 'reminders-time'), '6:30 PM');
      expect(timeRowText(tester, 'reminders-monthly-time'), '8:00 AM');
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'S03-4 AC11: the Reminders screen meets the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final app = await appWithProperty();
        await app.settings.setValues({
          ReminderSettingKeys.windowMidpoint: 'false',
          ReminderSettingKeys.monthlyTime: '18:30',
        });
        await pumpTall(app, tester);
        await openReminders(tester);
        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        // With only the monthly summary (S09-9, 2026-12-21: the choice that
        // was "Only the monthly plan notification").
        await tester.tap(find.text(ReminderChoice.monthlyOnly.label));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  }

  group('S09-9: one choice of three; times look tappable (P4, P5)', () {
    testWidgets('S09-9 P5: three choices, "All reminders" by default; '
        '"None" stores every kind off in today\'s keys and hides them; '
        '"Monthly summary only" stores onlyMonthly', (tester) async {
      final app = await appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);
      for (final choice in ReminderChoice.values) {
        expect(
          find.byKey(ValueKey('reminders-choice-${choice.name}')),
          findsOneWidget,
        );
      }
      expect(find.text('Only the monthly plan notification'), findsNothing);
      RadioGroup<ReminderChoice> group() =>
          tester.widget(find.byType(RadioGroup<ReminderChoice>));
      expect(group().groupValue, ReminderChoice.all);

      await tester.tap(find.text(ReminderChoice.none.label));
      await tester.pumpAndSettle();
      expect(group().groupValue, ReminderChoice.none);
      for (final key in [
        ReminderSettingKeys.onlyMonthly,
        ReminderSettingKeys.monthly,
        ReminderSettingKeys.windowOpens,
        ReminderSettingKeys.windowMidpoint,
        ReminderSettingKeys.windowClosing,
        ReminderSettingKeys.reportDue,
        ReminderSettingKeys.chores,
      ]) {
        expect(await app.settings.getValue(key), 'false', reason: key);
      }
      expect(find.text(windowOpensLabel), findsNothing);
      expect(
        find.byKey(const ValueKey('reminders-monthly-time')),
        findsNothing,
      );
      expect(find.text(repeatingChoresLabel), findsOneWidget);

      await tester.tap(find.text(ReminderChoice.monthlyOnly.label));
      await tester.pumpAndSettle();
      expect(
        await app.settings.getValue(ReminderSettingKeys.onlyMonthly),
        'true',
      );
      expect(
        find.byKey(const ValueKey('reminders-monthly-time')),
        findsOneWidget,
      );
      expect(find.text(windowOpensLabel), findsNothing);

      await tester.tap(find.text(ReminderChoice.all.label));
      await tester.pumpAndSettle();
      expect(group().groupValue, ReminderChoice.all);
      expect(find.text(windowOpensLabel), findsOneWidget);
    });

    testWidgets('S09-9 P4: the time rows show a clock, and a tap opens the '
        'time picker', (tester) async {
      final app = await appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);
      for (final key in ['reminders-monthly-time', 'reminders-time']) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byIcon(Icons.schedule),
          ),
          findsOneWidget,
          reason: key,
        );
      }
      await tester.tap(find.byKey(const ValueKey('reminders-time')));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
    });
  });
}
