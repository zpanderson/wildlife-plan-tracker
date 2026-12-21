import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_routes.dart';
import '../data/database.dart';
import '../data/providers.dart';
import '../domain/plan_labels.dart';
import 'destructive.dart';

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
          style: destructiveTextStyle(context),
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

/// What the user chose in "Discard this edit?" (S03-30 AC2).
enum UnchangedEditChoice {
  /// "Keep draft": close, keeping the draft and its card.
  keep,

  /// "Discard": discard the draft, then close.
  discard,

  /// System back: the dialog closes and the wizard stays open.
  stay,
}

/// Asks "Discard this edit?" when an "Edit plan" draft has no change to
/// the plan (S03-30 AC2, Q106). A tap outside does nothing; system back
/// closes the dialog only ([UnchangedEditChoice.stay]).
Future<UnchangedEditChoice> askDiscardUnchangedEdit(
  BuildContext context,
) async {
  final choice = await showDialog<UnchangedEditChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text(discardUnchangedEditTitle),
      content: const Text(discardUnchangedEditMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(UnchangedEditChoice.keep),
          child: const Text(keepDraftLabel),
        ),
        TextButton(
          style: destructiveTextStyle(context),
          onPressed: () =>
              Navigator.of(context).pop(UnchangedEditChoice.discard),
          child: const Text(discardLabel),
        ),
      ],
    ),
  );
  return choice ?? UnchangedEditChoice.stay;
}
