import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_input.dart';
import 'wizard_layout.dart';

/// Step 4: one section per ticked activity, with its practices and buttons
/// to add from the catalog or in the plan's own words (S01-9 AC1–AC11).
/// Practices are saved to the draft as soon as the editor saves them.
class PracticesStep extends ConsumerStatefulWidget {
  const PracticesStep({
    super.key,
    required this.draft,
    required this.propertyId,
    required this.onBack,
    required this.onNext,
  });

  final PlanVersion draft;
  final String propertyId;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  ConsumerState<PracticesStep> createState() => _PracticesStepState();
}

class _PracticesStepState extends ConsumerState<PracticesStep> {
  String? _error;
  var _saving = false;

  Future<void> _next(List<PlannedPractice> practices) async {
    if (_saving) return;
    final missing = activitiesWithoutPractices(widget.draft.activities, [
      for (final practice in practices) practice.activity,
    ]);
    if (missing.isNotEmpty) {
      setState(() => _error = missingPracticesMessage(missing));
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await ref
          .read(planImportServiceProvider)
          .completePracticesStep(widget.draft.id);
      widget.onNext();
    } on PlanValidationException catch (e) {
      if (mounted) {
        setState(
          () => _error = missingPracticesMessage(e.activitiesWithoutPractices),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(practicesProvider(widget.draft.id));
    final practices = loaded.value;
    final error = _error;
    return WizardStepBody(
      content: [
        const Text(
          "Add each practice in your plan, from the catalog or in your plan's "
          'own words.',
        ),
        for (final activity in Activity.values)
          if (widget.draft.activities.contains(activity))
            _ActivitySection(
              key: ValueKey('practices-${activity.name}'),
              propertyId: widget.propertyId,
              activity: activity,
              practices: [
                for (final practice in practices ?? const <PlannedPractice>[])
                  if (practice.activity == activity) practice,
              ],
            ),
        if (error != null) StepError(error),
      ],
      actions: stepActions(
        onBack: widget.onBack,
        primary: 'Next',
        onPrimary: _saving || practices == null ? null : () => _next(practices),
      ),
    );
  }
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({
    super.key,
    required this.propertyId,
    required this.activity,
    required this.practices,
  });

  final String propertyId;
  final Activity activity;
  final List<PlannedPractice> practices;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              activity.label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final practice in practices)
            ListTile(
              key: ValueKey('practice-${practice.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(practice.description),
              subtitle: Text(
                [
                  practiceSummary(
                    targetAmount: practice.targetAmount,
                    unit: practice.unit,
                    window: practice.window,
                    frequency: practice.frequency,
                  ),
                  ?practice.location,
                ].join('\n'),
              ),
              isThreeLine: practice.location != null,
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  context.push(AppRoutes.editPractice(propertyId, practice.id)),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.importCatalog(propertyId, activity)),
                icon: const Icon(Icons.list_alt),
                label: const Text('Add from catalog'),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.newPractice(propertyId, activity)),
                icon: const Icon(Icons.edit_note),
                label: const Text('Add custom practice'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
