import 'package:material_ui/material_ui.dart';

import '../../core/domain/activity.dart';
import '../../core/domain/coverage.dart';
import 'notice_banner.dart';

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
    return switch (warning.severity) {
      CoverageSeverity.error => NoticeBanner(
        icon: Icons.error_outline,
        message: warning.message,
        tone: NoticeTone.error,
      ),
      CoverageSeverity.caution => NoticeBanner(
        icon: Icons.warning_amber,
        message: warning.message,
        tone: NoticeTone.caution,
      ),
    };
  }
}
