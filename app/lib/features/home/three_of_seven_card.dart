import 'package:material_ui/material_ui.dart';

import '../../core/domain/activity.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/three_of_seven.dart';
import '../../core/widgets/advice_view.dart';

/// "Activities met in 2026": the met count, the status line with the 3-of-7
/// rule's source under it (S02-19 AC5), and a state for each of the 7
/// activities (S01-10 AC2, AC3; LOG-7).
class ThreeOfSevenCard extends StatelessWidget {
  const ThreeOfSevenCard({super.key, required this.result});

  final ThreeOfSeven result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            for (final activity in Activity.values)
              _ActivityStateRow(
                activity: activity,
                state: result.states[activity]!,
              ),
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
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (state) {
      ActivityState.met => (Icons.check_circle, scheme.primary),
      ActivityState.inProgress => (Icons.timelapse, scheme.secondary),
      ActivityState.notStarted => (
        Icons.radio_button_unchecked,
        scheme.onSurfaceVariant,
      ),
      ActivityState.notInPlan => (
        Icons.remove_circle_outline,
        scheme.onSurfaceVariant,
      ),
    };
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
            Expanded(child: Text(activity.label)),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
              child: Text(
                state.label,
                textAlign: TextAlign.end,
                style: state == ActivityState.notInPlan
                    ? TextStyle(color: scheme.onSurfaceVariant)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
