import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/providers.dart';
import '../../core/domain/agenda.dart';
import '../../core/domain/coverage.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/entry_rules.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/report/report_labels.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/coverage_banner.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/domain/plan_labels.dart' show unplannedWorkLabel;
import 'practice_row.dart';
import 'retired_section.dart';
import 'schedule_sections.dart';
import 'three_of_seven_card.dart';

/// Home's view of a property with a saved plan, for the shown year
/// (S01-10): the coverage warning, the 3-of-7 card, the on-track warning,
/// the planned practices and unplanned work. It follows the database, so
/// new entries and done marks show at once (AC11).
class PlanDashboard extends ConsumerWidget {
  const PlanDashboard({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(shownYearProvider);
    final dashboard = ref.watch(
      yearDashboardProvider((propertyId: propertyId, year: year)),
    );
    // The saved versions, which the dashboard is built from, for the
    // overdue rows' "added after its window" (S02-23 AC9).
    final plans = ref.watch(propertyPlansProvider(propertyId));
    if (dashboard.hasError || plans.hasError) {
      return const _Message("This year's progress couldn't be loaded.");
    }
    if (!dashboard.hasValue || !plans.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final data = dashboard.requireValue;
    final threeOfSeven = data.threeOfSeven;
    if (threeOfSeven == null) return _Message(noPlanInEffectMessage(year));

    Future<void> markDone(String practiceKey) => ref
        .read(completionRepositoryProvider)
        .markDone(propertyId, practiceKey, year);
    Future<void> undo(String practiceKey) => ref
        .read(completionRepositoryProvider)
        .undoDone(propertyId, practiceKey, year);

    final onTrack = threeOfSeven.onTrackAdvice;
    // This month's work and what is overdue, for the current year only
    // (S02-18 AC8–AC10).
    final today = ref.watch(todayProvider);
    final isCurrentYear = year == today.year;
    return ListView(
      // Room below the last row for the "Log work" button.
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (coverageWarning(data.coveredActivities) != null) ...[
          CoverageBanner(activities: data.coveredActivities),
          const SizedBox(height: 16),
        ],
        ThreeOfSevenCard(result: threeOfSeven),
        // The year's annual report, for the year shown (S06-7 AC1).
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey('open-annual-report'),
            onPressed: () =>
                context.push(AppRoutes.annualReport(propertyId, year)),
            icon: const Icon(Icons.description_outlined),
            label: const Text(annualReportLabel),
          ),
        ),
        // A caution-level Recommendation based on the 3-of-7 rule, no
        // longer in the error color (S02-19 AC7).
        if (onTrack != null) ...[
          const SizedBox(height: 16),
          AdviceView(
            onTrack,
            key: const ValueKey('on-track-warning'),
            placement: AdvicePlacement.banner,
          ),
        ],
        if (isCurrentYear) ...[
          const SizedBox(height: 24),
          ScheduledSection(
            key: const ValueKey('scheduled-this-month'),
            month: today.month,
            items: scheduledThisMonthOf(data, today),
          ),
          if (overduePracticesOf(data, today, plans: plans.requireValue)
              case final overdue when overdue.isNotEmpty)
            OverdueSection(
              key: const ValueKey('overdue-practices'),
              items: overdue,
            ),
        ],
        const SizedBox(height: 24),
        _SectionTitle('Planned practices'),
        // A plan can be saved with no practices (S02-19 AC12).
        if (data.practiceGroups.isEmpty)
          Padding(
            key: const ValueKey('no-practices'),
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(noPracticesMessage(year)),
          ),
        for (final group in data.practiceGroups)
          _GroupCard(
            key: ValueKey('practices-${group.activity.name}'),
            title: group.activity.label,
            children: [
              for (final progress in group.items)
                PracticeRow(
                  key: ValueKey('practice-${progress.practice.practiceKey}'),
                  progress: progress,
                  onMarkDone: () => markDone(progress.practice.practiceKey),
                  onUndo: () => undo(progress.practice.practiceKey),
                ),
            ],
          ),
        // Practices dropped by a version that took effect this year
        // (S02-16 AC7).
        if (data.retired.isNotEmpty)
          RetiredPracticesSection(
            key: const ValueKey('retired-practices'),
            year: year,
            groups: data.retired,
          ),
        if (data.unplanned.isNotEmpty)
          _UnplannedSection(
            key: const ValueKey('unplanned-work'),
            groups: data.unplanned,
          ),
        if (data.outsidePlanYears.isNotEmpty)
          _OutsidePlanYearsSection(
            key: const ValueKey('outside-plan-years'),
            year: year,
            groups: data.outsidePlanYears,
          ),
        RecentEntriesSection(propertyId: propertyId, year: year),
      ],
    );
  }
}

/// The chip of work for a practice the plan doesn't include in the year
/// (S02-19 AC18).
const outsidePlanYearsLabel = 'Outside plan years';

/// "Outside the plan's years" (S02-19 AC18): one row per practice of the
/// property's plans that doesn't apply in [year] but has entries in it. It
/// never changes the 3-of-7 card or the practices' progress.
class _OutsidePlanYearsSection extends StatelessWidget {
  const _OutsidePlanYearsSection({
    super.key,
    required this.year,
    required this.groups,
  });

  final int year;
  final List<OutsidePlanYearsGroup> groups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        _SectionTitle("Outside the plan's years"),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(outsidePlanYearsText(year)),
        ),
        _GroupCard(
          children: [
            for (final group in groups)
              Padding(
                key: ValueKey('outside-${group.practice.practiceKey}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.practice.description,
                            style: theme.textTheme.bodyLarge,
                          ),
                          Text(group.practice.activity.label),
                          Text(entryCountLabel(group.entries.length)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const StatusPill(
                      label: outsidePlanYearsLabel,
                      tone: PillTone.caution,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Unplanned work" (S01-10 AC9, PLN-11): one row per activity with
/// unplanned entries. It never changes the 3-of-7 card.
class _UnplannedSection extends StatelessWidget {
  const _UnplannedSection({super.key, required this.groups});

  final List<UnplannedGroup> groups;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        _SectionTitle(unplannedWorkLabel),
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            "Work that isn't in the plan may not count until your plan is "
            'amended.',
          ),
        ),
        _GroupCard(
          children: [
            for (final group in groups)
              Padding(
                key: ValueKey('unplanned-${group.activity.name}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.activity.label,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(entryCountLabel(group.entries.length)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const StatusPill(
                      label: 'Unplanned',
                      tone: PillTone.caution,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

/// A card of rows separated by dividers, with an optional activity
/// heading.
class _GroupCard extends StatelessWidget {
  const _GroupCard({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = title;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (heading != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(
                heading,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            child,
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(text, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
      ],
    );
  }
}
