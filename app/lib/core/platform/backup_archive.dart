import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';

import '../domain/backup.dart';

/// The errno of "No space left on device" on Linux and Android.
const noSpaceErrno = 28;

/// Whether [error] is a write that failed for lack of space.
bool isNoSpace(Object error) =>
    error is FileSystemException && error.osError?.errorCode == noSpaceErrno;

/// Writes and reads the backup zip (S03-26, O3), one entry at a time, so a
/// backup with photos never has to fit in memory. Unit tests use the real
/// one on temporary folders; widget tests fake the backup service above it.
abstract interface class BackupArchive {
  /// Writes a zip at [zip]: [manifest] as [manifestEntryName] first, then
  /// each of [files] (its name in the zip, and the file on the phone), in
  /// order. A failure leaves no zip. Throws a [BackupException]
  /// ([BackupProblem.exportFailed]) when it can't be written.
  Future<void> write(
    File zip, {
    required String manifest,
    required List<(String, File)> files,
  });

  /// The entries [zip]'s central directory lists, in order, duplicates
  /// included; nothing is unpacked. Throws a [BackupException]
  /// ([BackupProblem.notBackup]) when it isn't a zip.
  Future<List<ZipEntryInfo>> list(File zip);

  /// The unpacked bytes of the entry [name]. Throws a [BackupException]:
  /// [BackupProblem.damaged] when it can't be read, is missing, or is over
  /// [maxBytes].
  Future<Uint8List> read(File zip, String name, {required int maxBytes});

  /// Unpacks each entry named in [targets] into its file, which must not
  /// exist yet. No entry is written beyond the size its header claims.
  /// Throws a [BackupException]: [BackupProblem.damaged] for data that
  /// can't be unpacked, [BackupProblem.noSpace] when the phone runs out of
  /// space.
  Future<void> extract(File zip, Map<String, String> targets);
}

/// [BackupArchive] on `package:archive`, in a background isolate so a large
/// backup never stalls the screen.
class ZipBackupArchive implements BackupArchive {
  const ZipBackupArchive();

  @override
  Future<void> write(
    File zip, {
    required String manifest,
    required List<(String, File)> files,
  }) {
    final path = zip.path;
    final sources = [for (final (name, file) in files) (name, file.path)];
    return Isolate.run(() => _write(path, manifest, sources));
  }

  @override
  Future<List<ZipEntryInfo>> list(File zip) {
    final path = zip.path;
    return Isolate.run(() => _list(path));
  }

  @override
  Future<Uint8List> read(File zip, String name, {required int maxBytes}) {
    final path = zip.path;
    return Isolate.run(() => _read(path, name, maxBytes));
  }

  @override
  Future<void> extract(File zip, Map<String, String> targets) {
    final path = zip.path;
    final copy = Map.of(targets);
    return Isolate.run(() => _extract(path, copy));
  }
}

Future<void> _write(
  String path,
  String manifest,
  List<(String, String)> sources,
) async {
  final encoder = ZipFileEncoder();
  try {
    encoder.create(path);
    try {
      encoder.addArchiveFile(ArchiveFile.string(manifestEntryName, manifest));
      for (final (name, source) in sources) {
        await encoder.addFile(File(source), name);
      }
    } finally {
      await encoder.close();
    }
  } catch (error) {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Never written.
    }
    throw BackupException(BackupProblem.exportFailed, '$error');
  }
}

/// The type a central directory header gives its entry. Unix zips keep the
/// file type in the high bits of the external attributes; others mark a
/// folder with a trailing `/` or the DOS folder bit.
ZipEntryType _typeOf(ZipFileHeader header) {
  if (header.filename.endsWith('/')) return ZipEntryType.directory;
  if (header.versionMadeBy >> 8 == 3) {
    return switch ((header.externalFileAttributes >> 16) & 0xf000) {
      0 || 0x8000 => ZipEntryType.file,
      0x4000 => ZipEntryType.directory,
      0xa000 => ZipEntryType.link,
      _ => ZipEntryType.other,
    };
  }
  return header.externalFileAttributes & 0x10 != 0
      ? ZipEntryType.directory
      : ZipEntryType.file;
}

List<ZipEntryInfo> _list(String path) {
  final InputFileStream input;
  try {
    input = InputFileStream(path);
  } on Object catch (error) {
    throw BackupException(BackupProblem.notBackup, '$error');
  }
  try {
    final directory = ZipDirectory();
    final entries = [
      for (final header in directory.headers(input, verify: true, files: false))
        (
          name: header.filename,
          size: header.uncompressedSize,
          type: _typeOf(header),
        ),
    ];
    if (directory.filePosition < 0) {
      throw const BackupException(BackupProblem.notBackup, 'no directory');
    }
    return entries;
  } on BackupException {
    rethrow;
  } on Object catch (error) {
    throw BackupException(BackupProblem.notBackup, '$error');
  } finally {
    input.closeSync();
  }
}

Uint8List _read(String path, String name, int maxBytes) {
  final input = InputFileStream(path);
  try {
    for (final header in ZipDirectory().headers(input, verify: true)) {
      if (header.filename != name) continue;
      if (header.uncompressedSize > maxBytes) {
        throw BackupException(BackupProblem.damaged, '$name too large');
      }
      final file = header.file!
        ..verify = true
        ..throwOnError = true;
      final output = OutputMemoryStream();
      file.decompress(output);
      final bytes = output.getBytes();
      if (bytes.length > maxBytes) {
        throw BackupException(BackupProblem.damaged, '$name too large');
      }
      return Uint8List.fromList(bytes);
    }
    throw BackupException(BackupProblem.damaged, '$name missing');
  } on BackupException {
    rethrow;
  } on Object catch (error) {
    throw BackupException(BackupProblem.damaged, '$error');
  } finally {
    input.closeSync();
  }
}

void _extract(String path, Map<String, String> targets) {
  final input = InputFileStream(path);
  try {
    final done = <String>{};
    for (final header in ZipDirectory().headers(input, verify: true)) {
      final target = targets[header.filename];
      if (target == null) continue;
      if (!done.add(header.filename)) {
        throw BackupException(
          BackupProblem.damaged,
          'twice ${header.filename}',
        );
      }
      // A fresh file: creating it exclusively fails on anything already
      // there, a link included, so nothing is written through one.
      File(target).createSync(exclusive: true);
      final output = OutputFileStream(target);
      try {
        final file = header.file!
          ..verify = true
          ..throwOnError = true;
        file.decompress(output);
      } finally {
        output.closeSync();
      }
    }
    if (done.length != targets.length) {
      throw const BackupException(BackupProblem.damaged, 'entries missing');
    }
  } on BackupException {
    rethrow;
  } on Object catch (error) {
    if (isNoSpace(error)) {
      throw BackupException(BackupProblem.noSpace, '$error');
    }
    throw BackupException(BackupProblem.damaged, '$error');
  } finally {
    input.closeSync();
  }
}
