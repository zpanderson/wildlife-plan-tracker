import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/domain/plan_document.dart';
import 'wizard_layout.dart';

/// Step 1: attach the plan's PDF or DOCX, or continue without one (S01-8
/// AC7–AC12). A picked file is copied and attached at once.
class AttachStep extends ConsumerStatefulWidget {
  const AttachStep({
    super.key,
    required this.draft,
    required this.document,
    required this.onNext,
  });

  final PlanVersion draft;
  final Document? document;
  final VoidCallback onNext;

  @override
  ConsumerState<AttachStep> createState() => _AttachStepState();
}

class _AttachStepState extends ConsumerState<AttachStep> {
  var _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() => _run(() async {
    final messenger = ScaffoldMessenger.of(context);
    final file = await ref.read(planFilePickerProvider).pickPlanDocument();
    if (file == null) return;
    if (planDocumentExtension(file.name) == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Only PDF or DOCX files can be attached.'),
        ),
      );
      return;
    }
    try {
      await ref
          .read(planImportServiceProvider)
          .attachDocument(widget.draft.id, file);
    } on Exception {
      messenger.showSnackBar(
        const SnackBar(content: Text("The file couldn't be attached.")),
      );
    }
  });

  Future<void> _next() => _run(() async {
    await ref
        .read(planImportServiceProvider)
        .completeAttachStep(widget.draft.id);
    widget.onNext();
  });

  @override
  Widget build(BuildContext context) {
    final document = widget.document;
    if (document == null) {
      return WizardStepBody(
        content: [
          const Text(
            'Attach your plan so you can open it while you enter it. You can '
            'also enter your plan without it.',
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.attach_file),
            label: const Text('Choose PDF or DOCX'),
          ),
        ],
        actions: [
          const Spacer(),
          TextButton(
            onPressed: _busy ? null : _next,
            child: const Text('Continue without a document'),
          ),
        ],
      );
    }
    return WizardStepBody(
      content: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(document.fileName),
            subtitle: Text(formatFileSize(document.sizeBytes ?? 0)),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => openPlanDocument(context, ref, document),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Replace'),
            ),
          ],
        ),
      ],
      actions: stepActions(primary: 'Next', onPrimary: _busy ? null : _next),
    );
  }
}
