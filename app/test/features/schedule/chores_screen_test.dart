// S03-4 AC6 to AC11: "Repeating chores" and the chore editor.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';
import 'package:wildlife_plan_tracker/features/schedule/chores_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/plan_edit_helpers.dart';
import '../../support/reminder_helpers.dart';
import '../../support/test_app.dart';

/// "Feeders and mineral supplements": year-round, weekly.
PracticeFields feeders() => PracticeFields(
  activity: Activity.supplementalFood,
  description: 'Feeders and mineral supplements',
  unit: PracticeUnit.each,
  window: TimingWindow.yearRound,
  frequency: Frequency.weekly,
);

/// "Hilltop Ranch"'s plan: Prescribed burning (once), Water source checks
/// (monthly) and Feeders (weekly), in that order.
Future<SavedPlan> choresPlan() => appWithSavedPlan(
  files: const [],
  practices: [burning(), waterChecks(), feeders()],
);

/// This install's chores, written through the repository as the app's
/// current person (O5, D4).
ReminderRepository choreRepository(TestApp app) => ReminderRepository(
  app.db,
  clock: app.clock,
  currentUserId: app.settings.currentUserId,
);

/// Opens "Repeating chores" from Home, through Reminders.
Future<void> openChores(WidgetTester tester) async {
  await openReminders(tester);
  await tapVisible(tester, find.text('Repeating chores'));
}

/// The texts of the "For" dropdown's items, in order.
List<String?> forItems(WidgetTester tester) {
  final field = tester.widget<DropdownButton<String>>(
    find.descendant(
      of: find.byKey(const ValueKey('chore-for')),
      matching: find.byType(DropdownButton<String>),
    ),
  );
  return [for (final item in field.items!) (item.child as Text).data];
}

/// The text the "For" dropdown shows.
String? forSelection(WidgetTester tester) {
  final field = tester.widget<DropdownButton<String>>(
    find.descendant(
      of: find.byKey(const ValueKey('chore-for')),
      matching: find.byType(DropdownButton<String>),
    ),
  );
  final item = field.items!.firstWhere((i) => i.value == field.value);
  return (item.child as Text).data;
}

/// Picks [label] in the "For" dropdown.
Future<void> pickFor(WidgetTester tester, String label) async {
  await tapVisible(tester, find.byKey(const ValueKey('chore-for')));
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// The selected "Repeats" segment.
ReminderRuleKind repeats(WidgetTester tester) => tester
    .widget<SegmentedButton<ReminderRuleKind>>(
      find.byType(SegmentedButton<ReminderRuleKind>),
    )
    .selected
    .single;

/// The labels of the selected day chips.
List<String> selectedDays(WidgetTester tester) => [
  for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip)))
    if (chip.selected) (chip.label as Text).data!,
];

Finder dayChip(String label) => find.widgetWithText(FilterChip, label);

/// The value the monthly "Day of the month" shows.
int? choreDay(WidgetTester tester) => tester
    .widget<DropdownButton<int>>(
      find.descendant(
        of: find.byType(DropdownButtonFormField<int>),
        matching: find.byType(DropdownButton<int>),
      ),
    )
    .value;

String choreTimeText(WidgetTester tester) =>
    (tester
                .widget<ListTile>(
                  find.descendant(
                    of: find.byKey(const ValueKey('chore-time')),
                    matching: find.byType(ListTile),
                  ),
                )
                .subtitle!
            as Text)
        .data!;

Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

Future<List<Reminder>> storedChores(TestApp app) =>
    app.db.select(app.db.reminders).get();

void main() {
  testWidgets(
    'S03-4 AC6: "Repeating chores" opens at /properties/<id>/chores and says there are none, with the FAB "Add chore"',
    (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      expect(find.byType(ChoresScreen), findsOneWidget);
      expect(appBarText('Repeating chores'), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(find.byType(ChoresScreen))).uri
            .toString(),
        '/properties/${plan.property.id}/chores',
      );
      expect(
        find.text('No chores yet. Add one to get a reminder on set days.'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FloatingActionButton, 'Add chore'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'S03-4 AC6 and O5: the screen lists only the current person\'s chores for this property',
    (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      final other = await app.addProperty('Other Ranch');
      final chores = choreRepository(app);
      ReminderFields named(String title, String propertyId, {String? owner}) =>
          ReminderFields(
            propertyId: propertyId,
            ownerId: owner,
            title: title,
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [1],
            timeOfDay: 8 * 60,
          );
      await chores.add(named('Mine', plan.property.id));
      await chores.add(named('Someone else', plan.property.id, owner: 'x'));
      await chores.add(named('Other property', other.id));
      await pumpTall(app, tester);
      await openChores(tester);
      expect(find.text('Mine'), findsOneWidget);
      expect(find.text('Someone else'), findsNothing);
      expect(find.text('Other property'), findsNothing);
    },
  );

  testWidgets(
    'S03-4 AC7: the editor has For (plan order, then "Something else" with Name), Repeats, the day chips, Day of the month with its helper, and Time 8:00 AM',
    (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoreEditorScreen), findsOneWidget);

      expect(find.text('For'), findsOneWidget);
      expect(forItems(tester), [
        'Prescribed burning',
        'Water source checks',
        'Feeders and mineral supplements',
        'Something else',
      ]);
      // A new chore starts as "Something else", with its Name field.
      expect(forSelection(tester), 'Something else');
      expect(field('Name'), findsOneWidget);

      expect(find.text('Repeats'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(
        [
          for (final chip in tester.widgetList<FilterChip>(
            find.byType(FilterChip),
          ))
            (chip.label as Text).data,
        ],
        ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      );
      expect(selectedDays(tester), isEmpty);
      expect(find.text('Time'), findsOneWidget);
      expect(choreTimeText(tester), '8:00 AM');

      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsNothing);
      expect(find.text('Day of the month'), findsOneWidget);
      expect(
        find.text('In shorter months it comes on the last day.'),
        findsOneWidget,
      );
      final day = tester.widget<DropdownButton<int>>(
        find.descendant(
          of: find.byType(DropdownButtonFormField<int>),
          matching: find.byType(DropdownButton<int>),
        ),
      );
      expect(day.items!.map((i) => i.value), [for (var d = 1; d <= 31; d++) d]);

      // A practice hides Name.
      await pickFor(tester, 'Prescribed burning');
      expect(field('Name'), findsNothing);
      await pickFor(tester, 'Something else');
      expect(field('Name'), findsOneWidget);
    },
  );

  // Renamed on 2026-12-05 by S04-35 AC1 (v0.4.0 observation 31): since
  // S04-29 AC4 this test shows no preset applying, only a day chosen under
  // one kind keeping a practice's preset from applying. Was "S03-4 AC7: a
  // Weekly practice preselects Weekly and Monday; a Monthly practice
  // preselects Monthly and day 1, only while no day is chosen (S03-32
  // AC9)". The presets applying are in chore_followups_test.dart.
  testWidgets('S03-4 AC7, S04-29 AC4: a day chosen under one kind keeps a '
      'practice\'s preset from applying: Monthly\'s day 15 and day 20 and '
      'Weekly\'s Wed stay when a practice is picked (S03-32 AC9)', (
    tester,
  ) async {
    final plan = await choresPlan();
    await pumpTall(plan.app, tester);
    await openChores(tester);
    await tester.tap(find.text('Add chore'));
    await tester.pumpAndSettle();

    // From Monthly on day 15 to a Weekly practice: day 15 is chosen, so
    // only "For" changes (S03-32 AC9).
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.text('15').last);
    await tester.pumpAndSettle();
    expect(choreDay(tester), 15);
    await pickFor(tester, 'Feeders and mineral supplements');
    expect(repeats(tester), ReminderRuleKind.monthly);
    expect(choreDay(tester), 15);

    // Changed on 2026-12-04 by S04-29 AC4: day 20 is chosen under Monthly,
    // so a Monthly practice picked under Weekly no longer sets day 1; only
    // "For" changes, and day 20 is kept. (Before, the preset applied
    // because no weekday was chosen under Weekly.)
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.text('20').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    await pickFor(tester, 'Water source checks');
    expect(repeats(tester), ReminderRuleKind.weekly);
    expect(selectedDays(tester), isEmpty);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(choreDay(tester), 20);

    // A practice done once leaves the editor as it is.
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    await tester.tap(dayChip('Wed'));
    await tester.pumpAndSettle();
    await pickFor(tester, 'Prescribed burning');
    expect(repeats(tester), ReminderRuleKind.weekly);
    expect(selectedDays(tester), ['Wed']);
  });

  testWidgets(
    'S03-4 AC8: Save shows "Choose at least one day" and "Enter a name"; a long name shows "Use 100 characters or fewer" as the user types',
    (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      await pumpTall(app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();

      // Nothing shows before Save.
      expect(find.text('Enter a name'), findsNothing);
      expect(find.text('Choose at least one day'), findsNothing);
      await tapSave(tester);
      expect(find.text('Enter a name'), findsOneWidget);
      expect(find.text('Choose at least one day'), findsOneWidget);
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect(await storedChores(app), isEmpty);

      // Errors follow the typing and the taps.
      await tester.enterText(field('Name'), 'a' * 101);
      await tester.pump();
      expect(find.text('Enter a name'), findsNothing);
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      await tester.enterText(field('Name'), 'a' * 100);
      await tester.pump();
      expect(find.text('Use 100 characters or fewer'), findsNothing);
      await tester.enterText(field('Name'), '  ');
      await tester.pump();
      expect(find.text('Enter a name'), findsOneWidget);

      await tester.tap(dayChip('Tue'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one day'), findsNothing);
      await tester.tap(dayChip('Tue'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one day'), findsOneWidget);

      // A Weekly practice's Monday clears the day error.
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(find.text('Choose at least one day'), findsNothing);
      await tapSave(tester);
      expect(find.byType(ChoresScreen), findsOneWidget);
      final saved = (await storedChores(app)).single;
      expect(saved.practiceKey, plan.practices[2].practiceKey);
      expect(saved.title, isNull);
      expect(saved.weekdays, [1]);
    },
  );

  testWidgets(
    'S03-4 AC8: the day error shows as the user deselects the last day, before Save',
    (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Fri'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one day'), findsNothing);
      await tester.tap(dayChip('Fri'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one day'), findsOneWidget);
      // Monthly has no days to choose.
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one day'), findsNothing);
    },
  );

  testWidgets(
    'S03-4 AC9: a saved chore\'s row shows its title, rule label and switch; the switch turns it off; the row reopens the editor; Delete soft-deletes it',
    (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      await pumpTall(app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Name'), '  Fill feeders ');
      await tester.tap(dayChip('Thu'));
      await tester.tap(dayChip('Mon'));
      await tester.pumpAndSettle();
      await pickTime(
        tester,
        find.byKey(const ValueKey('chore-time')),
        hour: 7,
        minute: 0,
        pm: false,
      );
      expect(choreTimeText(tester), '7:00 AM');
      await tapSave(tester);

      final saved = (await storedChores(app)).single;
      expect(saved.title, 'Fill feeders');
      expect(saved.practiceKey, isNull);
      expect(saved.weekdays, [1, 4]);
      expect(saved.dayOfMonth, isNull);
      expect(saved.timeOfDay, 7 * 60);
      expect(saved.enabled, isTrue);
      expect(saved.propertyId, plan.property.id);
      expect(saved.ownerId, await app.settings.currentUserId());

      final row = find.byKey(ValueKey('chore-${saved.id}'));
      expect(textsUnder(tester, row), [
        'Fill feeders',
        'Every Monday and Thursday at 7:00 AM',
      ]);
      expect(find.text('Not in the current plan'), findsNothing);
      final toggle = find.descendant(of: row, matching: find.byType(Switch));
      expect(tester.widget<Switch>(toggle).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(toggle).value, isFalse);
      expect((await storedChores(app)).single.enabled, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect((await storedChores(app)).single.enabled, isTrue);

      // The row reopens the editor with the chore's values.
      await tester.tap(find.text('Fill feeders'));
      await tester.pumpAndSettle();
      expect(appBarText('Edit chore'), findsOneWidget);
      expect(forSelection(tester), 'Something else');
      expect(
        tester.widget<TextFormField>(field('Name')).controller!.text,
        'Fill feeders',
      );
      expect(selectedDays(tester), ['Mon', 'Thu']);
      expect(choreTimeText(tester), '7:00 AM');

      // Edited to monthly on day 31.
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.text('31').last);
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(textsUnder(tester, row), [
        'Fill feeders',
        'Monthly on day 31 at 7:00 AM',
      ]);
      final edited = (await storedChores(app)).single;
      expect(edited.ruleKind, ReminderRuleKind.monthly);
      expect(edited.dayOfMonth, 31);
      expect(edited.weekdays, isEmpty);

      // Delete: Cancel keeps it.
      await tester.tap(find.text('Fill feeders'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Delete chore'));
      expect(find.text('Delete this chore?'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Cancel'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(appBarText('Edit chore'), findsOneWidget);
      expect((await storedChores(app)).single.deletedAt, isNull);

      await tapVisible(tester, find.text('Delete chore'));
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(ChoresScreen), findsOneWidget);
      expect(find.text('Fill feeders'), findsNothing);
      expect(
        find.text('No chores yet. Add one to get a reminder on set days.'),
        findsOneWidget,
      );
      final deleted = (await storedChores(app)).single;
      expect(deleted.deletedAt, isNotNull);
    },
  );

  testWidgets(
    'S03-4 AC9: a practice chore\'s row is titled with the practice\'s description',
    (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      final chore = await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          practiceKey: plan.practices[1].practiceKey,
          ruleKind: ReminderRuleKind.monthly,
          dayOfMonth: 15,
          timeOfDay: 18 * 60 + 30,
        ),
      );
      await pumpTall(app, tester);
      await openChores(tester);
      expect(textsUnder(tester, find.byKey(ValueKey('chore-${chore.id}'))), [
        'Water source checks',
        'Monthly on day 15 at 6:30 PM',
      ]);
      await tester.tap(find.text('Water source checks'));
      await tester.pumpAndSettle();
      expect(forSelection(tester), 'Water source checks');
      expect(field('Name'), findsNothing);
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreDay(tester), 15);
      expect(choreTimeText(tester), '6:30 PM');
      expect(find.text('Delete chore'), findsOneWidget);
    },
  );

  group('S03-4 AC10: a chore whose practice left the plan', () {
    Future<(SavedPlan, Reminder)> retiredChore() async {
      final plan = await choresPlan();
      final app = plan.app;
      final burn = plan.practices.first;
      final chore = await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          practiceKey: burn.practiceKey,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [DateTime.saturday],
          timeOfDay: 7 * 60,
        ),
      );
      // v2, from 2027-01-01, without Prescribed burning.
      await app.logWork(
        propertyId: plan.property.id,
        practice: plan.practices[1],
        date: DateTime.utc(2026, 6, 10),
      );
      final draft = await app.plans.startEdit(plan.property.id);
      final copy = (await app.plans.getPractices(draft.id))
          .firstWhere((p) => p.practiceKey == burn.practiceKey);
      await app.plans.deletePractice(copy.id);
      await app.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2027, 1, 1),
        changeNote: 'Dropped burning',
      );
      // Once v2 is in effect: the flag reads the plan in effect today
      // (S03-32 AC1).
      app.now = DateTime.utc(2027, 1, 5, 15);
      return (plan, chore);
    }

    testWidgets(
      'S03-4 AC10: its row shows "Not in the current plan" under the practice\'s description',
      (tester) async {
        final (plan, chore) = await retiredChore();
        await pumpTall(plan.app, tester);
        await openChores(tester);
        expect(textsUnder(tester, find.byKey(ValueKey('chore-${chore.id}'))), [
          'Prescribed burning',
          'Every Saturday at 7:00 AM',
          'Not in the current plan',
        ]);
      },
    );

    testWidgets(
      'S03-4 AC10: the editor lists the practice last and selected, with caution advice, and Save keeps it',
      (tester) async {
        final (plan, chore) = await retiredChore();
        final app = plan.app;
        await pumpTall(app, tester);
        await openChores(tester);
        await tester.tap(find.text('Prescribed burning'));
        await tester.pumpAndSettle();

        expect(forItems(tester), [
          'Water source checks',
          'Feeders and mineral supplements',
          'Something else',
          'Prescribed burning',
        ]);
        expect(forSelection(tester), 'Prescribed burning');
        expect(find.text('Recommendation'), findsOneWidget);
        expect(find.text('Not in the current plan'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ChoreEditorScreen),
            matching: find.byIcon(Icons.info),
          ),
          findsOneWidget,
        );
        // No link.
        expect(find.textContaining('Based on'), findsNothing);
        expect(find.textContaining('Source:'), findsNothing);

        // Save works and keeps the practice; the mismatch never blocks.
        await tester.tap(dayChip('Sun'));
        await tester.pumpAndSettle();
        await tapSave(tester);
        expect(find.byType(ChoresScreen), findsOneWidget);
        final saved = (await storedChores(app)).single;
        expect(saved.id, chore.id);
        expect(saved.practiceKey, chore.practiceKey);
        expect(saved.weekdays, [6, 7]);
      },
    );

    testWidgets(
      'S03-4 AC10: picking another practice replaces it, and the advice goes',
      (tester) async {
        final (plan, chore) = await retiredChore();
        final app = plan.app;
        await pumpTall(app, tester);
        await openChores(tester);
        await tester.tap(find.text('Prescribed burning'));
        await tester.pumpAndSettle();
        await pickFor(tester, 'Feeders and mineral supplements');
        expect(find.text('Not in the current plan'), findsNothing);
        // Still offered, to pick back.
        expect(forItems(tester).last, 'Prescribed burning');
        await tapSave(tester);
        final saved = (await storedChores(app)).single;
        expect(saved.practiceKey, plan.practices[2].practiceKey);
        expect(saved.id, chore.id);
        expect(find.text('Not in the current plan'), findsNothing);
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'S03-4 AC11: the chores screen and the editor meet the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final plan = await choresPlan();
        final app = plan.app;
        final chores = choreRepository(app);
        await chores.add(
          ReminderFields(
            propertyId: plan.property.id,
            title: 'Fill feeders',
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [1, 4],
            timeOfDay: 7 * 60,
          ),
        );
        final off = await chores.add(
          ReminderFields(
            propertyId: plan.property.id,
            practiceKey: plan.practices[1].practiceKey,
            ruleKind: ReminderRuleKind.monthly,
            dayOfMonth: 31,
            timeOfDay: 18 * 60,
          ),
        );
        await chores.update(
          off.id,
          ReminderFields(
            propertyId: plan.property.id,
            practiceKey: plan.practices[1].practiceKey,
            ruleKind: ReminderRuleKind.monthly,
            dayOfMonth: 31,
            timeOfDay: 18 * 60,
            enabled: false,
          ),
        );
        await chores.add(
          ReminderFields(
            propertyId: plan.property.id,
            practiceKey: 'not-in-any-plan',
            title: 'Old chore',
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [6],
            timeOfDay: 7 * 60,
          ),
        );
        await pumpTall(app, tester);
        await openChores(tester);
        expect(find.text('Not in the current plan'), findsOneWidget);
        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // The editor: weekly with an error, monthly, and the advice.
        await tester.tap(find.text('Add chore'));
        await tester.pumpAndSettle();
        await tapSave(tester);
        expect(find.text('Choose at least one day'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(find.text('Monthly'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        // Changed on 2026-12-04 (S04-22 AC3, AC5): the editor has a change
        // (Monthly), so Back now asks "Discard changes?"; "Discard" leaves.
        await pageBackDiscarding(tester);

        await tester.tap(find.text('Old chore'));
        await tester.pumpAndSettle();
        expect(find.text('Recommendation'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  }
}
