import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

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

  /// Unpacks each entry named in [targets] into its target's file, which
  /// must not exist yet, and which gets exactly the target's size: the
  /// size the manifest declares (D03-51). An entry whose central directory,
  /// local header or data descriptor gives another size is refused before
  /// anything of it is written, and no byte past the declared size is ever
  /// written, whatever the zip claims. Throws a [BackupException]:
  /// [BackupProblem.damaged] for data that can't be unpacked or doesn't
  /// have its size, [BackupProblem.noSpace] when the phone runs out of
  /// space.
  Future<void> extract(File zip, Map<String, ExtractTarget> targets);
}

/// Where [BackupArchive.extract] unpacks an entry, and the size it must
/// have: the manifest's (D03-51).
typedef ExtractTarget = ({String path, int size});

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
  Future<void> extract(File zip, Map<String, ExtractTarget> targets) {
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
  final raw = File(path).openSync();
  try {
    for (final header in ZipDirectory().headers(input, verify: true)) {
      if (header.filename != name) continue;
      final size = header.uncompressedSize;
      if (size > maxBytes) {
        throw BackupException(BackupProblem.damaged, '$name too large');
      }
      final file = _checkedEntry(raw, header);
      final output = DeclaredSizeOutput(OutputMemoryStream(), size, name);
      file.decompress(output);
      output.checkComplete();
      return Uint8List.fromList(output.inner.getBytes());
    }
    throw BackupException(BackupProblem.damaged, '$name missing');
  } on BackupException {
    rethrow;
  } on Object catch (error) {
    throw BackupException(BackupProblem.damaged, '$error');
  } finally {
    raw.closeSync();
    input.closeSync();
  }
}

void _extract(String path, Map<String, ExtractTarget> targets) {
  final input = InputFileStream(path);
  final raw = File(path).openSync();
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
      // The manifest's size, which the listing matched to the central
      // directory's; checked again here, so a caller's mistake can't lift
      // the limit either.
      if (header.uncompressedSize != target.size) {
        throw BackupException(
          BackupProblem.damaged,
          'size of ${header.filename}',
        );
      }
      final file = _checkedEntry(raw, header);
      // A fresh file: creating it exclusively fails on anything already
      // there, a link included, so nothing is written through one.
      File(target.path).createSync(exclusive: true);
      final output = DeclaredSizeOutput(
        OutputFileStream(target.path),
        target.size,
        header.filename,
      );
      try {
        file.decompress(output);
        output.checkComplete();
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
    raw.closeSync();
    input.closeSync();
  }
}

/// The local header's signature.
const _localSignature = 0x04034b50;

/// The data descriptor's optional signature.
const _descriptorSignature = 0x08074b50;

/// The value a 32-bit size field holds when the zip64 extra field has the
/// size.
const _zip64Marker = 0xffffffff;

/// [header]'s entry, ready to unpack, once its local header and data
/// descriptor are found to give the central directory's sizes (D03-51).
///
/// `package:archive` takes the data descriptor's sizes when the central
/// directory's are 0, so a zip could declare 0 bytes and unpack gigabytes.
/// Here every size the zip gives an entry must agree, or it is refused as
/// damaged before anything of it is unpacked. Bit 3 entries may leave their
/// local sizes at 0, as the format allows, and then their descriptor
/// must agree. The unpacking itself is held to the declared size as well
/// ([DeclaredSizeOutput]), so this check is the first of two.
ZipFile _checkedEntry(RandomAccessFile raw, ZipFileHeader header) {
  final name = header.filename;
  Never damaged(String what) =>
      throw BackupException(BackupProblem.damaged, '$what of $name');
  final size = header.uncompressedSize;
  final compressed = header.compressedSize;
  if (size < 0 || compressed < 0) damaged('central sizes');

  final offset = header.localHeaderOffset;
  final length = raw.lengthSync();
  if (offset < 0 || offset + 30 > length) damaged('local header');
  raw.setPositionSync(offset);
  final fixed = ByteData.sublistView(raw.readSync(30));
  if (fixed.lengthInBytes != 30 ||
      fixed.getUint32(0, Endian.little) != _localSignature) {
    damaged('local header');
  }
  final flags = fixed.getUint16(6, Endian.little);
  var localCompressed = fixed.getUint32(18, Endian.little);
  var localSize = fixed.getUint32(22, Endian.little);
  final nameLength = fixed.getUint16(26, Endian.little);
  final extraLength = fixed.getUint16(28, Endian.little);
  final rest = raw.readSync(nameLength + extraLength);
  if (rest.length != nameLength + extraLength) damaged('local header');
  final zip64 = _zip64Sizes(Uint8List.sublistView(rest, nameLength));
  if (localSize == _zip64Marker || localCompressed == _zip64Marker) {
    if (zip64 == null) damaged('local zip64 sizes');
    (size: localSize, compressed: localCompressed) = zip64;
  }
  final hasDescriptor = flags & 0x08 != 0;
  // With a data descriptor, the local sizes may be left at 0.
  bool agrees(int local, int central) =>
      local == central || (hasDescriptor && local == 0);
  if (!agrees(localSize, size) || !agrees(localCompressed, compressed)) {
    damaged('local sizes');
  }

  if (hasDescriptor) {
    final at = offset + 30 + nameLength + extraLength + compressed;
    final width = zip64 == null ? 4 : 8;
    raw.setPositionSync(at);
    final bytes = ByteData.sublistView(raw.readSync(8 + 2 * width));
    int? field(int start) {
      if (start + width > bytes.lengthInBytes) return null;
      return width == 4
          ? bytes.getUint32(start, Endian.little)
          : bytes.getUint64(start, Endian.little);
    }

    // After the optional signature: the CRC-32, then the sizes.
    bool matches(int start) =>
        field(start + 4) == compressed && field(start + 4 + width) == size;
    final signed =
        bytes.lengthInBytes >= 4 &&
        bytes.getUint32(0, Endian.little) == _descriptorSignature;
    // A descriptor with no signature whose CRC-32 happens to equal the
    // signature reads both ways, as package:archive reads it.
    final ok = signed
        ? matches(4) || (header.crc32 == _descriptorSignature && matches(0))
        : matches(0);
    if (!ok) damaged('data descriptor sizes');
  }

  final file = header.file!
    ..verify = true
    ..throwOnError = true;
  // What package:archive will unpack to: never more than declared.
  if (file.uncompressedSize != size || file.compressedSize != compressed) {
    damaged('sizes');
  }
  return file;
}

/// The sizes in a local header's zip64 extra field (id 1), which holds
/// both when either 32-bit field is [_zip64Marker], or null when there is
/// none.
({int size, int compressed})? _zip64Sizes(Uint8List extra) {
  final data = ByteData.sublistView(extra);
  var at = 0;
  while (at + 4 <= data.lengthInBytes) {
    final id = data.getUint16(at, Endian.little);
    final length = data.getUint16(at + 2, Endian.little);
    final body = at + 4;
    if (body + length > data.lengthInBytes) return null;
    if (id == 1) {
      if (length < 16) return null;
      return (
        size: data.getUint64(body, Endian.little),
        compressed: data.getUint64(body + 8, Endian.little),
      );
    }
    at = body + length;
  }
  return null;
}

/// Passes an entry's unpacked bytes on to [inner], and refuses the entry
/// as damaged before any byte past [size], the size the manifest declares,
/// is written (D03-51), whatever the zip or the archive library says.
/// Public for its tests only.
@visibleForTesting
final class DeclaredSizeOutput<T extends OutputStream> extends OutputStream {
  DeclaredSizeOutput(this.inner, this.size, this.name)
    : super(byteOrder: inner.byteOrder);

  final T inner;
  final int size;
  final String name;
  var written = 0;

  void _count(int count) {
    if (count < 0 || written + count > size) {
      throw BackupException(BackupProblem.damaged, 'past the size of $name');
    }
    written += count;
  }

  /// Throws unless exactly [size] bytes were written.
  void checkComplete() {
    if (written != size) {
      throw BackupException(BackupProblem.damaged, 'size of $name');
    }
  }

  @override
  int get length => inner.length;

  @override
  bool get isOpen => inner.isOpen;

  @override
  void open() => inner.open();

  @override
  Future<void> close() => inner.close();

  @override
  void closeSync() => inner.closeSync();

  @override
  void clear() => throw UnsupportedError('clear');

  @override
  void flush() => inner.flush();

  @override
  void writeByte(int value) {
    _count(1);
    inner.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    _count(length ?? bytes.length);
    inner.writeBytes(bytes, length: length);
  }

  @override
  void writeRange(Uint8List bytes, int start, int end) {
    _count(end - start);
    inner.writeRange(bytes, start, end);
  }

  @override
  void writeStream(InputStream stream) {
    _count(stream.length);
    inner.writeStream(stream);
  }

  @override
  void writeBackReference(int distance, int count) {
    _count(count);
    inner.writeBackReference(distance, count);
  }

  @override
  Uint8List subset(int start, [int? end]) => inner.subset(start, end);
}
