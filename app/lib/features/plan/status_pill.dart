import 'package:material_ui/material_ui.dart';

import '../../core/domain/practice_progress.dart';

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

/// A small rounded label such as a practice status ("Not started", "In
/// progress", "Done") or the "Unplanned" and "Late" chips. It is not
/// tappable.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.tone});

  /// The pill for a practice status (LOG-5).
  factory StatusPill.status(PracticeStatus status, {Key? key}) => StatusPill(
    key: key,
    label: status.label,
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
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (tone) {
      PillTone.neutral => (scheme.surfaceContainerHighest, scheme.onSurface),
      PillTone.progress => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      PillTone.done => (scheme.primaryContainer, scheme.onPrimaryContainer),
      PillTone.caution => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
