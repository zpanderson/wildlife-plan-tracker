import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/import_steps.dart';
import '../../core/data/database.dart';
import '../../core/data/watch_providers.dart';

/// The draft the wizard of [mode] edits for the property [propertyId]: the
/// import draft, or the "Edit plan" draft (S02-13). Null when there is
/// none.
StreamProvider<PlanVersion?> wizardDraftProvider(
  WizardMode mode,
  String propertyId,
) => switch (mode) {
  WizardMode.importPlan => draftProvider(propertyId),
  WizardMode.editPlan => editDraftProvider(propertyId),
};
