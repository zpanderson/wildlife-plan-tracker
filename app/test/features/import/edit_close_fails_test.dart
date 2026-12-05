// S04-34 AC1: closing "Edit plan" when the check of the draft
// (`isEditUnchanged`) or "Discard"'s `discardEdit` is refused or fails:
// the wizard closes to the Plan screen as with a changed draft, the draft
// stays, and the Plan screen's card offers to continue it.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_labels.dart'
    show continueEditingLabel;
import 'package:wildlife_plan_tracker/features/import/import_wizard_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import '../plan/plan_edit_followups_test.dart'
    show closeWizard, dialogButton, discardTitle;

/// A plan import service whose check or discard of an edit throws
/// [error] (a refused or failed write).
class _FailingService extends PlanImportService {
  _FailingService(TestApp app, {this.checkError, this.discardError})
    : super(
        db: app.db,
        plans: app.plans,
        properties: app.properties,
        documents: app.documents,
        planDocuments: app.planDocuments,
        store: app.store,
      );

  final Object? checkError;
  final Object? discardError;
  var discards = 0;

  @override
  Future<bool> isEditUnchanged(String draftId) async {
    if (checkError case final error?) throw error;
    return super.isEditUnchanged(draftId);
  }

  @override
  Future<void> discardEdit(String draftId) async {
    discards++;
    if (discardError case final error?) throw error;
    return super.discardEdit(draftId);
  }
}

/// The errors a refused or failed write gives.
final _refusals = <(String, Object)>[
  ('an Exception', Exception('disk full')),
  ('an ArgumentError', ArgumentError('refused')),
  ('a StateError', StateError('gone')),
];

/// [plan] pumped with [service], on a tall screen, at Home.
Future<void> _pump(
  WidgetTester tester,
  SavedPlan plan,
  PlanImportService service,
) async {
  useTallScreen(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...plan.app.overrides,
        planImportServiceProvider.overrideWithValue(service),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The Plan screen, with the card that offers to continue the draft.
Future<void> _expectPlanScreenWithDraft(
  WidgetTester tester,
  SavedPlan plan,
) async {
  expect(find.byType(ImportWizardScreen), findsNothing);
  expect(appBarText('Plan'), findsOneWidget);
  expect(find.text('Unsaved plan changes'), findsOneWidget);
  expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);
}

void main() {
  group('S04-34 AC1: closing "Edit plan" when the draft can\'t be checked '
      'or discarded', () {
    for (final (name, error) in _refusals) {
      testWidgets('S04-34 AC1: when isEditUnchanged throws $name, the '
          'wizard closes to the Plan screen with no dialog; the draft stays '
          'and the card offers to continue it; no error goes unhandled', (
        tester,
      ) async {
        final plan = await appWithSavedPlan();
        await _pump(tester, plan, _FailingService(plan.app, checkError: error));
        await openEditWizard(tester);
        expect(appBarText('Edit plan'), findsOneWidget);

        final errors = <Object>[];
        await runZonedGuarded(
          () => closeWizard(tester),
          (error, _) => errors.add(error),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty);
        expect(tester.takeException(), isNull);
        expect(find.text(discardTitle), findsNothing);
        await _expectPlanScreenWithDraft(tester, plan);
      });

      testWidgets('S04-34 AC1: when "Discard"\'s discardEdit throws $name, '
          'the wizard still closes to the Plan screen; the draft stays and '
          'the card offers to continue it; no error goes unhandled', (
        tester,
      ) async {
        final plan = await appWithSavedPlan();
        final service = _FailingService(plan.app, discardError: error);
        await _pump(tester, plan, service);
        await openEditWizard(tester);
        await closeWizard(tester);
        expect(find.text(discardTitle), findsOneWidget);

        final errors = <Object>[];
        await runZonedGuarded(
          () => tester.tap(dialogButton('Discard')),
          (error, _) => errors.add(error),
        );
        await tester.pumpAndSettle();
        expect(service.discards, 1);
        expect(errors, isEmpty);
        expect(tester.takeException(), isNull);
        expect(find.text(discardTitle), findsNothing);
        await _expectPlanScreenWithDraft(tester, plan);

        // The card continues it: the wizard opens on the same draft.
        final draft = await plan.app.plans.getEditDraft(plan.property.id);
        await tapVisible(tester, find.text(continueEditingLabel));
        expect(find.byType(ImportWizardScreen), findsOneWidget);
        expect(
          (await plan.app.plans.getEditDraft(plan.property.id))!.id,
          draft!.id,
        );
      });
    }

    testWidgets('S04-34 AC1: with a check that works, closing an unchanged '
        'edit still asks "Discard this edit?", and "Discard" discards it', (
      tester,
    ) async {
      final plan = await appWithSavedPlan();
      final service = _FailingService(plan.app);
      await _pump(tester, plan, service);
      await openEditWizard(tester);
      await closeWizard(tester);
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(appBarText('Plan'), findsOneWidget);
      expect(find.text('Unsaved plan changes'), findsNothing);
      expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
    });
  });
}
