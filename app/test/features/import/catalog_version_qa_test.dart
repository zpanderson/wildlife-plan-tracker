// QA probe for S02-3 AC7 (round 6b) with the real catalogs: a practice
// added to a plan with version 1's defaults keeps them when the bundled
// version 2 (TPWD's four changes) loads; one added afterwards gets version 2.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/test_app.dart';

T? dropdownValue<T>(WidgetTester tester, String label) => tester
    .state<FormFieldState<T>>(
      find.widgetWithText(DropdownButtonFormField<T>, label),
    )
    .value;

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

/// The four practices TPWD changed, with version 1's defaults (QA read them
/// at commit df3983a) and version 2's.
final cases = [
  (
    key: 'cowbird_control',
    name: 'Cowbird control',
    activity: Activity.predatorControl,
    unit: PracticeUnit.head,
    v1Window: TimingWindow(1, 12),
    v1Frequency: Frequency.ongoing,
    v2Window: TimingWindow(3, 5),
    v2Frequency: Frequency.ongoing,
  ),
  (
    key: 'browse_surveys',
    name: 'Browse surveys',
    activity: Activity.census,
    unit: PracticeUnit.each,
    v1Window: TimingWindow(1, 12),
    v1Frequency: Frequency.once,
    v2Window: TimingWindow(12, 2),
    v2Frequency: Frequency.once,
  ),
  (
    key: 'stand_counts',
    name: 'Stand counts',
    activity: Activity.census,
    unit: PracticeUnit.each,
    v1Window: TimingWindow(1, 12),
    v1Frequency: Frequency.once,
    v2Window: TimingWindow(1, 12),
    v2Frequency: Frequency.times(5),
  ),
  (
    key: 'daylight_herd_composition',
    name: 'Daylight herd composition counts',
    activity: Activity.census,
    unit: PracticeUnit.each,
    v1Window: TimingWindow(1, 12),
    v1Frequency: Frequency.once,
    v2Window: TimingWindow(1, 12),
    v2Frequency: Frequency.times(3),
  ),
];

void expectFrequency(WidgetTester tester, Frequency f, String reason) {
  if (f.kind == FrequencyKind.times) {
    expect(fieldText(tester, 'Times a year'), '${f.count}', reason: reason);
  } else {
    expect(field('Times a year'), findsNothing, reason: reason);
    expect(
      dropdownValue<FrequencyKind>(tester, 'Frequency'),
      f.kind,
      reason: reason,
    );
  }
}

void main() {
  for (final c in cases) {
    testWidgets(
      'QA S02-3 AC7: ${c.key} saved with version 1\'s defaults keeps them in the editor and after Save under the bundled version 2; added again, it gets version 2\'s',
      (tester) async {
        final v2 = diskCatalog();
        // S02-22 made the bundled catalog version 3, S03-32 version 4,
        // S06-16 version 5 and S08-9 version 6 (2026-12-21); it keeps these
        // four version 2 values.
        // S11-4 made it version 7 (2026-12-23), with the same defaults.
        // S12-1 (2026-12-23): version 8, and S13-2: version 9, with the same defaults.
        expect(v2.version, 10);
        expect(v2.byKey(c.key)!.defaultWindow, c.v2Window);
        expect(v2.byKey(c.key)!.defaultFrequency, c.v2Frequency);

        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final draft = await app.plans.getOrCreateDraft(property.id);
        await app.plans.updateDraft(
          draft.id,
          PlanVersionsCompanion(
            startYear: const Value(2026),
            activities: Value([c.activity]),
            importStep: const Value(4),
          ),
        );
        final saved = await app.plans.addPractice(
          draft.id,
          PracticeFields(
            activity: c.activity,
            description: c.name,
            unit: c.unit,
            catalogKey: c.key,
            window: c.v1Window,
            frequency: c.v1Frequency,
          ),
        );

        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await app.pump(tester);
        await tapVisible(tester, find.text('Continue'));

        await tapVisible(tester, find.text(c.name));
        expect(appBarText('Edit practice'), findsOneWidget);
        expect(
          dropdownValue<int>(tester, 'Window starts'),
          c.v1Window.startMonth,
        );
        expect(dropdownValue<int>(tester, 'Window ends'), c.v1Window.endMonth);
        expectFrequency(tester, c.v1Frequency, 'saved ${c.key}');
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

        final stored = (await app.plans.getPractices(draft.id)).single;
        expect(stored.id, saved.id);
        expect(stored.windowStartMonth, c.v1Window.startMonth);
        expect(stored.windowEndMonth, c.v1Window.endMonth);
        expect(stored.frequencyKind, c.v1Frequency.kind);
        expect(stored.frequencyCount, c.v1Frequency.count);

        await tapVisible(tester, find.text('Add from catalog'));
        await tapVisible(tester, find.text(c.name));
        expect(appBarText('Add practice'), findsOneWidget);
        expect(
          dropdownValue<int>(tester, 'Window starts'),
          c.v2Window.startMonth,
        );
        expect(dropdownValue<int>(tester, 'Window ends'), c.v2Window.endMonth);
        expectFrequency(tester, c.v2Frequency, 'new ${c.key}');
      },
    );
  }
}
