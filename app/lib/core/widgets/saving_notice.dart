import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/form_changes.dart';

/// "Saving… The form closes when it's saved." (S04-34 AC10): what a form
/// whose Save runs says when Back or a tapped reminder is refused, or the
/// entry form's own words (S04-25). The form's `FormSession` shows it
/// (D42, S05-19).
///
/// It shows once while it shows, after hiding the message before it, so
/// repeated Backs don't queue copies; [hide] takes it away when the save
/// ends, so a failure's message shows at once and a closed form leaves
/// nothing behind.
final class SavingNotice {
  SavingNotice({this.text = DiscardTexts.saving});

  final String text;

  ScaffoldMessengerState? _messenger;

  /// Whether it shows on [_messenger]: while it does, it is the current
  /// message there, since it was shown after hiding the one before.
  var _shown = false;

  /// Shows it in the messenger of [context], unless it already shows.
  void show(BuildContext context) {
    if (_shown) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    _messenger = messenger;
    _shown = true;
    messenger.hideCurrentSnackBar();
    unawaited(
      messenger
          .showSnackBar(SnackBar(content: Text(text)))
          .closed
          .then((_) => _shown = false),
    );
  }

  /// Takes it away if it shows: the save has ended.
  void hide() {
    final messenger = _messenger;
    if (_shown && messenger != null && messenger.mounted) {
      messenger.hideCurrentSnackBar();
    }
  }
}
