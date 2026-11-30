import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';

/// The extended "Log work" button on Home and Entries (S01-11 AC1). It
/// opens "Pick a practice"; when an entry is saved, it shows "Entry saved"
/// on the screen it was tapped on.
///
/// Put it in a [Scaffold] that has its own [ScaffoldMessenger], so the
/// snackbar shows in that Scaffold and lifts the button instead of
/// covering it.
class LogWorkFab extends StatelessWidget {
  const LogWorkFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      // Home and Entries each have one; without a hero, the two never clash.
      heroTag: null,
      onPressed: () async {
        final saved = await context.push<bool>(AppRoutes.logPick);
        if (saved != true || !context.mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Entry saved')));
      },
      icon: const Icon(Icons.add),
      label: const Text('Log work'),
    );
  }
}
