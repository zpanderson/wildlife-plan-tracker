import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/three_of_seven.dart';
import '../../core/widgets/advice_view.dart';

/// The word Home's card gives an activity's state (S08-10 H4): "Met", or
/// in gray "Started" (has work, not met; not "In progress", which reads as
/// if it might count), "Not started" or "Not in plan". The stored and
/// reported states keep their own words.
String activityStateWord(ActivityState state) => switch (state) {
  ActivityState.met => 'Met',
  ActivityState.inProgress => 'Started',
  ActivityState.notStarted => 'Not started',
  ActivityState.notInPlan => 'Not in plan',
};

/// The annual report's row in the card (S08-10 H5): "2026 annual report".
String annualReportRowLabel(int year) => '$year annual report';

/// "Activities met in 2026": the met count, the status line with the 3-of-7
/// rule's source under it (S02-19 AC5), a state for each of the 7
/// activities (S01-10 AC2, AC3; LOG-7), met ones first and bold with a
/// filled check (S08-10 H4), and the year's annual report as its last row
/// (S08-10 H5).
class ThreeOfSevenCard extends StatelessWidget {
  const ThreeOfSevenCard({super.key, required this.result, this.onOpenReport});

  final ThreeOfSeven result;

  /// Opens the year's annual report; null leaves the row out.
  final VoidCallback? onOpenReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final met = [
      for (final activity in Activity.values)
        if (result.states[activity] == ActivityState.met) activity,
    ];
    final others = [
      for (final activity in Activity.values)
        if (result.states[activity] != ActivityState.met) activity,
    ];
    final onOpenReport = this.onOpenReport;
    return Card(
      key: const ValueKey('three-of-seven'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activities met in ${result.year}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${result.metCount} of ${Activity.values.length}',
              style: theme.textTheme.headlineMedium,
            ),
            Text(result.statusLine, style: theme.textTheme.bodyLarge),
            const ReferenceLink(referenceId: ReferenceIds.threeOfSevenRule),
            const SizedBox(height: 8),
            const Divider(),
            for (final activity in [...met, ...others])
              _ActivityStateRow(
                activity: activity,
                state: result.states[activity]!,
              ),
            if (onOpenReport != null) ...[
              const Divider(),
              InkWell(
                key: const ValueKey('open-annual-report'),
                onTap: onOpenReport,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          annualReportRowLabel(result.year),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivityStateRow extends StatelessWidget {
  const _ActivityStateRow({required this.activity, required this.state});

  final Activity activity;
  final ActivityState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isMet = state == ActivityState.met;
    final gray = scheme.onSurfaceVariant;
    final (icon, color) = switch (state) {
      ActivityState.met => (
        Icons.check_circle,
        AppStatusColors.read(context).done,
      ),
      ActivityState.inProgress => (Icons.timelapse, gray),
      ActivityState.notStarted => (Icons.radio_button_unchecked, gray),
      ActivityState.notInPlan => (Icons.remove_circle_outline, gray),
    };
    final bold = isMet ? const TextStyle(fontWeight: FontWeight.bold) : null;
    return Padding(
      key: ValueKey('activity-state-${activity.name}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      // The state wraps within at most half the row, so a short card (its
      // source is a short link since S08-6) never overflows at large text.
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(activity.label, style: bold)),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
              child: Text(
                activityStateWord(state),
                textAlign: TextAlign.end,
                style: isMet ? bold : TextStyle(color: gray),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
