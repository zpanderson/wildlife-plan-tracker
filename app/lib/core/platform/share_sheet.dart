import 'dart:io';

import 'package:share_plus/share_plus.dart';

/// The phone's share sheet (S03-26 AC3, O3): hands a file to another app,
/// such as Files, Drive or e-mail. Widget tests use a fake.
abstract interface class ShareSheet {
  /// Opens the share sheet for [file], with [mimeType]. Completes when the
  /// sheet is closed, whether or not the file was shared.
  Future<void> shareFile(File file, {required String mimeType});
}

/// [ShareSheet] on `share_plus`: Android's `ACTION_SEND` chooser.
class SystemShareSheet implements ShareSheet {
  const SystemShareSheet();

  @override
  Future<void> shareFile(File file, {required String mimeType}) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: mimeType)]),
    );
  }
}
