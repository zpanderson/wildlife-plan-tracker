import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/domain/activity.dart';
import 'pick_practice_screen.dart';

/// The 7 activities to log unplanned work under (S01-11 AC11, PLN-11).
/// Picking one opens the "Log work" form for unplanned work.
class UnplannedActivityScreen extends StatelessWidget {
  const UnplannedActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unplanned work')),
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
              onTap: () =>
                  openLogStep(context, AppRoutes.logUnplannedWork(activity)),
            ),
        ],
      ),
    );
  }
}
