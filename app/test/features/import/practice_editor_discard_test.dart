// S04-22 AC4, AC5 and AC7 on the practice editor of the import and edit
// wizards (D31): "Discard changes?" through S04-19's guard for the
// editor's own fields; the wizards' own prompts are unchanged.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/import/practice_editor_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'practice_years_test.dart'
    show
        addBurningFromCatalog,
        appWithDraft,
        chip,
        chipSelectedYears,
        everyYearSwitch,
        openImport,
        saveEditor;

Finder get editor => find.byType(PracticeEditorScreen);

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// "Water checks" on the draft: Habitat control, 3 each a year in
/// Liberty Pasture, May to Sep, 2025 and 2027 only, target 12.
PracticeFields waterChecks() => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Water checks',
  unit: PracticeUnit.each,
  targetAmount: 12,
  location: 'Liberty Pasture',
  years: const [2025, 2027],
  window: TimingWindow(5, 9),
  frequency: Frequency.times(3),
);

/// The import draft with "Water checks", the wizard open on step 4.
Future<(TestApp, PlanVersion)> draftWithWaterChecks(WidgetTester tester) async {
  final (app, _, draft) = await appWithDraft(practices: [waterChecks()]);
  await openImport(app, tester);
  expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
  return (app, draft);
}

Future<void> openWaterChecks(WidgetTester tester) async {
  await tapVisible(tester, find.text('Water checks'));
  expect(appBarText('Edit practice'), findsOneWidget);
}

/// The editor's text field labeled [label].
Finder textField(String label) => find.widgetWithText(TextFormField, label);

Future<void> typeIn(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(textField(label));
  await tester.pumpAndSettle();
  await tester.enterText(textField(label), text);
  await tester.pump();
}

String textIn(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: textField(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

/// The dropdown whose label is [label].
Finder dropdown<T>(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byType(DropdownButtonFormField<T>),
);

/// Opens the dropdown labeled [label] and picks [item].
Future<void> choose<T>(WidgetTester tester, String label, String item) async {
  await tapVisible(tester, dropdown<T>(label));
  await tester.ensureVisible(find.text(item).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// The text the dropdown labeled [label] shows.
T? chosen<T>(WidgetTester tester, String label) => tester
    .widget<DropdownButton<T>>(
      find.descendant(
        of: dropdown<T>(label),
        matching: find.byType(DropdownButton<T>),
      ),
    )
    .value;

void main() {
  group('S04-22 AC4: opened and closed with nothing changed, no dialog', () {
    for (final (name, back) in backs) {
      testWidgets('S04-22 AC4: "Add practice" from the catalog, prefilled, '
          'then $name', (tester) async {
        final (app, _, _) = await appWithDraft();
        await openImport(app, tester);
        await addBurningFromCatalog(tester);
        expect(appBarText('Add practice'), findsOneWidget);
        expect(textIn(tester, 'Description'), 'Prescribed burning');
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editor, findsNothing);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
      });

      testWidgets('S04-22 AC4: "Add custom practice", then $name', (
        tester,
      ) async {
        final (app, _, _) = await appWithDraft();
        await openImport(app, tester);
        await tapVisible(tester, find.text('Add custom practice').first);
        expect(appBarText('Add practice'), findsOneWidget);
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editor, findsNothing);
      });

      testWidgets('S04-22 AC4: "Edit practice" with every input filled in '
          '(target, location, window, set number of times, plan years), '
          'then $name', (tester) async {
        await draftWithWaterChecks(tester);
        await openWaterChecks(tester);
        expect(textIn(tester, 'Times a year'), '3');
        expect(chipSelectedYears(tester), [2025, 2027]);
        expect(hasChanges(tester), isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editor, findsNothing);
      });
    }
  });

  group('S04-22 AC4: every input of the editor is in the snapshot', () {
    final changes = <(String, Future<void> Function(WidgetTester))>[
      ('Description', (t) => typeIn(t, 'Description', 'Trough checks')),
      ('Target amount', (t) => typeIn(t, 'Target amount', '14')),
      ('Unit', (t) => choose<PracticeUnit>(t, 'Unit', 'acres')),
      ("In the plan's words", (t) => typeIn(t, "In the plan's words", 'Creek')),
      ('Window starts', (t) => choose<int>(t, 'Window starts', 'Apr')),
      ('Window ends', (t) => choose<int>(t, 'Window ends', 'Oct')),
      ('Frequency', (t) => choose<FrequencyKind>(t, 'Frequency', 'Monthly')),
      ('Times a year', (t) => typeIn(t, 'Times a year', '4')),
      ('Every plan year', (t) => tapVisible(t, everyYearSwitch())),
      ('a plan year', (t) => tapVisible(t, chip(2026))),
    ];
    for (final (name, change) in changes) {
      testWidgets('S04-22 AC4: $name is a change; "Discard" leaves the '
          'database as it was', (tester) async {
        final (app, _) = await draftWithWaterChecks(tester);
        await openWaterChecks(tester);
        final before = await databaseRows(app.db);
        await change(tester);
        expect(hasChanges(tester), isTrue);
        await systemBackSettled(tester);
        await discardChanges(tester);
        expect(editor, findsNothing);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(await databaseRows(app.db), before);
      });
    }

    testWidgets('S04-22 AC4 (reading): "Times a year" hidden by another '
        'frequency, and years hidden by "Every plan year", which Save '
        "doesn't write, are no change", (tester) async {
      final (app, _, _) = await appWithDraft();
      await openImport(app, tester);
      await addBurningFromCatalog(tester);
      await tapVisible(tester, everyYearSwitch());
      await tapVisible(tester, chip(2026));
      expect(hasChanges(tester), isTrue);
      await tapVisible(tester, everyYearSwitch());
      expect(hasChanges(tester), isFalse);
      final frequency = chosen<FrequencyKind>(tester, 'Frequency');
      await choose<FrequencyKind>(tester, 'Frequency', 'Set number of times');
      await typeIn(tester, 'Times a year', '5');
      expect(hasChanges(tester), isTrue);
      await choose<FrequencyKind>(tester, 'Frequency', switch (frequency) {
        FrequencyKind.once => 'Once',
        FrequencyKind.weekly => 'Weekly',
        FrequencyKind.monthly => 'Monthly',
        FrequencyKind.ongoing => 'Ongoing',
        _ => throw StateError('$frequency'),
      });
      expect(hasChanges(tester), isFalse);
      await appBarBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editor, findsNothing);
    });
  });

  group("S04-22 AC4: the wizards' own prompts are unchanged", () {
    testWidgets('S04-22 AC4: after the editor\'s "Discard", the import '
        'wizard shows no dialog, and "Discard import" still asks "Discard '
        'this plan import?"', (tester) async {
      final (app, draft) = await draftWithWaterChecks(tester);
      await openWaterChecks(tester);
      await typeIn(tester, 'Description', 'Trough checks');
      await appBarBackSettled(tester);
      await discardChanges(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
      expect(find.text('Water checks'), findsOneWidget);

      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard import'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this plan import?'), findsOneWidget);
      expect(discardChangesDialog, findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await app.plans.getPractices(draft.id), hasLength(1));
    });

    testWidgets('S04-22 AC4: in the edit wizard, the editor asks for its own '
        'fields; after its "Discard" the draft is unchanged, so closing the '
        'wizard asks "Discard this edit?" as before; after a saved change '
        '"Discard changes" asks "Discard your plan changes?"', (tester) async {
      final plan = await appWithSavedPlan(startYear: 2024, endYear: 2028);
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      for (var i = 1; i < 4; i++) {
        await nextStep(tester);
      }
      await tapVisible(tester, find.text('Prescribed burning'));
      expect(appBarText('Edit practice'), findsOneWidget);
      await typeIn(tester, "In the plan's words", 'East pasture');
      await systemBackSettled(tester);
      expect(discardChangesDialog, findsOneWidget);
      await discardChanges(tester);
      expect(editor, findsNothing);

      await tapVisible(tester, find.byTooltip('Close'));
      expect(find.text('Discard this edit?'), findsOneWidget);
      expect(discardChangesDialog, findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tapVisible(tester, find.text('Prescribed burning'));
      await typeIn(tester, "In the plan's words", 'East pasture');
      await saveEditor(tester);
      expect(find.byType(AlertDialog), findsNothing, reason: 'Save never asks');
      expect(editor, findsNothing);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard changes'));
      await tester.pumpAndSettle();
      expect(find.text('Discard your plan changes?'), findsOneWidget);
      expect(discardChangesDialog, findsNothing);
    });
  });

  group('S04-22 AC5: the practice editor', () {
    testWidgets('S04-22 AC5: typing and deleting the same text, and choosing '
        'a value and the first one again, shows no dialog', (tester) async {
      await draftWithWaterChecks(tester);
      await openWaterChecks(tester);
      await typeIn(tester, 'Description', 'Water checksx');
      expect(hasChanges(tester), isTrue);
      await typeIn(tester, 'Description', 'Water checks');
      await typeIn(tester, 'Target amount', '');
      await typeIn(tester, 'Target amount', '12');
      await choose<int>(tester, 'Window ends', 'Oct');
      await choose<int>(tester, 'Window ends', 'Sep');
      await tapVisible(tester, chip(2026));
      await tapVisible(tester, chip(2026));
      expect(hasChanges(tester), isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editor, findsNothing);
    });

    for (final (name, back) in backs) {
      testWidgets('S04-22 AC5: with a change, $name asks; "Keep editing" '
          'keeps every value; "Discard" closes the editor and the database '
          'is unchanged', (tester) async {
        final (app, _) = await draftWithWaterChecks(tester);
        await openWaterChecks(tester);
        final before = await databaseRows(app.db);
        await typeIn(tester, 'Description', 'Trough checks');
        await typeIn(tester, 'Times a year', '4');
        await choose<int>(tester, 'Window starts', 'Apr');
        await tapVisible(tester, chip(2026));

        await back(tester);
        expect(discardChangesDialog, findsOneWidget);
        await keepEditing(tester);
        expect(editor, findsOneWidget);
        expect(textIn(tester, 'Description'), 'Trough checks');
        expect(textIn(tester, 'Target amount'), '12');
        expect(textIn(tester, "In the plan's words"), 'Liberty Pasture');
        expect(textIn(tester, 'Times a year'), '4');
        expect(chosen<int>(tester, 'Window starts'), 4);
        expect(chipSelectedYears(tester), [2025, 2026, 2027]);

        await back(tester);
        await discardChanges(tester);
        expect(editor, findsNothing);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(await databaseRows(app.db), before);
        expect(hasChanges(tester), isFalse);
      });
    }
  });

  group('S04-22 AC7: Save', () {
    // Changed on 2026-12-05 by S04-34 AC9 (v0.4.0 observation 78): the
    // failed write reached the zone with no message. Save now catches it
    // and says "The practice couldn't be saved."; nothing reaches the zone,
    // and Save can be tapped again.
    testWidgets('S04-22 AC7, S04-34 AC9: when Save fails, "The practice '
        'couldn\'t be saved." shows, the editor stays open with its values, '
        'Save can be tapped again, and Back still asks', (tester) async {
      final (app, _) = await draftWithWaterChecks(tester);
      await openWaterChecks(tester);
      final before = await databaseRows(app.db);
      await refuseWrites(app.db, 'planned_practices');
      await typeIn(tester, 'Description', 'Trough checks');
      final errors = await tapCatchingErrors(
        tester,
        find.widgetWithText(FilledButton, 'Save'),
      );
      expect(errors, isEmpty, reason: 'no error goes unhandled');
      expect(find.text(practiceSaveFailedMessage), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing, reason: 'Save never asks');
      expect(editor, findsOneWidget);
      expect(textIn(tester, 'Description'), 'Trough checks');
      expect(hasChanges(tester), isTrue);

      // Save can be tapped again; it fails again and says so again.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text(practiceSaveFailedMessage), findsNothing);
      expect(
        await tapCatchingErrors(
          tester,
          find.widgetWithText(FilledButton, 'Save'),
        ),
        isEmpty,
      );
      expect(find.text(practiceSaveFailedMessage), findsOneWidget);
      expect(editor, findsOneWidget);
      expect(textIn(tester, 'Description'), 'Trough checks');

      await appBarBackSettled(tester);
      await discardChanges(tester);
      expect(editor, findsNothing);
      expect(await databaseRows(app.db), before);
    });

    testWidgets('S04-22 AC7: Save never asks: a changed practice saves and '
        'closes with no dialog, and isn\'t registered', (tester) async {
      final (app, draft) = await draftWithWaterChecks(tester);
      await openWaterChecks(tester);
      await typeIn(tester, 'Description', 'Trough checks');
      await saveEditor(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editor, findsNothing);
      expect(hasChanges(tester), isFalse);
      final [saved] = await app.plans.getPractices(draft.id);
      expect(saved.description, 'Trough checks');
    });

    testWidgets('S04-22 AC7: "Delete practice" on a changed practice deletes '
        'it with no "Discard changes?"', (tester) async {
      final (app, draft) = await draftWithWaterChecks(tester);
      await openWaterChecks(tester);
      await typeIn(tester, 'Description', 'Trough checks');
      await tapVisible(tester, find.text('Delete practice'));
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(editor, findsNothing);
      expect(hasChanges(tester), isFalse);
      expect(await app.plans.getPractices(draft.id), isEmpty);
    });
  });
}
