import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/plan_document.dart';
import '../plan/plan_files.dart';
import 'activities_step.dart';
import 'attach_step.dart';
import 'import_steps.dart';
import 'practices_step.dart';
import 'property_step.dart';
import 'review_step.dart';

enum _WizardMenu { discard }

/// The guided plan import (S01-8, S01-9): five steps, saved to a draft plan
/// version as the user goes, so it can be finished later (IMP-2).
///
/// Each step keeps its edits in memory and saves them when Next is tapped.
/// Leaving keeps every step saved so far. A property that already has a
/// plan goes to Home instead (S01-9 AC17).
class ImportWizardScreen extends ConsumerStatefulWidget {
  const ImportWizardScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<ImportWizardScreen> createState() => _ImportWizardState();
}

class _ImportWizardState extends ConsumerState<ImportWizardScreen> {
  /// The step on screen; null until the draft is open.
  int? _step;

  /// True when the import can't open, e.g. the property already has a
  /// plan. The router normally redirects to Home before this happens.
  var _unavailable = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final draft = await ref
        .read(planImportServiceProvider)
        .openDraft(widget.propertyId);
    if (!mounted) return;
    setState(() {
      if (draft == null) {
        _unavailable = true;
      } else {
        _step = draft.importStep ?? 1;
      }
    });
  }

  void _goTo(int step) => setState(() => _step = step);

  /// Back on steps 2–5 goes to the previous step; on step 1 it closes.
  void _back() {
    final step = _step;
    if (step != null && step > 1) {
      _goTo(step - 1);
    } else {
      _close();
    }
  }

  /// Closes to Home. Every step saved with Next is kept (S01-8 AC5).
  void _close() => context.go(AppRoutes.home);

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

  @override
  Widget build(BuildContext context) {
    final step = _step;
    final draft = ref.watch(draftProvider(widget.propertyId)).value;
    final property = ref.watch(propertyProvider(widget.propertyId)).value;
    // The draft's files, documents and page photos in one list (S02-10,
    // S02-11).
    final files = draft == null
        ? null
        : ref.watch(planDocumentsProvider(draft.id));
    final documents = files?.value ?? const <Document>[];
    final filesLoading = files == null || (!files.hasValue && !files.hasError);
    if (_unavailable) {
      return _frame(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'There is no plan to import for this property. It may '
                  'already have a saved plan.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _close,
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
          onSelected: (_) => _discard(draft, documents.length),
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: _WizardMenu.discard,
              child: Text('Discard import'),
            ),
          ],
        ),
      ],
      body: Column(
        children: [
          _StepHeader(step: step),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('import-step-$step'),
              child: _stepContent(step, draft, property, documents),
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
          title: const Text('Import plan'),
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
  ) {
    void next() => _goTo(step + 1);
    return switch (step) {
      1 => AttachStep(draft: draft, documents: documents, onNext: next),
      2 => PropertyStep(
        draft: draft,
        property: property,
        onBack: _back,
        onNext: next,
      ),
      3 => ActivitiesStep(draft: draft, onBack: _back, onNext: next),
      4 => PracticesStep(
        draft: draft,
        propertyId: property.id,
        onBack: _back,
        onNext: next,
      ),
      _ => ReviewStep(
        draft: draft,
        property: property,
        documents: documents,
        onBack: _back,
        onEdit: _goTo,
      ),
    };
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});

  final int step;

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
              stepHeading(step),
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
