// D04-19 (S04-35 AC13) on the guarded forms with no `discard` of their own
// (the feature form, the chore editor and the practice editor, which S04-34
// made busy while Save runs), and on the shape edit (S04-33). A tapped Home
// reminder's "Discard" runs before a form under them whose discard throws.
// The three forms set nothing in their discard that the guard can't reset,
// so each is usable again with its value: Save enabled, registered, and
// Back asks "Discard changes?". The shape edit has ended, as the user's
// "Discard" asked, and the map can start a new edit, which is asked again.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/features/import/practice_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart' show gp;
import '../../support/form_discard_helpers.dart';
import '../import/practice_editor_discard_test.dart'
    show draftWithWaterChecks, openWaterChecks, textIn, typeIn;
import '../map/add_point_test.dart' show nameField;
import '../map/draw_shapes_test.dart' show editBar, sheetButton;
import '../map/feature_form_discard_test.dart'
    show feederOnPlan, openEdit, textOf;
import '../map/feature_form_discard_test.dart' as feature show typeIn;
import '../map/shape_edit_discard_test.dart' show editingPlot;
import '../schedule/chore_editor_discard_test.dart'
    show nameText, openEditor, plannedChores, typeName;

/// A guard under the open form, registered now: asked, it answers
/// "Discard"; its discard throws.
Object _throwingUnder(FormGuards guards, List<String> log) {
  final owner = Object();
  guards.register(
    owner,
    FormGuard(
      ask: () async => true,
      discard: () async {
        log.add('discard under');
        throw StateError('under: a file not deleted');
      },
      kept: () => log.add('kept under'),
    ),
  );
  return owner;
}

/// Asks [guards] as a tapped Home reminder does, taps "Discard" in
/// [dialog], and expects the error.
Future<void> _reminderDiscardThrows(
  WidgetTester tester,
  FormGuards guards,
  Finder dialog,
) async {
  final failed = expectLater(guards.mayReplaceStack(), throwsStateError);
  await tester.pumpAndSettle();
  expect(dialog, findsOneWidget);
  await tester.tap(dialogButton(DiscardTexts.discard));
  await tester.pumpAndSettle();
  await failed;
  await tester.pumpAndSettle();
}

/// The form's Save button in its app bar.
bool _saveEnabled(WidgetTester tester) =>
    tester
        .widget<TextButton>(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.widgetWithText(TextButton, 'Save'),
          ),
        )
        .onPressed !=
    null;

/// The open form, kept: registered alone, Save enabled, and Back asks
/// "Discard changes?"; "Discard" closes it.
Future<void> _expectUsableAgain(WidgetTester tester, Finder form) async {
  expect(tester.takeException(), isNull);
  expect(form, findsOneWidget);
  expect(formGuardsOf(tester).count, 1);
  expect(_saveEnabled(tester), isTrue);
  await tester.pageBack();
  await tester.pumpAndSettle();
  await discardChanges(tester);
  expect(form, findsNothing);
}

void main() {
  group('D04-19: the forms with no discard of their own, kept after a '
      'discard that throws', () {
    testWidgets('D04-19: the feature form is usable again with its name, and '
        'nothing is written', (tester) async {
      final (map, _, feeder) = await feederOnPlan();
      await openEdit(tester, map, feeder);
      final before = await databaseRows(map.app.db);
      final log = <String>[];
      final under = _throwingUnder(formGuardsOf(tester), log);
      await feature.typeIn(tester, nameField, 'Feeder 5');

      await _reminderDiscardThrows(
        tester,
        formGuardsOf(tester),
        discardChangesDialog,
      );
      expect(log, ['discard under', 'kept under']);
      formGuardsOf(tester).unregister(under);
      expect(textOf(tester, nameField), 'Feeder 5');
      await _expectUsableAgain(tester, find.byType(FeatureFormScreen));
      expect(await databaseRows(map.app.db), before);
    });

    testWidgets('D04-19: the chore editor is usable again with its name, and '
        'nothing is written', (tester) async {
      final (plan, _, _) = await plannedChores();
      await openEditor(tester, plan.app, title: 'Fill feeders');
      final before = await databaseRows(plan.app.db);
      final log = <String>[];
      final under = _throwingUnder(formGuardsOf(tester), log);
      await typeName(tester, 'Fill troughs');

      await _reminderDiscardThrows(
        tester,
        formGuardsOf(tester),
        discardChangesDialog,
      );
      expect(log, ['discard under', 'kept under']);
      formGuardsOf(tester).unregister(under);
      expect(nameText(tester), 'Fill troughs');
      await _expectUsableAgain(tester, find.byType(ChoreEditorScreen));
      expect(await databaseRows(plan.app.db), before);
    });

    testWidgets('D04-19: the practice editor is usable again with its '
        'description, and nothing is written', (tester) async {
      final (app, _) = await draftWithWaterChecks(tester);
      await openWaterChecks(tester);
      final before = await databaseRows(app.db);
      final log = <String>[];
      final under = _throwingUnder(formGuardsOf(tester), log);
      await typeIn(tester, 'Description', 'Trough checks');

      await _reminderDiscardThrows(
        tester,
        formGuardsOf(tester),
        discardChangesDialog,
      );
      expect(log, ['discard under', 'kept under']);
      formGuardsOf(tester).unregister(under);
      expect(textIn(tester, 'Description'), 'Trough checks');
      await _expectUsableAgain(tester, find.byType(PracticeEditorScreen));
      expect(await databaseRows(app.db), before);
    });
  });

  testWidgets('D04-19: the shape edit, discarded before a form whose discard '
      'throws, has ended; the map isn\'t left stuck: "Edit shape" starts a '
      'new edit, which registers once changed and is asked again', (
    tester,
  ) async {
    final (map, id, _) = await editingPlot(tester);
    final guards = formGuardsOf(tester);
    final log = <String>[];
    final under = _throwingUnder(guards, log);
    map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
    await tester.pump();
    expect(guards.count, 2);

    await _reminderDiscardThrows(tester, guards, discardShapeDialog);
    expect(log, ['discard under', 'kept under']);
    guards.unregister(under);
    expect(editBar, findsNothing);
    expect(guards.hasChanges, isFalse);

    await sheetButton(tester, map, id, 'Edit shape');
    expect(editBar, findsOneWidget);
    map.surface.dragVertex(id, 1, [gp(29.98, -97.99)]);
    await tester.pump();
    expect(guards.count, 1);
    final asked = guards.mayReplaceStack();
    await tester.pumpAndSettle();
    expect(discardShapeDialog, findsOneWidget);
    await tester.tap(dialogButton(DiscardTexts.keepEditing));
    await tester.pumpAndSettle();
    expect(await asked, isFalse);
    expect(editBar, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
