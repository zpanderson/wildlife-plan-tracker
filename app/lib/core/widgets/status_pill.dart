import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import '../domain/practice_progress.dart';

/// The colors of a [StatusPill].
enum PillTone {
  /// Not started, or nothing to report.
  neutral,

  /// Work under way.
  progress,

  /// Done.
  done,

  /// Needs attention: "Unplanned", "Late".
  caution,
}

/// A small rounded label such as a practice status ("Not started",
/// "Started", "Done") or the "Unplanned" and "Late" chips. It is not
/// tappable.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.tone});

  /// The pill for a practice status (LOG-5). In progress reads "Started",
  /// the 3-of-7 card's word, so Home and the agenda say one thing for one
  /// state (S08-10, QA round 3); the report and reminders keep the
  /// status's own word.
  factory StatusPill.status(PracticeStatus status, {Key? key}) => StatusPill(
    key: key,
    label: switch (status) {
      PracticeStatus.inProgress => 'Started',
      _ => status.label,
    },
    tone: switch (status) {
      PracticeStatus.notStarted => PillTone.neutral,
      PracticeStatus.inProgress => PillTone.progress,
      PracticeStatus.done => PillTone.done,
    },
  );

  final String label;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = AppStatusColors.read(context);
    // S08-1 (ux-review.md 3.3, H6): done is a dark green fill with white
    // text and a check; progress an outline with neutral text; caution the
    // advice amber. The cyan is retired.
    final (background, foreground, outline) = switch (tone) {
      PillTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurface,
        null,
      ),
      PillTone.progress => (
        Colors.transparent,
        status.onProgress,
        status.progressOutline,
      ),
      PillTone.done => (status.done, status.onDone, null),
      PillTone.caution => (status.advice, status.onAdvice, null),
    };
    final style = theme.textTheme.labelMedium?.copyWith(color: foreground);
    return Container(
      constraints: const BoxConstraints(minHeight: pillHeight),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: outline == null ? null : Border.all(color: outline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tone == PillTone.done) ...[
            Icon(Icons.check, size: 16, color: foreground),
            const SizedBox(width: AppSpace.xs),
          ],
          Flexible(child: Text(label, style: style)),
        ],
      ),
    );
  }

  /// The pill's height (ux-review.md 3.4): 28 dp, taller only for large
  /// text.
  static const pillHeight = 28.0;
}
