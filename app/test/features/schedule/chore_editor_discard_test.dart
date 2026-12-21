// S04-22 AC3, AC5 and AC7 on the chore editor (D31): "Discard changes?"
// through S04-19's guard, new or editing a chore, with a snapshot of every
// input Save writes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/plan_edit_helpers.dart';
import '../../support/reminder_helpers.dart';
import '../../support/test_app.dart';
import 'chores_screen_test.dart'
    show
        choreDay,
        choreRepository,
        choresPlan,
        choreTimeText,
        dayChip,
        forSelection,
        openChores,
        pickFor,
        repeats,
        selectedDays,
        storedChores;

Finder get editor => find.byType(ChoreEditorScreen);

Finder get nameField => find.byKey(const ValueKey('chore-name'));

Finder get timeRow => find.byKey(const ValueKey('chore-time'));

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// "Fill feeders" (Something else, Mon and Thu at 7:00 AM) and "Water
/// source checks" (its practice, monthly on the 15th at 6:00 PM, off).
Future<(SavedPlan, Reminder, Reminder)> plannedChores() async {
  final plan = await choresPlan();
  final chores = choreRepository(plan.app);
  final custom = await chores.add(
    ReminderFields(
      propertyId: plan.property.id,
      title: 'Fill feeders',
      ruleKind: ReminderRuleKind.weekly,
      weekdays: const [1, 4],
      timeOfDay: 7 * 60,
    ),
  );
  final monthly = ReminderFields(
    propertyId: plan.property.id,
    practiceKey: plan.practices[1].practiceKey,
    ruleKind: ReminderRuleKind.monthly,
    dayOfMonth: 15,
    timeOfDay: 18 * 60,
  );
  final practice = await chores.add(monthly);
  final off = await chores.update(
    practice.id,
    ReminderFields(
      propertyId: monthly.propertyId,
      practiceKey: monthly.practiceKey,
      ruleKind: monthly.ruleKind,
      dayOfMonth: monthly.dayOfMonth,
      timeOfDay: monthly.timeOfDay,
      enabled: false,
    ),
  );
  return (plan, custom, off);
}

/// Opens "Repeating chores", then the editor of the chore titled [title],
/// or "Add chore" with none.
Future<void> openEditor(
  WidgetTester tester,
  TestApp app, {
  String? title,
}) async {
  await pumpTall(app, tester);
  await openChores(tester);
  await tapVisible(tester, find.text(title ?? 'Add chore'));
  expect(editor, findsOneWidget);
}

Future<void> typeName(WidgetTester tester, String text) async {
  await tester.ensureVisible(nameField);
  await tester.pumpAndSettle();
  await tester.enterText(nameField, text);
  await tester.pump();
}

String nameText(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(of: nameField, matching: find.byType(TextField)),
    )
    .controller!
    .text;

Future<void> chooseDayOfMonth(WidgetTester tester, String day) async {
  await tapVisible(tester, find.byType(DropdownButtonFormField<int>));
  await tester.scrollUntilVisible(
    find.text(day).last,
    48,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(find.text(day).last);
  await tester.pumpAndSettle();
}

void main() {
  group('S04-22 AC3: opened and closed with nothing changed, no dialog', () {
    for (final (name, back) in backs) {
      testWidgets('S04-22 AC3: "Add chore", then $name', (tester) async {
        final plan = await choresPlan();
        await openEditor(tester, plan.app);
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editor, findsNothing);
      });

      for (final title in ['Fill feeders', 'Water source checks']) {
        testWidgets('S04-22 AC3: editing "$title", filled in as stored, '
            'then $name', (tester) async {
          final (plan, _, _) = await plannedChores();
          await openEditor(tester, plan.app, title: title);
          expect(appBarText('Edit chore'), findsOneWidget);
          expect(hasChanges(tester), isFalse);
          await back(tester);
          expect(find.byType(AlertDialog), findsNothing);
          expect(editor, findsNothing);
        });
      }
    }
  });

  group('S04-22 AC3: every input is in the snapshot', () {
    final changes = <(String, String, Future<void> Function(WidgetTester))>[
      ('Name', 'Fill feeders', (t) => typeName(t, 'Fill troughs')),
      (
        'For',
        'Fill feeders',
        (t) => pickFor(t, 'Feeders and mineral supplements'),
      ),
      ('Repeats', 'Fill feeders', (t) => tapVisible(t, find.text('Monthly'))),
      ('a day chip', 'Fill feeders', (t) => tapVisible(t, dayChip('Sat'))),
      (
        'the day of the month',
        'Water source checks',
        (t) => chooseDayOfMonth(t, '20'),
      ),
      (
        'Time',
        'Fill feeders',
        (t) => pickTime(t, timeRow, hour: 8, minute: 30, pm: false),
      ),
    ];
    for (final (name, title, change) in changes) {
      testWidgets('S04-22 AC3: editing "$title", $name is a change; '
          '"Discard" leaves the database as it was', (tester) async {
        final (plan, _, _) = await plannedChores();
        await openEditor(tester, plan.app, title: title);
        final before = await databaseRows(plan.app.db);
        await change(tester);
        expect(hasChanges(tester), isTrue);
        await systemBackSettled(tester);
        await discardChanges(tester);
        expect(editor, findsNothing);
        expect(await databaseRows(plan.app.db), before);
      });
    }

    testWidgets('S04-22 AC3: "Add chore": choosing a practice (with its '
        'preset) is a change', (tester) async {
      final plan = await choresPlan();
      await openEditor(tester, plan.app);
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(hasChanges(tester), isTrue);
      await appBarBackSettled(tester);
      await discardChanges(tester);
      expect(await storedChores(plan.app), isEmpty);
    });

    testWidgets('S04-22 AC3 (reading): a name typed under "Something else" '
        'and hidden again by choosing the practice back, which Save doesn\'t '
        'write, is no change; nor are days hidden by "Monthly"', (
      tester,
    ) async {
      final (plan, _, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Water source checks');
      await pickFor(tester, 'Something else');
      await typeName(tester, 'Check troughs');
      expect(hasChanges(tester), isTrue);
      await pickFor(tester, 'Water source checks');
      expect(nameField, findsNothing);
      expect(hasChanges(tester), isFalse);
      // Weekly with a day chosen, then Monthly again.
      await tapVisible(tester, find.text('Weekly'));
      await tapVisible(tester, dayChip('Tue'));
      expect(hasChanges(tester), isTrue);
      await tapVisible(tester, find.text('Monthly'));
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editor, findsNothing);
    });

    testWidgets('S04-22 AC3 (reading): "whether it is on" has no input in '
        'the editor; an "off" chore opens unchanged, and "Discard" after a '
        'change leaves it off', (tester) async {
      final (plan, _, off) = await plannedChores();
      expect(off.enabled, isFalse);
      await openEditor(tester, plan.app, title: 'Water source checks');
      expect(find.byType(Switch), findsNothing);
      expect(hasChanges(tester), isFalse);
      await tapVisible(tester, find.text('Weekly'));
      await appBarBackSettled(tester);
      await discardChanges(tester);
      final stored = (await storedChores(plan.app))
          .singleWhere((c) => c.id == off.id);
      expect(stored.enabled, isFalse);
      expect(stored.ruleKind, ReminderRuleKind.monthly);
      expect(stored.updatedAt, off.updatedAt);
    });
  });

  group('S04-22 AC5: the chore editor', () {
    testWidgets('S04-22 AC5: typing and deleting the same text, and choosing '
        'a value and the first one again, shows no dialog', (tester) async {
      final (plan, _, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Fill feeders');
      await typeName(tester, 'Fill feedersx');
      expect(hasChanges(tester), isTrue);
      await typeName(tester, 'Fill feeders');
      await tapVisible(tester, dayChip('Sat'));
      await tapVisible(tester, dayChip('Sat'));
      await tapVisible(tester, find.text('Monthly'));
      await tapVisible(tester, find.text('Weekly'));
      await pickTime(tester, timeRow, hour: 8, minute: 30, pm: false);
      await pickTime(tester, timeRow, hour: 7, minute: 0, pm: false);
      expect(hasChanges(tester), isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editor, findsNothing);
    });

    for (final (name, back) in backs) {
      testWidgets('S04-22 AC5: with a change, $name asks; "Keep editing" '
          'keeps every value; "Discard" closes the editor and the database '
          'is unchanged', (tester) async {
        final (plan, _, _) = await plannedChores();
        await openEditor(tester, plan.app, title: 'Fill feeders');
        final before = await databaseRows(plan.app.db);
        await typeName(tester, 'Fill troughs');
        await tapVisible(tester, dayChip('Sat'));
        await pickTime(tester, timeRow, hour: 8, minute: 30, pm: false);

        await back(tester);
        expect(discardChangesDialog, findsOneWidget);
        await keepEditing(tester);
        expect(editor, findsOneWidget);
        expect(nameText(tester), 'Fill troughs');
        expect(selectedDays(tester), ['Mon', 'Thu', 'Sat']);
        expect(choreTimeText(tester), '8:30 AM');
        expect(forSelection(tester), 'Something else');
        expect(repeats(tester), ReminderRuleKind.weekly);

        await back(tester);
        await discardChanges(tester);
        expect(editor, findsNothing);
        expect(appBarText('Repeating chores'), findsOneWidget);
        expect(await databaseRows(plan.app.db), before);
        expect(hasChanges(tester), isFalse);
      });
    }

    testWidgets('S04-22 AC5: on a monthly chore, "Keep editing" keeps the day '
        'of the month', (tester) async {
      final (plan, _, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Water source checks');
      await chooseDayOfMonth(tester, '20');
      await appBarBackSettled(tester);
      await keepEditing(tester);
      expect(choreDay(tester), 20);
      expect(repeats(tester), ReminderRuleKind.monthly);
    });
  });

  group('S04-22 AC7: Save', () {
    // Changed on 2026-12-05 by S04-34 AC9 (v0.4.0 observation 78): the
    // failed write reached the zone with no message. Save now catches it
    // and says "The chore couldn't be saved."; nothing reaches the zone,
    // and Save can be tapped again.
    testWidgets('S04-22 AC7, S04-34 AC9: when Save fails, "The chore '
        'couldn\'t be saved." shows, the editor stays open with its values, '
        'Save can be tapped again, and Back still asks', (tester) async {
      final (plan, _, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Fill feeders');
      final before = await databaseRows(plan.app.db);
      await refuseWrites(plan.app.db, 'reminders');
      await typeName(tester, 'Fill troughs');
      final errors = await tapCatchingErrors(
        tester,
        find.widgetWithText(FilledButton, 'Save'),
      );
      expect(errors, isEmpty, reason: 'no error goes unhandled');
      expect(find.text(choreSaveFailedMessage), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing, reason: 'Save never asks');
      expect(editor, findsOneWidget);
      expect(nameText(tester), 'Fill troughs');
      expect(hasChanges(tester), isTrue);

      // Save can be tapped again; it fails again and says so again.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(choreSaveFailedMessage), findsNothing);
      expect(
        await tapCatchingErrors(
          tester,
          find.widgetWithText(FilledButton, 'Save'),
        ),
        isEmpty,
      );
      expect(find.text(choreSaveFailedMessage), findsOneWidget);
      expect(editor, findsOneWidget);
      expect(nameText(tester), 'Fill troughs');

      await appBarBackSettled(tester);
      await discardChanges(tester);
      expect(editor, findsNothing);
      expect(await databaseRows(plan.app.db), before);
    });

    testWidgets('S04-22 AC7: Save never asks: a changed chore saves and '
        'closes with no dialog, and isn\'t registered', (tester) async {
      final (plan, custom, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Fill feeders');
      await typeName(tester, 'Fill troughs');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
      expect(find.byType(AlertDialog), findsNothing);
      expect(editor, findsNothing);
      expect(hasChanges(tester), isFalse);
      final stored = (await storedChores(plan.app))
          .singleWhere((c) => c.id == custom.id);
      expect(stored.title, 'Fill troughs');
    });

    testWidgets('S04-22 AC7: "Delete chore" on a changed chore deletes it '
        'with no "Discard changes?"', (tester) async {
      final (plan, custom, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Fill feeders');
      await typeName(tester, 'Fill troughs');
      await tapVisible(tester, find.text('Delete chore'));
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(editor, findsNothing);
      expect(hasChanges(tester), isFalse);
      final stored = (await storedChores(plan.app))
          .singleWhere((c) => c.id == custom.id);
      expect(stored.deletedAt, isNotNull);
    });
  });
}
