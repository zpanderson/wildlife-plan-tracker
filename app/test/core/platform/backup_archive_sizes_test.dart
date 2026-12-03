// S03-26 AC5, D03-51: an entry is never unpacked past the size the
// manifest declares, whatever the zip's local header, data descriptor or
// central directory claim. Zips are written by hand here, so each one
// differs from an honest one in a single size.
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;
import 'package:archive/archive_io.dart' show OutputMemoryStream;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/backup.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_archive.dart';

void _u16(BytesBuilder b, int v) => b.add([v & 0xff, (v >> 8) & 0xff]);

void _u32(BytesBuilder b, int v) =>
    b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);

/// A zip of one deflated entry [name] holding [data]. Each size the zip
/// gives is the real one unless set: [central] (the central directory),
/// [local] (the local header) and, when [descriptor] is set, a data
/// descriptor after the data, with bit 3 set and the local sizes left at
/// [local] (0 unless set).
Uint8List _zip(
  String name,
  List<int> data, {
  int? central,
  int? local,
  int? descriptor,
  bool descriptorSignature = true,
}) {
  final out = BytesBuilder();
  final body = ZLibCodec(raw: true, level: 9).encode(data);
  final crc = getCrc32(data);
  final hasDescriptor = descriptor != null;
  final flags = 0x800 | (hasDescriptor ? 0x08 : 0);
  final nameBytes = name.codeUnits;
  final localSize = local ?? (hasDescriptor ? 0 : data.length);
  _u32(out, 0x04034b50);
  _u16(out, 20);
  _u16(out, flags);
  _u16(out, 8);
  _u16(out, 0);
  _u16(out, 0x21);
  _u32(out, hasDescriptor ? 0 : crc);
  _u32(out, hasDescriptor && local == null ? 0 : body.length);
  _u32(out, localSize);
  _u16(out, nameBytes.length);
  _u16(out, 0);
  out.add(nameBytes);
  out.add(body);
  if (hasDescriptor) {
    if (descriptorSignature) _u32(out, 0x08074b50);
    _u32(out, crc);
    _u32(out, body.length);
    _u32(out, descriptor);
  }
  final directory = BytesBuilder();
  _u32(directory, 0x02014b50);
  _u16(directory, 3 << 8 | 30);
  _u16(directory, 20);
  _u16(directory, flags);
  _u16(directory, 8);
  _u16(directory, 0);
  _u16(directory, 0x21);
  _u32(directory, crc);
  _u32(directory, body.length);
  _u32(directory, central ?? data.length);
  _u16(directory, nameBytes.length);
  _u16(directory, 0);
  _u16(directory, 0);
  _u16(directory, 0);
  _u16(directory, 0);
  _u32(directory, 0x81a4 << 16);
  _u32(directory, 0);
  directory.add(nameBytes);
  final cd = directory.takeBytes();
  final at = out.length;
  out.add(cd);
  _u32(out, 0x06054b50);
  _u16(out, 0);
  _u16(out, 0);
  _u16(out, 1);
  _u16(out, 1);
  _u32(out, cd.length);
  _u32(out, at);
  _u16(out, 0);
  return out.takeBytes();
}

Matcher _damaged() => throwsA(
  isA<BackupException>().having(
    (e) => e.problem,
    'problem',
    BackupProblem.damaged,
  ),
);

void main() {
  const archive = ZipBackupArchive();
  const name = 'photos/a.jpg';
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s03_26_sizes_');
  });

  tearDown(() => tmp.delete(recursive: true));

  File save(List<int> bytes) =>
      File(p.join(tmp.path, 'backup.zip'))..writeAsBytesSync(bytes);

  String target() => p.join(tmp.path, 'out.jpg');

  test('S03-26 AC5 D03-51: an entry whose central directory says 0 bytes, '
      'with a data descriptor that claims (and holds) 8 MB, is refused before '
      'any of it is written', () async {
    final zip = save(
      _zip(name, List.filled(8 << 20, 0), central: 0, descriptor: 8 << 20),
    );
    expect(zip.lengthSync(), lessThan(64 << 10));
    await expectLater(
      archive.extract(zip, {name: (path: target(), size: 0)}),
      _damaged(),
    );
    expect(File(target()).existsSync(), isFalse);
  });

  test('S03-26 AC5 D03-51: a data descriptor that disagrees with a central '
      'size that isn\'t 0 is refused, though the data matches the central '
      'one', () async {
    final data = List.generate(1000, (i) => i % 7);
    for (final signature in [true, false]) {
      final zip = save(
        _zip(name, data, descriptor: 5000, descriptorSignature: signature),
      );
      await expectLater(
        archive.extract(zip, {name: (path: target(), size: 1000)}),
        _damaged(),
        reason: 'signature: $signature',
      );
      expect(File(target()).existsSync(), isFalse);
    }
  });

  test('S03-26 AC5 D03-51: a local header whose size disagrees with the '
      'central directory is refused before its file is made', () async {
    final zip = save(_zip(name, List.filled(8 << 20, 0), central: 10));
    await expectLater(
      archive.extract(zip, {name: (path: target(), size: 10)}),
      _damaged(),
    );
    expect(File(target()).existsSync(), isFalse);
    final small = save(_zip(name, List.filled(100, 1), local: 50));
    await expectLater(
      archive.extract(small, {name: (path: target(), size: 100)}),
      _damaged(),
    );
    expect(File(target()).existsSync(), isFalse);
  });

  test('S03-26 AC5 D03-51: the declared size is the limit: a target smaller '
      'than the entry is refused, and nothing is written', () async {
    final zip = save(_zip(name, List.filled(1000, 3)));
    await expectLater(
      archive.extract(zip, {name: (path: target(), size: 999)}),
      _damaged(),
    );
    expect(File(target()).existsSync(), isFalse);
    // The manifest too.
    await expectLater(archive.read(zip, name, maxBytes: 999), _damaged());
  });

  test('S03-26 AC5 D03-51: the manifest is read only when its data '
      'descriptor agrees with its central size', () async {
    final zip = save(
      _zip(name, List.filled(1 << 20, 0), central: 0, descriptor: 1 << 20),
    );
    await expectLater(archive.read(zip, name, maxBytes: 16 << 20), _damaged());
  });

  test('S03-26 AC5 D03-51: honest entries, with or without a data '
      'descriptor (signed or not), unpack to exactly their size', () async {
    final data = List.generate(70000, (i) => (i * 31) % 256);
    for (final (i, bytes) in [
      _zip(name, data),
      _zip(name, data, descriptor: data.length),
      _zip(name, data, descriptor: data.length, descriptorSignature: false),
      _zip(name, data, descriptor: data.length, local: data.length),
    ].indexed) {
      final zip = save(bytes);
      final out = p.join(tmp.path, 'out$i.jpg');
      await archive.extract(zip, {name: (path: out, size: data.length)});
      expect(File(out).readAsBytesSync(), data, reason: 'zip $i');
      expect(await archive.read(zip, name, maxBytes: 1 << 20), data);
    }
  });

  test('S03-26 AC5 D03-51: the counting sink never passes a byte past the '
      'declared size on, whatever writes it', () {
    final sink = DeclaredSizeOutput(OutputMemoryStream(), 10, name);
    sink.writeBytes(List.filled(6, 1));
    expect(
      () => sink.writeBytes(List.filled(6, 2)),
      throwsA(isA<BackupException>()),
    );
    expect(sink.inner.getBytes(), List.filled(6, 1));
    expect(sink.checkComplete, throwsA(isA<BackupException>()));
    sink.writeRange(Uint8List.fromList(List.filled(10, 3)), 0, 4);
    expect(() => sink.writeByte(4), throwsA(isA<BackupException>()));
    expect(
      () => sink.writeRange(Uint8List(4), 0, 1),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => sink.writeBackReference(1, 1),
      throwsA(isA<BackupException>()),
    );
    expect(sink.inner.length, 10);
    sink.checkComplete();
  });
}
