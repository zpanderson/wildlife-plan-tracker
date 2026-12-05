import 'package:material_ui/material_ui.dart';

import '../domain/photos/photo_messages.dart' show photoChangeFailedMessage;
import '../domain/write_refusal.dart';

/// Runs [write], a change saved at once (a document's kind, "Remove"),
/// and awaits it. When it is refused or fails ([isWriteRefusal]), [message]
/// shows in [messenger] (S04-34 AC5): "The change couldn't be saved." by
/// default. Returns whether it was saved. Any other error surfaces.
///
/// Read [messenger] before the write, as a messenger is read before an
/// await.
Future<bool> saveOrSay(
  ScaffoldMessengerState? messenger,
  Future<void> Function() write, {
  String message = photoChangeFailedMessage,
}) async {
  if (await writeSucceeded(write)) return true;
  if (messenger != null && messenger.mounted) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
  return false;
}
