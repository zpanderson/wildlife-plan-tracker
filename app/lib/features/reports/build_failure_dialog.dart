import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../core/domain/report/built_report_texts.dart';
import '../../core/widgets/asked.dart';

/// A failed build's details (D07-7), to read or copy: "Copy details" puts
/// them on the clipboard and says so while the dialog is open.
Future<void> showBuildFailureDetails(BuildContext context, String details) =>
    showDialog<void>(
      context: context,
      builder: (_) => _BuildFailureDialog(details),
    );

class _BuildFailureDialog extends StatefulWidget {
  const _BuildFailureDialog(this.details);

  final String details;

  @override
  State<_BuildFailureDialog> createState() => _BuildFailureDialogState();
}

class _BuildFailureDialogState extends State<_BuildFailureDialog>
    with SheetAsking {
  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    final asked = ask();
    await Clipboard.setData(ClipboardData(text: widget.details));
    if (!asked.still) return;
    messenger.showSnackBar(
      const SnackBar(content: Text(BuildFailureDetailsTexts.copied)),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(BuildFailureDetailsTexts.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(BuildFailureDetailsTexts.text),
          const SizedBox(height: 12),
          SelectableText(
            widget.details,
            key: const ValueKey('build-failure-details'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _copy,
        child: const Text(BuildFailureDetailsTexts.copy),
      ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text(BuildFailureDetailsTexts.close),
      ),
    ],
  );
}
