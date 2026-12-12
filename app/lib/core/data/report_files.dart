import 'dart:io';

import '../platform/document_opener.dart';
import '../platform/file_store.dart';
import '../platform/report_share_copy.dart';
import 'database.dart';
import 'repositories/report_repository.dart';

/// A built report's file, opened or copied for "Share" (S06-13 AC5;
/// reports design 6.8). The path is worked out from the row's ids (D12),
/// never read from it.
class BuiltReportFiles {
  BuiltReportFiles({
    required this.store,
    required this.opener,
    required this.copier,
  });

  final FileStore store;
  final DocumentOpener opener;
  final ReportShareCopier copier;

  /// Hands [row]'s file to the opener with [mimeType]. A file this phone
  /// doesn't hold is [DocumentOpenResult.fileNotFound]; anything that
  /// throws is [DocumentOpenResult.failed]. Never throws.
  Future<DocumentOpenResult> open(
    Report row, {
    required String mimeType,
  }) async {
    try {
      final key = row.fileKey;
      if (key == null || !await store.exists(key)) {
        return DocumentOpenResult.fileNotFound;
      }
      final file = await store.open(key);
      return await opener.open(file.path, mimeType: mimeType);
    } on Object {
      return DocumentOpenResult.failed;
    }
  }

  /// [row]'s file copied to the cache folder as [fileName], earlier report
  /// copies there deleted first (`ReportShareCopier`). Throws when this
  /// phone doesn't hold the file, or the copy fails.
  Future<File> shareCopy(Report row, String fileName) async {
    final key = row.fileKey;
    if (key == null || !await store.exists(key)) {
      throw FileSystemException('Not on this phone', key?.relativePath);
    }
    return copier.copy(await store.open(key), fileName);
  }
}
