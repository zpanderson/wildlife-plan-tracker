import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_document.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_input.dart';
import '../../core/domain/property_input.dart';
import '../home/home_notice.dart';
import '../plan/advice_view.dart';
import '../plan/coverage_banner.dart';
import 'wizard_layout.dart';

/// Shown for an optional field that is empty.
const _notSet = 'Not set';

/// Step 5: a summary of the plan with "Edit" per section, the coverage
/// warning, and "Save plan" (S01-9 AC13–AC16).
class ReviewStep extends ConsumerStatefulWidget {
  const ReviewStep({
    super.key,
    required this.draft,
    required this.property,
    required this.documents,
    required this.onBack,
    required this.onEdit,
  });

  final PlanVersion draft;
  final Property property;

  /// The draft's files, in their order.
  final List<Document> documents;
  final VoidCallback onBack;

  /// Opens the given step (2 Property, 3 Activities, 4 Practices).
  final ValueChanged<int> onEdit;

  @override
  ConsumerState<ReviewStep> createState() => _ReviewStepState();
}

class _ReviewStepState extends ConsumerState<ReviewStep> {
  var _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final homeNotice = ref.read(homeNoticeProvider.notifier);
    try {
      final version = await ref
          .read(planImportServiceProvider)
          .savePlan(widget.draft.id);
      router.go(AppRoutes.home);
      // Home shows it in its own Scaffold, so it lifts "Log work" instead
      // of covering it (D01-5).
      homeNotice.post('Plan saved as version ${version.versionNumber}');
    } on PlanValidationException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_problem(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _problem(PlanValidationException e) {
    if (e.missingStartYear) {
      return "Enter the plan's start year on the Property step.";
    }
    return "The plan's end year can't be before its start year.";
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final property = widget.property;
    final practices = ref.watch(practicesProvider(draft.id)).value ?? const [];
    final activities = [
      for (final activity in Activity.values)
        if (draft.activities.contains(activity)) activity,
    ];
    final startYear = draft.startYear;
    final missing = missingPracticesAdvice(
      activitiesWithoutPractices(activities, [
        for (final practice in practices) practice.activity,
      ]),
    );
    return WizardStepBody(
      content: [
        CoverageBanner(activities: activities.toSet()),
        // A ticked activity with no practice is saved too (S02-19 AC11).
        if (missing != null) ...[
          const SizedBox(height: 16),
          AdviceView(
            missing,
            key: const ValueKey('missing-practices'),
            placement: AdvicePlacement.banner,
          ),
        ],
        _Section(
          key: const ValueKey('review-property'),
          title: 'Property',
          onEdit: () => widget.onEdit(2),
          children: [
            _Row('Name', property.name),
            _Row('County', property.county ?? _notSet),
            _Row('Total acres', _acres(property.totalAcres)),
            _Row('Wildlife acres', _acres(property.wildlifeAcres)),
            _Row('Ecoregion', property.ecoregion ?? _notSet),
            _Row(
              'Plan years',
              startYear == null
                  ? _notSet
                  : formatPlanYears(startYear, draft.endYear),
            ),
            _Row(
              'Target species',
              draft.targetSpecies.isEmpty
                  ? _notSet
                  : draft.targetSpecies.join(', '),
            ),
            _Row(
              'Prepared by',
              preparerLabel(
                    preparedByOwner: draft.preparedByOwner,
                    preparer: draft.preparer,
                    owners: property.owners,
                  ) ??
                  _notSet,
            ),
            _Row(
              'Plan document',
              planDocumentLabel([
                for (final document in widget.documents) document.summary,
              ]),
            ),
          ],
        ),
        _Section(
          key: const ValueKey('review-activities'),
          title: 'Activities',
          onEdit: () => widget.onEdit(3),
          children: [
            for (final activity in activities)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(activity.label),
              ),
          ],
        ),
        _Section(
          key: const ValueKey('review-practices'),
          title: 'Practices',
          onEdit: () => widget.onEdit(4),
          children: [
            for (final activity in activities) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  activity.label,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (final practice in practices)
                if (practice.activity == activity)
                  _PracticeSummary(practice: practice),
            ],
          ],
        ),
      ],
      actions: stepActions(
        onBack: widget.onBack,
        primary: 'Save plan',
        onPrimary: _saving ? null : _save,
      ),
    );
  }

  static String _acres(double? acres) =>
      acres == null ? _notSet : acresLabel(acres);
}

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.onEdit,
    required this.children,
  });

  final String title;
  final VoidCallback onEdit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                TextButton(onPressed: onEdit, child: const Text('Edit')),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value),
        ],
      ),
    );
  }
}

class _PracticeSummary extends StatelessWidget {
  const _PracticeSummary({required this.practice});

  final PlannedPractice practice;

  @override
  Widget build(BuildContext context) {
    final details = [
      targetLabel(practice.targetAmount, practice.unit),
      practice.window.label,
      practice.frequency.label,
    ];
    final location = practice.location;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            practice.description,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          Wrap(
            children: [
              for (final (index, detail) in details.indexed) ...[
                if (index > 0) const Text(' · '),
                Text(detail),
              ],
            ],
          ),
          if (location != null) Text(location),
        ],
      ),
    );
  }
}
