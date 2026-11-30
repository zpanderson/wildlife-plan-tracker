import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/domain/plan_labels.dart';

/// Leaves the "Edit plan" wizard for the Plan screen under it, or opens the
/// Plan screen when the wizard was opened on its own (S02-13).
void leaveToPlanScreen(GoRouter router, String propertyId) {
  if (router.canPop()) {
    router.pop();
  } else {
    router.go(AppRoutes.plan(propertyId));
  }
}

/// Asks "Discard your plan changes?" (S02-13 AC12), naming the files
/// attached during the edit, which are deleted with it. On "Discard",
/// discards the edit draft [draft]: the saved plan and its files don't
/// change. Returns whether it was discarded.
Future<bool> confirmAndDiscardEdit(
  BuildContext context,
  WidgetRef ref,
  PlanVersion draft,
) async {
  final files = ref.read(planDocumentRepositoryProvider);
  final baseId = draft.basedOnVersionId;
  final attached = attachedDuringEdit(
    [for (final d in await files.documentsFor(draft.id)) d.id],
    [
      if (baseId != null)
        for (final d in await files.documentsFor(baseId)) d.id,
    ],
  );
  if (!context.mounted) return false;
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(discardEditTitle),
      content: Text(discardEditMessage(attached)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(discardLabel),
        ),
      ],
    ),
  );
  if (discard != true) return false;
  await ref.read(planImportServiceProvider).discardEdit(draft.id);
  return true;
}
