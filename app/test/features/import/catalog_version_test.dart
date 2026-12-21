// S02-3 AC7: a practice added to a plan keeps its own unit, window and
// frequency when a newer catalog changes the defaults.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/test_app.dart';

/// The version 1 catalog's prescribed burning, as added to a plan.
const v1Unit = PracticeUnit.acres;
final v1Window = TimingWindow(12, 3);
const v1Frequency = Frequency.once;

/// A version 2 catalog (fixture) whose prescribed burning has other
/// defaults.
Catalog v2Catalog() {
  final disk = diskCatalog();
  return Catalog(
    version: 2,
    updated: '2026-11-29',
    source: 'Fixture version 2',
    practices: [
      for (final p in disk.practices)
        p.key == 'prescribed_burning'
            ? CatalogPractice(
                key: p.key,
                activity: p.activity,
                name: 'Prescribed burning (version 2)',
                defaultUnit: PracticeUnit.hours,
                defaultWindow: TimingWindow(1, 2),
                defaultFrequency: Frequency.times(2),
                tpwdRef: 'Fixture guidelines, p. 1',
              )
            : p,
    ],
  );
}

T? dropdownValue<T>(WidgetTester tester, String label) => tester
    .state<FormFieldState<T>>(
      find.widgetWithText(DropdownButtonFormField<T>, label),
    )
    .value;

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

void main() {
  testWidgets(
    'S02-3 AC7: a practice added from the version 1 catalog keeps its values when version 2 loads; new practices get version 2',
    (tester) async {
      final v1 = diskCatalog().byKey('prescribed_burning')!;
      expect(v1.defaultUnit, v1Unit);
      expect(v1.defaultWindow, v1Window);
      expect(v1.defaultFrequency, v1Frequency);

      final app = TestApp(catalog: v2Catalog);
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      final draft = await app.plans.getOrCreateDraft(property.id);
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          startYear: Value(2026),
          activities: Value([Activity.habitatControl]),
          importStep: Value(4),
        ),
      );
      final saved = await app.plans.addPractice(
        draft.id,
        PracticeFields(
          activity: Activity.habitatControl,
          description: v1.name,
          unit: v1.defaultUnit,
          catalogKey: v1.key,
          window: v1.defaultWindow,
          frequency: v1.defaultFrequency,
        ),
      );

      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await app.pump(tester);
      await tapVisible(tester, find.text('Continue'));

      // The saved practice still shows its own values.
      await tapVisible(tester, find.text('Prescribed burning'));
      expect(appBarText('Edit practice'), findsOneWidget);
      expect(fieldText(tester, 'Description'), 'Prescribed burning');
      expect(dropdownValue<PracticeUnit>(tester, 'Unit'), PracticeUnit.acres);
      expect(dropdownValue<int>(tester, 'Window starts'), 12);
      expect(dropdownValue<int>(tester, 'Window ends'), 3);
      expect(find.text('Once'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

      final stored = (await app.plans.getPractices(draft.id)).single;
      expect(stored.id, saved.id);
      expect(stored.unit, PracticeUnit.acres);
      expect(stored.windowStartMonth, 12);
      expect(stored.windowEndMonth, 3);
      expect(stored.frequencyKind, FrequencyKind.once);
      expect(stored.frequencyCount, isNull);

      // A practice added now gets the version 2 defaults.
      await tapVisible(tester, find.text('Add from catalog'));
      await tapVisible(tester, find.text('Prescribed burning (version 2)'));
      expect(appBarText('Add practice'), findsOneWidget);
      expect(dropdownValue<PracticeUnit>(tester, 'Unit'), PracticeUnit.hours);
      expect(dropdownValue<int>(tester, 'Window starts'), 1);
      expect(dropdownValue<int>(tester, 'Window ends'), 2);
      expect(fieldText(tester, 'Times a year'), '2');
    },
  );
}
