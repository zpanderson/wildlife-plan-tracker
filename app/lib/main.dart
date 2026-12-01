import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/data/restore_swap.dart';
import 'start_up.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await finishPendingRestore(getApplicationDocumentsDirectory);
  runApp(
    const ProviderScope(child: AppStartUp(child: WildlifePlanTrackerApp())),
  );
}
