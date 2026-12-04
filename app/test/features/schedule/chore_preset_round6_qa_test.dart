// QA round 6 (v0.4.0), S04-29 AC4: a practice's preset applies only when
// no day is chosen under either kind of "Repeats". The developer's reading
// (the owner was away): "Saturday is kept under Weekly" means the editor
// still shows it when switched back, and Save writes only the kind shown.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'chore_followups_test.dart' show openEditor;
import 'chores_screen_test.dart'
    show
        choreDay,
        choreRepository,
        choresPlan,
        dayChip,
        forSelection,
        openChores,
        pickFor,
        repeats,
        selectedDays,
        storedChores,
        tapSave;

void main() {
  group('QA S04-29 AC4', () {
    testWidgets('QA S04-29 AC4 (reading 4): the saved "Every Saturday" chore '
        'switched to Monthly, a Weekly practice picked, then saved on '
        'Monthly: Save writes Monthly on the day shown (day 1) and no '
        'weekdays', (tester) async {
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
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreDay(tester), 1);
      await tapSave(tester);
      final row = (await storedChores(app)).single;
      expect(row.id, saved.id);
      expect(row.practiceKey, plan.practices[2].practiceKey);
      expect(row.ruleKind, ReminderRuleKind.monthly);
      expect(row.dayOfMonth, 1);
      expect(row.weekdays, isEmpty);
      expect(row.timeOfDay, 7 * 60);
    });

    testWidgets('QA S04-29 AC4: a new chore with Saturday chosen, switched to '
        'Monthly, then a Weekly practice: Monthly stays, and Weekly still '
        'has Saturday only (not the preset\'s Monday)', (tester) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Sat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(forSelection(tester), 'Feeders and mineral supplements');
      expect(repeats(tester), ReminderRuleKind.monthly);
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      expect(selectedDays(tester), ['Sat']);
    });

    testWidgets('QA S04-29 AC4: a weekday cleared but a day of the month '
        'chosen: a Weekly practice still doesn\'t apply its preset', (
      tester,
    ) async {
      final plan = await choresPlan();
      await pumpTall(plan.app, tester);
      await openChores(tester);
      await tester.tap(find.text('Add chore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byType(DropdownButtonFormField<int>));
      await tester.tap(find.text('10').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Sat'));
      await tester.pumpAndSettle();
      await tester.tap(dayChip('Sat'));
      await tester.pumpAndSettle();
      expect(selectedDays(tester), isEmpty);
      await pickFor(tester, 'Feeders and mineral supplements');
      expect(repeats(tester), ReminderRuleKind.weekly);
      expect(selectedDays(tester), isEmpty);
      await tester.tap(find.text('Monthly'));
      await tester.pumpAndSettle();
      expect(choreDay(tester), 10);
    });

    testWidgets('QA S04-29 AC4: a saved weekly chore with its weekday '
        'cleared and no day of the month chosen: no day under either kind, '
        'so a Monthly practice applies its preset (Monthly, day 1)', (
      tester,
    ) async {
      final plan = await choresPlan();
      final app = plan.app;
      await choreRepository(app).add(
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
      await tester.tap(dayChip('Sat'));
      await tester.pumpAndSettle();
      expect(selectedDays(tester), isEmpty);
      await pickFor(tester, 'Water source checks');
      expect(repeats(tester), ReminderRuleKind.monthly);
      expect(choreDay(tester), 1);
    });
  });
}
