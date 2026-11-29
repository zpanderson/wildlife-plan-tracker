import 'package:open_filex/open_filex.dart';

/// What happened when a document was opened.
enum DocumentOpenResult {
  opened,

  /// No installed app can open this type of file.
  noAppToOpen,
  fileNotFound,
  failed,
}

/// Opens a stored document in another app on the phone (PLN-3, IMP-1).
/// Widget tests use a fake.
abstract interface class DocumentOpener {
  /// Opens the file at the absolute [path] with [mimeType].
  Future<DocumentOpenResult> open(String path, {String? mimeType});
}

/// [DocumentOpener] on `open_filex`, which hands the file to another app
/// through a content URI. It needs no network.
class OpenFilexDocumentOpener implements DocumentOpener {
  const OpenFilexDocumentOpener();

  @override
  Future<DocumentOpenResult> open(String path, {String? mimeType}) async {
    final result = await OpenFilex.open(path, type: mimeType);
    return switch (result.type) {
      ResultType.done => DocumentOpenResult.opened,
      ResultType.noAppToOpen => DocumentOpenResult.noAppToOpen,
      ResultType.fileNotFound => DocumentOpenResult.fileNotFound,
      ResultType.permissionDenied ||
      ResultType.error => DocumentOpenResult.failed,
    };
  }
}
