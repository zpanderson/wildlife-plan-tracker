// QA round 10a, S03-30 widget probes: the "Discard this edit?" prompt
// (system back on step 1 against later steps, taps outside, "Keep draft"
// keeping the draft intact, a double tap, walking every step with no
// change, a draft whose base is gone) and the advice on the new version's
// date (two years, version 3, "Use" revalidating).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

const _title = 'Discard this edit?';

Finder _dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

Future<void> _close(WidgetTester tester) =>
    tapVisible(tester, find.byTooltip('Close'));

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// What the draft says, row and children, to check "Keep draft" keeps it.
Future<Object> _snapshot(TestApp app, String propertyId) async {
  final draft = (await app.plans.getEditDraft(propertyId))!;
  return (
    draft.id,
    draft.importStep,
    draft.startYear,
    draft.endYear,
    draft.targetSpecies,
    draft.preparer,
    draft.activities,
    draft.updatedAt,
    [
      for (final p in await app.plans.getPractices(draft.id))
        (p.id, p.practiceKey, p.description, p.targetAmount, p.updatedAt),
    ],
    [
      for (final l in await app.planDocuments.linksFor(draft.id))
        (l.id, l.documentId, l.position),
    ],
  ).toString();
}

void main() {
  group('QA S03-30 AC2 to AC4 (round 10a)', () {
    testWidgets('QA S03-30 AC2: system back on steps 2 to 5 goes back a step '
        'with no dialog; the close button on any step of an unchanged edit '
        'asks', (tester) async {
      final plan = await appWithSavedPlan();
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await toReview(tester);
      for (final step in [
        'Step 4 of 5: Practices',
        'Step 3 of 5: Activities',
        'Step 2 of 5: Property',
        'Step 1 of 5: Plan document',
      ]) {
        await _back(tester);
        expect(find.text(_title), findsNothing, reason: step);
        expect(find.text(step), findsOneWidget);
      }
      for (var i = 0; i < 4; i++) {
        await _close(tester);
        expect(find.text(_title), findsOneWidget, reason: 'step ${i + 1}');
        // System back: the dialog goes, the wizard stays on its step.
        await _back(tester);
        expect(find.text(_title), findsNothing);
        expect(find.textContaining('Step ${i + 1} of 5'), findsOneWidget);
        await nextStep(tester);
      }
    });

    testWidgets('QA S03-30 AC2: taps outside the dialog, at each corner and '
        'edge, do nothing', (tester) async {
      final plan = await appWithSavedPlan();
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await _close(tester);
      final size = tester.view.physicalSize / tester.view.devicePixelRatio;
      for (final at in [
        const Offset(2, 2),
        Offset(size.width - 2, 2),
        Offset(2, size.height - 2),
        Offset(size.width - 2, size.height - 2),
        Offset(size.width / 2, 2),
        Offset(size.width / 2, size.height - 2),
      ]) {
        await tester.tapAt(at);
        await tester.pumpAndSettle();
        expect(find.text(_title), findsOneWidget, reason: '$at');
      }
      expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
    });

    testWidgets('QA S03-30 AC3: "Keep draft" leaves the draft exactly as it '
        'was; "Continue editing" reopens its step, and closing again asks '
        'again', (tester) async {
      final plan = await appWithSavedPlan(
        files: ['Plan 2024.PDF', 'IMG_1.jpg'],
      );
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await nextStep(tester);
      await nextStep(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final before = await _snapshot(plan.app, plan.property.id);
      await _close(tester);
      await tester.tap(_dialogButton('Keep draft'));
      await tester.pumpAndSettle();

      expect(appBarText('Plan'), findsOneWidget);
      expect(find.text('Unsaved plan changes'), findsOneWidget);
      expect(await _snapshot(plan.app, plan.property.id), before);

      await tapVisible(tester, find.text('Continue editing'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      await _close(tester);
      expect(find.text(_title), findsOneWidget);
      await tester.tap(_dialogButton('Keep draft'));
      await tester.pumpAndSettle();
      expect(await _snapshot(plan.app, plan.property.id), before);
    });

    testWidgets('QA S03-30 AC2: two quick taps on the close button ask once', (
      tester,
    ) async {
      final plan = await appWithSavedPlan();
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await tester.tap(find.byTooltip('Close'));
      await tester.tap(find.byTooltip('Close'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text(_title), findsOneWidget);
      await tester.tap(_dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(find.text(_title), findsNothing);
      expect(appBarText('Plan'), findsOneWidget);
      expect(find.text('Unsaved plan changes'), findsNothing);
    });

    for (final (name, setup) in <(String, Future<SavedPlan> Function())>[
      (
        'prepared by the owner, plan years 2026 to 2030, no file',
        () => appWithSavedPlan(
          files: const [],
          endYear: 2030,
          preparedByOwner: true,
        ),
      ),
      (
        'a practice for 2027 and 2026 only (stored in that order), a '
            'decimal target and no location',
        () => appWithSavedPlan(
          endYear: 2028,
          practices: [
            PracticeFields(
              activity: Activity.habitatControl,
              description: 'Brush management',
              unit: PracticeUnit.acres,
              targetAmount: 12.5,
              catalogKey: 'brush_management',
              years: const [2027, 2026],
              window: TimingWindow(1, 2),
            ),
            spotlightCounts(),
            hogControl(),
          ],
          extraActivities: [Activity.erosionControl],
        ),
      ),
    ]) {
      testWidgets('QA S03-30 AC1/AC2: walking every step with Next and no '
          'change still asks ($name)', (tester) async {
        final plan = await setup();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await toReview(tester);
        expect(
          await plan.app.importService.isEditUnchanged(
            (await plan.app.plans.getEditDraft(plan.property.id))!.id,
          ),
          isTrue,
        );
        await _close(tester);
        expect(find.text(_title), findsOneWidget);
      });
    }

    testWidgets('QA S03-30 AC4: a draft whose base was deleted closes with no '
        'dialog and no error', (tester) async {
      final plan = await appWithSavedPlan();
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await (plan.app.db.update(plan.app.db.planVersions)
            ..where((v) => v.id.equals(plan.version.id)))
          .write(PlanVersionsCompanion(deletedAt: Value(DateTime.utc(2026))));
      await _close(tester);
      expect(find.text(_title), findsNothing);
      expect(tester.takeException(), isNull);
      expect(appBarText('Edit plan'), findsNothing);
      expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
    });
  });

  group('QA S03-30 AC5 to AC7 (round 10a)', () {
    Future<SavedPlan> withDraftFrom(int startYear, {bool v2 = false}) async {
      final plan = await appWithSavedPlan();
      if (v2) {
        final v2 = await saveSecondVersion(
          plan,
          effectiveFrom: DateTime.utc(2026, 6, 1),
        );
        // Work under version 2, so the edit saves as version 3.
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: (await plan.app.plans.getPractices(v2.id)).first,
          date: DateTime.utc(2026, 7, 10),
          amount: 5,
        );
      } else {
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: plan.practices.first,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
      }
      final draft = await plan.app.plans.startEdit(plan.property.id);
      await plan.app.plans.updateDraft(
        draft.id,
        PlanVersionsCompanion(
          startYear: Value(startYear),
          importStep: const Value(5),
        ),
      );
      return plan;
    }

    Future<void> openDialog(WidgetTester tester, String title) async {
      await openPlanScreen(tester);
      await tapVisible(tester, find.text('Continue editing'));
      await saveChanges(tester);
      expect(find.text(title), findsOneWidget);
    }

    String takesEffect(WidgetTester tester) =>
        tester.widget<TextFormField>(field('Takes effect')).controller!.text;

    testWidgets('QA S03-30 AC6/AC7: plan years from 2028: the two-year text '
        'on today\'s date; "Use Jan 1, 2028" sets the date and revalidates '
        '(too late today), the advice goes, and Save is blocked', (
      tester,
    ) async {
      final plan = await withDraftFrom(2028);
      await pumpTall(plan.app, tester);
      await openDialog(tester, 'Save as version 2');
      expect(
        find.text(
          "Version 2's plan years start in 2028, so 2026 and 2027 will have "
          'no plan from Nov 28, 2026. To keep version 1 until then, choose '
          'Jan 1, 2028.',
        ),
        findsOneWidget,
      );
      await tester.tap(_dialogButton('Use Jan 1, 2028'));
      await tester.pumpAndSettle();
      expect(takesEffect(tester), 'Jan 1, 2028');
      expect(
        find.text('Choose a date no later than Dec 31, 2027.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('effective-date-advice')), findsNothing);
      await tester.enterText(field('What changed'), 'Years from 2028');
      await tester.tap(_dialogButton('Save version'));
      await tester.pumpAndSettle();
      expect(find.text('Save as version 2'), findsOneWidget);
      expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
    });

    testWidgets('QA S03-30 AC6: editing version 2 into version 3 names them', (
      tester,
    ) async {
      final plan = await withDraftFrom(2027, v2: true);
      await pumpTall(plan.app, tester);
      await openDialog(tester, 'Save as version 3');
      expect(
        find.text(
          "Version 3's plan years start in 2027, so 2026 will have no plan "
          'from Nov 28. To keep version 2 for the rest of 2026, choose Jan 1, '
          '2027.',
        ),
        findsOneWidget,
      );
      // Advice never blocks (NFR-15): saved on today's date.
      await tester.enterText(field('What changed'), 'Years from 2027');
      await tester.tap(_dialogButton('Save version'));
      await tester.pumpAndSettle();
      expect(find.text('Plan saved as version 3'), findsOneWidget);
      final v3 = (await savedVersions(
        plan.app,
        plan.property.id,
      )).firstWhere((v) => v.versionNumber == 3);
      expect(v3.effectiveFrom, DateTime.utc(2026, 11, 28));
      expect(v3.startYear, 2027);
    });

    testWidgets('QA S03-30 AC6: no advice when the plan years start in the '
        'date\'s year', (tester) async {
      final plan = await withDraftFrom(2026);
      await pumpTall(plan.app, tester);
      await openDialog(tester, 'Save as version 2');
      expect(find.byKey(const ValueKey('effective-date-advice')), findsNothing);
      expect(find.textContaining('Use Jan 1'), findsNothing);
    });
  });
}
