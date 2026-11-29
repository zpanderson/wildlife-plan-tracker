import 'package:material_ui/material_ui.dart';

import '../../core/domain/activity.dart';
import '../../core/domain/coverage.dart';

/// The plan coverage warning (PLN-12) for [activities]: an error banner for
/// 0–2 activities, a caution banner for 3, and nothing for 4 or more.
/// Shared by the import wizard, its review and Home.
class CoverageBanner extends StatelessWidget {
  const CoverageBanner({super.key, required this.activities});

  final Set<Activity> activities;

  @override
  Widget build(BuildContext context) {
    final warning = coverageWarning(activities);
    if (warning == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final (icon, background, foreground) = switch (warning.severity) {
      CoverageSeverity.error => (
        Icons.error_outline,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      CoverageSeverity.caution => (
        Icons.warning_amber,
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Text(warning.message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }
}
