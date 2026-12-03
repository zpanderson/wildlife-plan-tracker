import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../domain/stored_files.dart';
import 'plan_file_picker.dart';

export '../domain/stored_files.dart' show FileKey, FileKind;

/// A file found by [FileStore.sweep]: its path under the app's folder, with
/// `/` separators, and when it was last modified.
typedef StoredFileEntry = ({String relativePath, DateTime modified});

/// The one store for every file the app keeps: plan files, documents,
/// photos and their display copies (S03-23, F7, D12). Each method takes a
/// [FileKey], whose ids and extension are checked when it is made, and
/// builds the path itself. No method takes a path.
abstract interface class FileStore {
  /// Copies [file] to [key]'s path and returns the bytes written. A failed
  /// copy leaves no partial file.
  Future<int> save(FileKey key, PickedFile file);

  /// The file at [key]'s path, to read or to hand to another app. It may
  /// not exist.
  Future<File> open(FileKey key);

  /// Whether the file at [key]'s path is there.
  Future<bool> exists(FileKey key);

  /// Deletes the file at [key]'s path, if it is there.
  Future<void> delete(FileKey key);

  /// The SHA-256 of the file at [key]'s path, in lowercase hex: with its
  /// row id, the file's identity (D12, S03-7 AC13). Null when the file
  /// isn't there. Reading may throw a [FileSystemException].
  Future<String?> sha256Of(FileKey key);

  /// Deletes each file under [storedFileFolders] for which [removes] is
  /// true, and returns the paths deleted. Only regular files are looked at:
  /// links are never followed or deleted, and a top folder that is a link,
  /// or not a folder, is skipped whole (D03-1). A file is deleted only
  /// where its resolved path is the listed one, inside the store's real
  /// folder. A file that can't be read or deleted is skipped.
  Future<List<String>> sweep(bool Function(StoredFileEntry file) removes);
}

/// [FileStore] in a folder on this device: the app documents folder in the
/// app (where S01-8 put plan files), a temporary folder in tests.
class LocalFileStore implements FileStore {
  LocalFileStore(this._root);

  final Future<Directory> Function() _root;

  Future<File> _file(FileKey key) async => File(
    p.joinAll([(await _root()).path, ...p.posix.split(key.relativePath)]),
  );

  @override
  Future<int> save(FileKey key, PickedFile file) async {
    final target = await _file(key);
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
    return target.length();
  }

  @override
  Future<File> open(FileKey key) => _file(key);

  @override
  Future<bool> exists(FileKey key) async => (await _file(key)).exists();

  @override
  Future<void> delete(FileKey key) async {
    final file = await _file(key);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<String?> sha256Of(FileKey key) async {
    final file = await _file(key);
    if (!await file.exists()) return null;
    final path = file.path;
    // Off the main isolate, a chunk at a time: a plan file can be 25 MB.
    return Isolate.run(() => fileSha256(path));
  }

  @override
  Future<List<String>> sweep(
    bool Function(StoredFileEntry file) removes,
  ) async {
    final String root;
    try {
      // The app folder itself may sit behind a link (on Android,
      // /data/user/0 is one); the store's folders are checked against
      // where it really is.
      root = await Directory((await _root()).path).resolveSymbolicLinks();
    } on FileSystemException {
      return const [];
    }
    final found = <({File file, String folder, String relative})>[];
    for (final name in storedFileFolders) {
      final folder = p.join(root, name);
      try {
        // D03-1: a top folder that is a link, or anything but a real
        // folder, is never listed. `followLinks: false` covers only the
        // entries inside the folder `list` is given, not that folder.
        final type = await FileSystemEntity.type(folder, followLinks: false);
        if (type != FileSystemEntityType.directory) continue;
        await for (final entity in Directory(folder).list(
          recursive: true,
          followLinks: false,
        )) {
          // Links come as Link, never File, since they aren't followed.
          if (entity is! File) continue;
          final relative = p.posix.joinAll(
            p.split(p.relative(entity.path, from: root)),
          );
          found.add((file: entity, folder: folder, relative: relative));
        }
      } on FileSystemException {
        // A folder that can't be listed is left for the next start.
      }
    }
    final deleted = <String>[];
    for (final (:file, :folder, :relative) in found) {
      try {
        final modified = (await file.lastModified()).toUtc();
        if (!removes((relativePath: relative, modified: modified))) continue;
        // D03-1, second guard: a file is deleted only if it really is where
        // it was listed, inside the store's real folder; not if a folder
        // on its way was swapped for a link after the listing.
        final real = await file.resolveSymbolicLinks();
        if (!p.isWithin(folder, real) || !p.equals(real, file.path)) continue;
        await file.delete();
        deleted.add(relative);
      } on FileSystemException {
        // Left for the next start.
      }
    }
    return deleted;
  }
}

/// The SHA-256 of the file at [path], in lowercase hex, read a chunk at a
/// time. Throws a [FileSystemException] when it can't be read.
String fileSha256(String path) {
  final output = _DigestSink();
  final input = sha256.startChunkedConversion(output);
  final file = File(path).openSync();
  try {
    while (true) {
      final chunk = file.readSync(1 << 20);
      if (chunk.isEmpty) break;
      input.add(chunk);
    }
  } finally {
    file.closeSync();
  }
  input.close();
  return output.value.toString();
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
