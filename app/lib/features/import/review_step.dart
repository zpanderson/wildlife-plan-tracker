import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/app/screen_notice.dart';
import '../../core/app/today.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_document.dart';
import '../../core/domain/plan_edit_rules.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_labels.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/domain/practice_input.dart';
import '../../core/domain/property_input.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/coverage_banner.dart';
import '../../core/widgets/discard_edit.dart';
import '../../core/widgets/plan_summary.dart';
import 'new_version_dialog.dart';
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
    this.mode = WizardMode.importPlan,
    required this.onBack,
    required this.onEdit,
  });

  final PlanVersion draft;
  final Property property;

  /// The draft's files, in their order.
  final List<Document> documents;

  /// The import's "Save plan", or the edit's "Save changes" (S02-13).
  final WizardMode mode;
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
    try {
      switch (widget.mode) {
        case WizardMode.importPlan:
          await _saveImport();
        case WizardMode.editPlan:
          await _saveEdit();
      }
    } on PlanValidationException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_problem(e))));
    } on PlanEditException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.messages.join(' '))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveImport() async {
    final router = GoRouter.of(context);
    final homeNotice = ref.read(homeNoticeProvider.notifier);
    final version = await ref
        .read(planImportServiceProvider)
        .savePlan(widget.draft.id);
    router.go(AppRoutes.home);
    // Home shows it in its own Scaffold, so it lifts "Log work" instead
    // of covering it (D01-5).
    homeNotice.post(planSavedAsVersionMessage(version.versionNumber));
  }

  /// "Save changes" (S02-13 AC7 to AC9): in place when no work is logged
  /// under the version being edited; otherwise as a new version, once the
  /// "Save as version `n`" dialog gives its date and note. Then back to the
  /// Plan screen, which shows a snackbar.
  Future<void> _saveEdit() async {
    final router = GoRouter.of(context);
    final planNotice = ref.read(planNoticeProvider.notifier);
    final plans = ref.read(planRepositoryProvider);
    final draft = widget.draft;
    final base = await plans.getVersion(draft.basedOnVersionId!);
    if (base == null) throw StateError('No version ${draft.basedOnVersionId}');
    DateTime? effectiveFrom;
    String? changeNote;
    if (await plans.hasWorkLogged(base.id)) {
      final saved = await plans.getVersions(draft.propertyId);
      if (!mounted) return;
      final values = await showNewVersionDialog(
        context,
        versionNumber: nextSavedVersionNumber([
          for (final v in saved) v.versionNumber,
        ]),
        baseVersionNumber: base.versionNumber,
        previousEffectiveFrom: base.effectiveFrom!,
        startYear: draft.startYear,
        today: ref.read(todayProvider),
      );
      if (values == null) return;
      (:effectiveFrom, :changeNote) = values;
    }
    final result = await ref
        .read(planImportServiceProvider)
        .saveEdit(
          draft.id,
          effectiveFrom: effectiveFrom,
          changeNote: changeNote,
        );
    leaveToPlanScreen(router, draft.propertyId);
    // The Plan screen shows it in its own Scaffold, so it stays there and
    // doesn't cover the wizard's bar when "Edit plan" is tapped again
    // (D02-50, as D01-5).
    planNotice.post(
      result.inPlace
          ? planUpdatedMessage
          : planSavedAsVersionMessage(result.version.versionNumber),
    );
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
    final plan = draft.toInfo();
    final yearsAdvice = [
      for (final activity in activities)
        for (final practice in practices)
          if (practice.activity == activity)
            ?practiceYearsAdvice(practice.toInfo(), plan),
    ];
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
        // A practice limited only to years outside the plan's years is
        // saved too, and applies in no year (S02-15 AC7, NFR-15).
        for (final advice in yearsAdvice) ...[
          const SizedBox(height: 16),
          AdviceView(advice, placement: AdvicePlacement.banner),
        ],
        _Section(
          key: const ValueKey('review-property'),
          title: 'Property',
          onEdit: () => widget.onEdit(2),
          children: [
            SummaryRow('Name', property.name),
            SummaryRow('County', property.county ?? _notSet),
            SummaryRow('Total acres', _acres(property.totalAcres)),
            SummaryRow('Wildlife acres', _acres(property.wildlifeAcres)),
            SummaryRow('Ecoregion', property.ecoregion ?? _notSet),
            SummaryRow(
              'Plan years',
              startYear == null
                  ? _notSet
                  : formatPlanYears(startYear, draft.endYear),
            ),
            SummaryRow(
              'Target species',
              draft.targetSpecies.isEmpty
                  ? _notSet
                  : draft.targetSpecies.join(', '),
            ),
            SummaryRow(
              'Prepared by',
              preparerLabel(
                    preparedByOwner: draft.preparedByOwner,
                    preparer: draft.preparer,
                    owners: property.owners,
                  ) ??
                  _notSet,
            ),
            SummaryRow(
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
                  PracticeSummary(practice: practice, propertyId: property.id),
            ],
          ],
        ),
      ],
      actions: stepActions(
        onBack: widget.onBack,
        primary: switch (widget.mode) {
          WizardMode.importPlan => 'Save plan',
          WizardMode.editPlan => saveChangesLabel,
        },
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
