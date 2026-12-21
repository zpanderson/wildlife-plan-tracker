import 'package:material_ui/material_ui.dart';

import '../../core/domain/dashboard.dart';
import '../../core/domain/practice_progress.dart';
import '../../core/widgets/status_pill.dart';

/// One planned practice on Home (S01-10 AC6–AC8): description, window,
/// status chip, and either a progress bar with "40 of 60 acres" or, without
/// a target, the entry count with "Mark done" / "Undo". Not tappable this
/// sprint.
class PracticeRow extends StatelessWidget {
  const PracticeRow({
    super.key,
    required this.progress,
    required this.onMarkDone,
    required this.onUndo,
  });

  final PracticeProgress progress;
  final VoidCallback onMarkDone;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final practice = progress.practice;
    final label = progress.progressLabel;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      practice.description,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (practice.location case final location?)
                      Text(
                        location,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    // The window only when there is one (S08-8 H7): no
                    // "Year-round" on every row.
                    if (!practice.window.coversWholeYear)
                      Text(
                        practice.window.label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusPill.status(progress.status),
            ],
          ),
          if (label != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progressBarValue(progress),
              semanticsLabel: '${practice.description} progress',
            ),
            const SizedBox(height: 6),
            Text(label),
          ] else
            Row(
              children: [
                Expanded(child: Text(progress.entryCountLabel)),
                if (progress.markedDone)
                  TextButton(onPressed: onUndo, child: const Text('Undo'))
                else
                  OutlinedButton(
                    onPressed: onMarkDone,
                    child: const Text('Mark done'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
