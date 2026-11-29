import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/document_opener.dart';
import '../../core/data/providers.dart';

/// A wizard step: scrolling [content] above a bar of [actions] that stays
/// in view.
class WizardStepBody extends StatelessWidget {
  const WizardStepBody({
    super.key,
    required this.content,
    required this.actions,
  });

  final List<Widget> content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: content,
            ),
          ),
        ),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: actions),
          ),
        ),
      ],
    );
  }
}

/// The usual step actions: "Back" (when [onBack] is given) and the primary
/// button on the right.
List<Widget> stepActions({
  VoidCallback? onBack,
  required String primary,
  required VoidCallback? onPrimary,
}) => [
  if (onBack != null) TextButton(onPressed: onBack, child: const Text('Back')),
  const Spacer(),
  FilledButton(onPressed: onPrimary, child: Text(primary)),
];

/// An error line under a step's content, e.g. "Tick at least one activity
/// to continue."
class StepError extends StatelessWidget {
  const StepError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Text(message, style: TextStyle(color: color)),
      ),
    );
  }
}

/// Opens [document] in another app and explains in a snackbar when it
/// can't be opened (S01-8 AC12).
Future<void> openPlanDocument(
  BuildContext context,
  WidgetRef ref,
  Document document,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final path = await ref
      .read(documentStoreProvider)
      .absolutePath(document.localPath);
  final result = await ref
      .read(documentOpenerProvider)
      .open(path, mimeType: document.mimeType);
  final message = switch (result) {
    DocumentOpenResult.opened => null,
    DocumentOpenResult.noAppToOpen =>
      'No app on this phone can open this file.',
    DocumentOpenResult.fileNotFound => 'This file is no longer on this phone.',
    DocumentOpenResult.failed => "This file couldn't be opened.",
  };
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
