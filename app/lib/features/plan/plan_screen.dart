import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/app/screen_notice.dart';
import '../../core/app/today.dart';
import '../../core/data/database.dart';
import '../../core/data/mappers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/plan_document.dart';
import '../../core/domain/plan_input.dart';
import '../../core/domain/plan_labels.dart';
import '../../core/domain/plan_rules.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/coverage_banner.dart';
import '../../core/widgets/discard_edit.dart';
import '../../core/widgets/plan_files.dart';
import '../../core/widgets/plan_summary.dart';
import '../../core/widgets/system_bar.dart';

/// "Plan" (S02-13 AC1, AC2): the property's latest saved version as the app
/// holds it, with "Edit plan", and a card while unsaved changes exist
/// (AC6). Version history is Next (PLN-10).
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> with ScreenNoticeHost {
  // Its own messenger, so "Plan updated" and "Plan saved as version n" show
  // in this Scaffold and not over the "Edit plan" wizard (D02-50).
  @override
  NotifierProvider<ScreenNotice, String?> get noticeProvider =>
      planNoticeProvider;

  @override
  Widget build(BuildContext context) {
    final propertyId = widget.propertyId;
    final property = ref.watch(propertyProvider(propertyId));
    final versions = ref.watch(planVersionsProvider(propertyId));
    final draft = ref.watch(editDraftProvider(propertyId));
    final active = versions.value
        ?.where((v) => v.status == PlanVersionStatus.active)
        .lastOrNull;
    final Widget body;
    if (property.hasError || versions.hasError || draft.hasError) {
      body = const _Message(planLoadFailedMessage);
    } else if (!property.hasValue || !versions.hasValue || !draft.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else if (property.value == null || active == null) {
      body = const _Message(noSavedPlanMessage);
    } else {
      body = _PlanView(
        property: property.requireValue!,
        version: active,
        draft: draft.value,
      );
    }
    return ScaffoldMessenger(
      key: messengerKey,
      child: Scaffold(
        appBar: AppBar(
          // Opened on its own (e.g. by a link), back goes to Home.
          leading: context.canPop()
              ? null
              : BackButton(onPressed: () => context.go(AppRoutes.home)),
          title: const Text(planScreenTitle),
          actions: [
            if (active != null)
              TextButton(
                onPressed: () => context.push(AppRoutes.editPlan(propertyId)),
                child: const Text(editPlanLabel),
              ),
          ],
        ),
        body: body,
      ),
    );
  }
}

class _PlanView extends ConsumerWidget {
  const _PlanView({
    required this.property,
    required this.version,
    required this.draft,
  });

  final Property property;
  final PlanVersion version;

  /// The "Edit plan" draft, when there are unsaved changes.
  final PlanVersion? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final loaded = ref.watch(practicesProvider(version.id));
    final practices = loaded.value ?? [];
    final documents = ref.watch(planDocumentsProvider(version.id)).value ?? [];
    final activities = [
      for (final activity in Activity.values)
        if (version.activities.contains(activity)) activity,
    ];
    final startYear = version.startYear;
    final note = version.changeNote;
    final effectiveFrom = version.effectiveFrom;
    final unsaved = draft;
    final preparer = preparerLabel(
      preparedByOwner: version.preparedByOwner,
      preparer: version.preparer,
      owners: property.owners,
    );
    // Not while the practices load, so it doesn't flash.
    final missing = loaded.hasValue
        ? planScreenMissingPracticesAdvice(
            activitiesWithoutPractices(activities, [
              for (final practice in practices) practice.activity,
            ]),
          )
        : null;
    return ListView(
      padding: padAboveSystemBar(
        context,
        const EdgeInsets.fromLTRB(16, 16, 16, 32),
      ),
      children: [
        if (unsaved != null) ...[
          _UnsavedChangesCard(draft: unsaved),
          const SizedBox(height: 16),
        ],
        Semantics(
          header: true,
          child: Text(
            versionLabel(version.versionNumber),
            key: const ValueKey('plan-version'),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        if (effectiveFrom != null)
          Text(
            versionEffectLabel(effectiveFrom, today),
            key: const ValueKey('plan-effective'),
          ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              changeNoteLabel(note),
              key: const ValueKey('plan-change-note'),
            ),
          ),
        // The coverage Recommendation, for fewer than 4 activities (PLN-12).
        if (activities.length < 4) ...[
          const SizedBox(height: 16),
          CoverageBanner(activities: activities.toSet()),
        ],
        // A ticked activity with no practice can't count toward 3-of-7; the
        // count above stays the ticked activities' (S02-23 AC6).
        if (missing != null) ...[
          const SizedBox(height: 16),
          AdviceView(
            missing,
            key: const ValueKey('missing-practices'),
            placement: AdvicePlacement.banner,
          ),
        ],
        // Only the details that are set; one "Add plan details" when any
        // isn't (S09-7, P2).
        Card(
          key: const ValueKey('plan-details'),
          margin: const EdgeInsets.only(top: 16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (startYear != null)
                  SummaryRow(
                    planYearsLabel,
                    formatPlanYears(startYear, version.endYear),
                  ),
                if (version.targetSpecies.isNotEmpty)
                  SummaryRow(
                    targetSpeciesLabel,
                    version.targetSpecies.join(', '),
                  ),
                if (preparer != null) SummaryRow(preparedByLabel, preparer),
                if (documents.isNotEmpty) _DocumentRow(documents: documents),
                if (startYear == null ||
                    version.targetSpecies.isEmpty ||
                    preparer == null ||
                    documents.isEmpty)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const ValueKey('add-plan-details'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () =>
                          context.push(AppRoutes.editPlan(property.id)),
                      child: const Text(addPlanDetailsLabel),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final activity in activities)
          Card(
            key: ValueKey('plan-activity-${activity.name}'),
            margin: const EdgeInsets.only(top: 16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      activity.label,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final practice in practices)
                    if (practice.activity == activity)
                      PracticeSummary(
                        key: ValueKey('plan-practice-${practice.practiceKey}'),
                        practice: practice,
                        propertyId: property.id,
                        choosePlaces: true,
                      ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// "Plan document" with the shared label, and "Open" for one file or "View
/// files" for several (S02-13 AC1).
class _DocumentRow extends ConsumerWidget {
  const _DocumentRow({required this.documents});

  final List<Document> documents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = planDocumentLabel([
      for (final document in documents) document.summary,
    ]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: SummaryRow(planDocumentRowLabel, label)),
        if (documents.isNotEmpty)
          TextButton(
            onPressed: () => viewPlanDocuments(context, ref, documents),
            child: Text(documents.length == 1 ? openFileLabel : viewFilesLabel),
          ),
      ],
    );
  }
}

/// "Unsaved plan changes" (S02-13 AC6): the edit draft's saved step, with
/// "Continue editing" and "Discard changes".
class _UnsavedChangesCard extends ConsumerWidget {
  const _UnsavedChangesCard({required this.draft});

  final PlanVersion draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final propertyId = draft.propertyId;
    return Card(
      key: const ValueKey('unsaved-plan-changes'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              unsavedChangesTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(stepHeading(draft.importStep ?? 1, mode: WizardMode.editPlan)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => context.push(AppRoutes.editPlan(propertyId)),
                  child: const Text(continueEditingLabel),
                ),
                OutlinedButton(
                  onPressed: () => confirmAndDiscardEdit(context, ref, draft),
                  child: const Text(discardChangesLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
