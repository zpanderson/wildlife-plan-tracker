import 'package:material_ui/material_ui.dart';

import '../../core/domain/photos/photo_labels.dart';
import '../../core/domain/photos/photo_messages.dart';

/// The "Caption" dialog (S03-16 AC7): S03-14 AC12's rule is checked as the
/// user types, and Save is off while it fails. Returns the caption as
/// saved (trimmed, or null for none) in a record, or null when cancelled.
Future<({String? caption})?> showCaptionDialog(
  BuildContext context, {
  String? initial,
}) => showDialog<({String? caption})>(
  context: context,
  builder: (_) => _CaptionDialog(initial: initial ?? ''),
);

class _CaptionDialog extends StatefulWidget {
  const _CaptionDialog({required this.initial});

  final String initial;

  @override
  State<_CaptionDialog> createState() => _CaptionDialogState();
}

class _CaptionDialogState extends State<_CaptionDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = validateCaption(_text.text);
    return AlertDialog(
      title: const Text(captionTitle),
      content: TextField(
        key: const ValueKey('caption-field'),
        controller: _text,
        autofocus: true,
        minLines: 1,
        maxLines: 4,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: captionTitle,
          border: const OutlineInputBorder(),
          errorText: error,
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(captionCancel),
        ),
        TextButton(
          onPressed: error != null
              ? null
              : () =>
                    Navigator.of(context)
                        .pop((caption: cleanCaption(_text.text))),
          child: const Text(captionSave),
        ),
      ],
    );
  }
}
