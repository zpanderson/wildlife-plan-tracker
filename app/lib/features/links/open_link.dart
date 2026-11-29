import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/link_opener.dart';
import '../../core/data/providers.dart';

/// Texts of the snackbars [openLink] shows (S02-4 AC4, AC5).
abstract final class LinkMessages {
  static const offline =
      "You're offline. Connect to the internet to open this link.";
  static const copyLink = 'Copy link';
  static const copied = 'Link copied';
  static const noApp = 'No app on this phone can open web links.';
}

/// Opens [url] in the browser with [linkOpenerProvider]. When the phone is
/// offline it launches nothing and offers to copy the link instead; when no
/// app can open it, it says so (NFR-2). Shared by "Learn more" (S02-4) and,
/// later, district websites (S03-1).
Future<void> openLink(BuildContext context, WidgetRef ref, Uri url) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await ref.read(linkOpenerProvider).open(url);
  switch (result) {
    case LinkOpenResult.opened:
      return;
    case LinkOpenResult.offline:
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(LinkMessages.offline),
            action: SnackBarAction(
              label: LinkMessages.copyLink,
              onPressed: () async {
                // The action has already dismissed this snackbar.
                await Clipboard.setData(ClipboardData(text: url.toString()));
                messenger.showSnackBar(
                  const SnackBar(content: Text(LinkMessages.copied)),
                );
              },
            ),
          ),
        );
    case LinkOpenResult.noApp:
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(LinkMessages.noApp)));
  }
}
