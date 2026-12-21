import 'package:material_ui/material_ui.dart';

/// The style of a destructive verb in a text button, e.g. a confirm
/// dialog's "Delete" (S08-7; ux-review.md E3 and 3.4's confirm dialog): the
/// theme's error color, so it doesn't look like "Cancel". Merge a button's
/// own style into it with [ButtonStyle.merge].
ButtonStyle destructiveTextStyle(BuildContext context) =>
    TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error);

/// The style of a destructive outlined button, e.g. "Delete practice" or
/// "Restore from a backup" (S08-7; E3, I3): text, icon and outline in the
/// theme's error color.
ButtonStyle destructiveOutlinedStyle(BuildContext context) {
  final error = Theme.of(context).colorScheme.error;
  return OutlinedButton.styleFrom(
    foregroundColor: error,
    side: BorderSide(color: error),
  );
}
