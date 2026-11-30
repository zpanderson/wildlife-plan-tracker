import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'start_up.dart';

void main() {
  runApp(
    const ProviderScope(child: AppStartUp(child: WildlifePlanTrackerApp())),
  );
}
