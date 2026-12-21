import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/domain/agenda.dart' show windowEndedLabel;
import '../../core/domain/dashboard.dart';
import '../../core/domain/home_practices.dart';
import '../../core/domain/practice_progress.dart';
import '../../core/domain/three_of_seven.dart';
import '../../core/widgets/status_pill.dart';
import 'three_of_seven_card.dart' show activityStateWord;

/// Home's word for a practice's status (S08-10, QA round 2): "Started"
/// for in progress, the word the 3-of-7 card uses for an activity with
/// work, so Home says one thing for one state; "Not started" and "Done"
/// as stored. The agenda and the entries keep the status's own word.
String homeStatusWord(PracticeStatus status) => switch (status) {
  PracticeStatus.inProgress => activityStateWord(ActivityState.inProgress),
  _ => status.label,
};

/// One planned practice on Home's one list (S01-10 AC6–AC8; S08-10, H1,
/// H2): description, location, the window when there is one (H7), "Window
/// ended Sep 30" when overdue, the status chip and "Overdue" or "Due now",
/// then either a progress bar with "40 of 60 acres" or, without a target,
/// the entry count with "Mark done" / "Undo". The whole row opens Log work
/// for the practice ([onTap]), shown by its chevron.
class PracticeRow extends StatelessWidget {
  const PracticeRow({
    super.key,
    required this.row,
    required this.onTap,
    required this.onMarkDone,
    required this.onUndo,
  });

  final HomePracticeRow row;
  final VoidCallback onTap;
  final VoidCallback onMarkDone;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = row.progress;
    final practice = progress.practice;
    final label = progress.progressLabel;
    final flag = row.flag;
    final overdue = row.overdue;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.l,
          AppSpace.m,
          AppSpace.xs,
          AppSpace.m,
        ),
        child: Row(
          children: [
            Expanded(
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
                              style: theme.rowTitleText,
                            ),
                            if (practice.location case final location?)
                              Text(location, style: theme.secondaryText),
                            // The window only when there is one (S08-8
                            // H7): no "Year-round" on every row.
                            if (!practice.window.coversWholeYear)
                              Text(
                                practice.window.label,
                                style: theme.secondaryText,
                              ),
                            if (overdue != null)
                              Text(
                                windowEndedLabel(overdue),
                                key: ValueKey(
                                  'practice-window-ended-'
                                  '${practice.practiceKey}',
                                ),
                                style: theme.secondaryText,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpace.s),
                      Flexible(
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: AppSpace.xs,
                          runSpacing: AppSpace.xs,
                          children: [
                            if (flag != null)
                              StatusPill(
                                key: ValueKey(
                                  'practice-flag-${practice.practiceKey}',
                                ),
                                label: flag.label,
                                tone: flag == HomePracticeFlag.overdue
                                    ? PillTone.caution
                                    : PillTone.neutral,
                              ),
                            StatusPill(
                              label: homeStatusWord(progress.status),
                              tone: StatusPill.status(progress.status).tone,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (label != null) ...[
                    const SizedBox(height: AppSpace.m),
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
                          TextButton(
                            onPressed: onUndo,
                            child: const Text('Undo'),
                          )
                        else
                          OutlinedButton(
                            onPressed: onMarkDone,
                            child: const Text('Mark done'),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              key: const ValueKey('practice-row-chevron'),
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
