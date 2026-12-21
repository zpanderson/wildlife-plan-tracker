import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/plan_labels.dart' show unplannedWorkLabel;
import 'pick_practice_screen.dart';

/// The 7 activities to log unplanned work under (S01-11 AC11, PLN-11).
/// Picking one opens the "Log work" form for unplanned work, with
/// "Location on map" set to [mapFeatureId] when given (S03-10 AC7).
class UnplannedActivityScreen extends StatelessWidget {
  const UnplannedActivityScreen({super.key, this.mapFeatureId});

  final String? mapFeatureId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(unplannedWorkLabel)),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Which activity was the work for?'),
          ),
          for (final activity in Activity.values)
            ListTile(
              title: Text(activity.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openLogStep(
                context,
                AppRoutes.logUnplannedWork(
                  activity,
                  mapFeatureId: mapFeatureId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
