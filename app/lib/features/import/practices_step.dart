import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/count_word.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/domain/plan_reading/plan_says.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_input.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/practice_places_row.dart';
import 'wizard_layout.dart';

/// Under the step's first line (S15-7).
const placesOptionalText =
    'Places are optional. Add them now, or later from the Plan screen.';

/// Step 4: one section per ticked activity, with its practices and buttons
/// to add from the catalog or in the plan's own words (S01-9 AC1–AC11).
/// Practices are saved to the draft as soon as the editor saves them.
class PracticesStep extends ConsumerStatefulWidget {
  const PracticesStep({
    super.key,
    required this.draft,
    required this.propertyId,
    this.mode = WizardMode.importPlan,
    this.says = const PlanSays([]),
    required this.onBack,
    required this.onNext,
  });

  final PlanVersion draft;
  final String propertyId;

  /// The wizard the step is in; its editor and catalog open in the same
  /// one (S02-13).
  final WizardMode mode;

  /// What the attached plan says (S14-4).
  final PlanSays says;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  ConsumerState<PracticesStep> createState() => _PracticesStepState();
}

class _PracticesStepState extends ConsumerState<PracticesStep> {
  var _saving = false;

  /// Opens Review, also with a ticked activity that has no practice yet:
  /// the advice above the sections says what that means (S02-19 AC11).
  Future<void> _next() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(planImportServiceProvider)
          .completePracticesStep(widget.draft.id);
      widget.onNext();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(practicesProvider(widget.draft.id));
    final practices = loaded.value;
    final catalog = ref.watch(catalogProvider).value;
    final missing = practices == null
        ? null
        : missingPracticesAdvice(
            activitiesWithoutPractices(widget.draft.activities, [
              for (final practice in practices) practice.activity,
            ]),
          );
    return WizardStepBody(
      content: [
        const Text(
          "Add each practice in your plan, from the catalog or in your plan's "
          'own words.',
        ),
        const SizedBox(height: 8),
        const Text(placesOptionalText),
        if (missing != null) ...[
          const SizedBox(height: 16),
          AdviceView(
            missing,
            key: const ValueKey('missing-practices'),
            placement: AdvicePlacement.banner,
          ),
        ],
        for (final activity in Activity.values)
          if (widget.draft.activities.contains(activity))
            _ActivitySection(
              key: ValueKey('practices-${activity.name}'),
              propertyId: widget.propertyId,
              mode: widget.mode,
              activity: activity,
              practices: [
                for (final practice in practices ?? const <PlannedPractice>[])
                  if (practice.activity == activity) practice,
              ],
              countWordOf: (key) => catalog?.countWordOf(key),
              says: widget.says,
            ),
      ],
      actions: stepActions(
        onBack: widget.onBack,
        primary: 'Next',
        onPrimary: _saving || practices == null ? null : _next,
      ),
    );
  }
}

class _ActivitySection extends StatelessWidget {
  const _ActivitySection({
    super.key,
    required this.propertyId,
    required this.mode,
    required this.activity,
    required this.practices,
    required this.countWordOf,
    required this.says,
  });

  final String propertyId;
  final WizardMode mode;
  final Activity activity;
  final List<PlannedPractice> practices;

  /// What the catalog practice with this key counts (S08-9).
  final CountWord? Function(String? catalogKey) countWordOf;
  final PlanSays says;

  /// Whether [practice] is still the attached plan's (S14-4).
  bool _fromPlan(PlannedPractice practice) => says.practice(
    practice.activity,
    practice.catalogKey,
    practice.targetAmount,
    practice.unit,
  );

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
          for (final practice in practices) ...[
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
                    countWord: countWordOf(practice.catalogKey),
                  ),
                  ?practice.location,
                  // "Only in 2025 and 2027" (S02-15 AC4).
                  ?formatPracticeYears(practice.years),
                  if (_fromPlan(practice)) fromYourPlanLabel,
                ].join('\n'),
              ),
              isThreeLine:
                  practice.location != null ||
                  practice.years.isNotEmpty ||
                  _fromPlan(practice),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(
                AppRoutes.editPractice(propertyId, practice.id, mode: mode),
              ),
            ),
            PracticePlacesRow(
              key: ValueKey('places-${practice.id}'),
              propertyId: propertyId,
              practice: practice,
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.push(
                  AppRoutes.importCatalog(propertyId, activity, mode: mode),
                ),
                icon: const Icon(Icons.list_alt),
                label: const Text('Add from catalog'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  AppRoutes.newPractice(propertyId, activity, mode: mode),
                ),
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
