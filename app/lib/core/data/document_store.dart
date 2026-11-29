import 'dart:io';

import 'package:path/path.dart' as p;

import 'plan_file_picker.dart';

/// Where a copied file was stored.
final class StoredFile {
  const StoredFile({required this.localPath, required this.sizeBytes});

  /// Path relative to the app documents folder, with `/` separators.
  final String localPath;
  final int sizeBytes;
}

/// Keeps copies of attached files in app storage (PLN-3), so they stay
/// available offline and after the original is moved or deleted.
abstract interface class DocumentStore {
  /// Copies [file] to `documents/<propertyId>/<documentId>.<extension>`
  /// under the app documents folder.
  Future<StoredFile> save({
    required PickedFile file,
    required String propertyId,
    required String documentId,
    required String extension,
  });

  /// Deletes the copy at [localPath], if it is there.
  Future<void> delete(String localPath);

  /// The absolute path of the copy at [localPath].
  Future<String> absolutePath(String localPath);
}

/// [DocumentStore] in a folder on this device: the app documents folder in
/// the app, a temporary folder in tests.
class LocalDocumentStore implements DocumentStore {
  LocalDocumentStore(this._root);

  /// Name of the folder, under the root, that holds the copies.
  static const folder = 'documents';

  final Future<Directory> Function() _root;

  @override
  Future<StoredFile> save({
    required PickedFile file,
    required String propertyId,
    required String documentId,
    required String extension,
  }) async {
    final localPath = p.posix.join(
      folder,
      propertyId,
      '$documentId.$extension',
    );
    final target = File(await absolutePath(localPath));
    await target.parent.create(recursive: true);
    final sink = target.openWrite();
    try {
      await sink.addStream(file.openRead());
      await sink.close();
    } catch (_) {
      // After a failed addStream, close() throws too ("File closed"); the
      // partial copy must still go.
      try {
        await sink.close();
      } on Object {
        // Already failed above.
      }
      if (await target.exists()) await target.delete();
      rethrow;
    }
    return StoredFile(localPath: localPath, sizeBytes: await target.length());
  }

  @override
  Future<void> delete(String localPath) async {
    final file = File(await absolutePath(localPath));
    if (await file.exists()) await file.delete();
  }

  @override
  Future<String> absolutePath(String localPath) async =>
      p.joinAll([(await _root()).path, ...p.posix.split(localPath)]);
}
