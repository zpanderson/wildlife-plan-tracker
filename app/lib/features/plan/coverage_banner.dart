import 'package:material_ui/material_ui.dart';

import '../../core/domain/activity.dart';
import '../../core/domain/coverage.dart';
import 'advice_view.dart';

/// The plan coverage warning (PLN-12) for [activities]: a Recommendation
/// based on the 3-of-7 rule (S02-19 AC7), at error level for 0–2
/// activities and caution for 3, and nothing for 4 or more. It never blocks
/// anything. Shared by the import wizard, its review and Home.
class CoverageBanner extends StatelessWidget {
  const CoverageBanner({super.key, required this.activities});

  final Set<Activity> activities;

  @override
  Widget build(BuildContext context) {
    final warning = coverageWarning(activities);
    if (warning == null) return const SizedBox.shrink();
    return AdviceView(warning.advice, placement: AdvicePlacement.banner);
  }
}
