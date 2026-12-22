// QA round 8, S03-4: the Reminders screen and "Repeating chores".
// Every bad stored value falls back to its own default (AC5), quick taps
// keep the last value (AC4), "Only the monthly plan notification" across a
// restart (AC2), chores whose practice left the plan or that carry a
// 101-character name from another writer (AC10, S03-31), and large text
// on a 320 dp screen in both themes (AC11).
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart'
    show ChoreEditorScreen, choreMissingText;
import 'package:wildlife_plan_tracker/features/schedule/chores_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/reminders_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/reminder_helpers.dart';
import '../../support/test_app.dart';
import '../schedule/chores_screen_test.dart'
    show choreRepository, choresPlan, openChores, storedChores, tapSave;

/// Every key stored with a valid value that isn't its default.
const _stored = {
  ReminderSettingKeys.onlyMonthly: 'true',
  ReminderSettingKeys.monthly: 'false',
  ReminderSettingKeys.monthlyDay: '15',
  ReminderSettingKeys.monthlyTime: '18:30',
  ReminderSettingKeys.windowOpens: 'false',
  ReminderSettingKeys.windowMidpoint: 'false',
  ReminderSettingKeys.windowClosing: 'false',
  ReminderSettingKeys.time: '06:45',
  ReminderSettingKeys.reportDue: 'false',
  ReminderSettingKeys.chores: 'false',
};

/// Bad values for each kind of key.
const _badSwitches = ['', ' ', 'maybe', 'TRUE', 'True', '1', 'yes', 'null'];
const _badDays = [
  '0',
  '29',
  '31',
  '-1',
  '1.5',
  'first',
  '',
  '99999999999999999999',
];
const _badTimes = [
  '25:00',
  '24:00',
  '23:60',
  '8',
  '8.00',
  '8:0',
  '-1:00',
  '08:00:00',
  '08:00 AM',
  '',
  '١٢:٠٠',
];

List<String> _badFor(String key) => switch (key) {
  ReminderSettingKeys.monthlyDay => _badDays,
  ReminderSettingKeys.monthlyTime || ReminderSettingKeys.time => _badTimes,
  _ => _badSwitches,
};

/// The stored settings (as [ReminderSettings.toStored]) of [settings].
Map<String, String> _asStored(ReminderSettings settings) => settings.toStored();

Future<TestApp> _appWithProperty() async {
  final app = TestApp();
  final property = await app.addProperty('Hilltop Ranch');
  await app.setLastProperty(property.id);
  return app;
}

/// A 320 dp wide phone at 2x text, in [brightness].
void _smallPhone(WidgetTester tester, Brightness brightness) {
  tester.view.physicalSize = const Size(640, 1600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

Future<void> _guidelines(WidgetTester tester, String where) async {
  expect(tester.takeException(), isNull, reason: where);
  final handle = tester.ensureSemantics();
  await expectLater(
    tester,
    meetsGuideline(androidTapTargetGuideline),
    reason: where,
  );
  await expectLater(
    tester,
    meetsGuideline(textContrastGuideline),
    reason: where,
  );
  handle.dispose();
}

/// A chore row written as another phone or an older version could: past
/// the repository's rules.
Future<Reminder> _insertRaw(
  TestApp app, {
  required String propertyId,
  required String ownerId,
  String? title,
  String? practiceKey,
}) async {
  final now = DateTime.utc(2026, 3, 1);
  return app.db
      .into(app.db.reminders)
      .insertReturning(
        RemindersCompanion.insert(
          id: 'raw-${title?.length ?? 0}-${practiceKey ?? 'none'}',
          createdAt: now,
          createdBy: ownerId,
          updatedAt: now,
          updatedBy: ownerId,
          propertyId: propertyId,
          ownerId: ownerId,
          title: Value(title),
          practiceKey: Value(practiceKey),
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const Value([DateTime.tuesday]),
          timeOfDay: 7 * 60,
        ),
      );
}

void main() {
  group(
    'QA S03-4 AC5: each bad stored value falls back to its own default',
    () {
      final defaults = _asStored(ReminderSettings());
      for (final key in ReminderSettingKeys.all) {
        test('QA S03-4 AC5: $key', () async {
          final app = TestApp();
          addTearDown(app.db.close);
          for (final bad in _badFor(key)) {
            await app.settings.setValues({..._stored, key: bad});
            final loaded = _asStored(await ReminderSettings.load(app.settings));
            expect(loaded, {..._stored, key: defaults[key]!}, reason: '"$bad"');
          }
          // A removed key, too.
          await app.settings.setValues(_stored);
          await app.settings.remove(key);
          expect(_asStored(await ReminderSettings.load(app.settings)), {
            ..._stored,
            key: defaults[key]!,
          });
        });
      }

      test('QA S03-4 AC5: values with spaces around them are read', () async {
        final app = TestApp();
        addTearDown(app.db.close);
        await app.settings.setValues({
          ReminderSettingKeys.monthlyDay: ' 7 ',
          ReminderSettingKeys.time: ' 06:05 ',
          ReminderSettingKeys.chores: ' false ',
        });
        final loaded = await ReminderSettings.load(app.settings);
        expect(loaded.monthlyDay, 7);
        expect(loaded.time, 6 * 60 + 5);
        expect(loaded.chores, isFalse);
      });
    },
  );

  group('QA S03-4 AC4: quick taps', () {
    testWidgets('QA S03-4 AC4: three quick taps on one switch, and quick taps '
        'on four others, store the last value of each', (tester) async {
      final app = await _appWithProperty();
      await pumpTall(app, tester);
      await openReminders(tester);

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text(windowOpensLabel));
        await tester.pump();
      }
      await tester.tap(find.text(windowMidpointLabel));
      await tester.tap(find.text(windowClosingLabel));
      await tester.tap(find.text(reportDueLabel));
      await tester.tap(find.text(choresLabel));
      await tester.pumpAndSettle();

      expect(isOn(tester, windowOpensLabel), isFalse);
      final stored = await ReminderSettings.load(app.settings);
      expect(stored.windowOpens, isFalse);
      expect(stored.windowMidpoint, isFalse);
      expect(stored.windowClosing, isFalse);
      expect(stored.reportDue, isFalse);
      expect(stored.chores, isFalse);
      expect(stored.monthly, isTrue);

      // A fourth tap brings it back.
      await tester.tap(find.text(windowOpensLabel));
      await tester.pumpAndSettle();
      expect(
        await app.settings.getValue(ReminderSettingKeys.windowOpens),
        'true',
      );
    });
  });

  group('QA S03-4 AC2: "Only the monthly plan notification"', () {
    // S09-9 (2026-12-21; P5): "Only the monthly plan notification" is now
    // the choice "Monthly summary only", on the same stored key; the kinds
    // it turns off are hidden instead of disabled, and keep their values.
    testWidgets('QA S03-4 AC2 (S09-9): "Monthly summary only", across a '
        'restart: the monthly one is stored on and its day and time show, '
        'the kinds are hidden with their values kept; "All reminders" '
        'brings them back as they were (assumption 1)', (tester) async {
      final app = await _appWithProperty();
      await app.settings.setValues({
        ReminderSettingKeys.monthly: 'false',
        ReminderSettingKeys.windowMidpoint: 'false',
        ReminderSettingKeys.chores: 'false',
      });
      await pumpTall(app, tester);
      await openReminders(tester);
      expect(isOn(tester, monthlyLabel), isFalse);
      await tester.tap(find.text(ReminderChoice.monthlyOnly.label));
      await tester.pumpAndSettle();
      expect(await app.settings.getValue(ReminderSettingKeys.monthly), 'true');
      expect(
        await app.settings.getValue(ReminderSettingKeys.onlyMonthly),
        'true',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openReminders(tester);
      final group = tester.widget<RadioGroup<ReminderChoice>>(
        find.byType(RadioGroup<ReminderChoice>),
      );
      expect(group.groupValue, ReminderChoice.monthlyOnly);
      expect(
        find.byKey(const ValueKey('reminders-monthly-time')),
        findsOneWidget,
      );
      for (final label in [
        monthlyLabel,
        windowOpensLabel,
        windowMidpointLabel,
        windowClosingLabel,
        reportDueLabel,
        choresLabel,
      ]) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(
        await app.settings.getValue(ReminderSettingKeys.windowOpens),
        'true',
      );

      await tester.tap(find.text(ReminderChoice.all.label));
      await tester.pumpAndSettle();
      expect(isOn(tester, monthlyLabel), isTrue);
      expect(isEnabled(tester, monthlyLabel), isTrue);
      expect(isOn(tester, windowMidpointLabel), isFalse);
      expect(isEnabled(tester, windowMidpointLabel), isTrue);
      expect(isOn(tester, choresLabel), isFalse);
    });
  });

  group('QA S03-4 AC10 and S03-31: rows from elsewhere never block', () {
    testWidgets('QA S03-4 AC8/S03-31: a custom chore with a 101-character '
        'name from another writer: its switch works; the editor shows the '
        'error under Name (observation 122)', (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      final owner = await app.settings.currentUserId();
      final long = 'Fill the feeders by the north gate ${'x' * 66}';
      expect(long.length, 101);
      final chore = await _insertRaw(
        app,
        propertyId: plan.property.id,
        ownerId: owner,
        title: long,
      );
      await pumpTall(app, tester);
      await openChores(tester);
      expect(find.text(long), findsOneWidget);
      final row = find.byKey(ValueKey('chore-${chore.id}'));
      await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await storedChores(app)).single.enabled, isFalse);

      await tester.tap(find.text(long));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wed'));
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect((await storedChores(app)).single.weekdays, [DateTime.tuesday]);
    });

    testWidgets('QA S03-4 AC10: a chore for a practice in no saved version, '
        'with no title (another phone), shows "A practice no longer in any '
        'plan" and "Not in the current plan"; its switch and Save work', (
      tester,
    ) async {
      final plan = await choresPlan();
      final app = plan.app;
      final owner = await app.settings.currentUserId();
      final chore = await _insertRaw(
        app,
        propertyId: plan.property.id,
        ownerId: owner,
        practiceKey: 'practice-from-elsewhere',
      );
      await pumpTall(app, tester);
      await openChores(tester);
      expect(textsUnder(tester, find.byKey(ValueKey('chore-${chore.id}'))), [
        'A practice no longer in any plan',
        'Every Tuesday at 7:00 AM',
        'Not in the current plan',
      ]);
      await tester.tap(find.text('A practice no longer in any plan'));
      await tester.pumpAndSettle();
      expect(find.text('Recommendation'), findsOneWidget);
      await tester.tap(find.text('Fri'));
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(find.byType(ChoresScreen), findsOneWidget);
      final saved = (await storedChores(app)).single;
      expect(saved.practiceKey, 'practice-from-elsewhere');
      expect(saved.weekdays, [DateTime.tuesday, DateTime.friday]);
    });

    testWidgets('QA S03-4 AC6/O5: another person\'s chore can\'t be opened '
        'by its route', (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      final theirs = await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          ownerId: 'local:someone-else',
          title: 'Their chore',
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1],
          timeOfDay: 8 * 60,
        ),
      );
      await pumpTall(app, tester);
      await openChores(tester);
      expect(find.text('Their chore'), findsNothing);
      unawaited(
        GoRouter.of(tester.element(find.byType(Scaffold).first))
            .push(AppRoutes.editChore(plan.property.id, theirs.id)),
      );
      await tester.pumpAndSettle();
      expect(find.text(choreMissingText), findsOneWidget);
      expect(find.text('Delete chore'), findsNothing);
    });
  });

  group('QA S03-4 AC11: 2x text on a 320 dp screen', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S03-4 AC11: Reminders, the chores list with long names '
          'and the editor lay out without overflow and meet the guidelines '
          '(${brightness.name})', (tester) async {
        _smallPhone(tester, brightness);
        final plan = await choresPlan();
        final app = plan.app;
        // Home asks once (S03-5 AC9); the user refuses.
        app.notifications
          ..enabled = false
          ..grant = false;
        final chores = choreRepository(app);
        await chores.add(
          ReminderFields(
            propertyId: plan.property.id,
            title: 'W' * 100,
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [1, 2, 3, 4, 5, 6, 7],
            timeOfDay: 23 * 60 + 59,
          ),
        );
        // Listed second (oldest first).
        app.now = app.now.add(const Duration(minutes: 1));
        await chores.add(
          ReminderFields(
            propertyId: plan.property.id,
            practiceKey: 'gone',
            title: 'Old chore with a long name that wraps ${'y' * 40}',
            ruleKind: ReminderRuleKind.monthly,
            dayOfMonth: 31,
            timeOfDay: 18 * 60,
          ),
        );
        await app.pump(tester);
        await openReminders(tester);
        expect(find.text(notificationsOffText), findsOneWidget);
        await _guidelines(tester, 'Reminders');
        // S09-9 (2026-12-21): the choice that was this switch.
        await tapVisible(tester, find.text(ReminderChoice.monthlyOnly.label));
        expect(
          await app.settings.getValue(ReminderSettingKeys.onlyMonthly),
          'true',
        );
        await _guidelines(tester, 'Reminders, only monthly');
        await tester.scrollUntilVisible(
          find.text(remindersFooter),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await _guidelines(tester, 'Reminders, footer');

        await tapVisible(tester, find.text(repeatingChoresLabel));
        expect(find.byType(ChoresScreen), findsOneWidget);
        await _guidelines(tester, 'Chores');

        await tapVisible(tester, find.text('W' * 100, skipOffstage: false));
        await _guidelines(tester, 'Editor, weekly, long name');
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.textContaining('Old chore'),
          200,
          scrollable: find.descendant(
            of: find.byType(ChoresScreen),
            matching: find.byType(Scrollable),
          ),
        );
        await tapVisible(tester, find.textContaining('Old chore'));
        expect(find.text('Recommendation'), findsOneWidget);
        await _guidelines(tester, 'Editor, monthly, advice');
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add chore'));
        await tester.pumpAndSettle();
        await tapSave(tester);
        expect(
          find.text('Choose at least one day', skipOffstage: false),
          findsOneWidget,
        );
        await _guidelines(tester, 'Editor, new, errors');
      });
    }
  });
}
