import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/import_steps.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/plan_rules.dart';

/// Home's plan card before a plan is saved: "No plan yet" with "Import
/// your plan", or "Plan import in progress" with "Continue" (S01-8 AC1,
/// AC3). With a saved plan, Home shows the dashboard instead (S01-10), and
/// this card shows nothing.
class PlanStatusCard extends ConsumerWidget {
  const PlanStatusCard({super.key, required this.propertyId});

  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versions = ref.watch(planVersionsProvider(propertyId));
    final draft = ref.watch(draftProvider(propertyId));
    if (versions.hasError || draft.hasError) {
      return const _StatusCard(
        title: 'Plan',
        text: "Your plan couldn't be loaded.",
      );
    }
    if (!versions.hasValue || !draft.hasValue) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final active = versions.requireValue
        .where((v) => v.status == PlanVersionStatus.active)
        .firstOrNull;
    if (active != null) return const SizedBox.shrink();
    void openWizard() => context.push(AppRoutes.importPlan(propertyId));
    final inProgress = draft.value;
    if (inProgress != null) {
      return _StatusCard(
        title: 'Plan import in progress',
        text: stepOfTotal(inProgress.importStep ?? 1),
        action: 'Continue',
        onAction: openWizard,
      );
    }
    return _StatusCard(
      title: 'No plan yet',
      text: 'Enter your wildlife management plan to start tracking.',
      action: 'Import your plan',
      onAction: openWizard,
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = action;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(text),
            if (label != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}
