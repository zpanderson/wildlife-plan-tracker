// QA, Sprint 3 round 6a: S03-26 AC5, the D03-51 re-check. Every size a
// zip gives an entry (central directory, local header, zip64 extra fields,
// data descriptor with or without its signature, and package:archive's own
// reading of them) must agree, and no entry may be unpacked past the size
// the manifest declares. Zips are written byte by byte so each size field
// can lie on its own. While the archive unpacks (in its own isolate), this
// isolate measures the staging folder every millisecond, so "never grows
// past the declared sizes" is checked during the unpacking, not only after.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_archive.dart';

import 'backup_support.dart';

// ------------------------------------------------------------ a raw zip

/// A data descriptor: optionally signed, 32-bit or zip64 sizes.
class _Descriptor {
  const _Descriptor({
    required this.size,
    required this.compressed,
    this.signed = true,
    this.zip64 = false,
  });

  final int size;
  final int compressed;
  final bool signed;
  final bool zip64;
}

/// One entry of a hand-built zip, each size field set on its own.
class _E {
  _E(
    this.name,
    List<int> data, {
    this.stored = false,
    List<int>? body,
    this.centralSize,
    this.centralCompressed,
    this.localSize,
    this.localCompressed,
    this.descriptor,
    this.zip64Central = false,
    this.zip64Local = false,
    this.localExtra,
  }) : data = Uint8List.fromList(data),
       body = body == null ? null : Uint8List.fromList(body);

  final String name;

  /// What the entry really unpacks to (its CRC-32 is of this).
  final Uint8List data;

  /// Method 0 (stored) rather than 8 (deflated).
  final bool stored;

  /// The bytes after the local header, when not [data] packed.
  final Uint8List? body;

  /// What the central directory says; the real values when null.
  final int? centralSize;
  final int? centralCompressed;

  /// What the local header says; the central values (or 0 with a data
  /// descriptor) when null.
  final int? localSize;
  final int? localCompressed;

  final _Descriptor? descriptor;

  /// The sizes go in a zip64 extra field, with 0xffffffff in the 32-bit
  /// fields.
  final bool zip64Central;
  final bool zip64Local;

  /// The local header's extra field, when not the zip64 one.
  final List<int>? localExtra;
}

void _u16(BytesBuilder b, int v) => b.add([v & 0xff, (v >> 8) & 0xff]);

void _u32(BytesBuilder b, int v) =>
    b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);

void _u64(BytesBuilder b, int v) {
  final d = ByteData(8)..setUint64(0, v, Endian.little);
  b.add(d.buffer.asUint8List());
}

List<int> _zip64Extra(int size, int compressed) {
  final b = BytesBuilder();
  _u16(b, 1);
  _u16(b, 16);
  _u64(b, size);
  _u64(b, compressed);
  return b.toBytes();
}

const _marker = 0xffffffff;

Uint8List _zip(List<_E> entries) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  for (final e in entries) {
    final offset = out.length;
    final body =
        e.body ??
        (e.stored ? e.data : ZLibCodec(raw: true, level: 9).encode(e.data));
    final crc = getCrc32(e.data);
    final cSize = e.centralSize ?? e.data.length;
    final cCompressed = e.centralCompressed ?? body.length;
    final bit3 = e.descriptor != null;
    final lSize = e.localSize ?? (bit3 ? 0 : cSize);
    final lCompressed = e.localCompressed ?? (bit3 ? 0 : cCompressed);
    final flags = 0x800 | (bit3 ? 0x08 : 0);
    final method = e.stored ? 0 : 8;
    final name = utf8.encode(e.name);
    final localExtra = e.zip64Local
        ? _zip64Extra(lSize, lCompressed)
        : (e.localExtra ?? const <int>[]);

    _u32(out, 0x04034b50);
    _u16(out, 45);
    _u16(out, flags);
    _u16(out, method);
    _u16(out, 0);
    _u16(out, 0x21);
    _u32(out, bit3 ? 0 : crc);
    _u32(out, e.zip64Local ? _marker : lCompressed);
    _u32(out, e.zip64Local ? _marker : lSize);
    _u16(out, name.length);
    _u16(out, localExtra.length);
    out.add(name);
    out.add(localExtra);
    out.add(body);
    final d = e.descriptor;
    if (d != null) {
      if (d.signed) _u32(out, 0x08074b50);
      _u32(out, crc);
      if (d.zip64) {
        _u64(out, d.compressed);
        _u64(out, d.size);
      } else {
        _u32(out, d.compressed);
        _u32(out, d.size);
      }
    }

    final centralExtra = e.zip64Central
        ? _zip64Extra(cSize, cCompressed)
        : const <int>[];
    _u32(central, 0x02014b50);
    _u16(central, 3 << 8 | 45);
    _u16(central, 45);
    _u16(central, flags);
    _u16(central, method);
    _u16(central, 0);
    _u16(central, 0x21);
    _u32(central, crc);
    _u32(central, e.zip64Central ? _marker : cCompressed);
    _u32(central, e.zip64Central ? _marker : cSize);
    _u16(central, name.length);
    _u16(central, centralExtra.length);
    _u16(central, 0);
    _u16(central, 0);
    _u16(central, 0);
    _u32(central, 0x81a4 << 16);
    _u32(central, offset);
    central.add(name);
    central.add(centralExtra);
  }
  final directory = central.takeBytes();
  final directoryOffset = out.length;
  out.add(directory);
  _u32(out, 0x06054b50);
  _u16(out, 0);
  _u16(out, 0);
  _u16(out, entries.length);
  _u16(out, entries.length);
  _u32(out, directory.length);
  _u32(out, directoryOffset);
  _u16(out, 0);
  return out.takeBytes();
}

String _sha(List<int> bytes) => sha256.convert(bytes).toString();

Matcher _refused(BackupProblem problem, [Pattern? detail]) => throwsA(
  isA<BackupException>()
      .having((e) => e.problem, 'problem', problem)
      .having(
        (e) => e.detail ?? '',
        'detail',
        detail == null ? anything : contains(detail),
      ),
);

/// Every path under [dir], with its type and size, except under [skip].
Map<String, String> _tree(Directory dir, String skip) => {
  for (final e in dir.listSync(recursive: true, followLinks: false))
    if (!p.isWithin(skip, e.path) && e.path != skip)
      p.relative(e.path, from: dir.path):
          '${e.statSync().type} ${e is File ? e.lengthSync() : ''}',
};

/// The bytes in regular files under [dir], or 0 when it is gone.
int _bytesUnder(Directory dir) {
  var total = 0;
  try {
    for (final e in dir.listSync(recursive: true, followLinks: false)) {
      if (e is File) {
        try {
          total += e.lengthSync();
        } on FileSystemException {
          // Deleted while counted.
        }
      }
    }
  } on FileSystemException {
    // Gone.
  }
  return total;
}

/// Measures the bytes under the staging folders in [root] every
/// millisecond while it runs, and keeps the largest total seen.
class _StagingWatch {
  _StagingWatch(this.root) {
    _timer = Timer.periodic(const Duration(milliseconds: 1), (_) => _look());
  }

  final Directory root;
  late final Timer _timer;
  var largest = 0;
  var looks = 0;

  void _look() {
    looks++;
    var total = 0;
    try {
      for (final e in root.listSync(followLinks: false)) {
        if (e is Directory &&
            p.basename(e.path).startsWith(restoreStagingPrefix)) {
          total += _bytesUnder(e);
        }
      }
    } on FileSystemException {
      return;
    }
    if (total > largest) largest = total;
  }

  void stop() {
    _look();
    _timer.cancel();
  }
}

/// The real archive, recording the size of each target it wrote, before
/// the staging folder is deleted.
class _MeasuringArchive implements BackupArchive {
  static const _real = ZipBackupArchive();
  final written = <String, int>{};

  @override
  Future<void> write(
    File zip, {
    required String manifest,
    required List<(String, File)> files,
  }) => _real.write(zip, manifest: manifest, files: files);

  @override
  Future<List<ZipEntryInfo>> list(File zip) => _real.list(zip);

  @override
  Future<Uint8List> read(File zip, String name, {required int maxBytes}) =>
      _real.read(zip, name, maxBytes: maxBytes);

  @override
  Future<void> extract(File zip, Map<String, ExtractTarget> targets) async {
    try {
      await _real.extract(zip, targets);
    } finally {
      for (final MapEntry(:key, value: (:path, size: _)) in targets.entries) {
        final file = File(path);
        written[key] = file.existsSync() ? file.lengthSync() : -1;
      }
    }
  }
}

const _mb = 1 << 20;

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late Directory zips;
  late BackupApp source;
  late BackupApp target;
  late List<(String, Uint8List)> good;
  late Map<String, List<Map<String, Object?>>> rowsBefore;
  late Map<String, List<int>> filesBefore;
  late Map<String, String> treeBefore;
  late String property;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s03_26_r6a_sizes_');
    zips = Directory(p.join(tmp.path, 'zips'))..createSync();
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    target = BackupApp(Directory(p.join(tmp.path, 'target')));
    await source.seed();
    final backup = await source.service().export(
      localDate: DateTime(2026, 3, 14),
    );
    good = [
      for (final e in zipEntries(backup))
        if (e.$1 != manifestEntryName) e,
    ];
    property = good
        .firstWhere((e) => e.$1.startsWith('photos/'))
        .$1
        .split('/')[1];
    await target.seed(name: 'Phone Ranch');
    rowsBefore = await target.rows();
    filesBefore = target.files();
    treeBefore = _tree(tmp, zips.path);
  });

  tearDown(() async {
    await source.close();
    await target.close();
    await tmp.delete(recursive: true);
  });

  String photo() => 'photos/$property/${newUuid()}.jpg';

  /// The manifest for [listed] (path, declared size, the bytes whose
  /// SHA-256 it gives), with the good backup's files first.
  List<int> manifestFor(
    List<(String, int, List<int>)> listed, {
    String Function(String json)? edit,
  }) {
    final json = jsonEncode({
      'format': 1,
      'createdAt': backupTime.toIso8601String(),
      // The app's current schema version, as the good backup's own
      // manifest gives it (QA round 7: was a hard-coded 2, which became
      // "schema 3, manifest 2" when S03-7 raised the schema to 3).
      'schemaVersion': source.db.schemaVersion,
      'files': [
        for (final (path, bytes) in good)
          {'path': path, 'size': bytes.length, 'sha256': _sha(bytes)},
        for (final (path, size, bytes) in listed)
          {'path': path, 'size': size, 'sha256': _sha(bytes)},
      ],
    });
    return utf8.encode(edit == null ? json : edit(json));
  }

  /// A backup: the good entries, then [extra], with a manifest listing
  /// [listed] after the good files.
  File backupWith(
    String name,
    List<_E> extra,
    List<(String, int, List<int>)> listed, {
    _E Function(List<int> manifest)? manifestEntry,
  }) {
    final manifest = manifestFor(listed);
    final entries = [
      manifestEntry?.call(manifest) ?? _E(manifestEntryName, manifest),
      for (final (n, d) in good) _E(n, d),
      ...extra,
    ];
    return File(p.join(zips.path, name))..writeAsBytesSync(_zip(entries));
  }

  /// Restores [zip] on the target, expecting [problem]; then nothing on
  /// the phone has changed, and the staging folder never held more than
  /// [declared] bytes (the manifest's total), measured as it unpacked.
  Future<_MeasuringArchive> expectRefused(
    File zip,
    BackupProblem problem, {
    String? reason,
  }) async {
    final archive = _MeasuringArchive();
    final declared =
        good.fold(0, (sum, e) => sum + e.$2.length) +
        // The hostile entries declare 0 or their own small sizes; the
        // test passes the bound it means through [reason]'s entry.
        0;
    final watch = _StagingWatch(target.root);
    try {
      await expectLater(
        target.service(archive: archive).prepareRestore(zip),
        _refused(problem),
        reason: reason,
      );
    } finally {
      watch.stop();
    }
    expect(
      watch.largest,
      lessThanOrEqualTo(declared + 64 * 1024),
      reason: '$reason: the staging folder grew to ${watch.largest} bytes',
    );
    expect(await target.rows(), rowsBefore, reason: reason);
    expect(target.files(), filesBefore, reason: reason);
    expect(_tree(tmp, zips.path), treeBefore, reason: reason);
    expect(target.leftovers(), isEmpty, reason: reason);
    expect(
      File(p.join(target.root.path, beforeRestoreName)).existsSync(),
      isFalse,
      reason: reason,
    );
    return archive;
  }

  /// Unpacks [entry] alone with the real archive into a fresh folder, as
  /// declared [size]; it must be refused as damaged, and the file never
  /// passes [size], measured while it unpacks.
  Future<int> expectExtractRefused(
    _E entry,
    int size, {
    Pattern? detail,
  }) async {
    final zip = File(p.join(zips.path, 'one.zip'))
      ..writeAsBytesSync(_zip([entry]));
    final out = Directory(p.join(tmp.path, 'restore-staging-probe'))
      ..createSync();
    final watch = _StagingWatch(tmp);
    try {
      await expectLater(
        const ZipBackupArchive().extract(zip, {
          entry.name: (path: p.join(out.path, 'f'), size: size),
        }),
        _refused(BackupProblem.damaged, detail),
      );
    } finally {
      watch.stop();
    }
    final file = File(p.join(out.path, 'f'));
    final written = file.existsSync() ? file.lengthSync() : 0;
    expect(written, lessThanOrEqualTo(size));
    expect(watch.largest, lessThanOrEqualTo(size));
    expect(watch.looks, greaterThan(0));
    out.deleteSync(recursive: true);
    return written;
  }

  final bomb = Uint8List(32 * _mb); // 32 MB of zeros, about 32 KB deflated

  group('QA S03-26 AC5 D03-51 re-check: zip64 entries', () {
    test('QA S03-26 AC5 D03-51: zip64 sizes (central and local) that say 0, '
        'with a zip64 data descriptor, signed or not, that says 32 MB, are '
        'refused before a byte is written', () async {
      for (final signed in [true, false]) {
        final body = ZLibCodec(raw: true, level: 9).encode(bomb);
        final entry = _E(
          photo(),
          bomb,
          body: body,
          centralSize: 0,
          zip64Central: true,
          zip64Local: true,
          descriptor: _Descriptor(
            size: bomb.length,
            compressed: body.length,
            signed: signed,
            zip64: true,
          ),
        );
        expect(
          await expectExtractRefused(entry, 0, detail: 'data descriptor sizes'),
          0,
          reason: '$signed',
        );
        final archive = await expectRefused(
          backupWith('zip64-$signed.zip', [entry], [(entry.name, 0, [])]),
          BackupProblem.damaged,
          reason: 'signed: $signed',
        );
        expect(archive.written[entry.name] ?? -1, lessThanOrEqualTo(0));
      }
    });

    test('QA S03-26 AC5 D03-51: a zip64 central size of 0 with zip64 local '
        'sizes of 32 MB (no descriptor) is refused before a byte is '
        'written', () async {
      final body = ZLibCodec(raw: true, level: 9).encode(bomb);
      final entry = _E(
        photo(),
        bomb,
        body: body,
        centralSize: 0,
        zip64Central: true,
        zip64Local: true,
        localSize: bomb.length,
      );
      expect(await expectExtractRefused(entry, 0, detail: 'local sizes'), 0);
    });

    test('QA S03-26 AC5 D03-51: a local zip64 field too short to hold both '
        'sizes makes package:archive read a 64-bit descriptor where the '
        'check reads a 32-bit one; the library\'s own size disagrees, so it '
        'is refused before a byte is written', () async {
      final body = ZLibCodec(raw: true, level: 9).encode(bomb);
      // id 1, 8 bytes: only the unpacked size, as a writer that knows no
      // better might put it.
      final shortZip64 = [1, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0];
      final entry = _E(
        photo(),
        bomb,
        body: body,
        centralSize: 0,
        localExtra: shortZip64,
        descriptor: _Descriptor(size: 0, compressed: body.length),
      );
      // A second entry after it, whose local header package:archive would
      // read as the descriptor's 64-bit size.
      final zip = File(p.join(zips.path, 'short.zip'))
        ..writeAsBytesSync(_zip([entry, _E('next', utf8.encode('next'))]));
      final out = Directory(p.join(tmp.path, 'restore-staging-short'))
        ..createSync();
      await expectLater(
        const ZipBackupArchive().extract(zip, {
          entry.name: (path: p.join(out.path, 'f'), size: 0),
        }),
        // Refused by the check of package:archive's own reading of the
        // sizes, not by the header checks before it.
        _refused(BackupProblem.damaged, RegExp('^sizes of ')),
      );
      final file = File(p.join(out.path, 'f'));
      expect(file.existsSync() ? file.lengthSync() : 0, 0);
    });

    test('QA S03-26 AC5 D03-51: an honest zip64 entry (sizes only in zip64 '
        'fields) unpacks to its size', () async {
      final data = List.generate(5000, (i) => i % 7);
      final entry = _E(photo(), data, zip64Central: true, zip64Local: true);
      final zip = File(p.join(zips.path, 'honest64.zip'))
        ..writeAsBytesSync(_zip([entry]));
      final out = p.join(tmp.path, 'honest64');
      await const ZipBackupArchive().extract(zip, {
        entry.name: (path: out, size: data.length),
      });
      expect(File(out).readAsBytesSync(), data);
    });
  });

  group('QA S03-26 AC5 D03-51 re-check: data descriptors', () {
    test('QA S03-26 AC5 D03-51: a 32-bit descriptor with or without its '
        'signature that claims 32 MB for an entry the central directory '
        'gives 0 bytes is refused before a byte is written, alone and in a '
        'backup, three times over', () async {
      for (final signed in [true, false]) {
        final body = ZLibCodec(raw: true, level: 9).encode(bomb);
        _E entry() => _E(
          photo(),
          bomb,
          body: body,
          centralSize: 0,
          descriptor: _Descriptor(
            size: bomb.length,
            compressed: body.length,
            signed: signed,
          ),
        );
        expect(
          await expectExtractRefused(
            entry(),
            0,
            detail: 'data descriptor sizes',
          ),
          0,
        );
        final three = [entry(), entry(), entry()];
        final archive = await expectRefused(
          backupWith('desc-$signed.zip', three, [
            for (final e in three) (e.name, 0, <int>[]),
          ]),
          BackupProblem.damaged,
          reason: 'signed: $signed',
        );
        for (final e in three) {
          expect(archive.written[e.name] ?? -1, lessThanOrEqualTo(0));
        }
      }
    });

    test('QA S03-26 AC5 D03-51: honest descriptors, signed and unsigned, '
        '32-bit, with the local sizes at 0, unpack and restore', () async {
      final a = List.generate(3000, (i) => i % 13);
      final b = List.generate(4000, (i) => i % 17);
      List<int> body(List<int> d) => ZLibCodec(raw: true, level: 9).encode(d);
      final ea = _E(
        photo(),
        a,
        descriptor: _Descriptor(size: a.length, compressed: body(a).length),
      );
      final eb = _E(
        photo(),
        b,
        descriptor: _Descriptor(
          size: b.length,
          compressed: body(b).length,
          signed: false,
        ),
      );
      final zip = backupWith(
        'honest-desc.zip',
        [ea, eb],
        [(ea.name, a.length, a), (eb.name, b.length, b)],
      );
      final service = target.service();
      final prepared = await service.prepareRestore(zip);
      expect(
        File(p.joinAll([prepared.staging.path, ...ea.name.split('/')]))
            .readAsBytesSync(),
        a,
      );
      expect(
        File(p.joinAll([prepared.staging.path, ...eb.name.split('/')]))
            .readAsBytesSync(),
        b,
      );
      await service.discard(prepared);
    });

    test('QA S03-26 AC5 D03-51: a descriptor whose compressed size differs '
        'from the central one, or a local compressed size that differs, is '
        'refused', () async {
      final data = List.generate(3000, (i) => i % 11);
      final body = ZLibCodec(raw: true, level: 9).encode(data);
      for (final entry in [
        _E(
          photo(),
          data,
          descriptor: _Descriptor(
            size: data.length,
            compressed: body.length + 1,
          ),
        ),
        _E(photo(), data, localCompressed: body.length + 1),
        _E(photo(), data, localSize: data.length + 1),
      ]) {
        await expectExtractRefused(entry, data.length);
      }
    });
  });

  group('QA S03-26 AC5 D03-51 re-check: stored entries', () {
    test('QA S03-26 AC5 D03-51: an honest stored entry unpacks and '
        'restores', () async {
      final data = List.generate(6000, (i) => i % 251);
      final entry = _E(photo(), data, stored: true);
      final service = target.service();
      final prepared = await service.prepareRestore(
        backupWith('stored.zip', [entry], [(entry.name, data.length, data)]),
      );
      expect(
        File(p.joinAll([prepared.staging.path, ...entry.name.split('/')]))
            .readAsBytesSync(),
        data,
      );
      await service.discard(prepared);
    });

    test('QA S03-26 AC5 D03-51: a stored entry of 8 MB whose headers agree '
        'that it unpacks to 0 bytes (compressed 8 MB), or that has a '
        'descriptor claiming 8 MB, is refused before a byte is '
        'written', () async {
      final data = Uint8List(8 * _mb);
      for (final entry in [
        _E(photo(), data, stored: true, centralSize: 0),
        _E(
          photo(),
          data,
          stored: true,
          centralSize: 0,
          descriptor: _Descriptor(size: data.length, compressed: data.length),
        ),
        _E(
          photo(),
          data,
          stored: true,
          centralSize: 10,
          centralCompressed: data.length,
        ),
      ]) {
        final declared = entry.centralSize!;
        expect(
          await expectExtractRefused(entry, declared),
          lessThanOrEqualTo(declared),
        );
        final archive = await expectRefused(
          backupWith(
            'stored-lie.zip',
            [entry],
            [(entry.name, declared, Uint8List(declared))],
          ),
          BackupProblem.damaged,
          reason: 'declared $declared',
        );
        expect(archive.written[entry.name] ?? -1, lessThanOrEqualTo(declared));
      }
    });
  });

  group('QA S03-26 AC5 D03-51 re-check: an entry declared 0 bytes', () {
    test('QA S03-26 AC5 D03-51: an entry every header gives 0 bytes but '
        'whose deflated data unpacks to 32 MB is refused before a byte is '
        'written', () async {
      final entry = _E(photo(), bomb, centralSize: 0);
      expect(await expectExtractRefused(entry, 0), 0);
      final archive = await expectRefused(
        backupWith('zero.zip', [entry], [(entry.name, 0, <int>[])]),
        BackupProblem.damaged,
      );
      expect(archive.written[entry.name] ?? -1, lessThanOrEqualTo(0));
    });

    test('QA S03-26 AC5 D03-51: an entry of 0 bytes, compressed and '
        'unpacked, with data hidden after its local header, unpacks to an '
        'empty file: the hidden bytes are never written', () async {
      final hidden = Uint8List(1 * _mb);
      final entry = _E(
        photo(),
        const <int>[],
        stored: true,
        body: hidden,
        centralSize: 0,
        centralCompressed: 0,
      );
      final zip = File(p.join(zips.path, 'hidden.zip'))
        ..writeAsBytesSync(_zip([entry]));
      final out = p.join(tmp.path, 'hidden');
      await const ZipBackupArchive().extract(zip, {
        entry.name: (path: out, size: 0),
      });
      expect(File(out).lengthSync(), 0);
    });
  });

  group('QA S03-26 AC5 D03-51 re-check: a manifest whose size lies', () {
    test('QA S03-26 AC5 D03-51: a manifest whose headers give fewer bytes '
        'than it has, more than it has, 0 with a descriptor claiming its '
        'real size, or 1 KB for 32 MB of deflated data, is damaged, and '
        'nothing is unpacked', () async {
      final cases = <String, _E Function(List<int> manifest)>{
        'smaller': (m) => _E(manifestEntryName, m, centralSize: m.length - 10),
        'larger': (m) => _E(manifestEntryName, m, centralSize: m.length + 10),
        'zero with a descriptor': (m) => _E(
          manifestEntryName,
          m,
          centralSize: 0,
          descriptor: _Descriptor(
            size: m.length,
            compressed: ZLibCodec(raw: true, level: 9).encode(m).length,
          ),
        ),
        'a deflate bomb said to be 1 KB': (m) => _E(manifestEntryName, [
          ...m,
          ...List.filled(32 * _mb, 0x20),
        ], centralSize: 1024),
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        final archive = await expectRefused(
          backupWith('manifest.zip', const [], const [], manifestEntry: value),
          BackupProblem.damaged,
          reason: key,
        );
        expect(archive.written, isEmpty, reason: '$key: nothing unpacked');
      }
    });

    test(
      'QA S03-26 AC5 D03-51: reading the manifest never returns more '
      'than its central size, and a bomb said to be 1 KB is refused',
      () async {
        final bigger = Uint8List(32 * _mb);
        final zip = File(p.join(zips.path, 'm.zip'))
          ..writeAsBytesSync(
            _zip([_E(manifestEntryName, bigger, centralSize: 1024)]),
          );
        await expectLater(
          const ZipBackupArchive().read(
            zip,
            manifestEntryName,
            maxBytes: 16 * _mb,
          ),
          _refused(BackupProblem.damaged),
        );
      },
    );
  });
}
