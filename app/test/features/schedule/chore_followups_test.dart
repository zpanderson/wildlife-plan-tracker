// S03-32 AC2 ("Not in the current plan" on "Repeating chores" and in the
// editor reads the plan in effect today) and AC9 (a practice's preset
// applies only while no day is chosen).
import 'package:flutter_test/flutter_test.dart';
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

import '../../support/plan_edit_helpers.dart';
import '../../support/reminder_helpers.dart';
import '../../support/test_app.dart';
import 'chores_screen_test.dart'
    show
        choreDay,
        choreRepository,
        choreTimeText,
        choresPlan,
        dayChip,
        feeders,
        forItems,
        forSelection,
        openChores,
        pickFor,
        repeats,
        selectedDays,
        storedChores,
        tapSave;

/// "Brush management": weekly, year-round.
PracticeFields brushManagement() => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Brush management',
  unit: PracticeUnit.acres,
  window: TimingWindow.yearRound,
  frequency: Frequency.weekly,
);

typedef TwoVersions = ({TestApp app, Reminder brushChore, Reminder waterChore});

/// AC1's property: v1 (from 2026-01-01) has Brush management and Feeders;
/// v2, saved on 2026-11-20 to take effect on 2027-01-01, drops Brush
/// management and adds Water source checks. A chore for each, and today
/// [today].
Future<TwoVersions> twoVersions(DateTime today) async {
  final plan = await appWithSavedPlan(
    files: const [],
    practices: [brushManagement(), feeders()],
    now: DateTime.utc(2026, 11, 20, 15),
  );
  final app = plan.app;
  final brush = plan.practices.first;
  await app.logWork(
    propertyId: plan.property.id,
    practice: plan.practices[1],
    date: DateTime.utc(2026, 6, 10),
  );
  final draft = await app.plans.startEdit(plan.property.id);
  final copy = (await app.plans.getPractices(draft.id))
      .firstWhere((p) => p.practiceKey == brush.practiceKey);
  await app.plans.deletePractice(copy.id);
  final water = await app.plans.addPractice(draft.id, waterChecks());
  await app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2027, 1, 1),
    changeNote: 'Brush done; water added',
  );
  final chores = choreRepository(app);
  final brushChore = await chores.add(
    ReminderFields(
      propertyId: plan.property.id,
      practiceKey: brush.practiceKey,
      ruleKind: ReminderRuleKind.weekly,
      weekdays: const [DateTime.saturday],
      timeOfDay: 7 * 60,
    ),
  );
  final waterChore = await chores.add(
    ReminderFields(
      propertyId: plan.property.id,
      practiceKey: water.practiceKey,
      ruleKind: ReminderRuleKind.monthly,
      dayOfMonth: 15,
      timeOfDay: 18 * 60,
    ),
  );
  app.now = today;
  return (app: app, brushChore: brushChore, waterChore: waterChore);
}

Finder chore(Reminder chore) => find.byKey(ValueKey('chore-${chore.id}'));

Finder advice() => find.descendant(
  of: find.byType(ChoreEditorScreen),
  matching: find.text('Not in the current plan'),
);

Future<void> openEditor(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
  expect(find.byType(ChoreEditorScreen), findsOneWidget);
}

void main() {
  group('S03-32 AC2: "Repeating chores" with v2 taking effect on '
      '2027-01-01', () {
    testWidgets('S03-32 AC2: on 2026-11-29, Brush management (v1) has no '
        'flag and no advice; Water source checks (v2) has both, in its '
        'place in "For"; Save keeps each practice', (tester) async {
      final t = await twoVersions(DateTime.utc(2026, 11, 29, 15));
      await pumpTall(t.app, tester);
      await openChores(tester);
      expect(textsUnder(tester, chore(t.brushChore)), [
        'Brush management',
        'Every Saturday at 7:00 AM',
      ]);
      expect(textsUnder(tester, chore(t.waterChore)), [
        'Water source checks',
        'Monthly on day 15 at 6:00 PM',
        'Not in the current plan',
      ]);

      // Brush management: listed last (the active version, v2, doesn't
      // have it), selected, with no advice.
      await openEditor(tester, 'Brush management');
      expect(forItems(tester), [
        'Feeders and mineral supplements',
        'Water source checks',
        'Something else',
        'Brush management',
      ]);
      expect(forSelection(tester), 'Brush management');
      expect(advice(), findsNothing);
      expect(find.text('Recommendation'), findsNothing);
      await tapSave(tester);
      expect(find.byType(ChoresScreen), findsOneWidget);

      // Water source checks: in its place in "For", selected, with advice.
      await openEditor(tester, 'Water source checks');
      expect(forItems(tester), [
        'Feeders and mineral supplements',
        'Water source checks',
        'Something else',
      ]);
      expect(forSelection(tester), 'Water source checks');
      expect(advice(), findsOneWidget);
      expect(find.text('Recommendation'), findsOneWidget);
      await tapSave(tester);
      expect(find.byType(ChoresScreen), findsOneWidget);

      final stored = {for (final row in await storedChores(t.app)) row.id: row};
      expect(stored[t.brushChore.id]!.practiceKey, t.brushChore.practiceKey);
      expect(stored[t.waterChore.id]!.practiceKey, t.waterChore.practiceKey);
    });

    testWidgets('S03-32 AC2: on 2027-01-01, Brush management has the flag '
        'and its editor lists it last, selected, with the advice; Water '
        'source checks has neither; Save keeps each practice', (tester) async {
      final t = await twoVersions(DateTime.utc(2027, 1, 1, 15));
      await pumpTall(t.app, tester);
      await openChores(tester);
      expect(textsUnder(tester, chore(t.brushChore)), [
        'Brush management',
        'Every Saturday at 7:00 AM',
        'Not in the current plan',
      ]);
      expect(textsUnder(tester, chore(t.waterChore)), [
        'Water source checks',
        'Monthly on day 15 at 6:00 PM',
      ]);

      await openEditor(tester, 'Brush management');
      expect(forItems(tester).last, 'Brush management');
      expect(forSelection(tester), 'Brush management');
      expect(advice(), findsOneWidget);
      await tapSave(tester);

      await openEditor(tester, 'Water source checks');
      expect(forSelection(tester), 'Water source checks');
      expect(advice(), findsNothing);
      await tapSave(tester);

      final stored = {for (final row in await storedChores(t.app)) row.id: row};
      expect(stored[t.brushChore.id]!.practiceKey, t.brushChore.practiceKey);
      expect(stored[t.waterChore.id]!.practiceKey, t.waterChore.practiceKey);
    });

    testWidgets('S03-32 AC2: picking a practice that takes effect later, for '
        'a new chore, shows the advice and saves', (tester) async {
      final t = await twoVersions(DateTime.utc(2026, 11, 29, 15));
      await pumpTall(t.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await pickFor(tester, 'Water source checks');
      expect(advice(), findsOneWidget);
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(advice(), findsNothing);
      await pickFor(tester, 'Water source checks');
      await tapSave(tester);
      expect(find.byType(ChoresScreen), findsOneWidget);
      expect(await storedChores(t.app), hasLength(3));
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('S03-32 AC2 (NFR-5): at 2.0x on a 320 × 568 phone, the rows '
        'with and without the flag, and the editor with the advice, meet '
        'both guidelines (${brightness.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final t = await twoVersions(DateTime.utc(2026, 11, 29, 15));
      // Reach "Repeating chores" on a tall screen, then become the phone.
      await pumpTall(t.app, tester);
      await openChores(tester);
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final handle = tester.ensureSemantics();
      Future<void> check(String screen) async {
        await expectLater(
          tester,
          meetsGuideline(androidTapTargetGuideline),
          reason: screen,
        );
        await expectLater(
          tester,
          meetsGuideline(textContrastGuideline),
          reason: screen,
        );
      }

      for (final row in [chore(t.brushChore), chore(t.waterChore)]) {
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await check('chores at $row');
      }
      expect(
        find.descendant(
          of: chore(t.waterChore),
          matching: find.text('Not in the current plan'),
        ),
        findsOneWidget,
      );

      await tapVisible(tester, find.text('Water source checks'));
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(advice());
      await tester.pumpAndSettle();
      expect(find.text('Recommendation'), findsOneWidget);
      await check('editor with the advice');
      await tester.ensureVisible(find.text('Save'));
      await tester.pumpAndSettle();
      await check('editor, Save');
      handle.dispose();
    });
  }

  group('S03-32 AC9: a preset applies only while no day is chosen', () {
    testWidgets('S03-32 AC9: a new chore with Wed and Fri chosen, then a '
        'Weekly practice: Weekly, Wed and Fri stay', (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Wed'));
      await tester.tap(dayChip('Fri'));
      await tester.pumpAndSettle();
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(selectedDays(tester), ['Wed', 'Fri']);
    });

    testWidgets('S03-32 AC9: a saved chore "Every Saturday at 7:00 AM" for '
        'Feeders, switched to a Monthly practice, stays Weekly on Saturday at '
        '7:00 AM, and saves so', (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      final saved = await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          practiceKey: plan.practices[2].practiceKey,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [DateTime.saturday],
          timeOfDay: 7 * 60,
        ),
      );
      await pumpTall(app, tester);
      await openChores(tester);
      await openEditor(tester, 'Feeders and mineral supplements');
      await pickFor(tester, 'Water source checks');
      expect(forSelection(tester), 'Water source checks');
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(selectedDays(tester), ['Sat']);
      expect(choreTimeText(tester), '7:00 AM');
      await tapSave(tester);
      final row = (await storedChores(app)).single;
      expect(row.id, saved.id);
      expect(row.practiceKey, plan.practices[1].practiceKey);
      expect(row.ruleKind, ReminderRuleKind.weekly);
      expect(row.weekdays, [DateTime.saturday]);
      expect(row.timeOfDay, 7 * 60);
    });

    testWidgets('S03-32 AC9: a saved monthly chore on day 15, switched to a '
        'Weekly practice, stays Monthly on day 15', (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          practiceKey: plan.practices[1].practiceKey,
          ruleKind: ReminderRuleKind.monthly,
          dayOfMonth: 15,
          timeOfDay: 18 * 60,
        ),
      );
      await pumpTall(app, tester);
      await openChores(tester);
      await openEditor(tester, 'Water source checks');
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreDay(tester), 15);
      expect(choreTimeText(tester), '6:00 PM');
    });

    testWidgets('S03-32 AC9: a new chore with no day chosen: a Weekly '
        'practice gives Weekly and Monday, a Monthly one Monthly and day 1, '
        'as before, and the time never changes', (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      final time = choreTimeText(tester);
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(selectedDays(tester), ['Mon']);
      expect(choreTimeText(tester), time);

      // Monday is now chosen, so a Monthly practice changes only "For".
      await pickFor(tester, 'Water source checks');
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(selectedDays(tester), ['Mon']);
      await tapSave(tester);

      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await pickFor(tester, 'Water source checks');
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreDay(tester), 1);
      expect(choreTimeText(tester), time);
    });

    testWidgets('S03-32 AC9: a day chosen and cleared again lets the preset '
        'apply', (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Wed'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Wed'));
      await tester.pumpAndSettle();
      expect(selectedDays(tester), isEmpty);
      await pickFor(tester, 'Water source checks');
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreDay(tester), 1);
    });
  });

  group('S04-29 AC4: a preset applies only when no day is chosen under '
      'either kind', () {
    testWidgets('S04-29 AC4: a saved "Every Saturday" chore switched to '
        'Monthly, then a Weekly practice: "Repeats" stays Monthly, and '
        'Saturday is kept under Weekly', (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      final saved = await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          practiceKey: plan.practices[1].practiceKey,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [DateTime.saturday],
          timeOfDay: 7 * 60,
        ),
      );
      await pumpTall(app, tester);
      await openChores(tester);
      await openEditor(tester, 'Water source checks');
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(forSelection(tester), 'Feeders and mineral supplements');
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreTimeText(tester), '7:00 AM');

      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      expect(selectedDays(tester), ['Sat']);
      await tapSave(tester);
      final row = (await storedChores(app)).single;
      expect(row.id, saved.id);
      expect(row.practiceKey, plan.practices[2].practiceKey);
      expect(row.ruleKind, ReminderRuleKind.weekly);
      expect(row.weekdays, [DateTime.saturday]);
      expect(row.timeOfDay, 7 * 60);
    });

    testWidgets('S04-29 AC4: a saved monthly chore on day 15 switched to '
        'Weekly with no weekday, then a Monthly practice: "Repeats" stays '
        'Weekly, and day 15 is kept under Monthly', (tester) async {
      final plan = await choresPlan();
      final app = plan.app;
      await choreRepository(app).add(
        ReminderFields(
          propertyId: plan.property.id,
          practiceKey: plan.practices[2].practiceKey,
          ruleKind: ReminderRuleKind.monthly,
          dayOfMonth: 15,
          timeOfDay: 18 * 60,
        ),
      );
      await pumpTall(app, tester);
      await openChores(tester);
      await openEditor(tester, 'Feeders and mineral supplements');
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      expect(selectedDays(tester), isEmpty);
      await pickFor(tester, 'Water source checks');
      expect(forSelection(tester), 'Water source checks');
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(selectedDays(tester), isEmpty);

      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(choreDay(tester), 15);
      expect(choreTimeText(tester), '6:00 PM');
    });
  });
}
