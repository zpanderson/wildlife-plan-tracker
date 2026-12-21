import 'package:material_ui/material_ui.dart';

import 'notice_banner.dart' show adviceCautionIcon;

/// Checks every field of [form] (S02-7 AC7). When any is invalid, every
/// error shows, the top-most invalid field is scrolled into view and, if it
/// is a text field, focused. Returns whether the form is valid.
Future<bool> validateAndReveal(FormState form) async {
  final invalid = form.validateGranularly();
  if (invalid.isEmpty) return true;
  BuildContext? first;
  double? top;
  for (final field in invalid) {
    final box = field.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) continue;
    final y = box.localToGlobal(Offset.zero).dy;
    if (top == null || y < top) {
      top = y;
      first = field.context;
    }
  }
  final target = first;
  if (target == null || !target.mounted) return false;
  await Scrollable.ensureVisible(
    target,
    alignment: 0.2,
    duration: const Duration(milliseconds: 200),
  );
  if (target.mounted) _focusTextIn(target);
  return false;
}

/// Checks [field] again after a field it depends on changed (S02-7 AC6),
/// once the user has reached it: when it holds text, the user has changed
/// it, or it already shows an error (e.g. after Save or Next). An empty
/// field the user hasn't reached stays quiet until Save or Next (S02-7
/// AC5, D02-6).
void revalidateDependent(FormFieldState<String>? field) {
  if (field == null) return;
  final reached =
      (field.value ?? '').trim().isNotEmpty ||
      field.hasInteractedByUser ||
      field.hasError;
  if (reached) field.validate();
}

/// Focuses the first editable, writable text field under [context].
void _focusTextIn(BuildContext context) {
  var done = false;
  void visit(Element element) {
    if (done) return;
    final widget = element.widget;
    if (widget is EditableText) {
      if (!widget.readOnly) widget.focusNode.requestFocus();
      done = true;
      return;
    }
    element.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
}

/// A warning under a field (S02-7 AC9; the shared labels): the caution style
/// of S01-10's `NoticeBanner` (the advice amber and its "i" since S08-1),
/// never the error color. A warning never blocks
/// saving.
class FieldWarning extends StatelessWidget {
  const FieldWarning(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              adviceCautionIcon,
              size: 18,
              color: scheme.onTertiaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onTertiaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
