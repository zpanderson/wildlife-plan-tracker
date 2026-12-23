import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/app/plan_reading_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/plan_reading_service.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/plan_document.dart';
import '../../core/domain/plan_labels.dart';
import '../../core/domain/plan_reading/plan_says.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/discard_edit.dart';
import '../../core/widgets/plan_files.dart';
import 'activities_step.dart';
import 'attach_step.dart';
import 'practices_step.dart';
import 'property_step.dart';
import 'review_step.dart';
import 'wizard_draft.dart';
import '../../core/widgets/destructive.dart';

enum _WizardMenu { discard }

/// The guided plan import (S01-8, S01-9): five steps, saved to a draft plan
/// version as the user goes, so it can be finished later (IMP-2).
///
/// Each step keeps its edits in memory and saves them when Next is tapped.
/// Leaving keeps every step saved so far. A property that already has a
/// plan goes to Home instead (S01-9 AC17).
///
/// With [mode] [WizardMode.editPlan] it is the "Edit plan" wizard
/// (S02-13): the same steps on an edit draft of the saved plan, with the
/// AppBar "Edit plan", step 1 named "Plan document", "Save changes" on
/// Review, and the Plan screen as where it closes to.
class ImportWizardScreen extends ConsumerStatefulWidget {
  const ImportWizardScreen({
    super.key,
    required this.propertyId,
    this.mode = WizardMode.importPlan,
  });

  final String propertyId;
  final WizardMode mode;

  @override
  ConsumerState<ImportWizardScreen> createState() => _ImportWizardState();
}

class _ImportWizardState extends ConsumerState<ImportWizardScreen> {
  /// The step on screen; null until the draft is open.
  int? _step;

  /// True when the wizard can't open: the property already has a plan
  /// (import) or has none (edit). The router normally redirects to Home
  /// before an import gets here.
  var _unavailable = false;

  bool get _editing => widget.mode == WizardMode.editPlan;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final service = ref.read(planImportServiceProvider);
    final draft = _editing
        ? await service.openEditDraft(widget.propertyId)
        : await service.openDraft(widget.propertyId);
    if (!mounted) return;
    setState(() {
      if (draft == null) {
        _unavailable = true;
      } else {
        _step = draft.importStep ?? 1;
      }
    });
  }

  /// What "Use these" just saved (S14-4), for the Property step it opens:
  /// the step fills its fields once, perhaps before the watched rows have
  /// caught up. Dropped when another step opens.
  PlanUsed? _used;

  void _goTo(int step) => setState(() {
    _step = step;
    _used = null;
  });

  /// Answers read from the plan were saved: on to the Property step, which
  /// shows them and asks for what the form doesn't.
  void _afterReading(PlanUsed used) {
    if (!mounted) return;
    setState(() {
      _step = 2;
      _used = used;
    });
  }

  /// Back on steps 2–5 goes to the previous step; on step 1 it closes.
  void _back() {
    final step = _step;
    if (step != null && step > 1) {
      _goTo(step - 1);
    } else {
      _close();
    }
  }

  /// Closes to Home, or to the Plan screen when editing. Every step saved
  /// with Next is kept (S01-8 AC5, S02-13 AC6).
  void _close() {
    if (_editing) {
      _closeEdit();
    } else {
      context.go(AppRoutes.home);
    }
  }

  /// True while [_closeEdit] checks the draft or asks, so a second tap
  /// doesn't ask twice.
  var _closingEdit = false;

  /// Closes the "Edit plan" wizard to the Plan screen. When the draft has
  /// no change to the plan, first asks "Discard this edit?" (S03-30 AC2 to
  /// AC4): "Discard" discards it, "Keep draft" keeps it, and system back
  /// leaves the wizard open.
  Future<void> _closeEdit() async {
    if (_closingEdit) return;
    final router = GoRouter.of(context);
    final draft = ref
        .read(wizardDraftProvider(widget.mode, widget.propertyId))
        .value;
    if (draft != null) {
      _closingEdit = true;
      try {
        if (!await _askAndDiscardUnchanged(draft.id)) return;
      } finally {
        _closingEdit = false;
      }
      if (!mounted) return;
    }
    leaveToPlanScreen(router, widget.propertyId);
  }

  /// When the draft [draftId] has no change to the plan, asks "Discard
  /// this edit?" and discards it on "Discard". Returns whether the wizard
  /// should close: false only when system back closed the dialog.
  ///
  /// When the check or the discard is refused or fails, the wizard closes
  /// as with a changed draft: the draft stays, and the Plan screen's card
  /// offers to continue it (S04-34 AC1).
  Future<bool> _askAndDiscardUnchanged(String draftId) async {
    final service = ref.read(planImportServiceProvider);
    final bool unchanged;
    try {
      unchanged = await service.isEditUnchanged(draftId);
    } catch (error) {
      if (!isWriteRefusal(error)) rethrow;
      return true;
    }
    if (!unchanged) return true;
    if (!mounted) return false;
    final choice = await askDiscardUnchangedEdit(context);
    switch (choice) {
      case UnchangedEditChoice.stay:
        return false;
      case UnchangedEditChoice.keep:
        return true;
      case UnchangedEditChoice.discard:
        // Discarded or not, the wizard closes; the draft stays when not.
        await writeSucceeded(() => service.discardEdit(draftId));
        return true;
    }
  }

  Future<void> _discard(PlanVersion draft, int fileCount) async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this plan import?'),
        content: Text(discardImportMessage(fileCount)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) return;
    final router = GoRouter.of(context);
    await ref.read(planImportServiceProvider).discardDraft(draft.id);
    router.go(AppRoutes.home);
  }

  /// "Discard changes" (S02-13 AC12): asks, discards the edit draft and
  /// returns to the Plan screen.
  Future<void> _discardEdit(PlanVersion draft) async {
    final router = GoRouter.of(context);
    if (!await confirmAndDiscardEdit(context, ref, draft)) return;
    leaveToPlanScreen(router, widget.propertyId);
  }

  @override
  Widget build(BuildContext context) {
    final step = _step;
    final draft = ref
        .watch(wizardDraftProvider(widget.mode, widget.propertyId))
        .value;
    final property = ref.watch(propertyProvider(widget.propertyId)).value;
    // The draft's files, documents and page photos in one list (S02-10,
    // S02-11).
    final files = draft == null
        ? null
        : ref.watch(planDocumentsProvider(draft.id));
    final documents = files?.value ?? const <Document>[];
    // Kept here so a file is read once for all the steps (S14-4).
    final says = draft == null
        ? const PlanSays([])
        : ref.watch(planSaysProvider(draft.id));
    final filesLoading = files == null || (!files.hasValue && !files.hasError);
    if (_unavailable) {
      return _frame(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _editing
                      ? noPlanToEditMessage
                      : 'There is no plan to import for this property. It '
                            'may already have a saved plan.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Go to Home'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (step == null || draft == null || property == null || filesLoading) {
      return _frame(body: const Center(child: CircularProgressIndicator()));
    }
    return _frame(
      actions: [
        if (step >= 2 && documents.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.description_outlined),
            tooltip: 'View plan document',
            onPressed: () => viewPlanDocuments(context, ref, documents),
          ),
        PopupMenuButton<_WizardMenu>(
          onSelected: (_) => _editing
              ? _discardEdit(draft)
              : _discard(draft, documents.length),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: _WizardMenu.discard,
              child: Text(_editing ? discardChangesLabel : 'Discard import'),
            ),
          ],
        ),
      ],
      body: Column(
        children: [
          _StepHeader(step: step, mode: widget.mode),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('import-step-$step'),
              child: _stepContent(step, draft, property, documents, says),
            ),
          ),
        ],
      ),
    );
  }

  /// The wizard's scaffold. System back follows [_back] (S01-8 AC5).
  Widget _frame({required Widget body, List<Widget> actions = const []}) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: _close,
          ),
          title: Text(_editing ? editPlanLabel : 'Import plan'),
          actions: actions,
        ),
        body: body,
      ),
    );
  }

  Widget _stepContent(
    int step,
    PlanVersion draft,
    Property property,
    List<Document> documents,
    PlanSays says,
  ) {
    void next() => _goTo(step + 1);
    return switch (step) {
      1 => AttachStep(
        draft: draft,
        documents: documents,
        mode: widget.mode,
        onNext: next,
        onUsed: _afterReading,
      ),
      2 => PropertyStep(
        draft: _used?.draft ?? draft,
        property: _used?.property ?? property,
        says: says,
        onBack: _back,
        onNext: next,
      ),
      3 => ActivitiesStep(
        draft: draft,
        says: says,
        onBack: _back,
        onNext: next,
      ),
      4 => PracticesStep(
        draft: draft,
        propertyId: property.id,
        mode: widget.mode,
        says: says,
        onBack: _back,
        onNext: next,
      ),
      _ => ReviewStep(
        draft: draft,
        property: property,
        documents: documents,
        mode: widget.mode,
        onBack: _back,
        onEdit: _goTo,
      ),
    };
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step, required this.mode});

  final int step;
  final WizardMode mode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              stepHeading(step, mode: mode),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: step / importStepCount,
            semanticsLabel: stepOfTotal(step),
          ),
        ],
      ),
    );
  }
}
