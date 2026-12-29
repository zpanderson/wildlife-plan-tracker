// QA, Sprint 3 round 4: S03-26 AC5. The zip is untrusted input (F7), so
// hostile zips are built here byte by byte, with their central directory,
// local headers, data descriptors, Unix modes and extra fields chosen by the
// test. Each must be refused with its problem, and nothing on the phone may
// change: the rows, the stored files, every other file under the test's
// folder, and no staging folder or before-restore copy is left.
//
// The test for D03-51 (a data descriptor that claims more than the central
// directory) was skipped with the ID until the fix; it runs now.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart' show getCrc32;
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_archive.dart';

import 'backup_support.dart';

// ------------------------------------------------------------ a raw zip

/// Made by Unix (3), zip 3.0: the high 16 bits of the external attributes
/// are the file's mode.
const _unix = 3 << 8 | 30;

/// Made by macOS (19), which Info-ZIP on a Mac writes, also with a Unix
/// mode.
const _macos = 19 << 8 | 30;

/// Made by MS-DOS (0): only the DOS attributes count.
const _dos = 20;

/// A regular file, -rw-r--r--.
const _regular = 0x81a4;

/// One entry of a hand-built zip.
class _Raw {
  _Raw(
    this.name,
    List<int> data, {
    this.deflate = true,
    this.madeBy = _unix,
    this.mode = _regular,
    this.dosAttributes = 0,
    this.centralSize,
    this.descriptorSize,
    this.localName,
    this.extra = const [],
    this.encrypted = false,
  }) : data = Uint8List.fromList(data);

  final String name;
  final Uint8List data;
  final bool deflate;
  final int madeBy;
  final int mode;
  final int dosAttributes;

  /// The unpacked size the central directory and the local header claim;
  /// the real size when null.
  final int? centralSize;

  /// When set, the local header has bit 3 and zero sizes, and a data
  /// descriptor after the data claims this unpacked size.
  final int? descriptorSize;

  /// The local header's name, when it differs from the central one.
  final String? localName;

  /// The central directory's extra field.
  final List<int> extra;

  /// Bit 0 of the flags: the data is (said to be) encrypted.
  final bool encrypted;
}

void _u16(BytesBuilder b, int v) => b.add([v & 0xff, (v >> 8) & 0xff]);

void _u32(BytesBuilder b, int v) =>
    b.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);

/// A zip of [entries], in order, written by hand.
Uint8List _zip(List<_Raw> entries) {
  final out = BytesBuilder();
  final central = BytesBuilder();
  for (final e in entries) {
    final offset = out.length;
    final body = e.deflate
        ? ZLibCodec(raw: true, level: 9).encode(e.data)
        : e.data;
    final crc = getCrc32(e.data);
    final size = e.centralSize ?? e.data.length;
    final descriptor = e.descriptorSize != null;
    final flags = 0x800 | (descriptor ? 0x08 : 0) | (e.encrypted ? 1 : 0);
    final method = e.deflate ? 8 : 0;
    final name = utf8.encode(e.name);
    final localName = utf8.encode(e.localName ?? e.name);

    _u32(out, 0x04034b50);
    _u16(out, 20);
    _u16(out, flags);
    _u16(out, method);
    _u16(out, 0); // 00:00
    _u16(out, 0x21); // 1980-01-01
    _u32(out, descriptor ? 0 : crc);
    _u32(out, descriptor ? 0 : body.length);
    _u32(out, descriptor ? 0 : size);
    _u16(out, localName.length);
    _u16(out, 0);
    out.add(localName);
    out.add(body);
    if (descriptor) {
      _u32(out, 0x08074b50);
      _u32(out, crc);
      _u32(out, body.length);
      _u32(out, e.descriptorSize!);
    }

    _u32(central, 0x02014b50);
    _u16(central, e.madeBy);
    _u16(central, 20);
    _u16(central, flags);
    _u16(central, method);
    _u16(central, 0);
    _u16(central, 0x21);
    _u32(central, crc);
    _u32(central, body.length);
    _u32(central, size);
    _u16(central, name.length);
    _u16(central, e.extra.length);
    _u16(central, 0); // comment
    _u16(central, 0); // disk
    _u16(central, 0); // internal attributes
    _u32(central, (e.mode << 16) | e.dosAttributes);
    _u32(central, offset);
    central.add(name);
    central.add(e.extra);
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

/// Info-ZIP's Unicode Path extra field (0x7075): [path] replaces the name
/// whose bytes are [rawName].
List<int> _unicodePath(String rawName, String path) {
  final b = BytesBuilder();
  final body = [
    1,
    ..._le32(getCrc32(utf8.encode(rawName))),
    ...utf8.encode(path),
  ];
  _u16(b, 0x7075);
  _u16(b, body.length);
  b.add(body);
  return b.toBytes();
}

List<int> _le32(int v) => [
  v & 0xff,
  (v >> 8) & 0xff,
  (v >> 16) & 0xff,
  (v >> 24) & 0xff,
];

String _sha(List<int> bytes) => sha256.convert(bytes).toString();

/// A manifest listing [files] with their real sizes and SHA-256s, changed
/// by [edit].
Uint8List _manifest(
  List<(String, List<int>)> files, {
  // S04-2: the app's schema is 4. S05-1 (2026-12-05): it is 5. S06-1
  // (2026-12-08): it is 6. S07-1 (2026-12-12): it is 7.
  // S17-1 (2026-12-29): it is 10.
  int schemaVersion = 10,
  Map<String, Object?> Function(Map<String, Object?> json)? edit,
}) {
  Map<String, Object?> json = {
    'format': 1,
    'createdAt': backupTime.toIso8601String(),
    'schemaVersion': schemaVersion,
    'files': [
      for (final (path, bytes) in files)
        {'path': path, 'size': bytes.length, 'sha256': _sha(bytes)},
    ],
  };
  if (edit != null) json = edit(json);
  return utf8.encode(jsonEncode(json));
}

/// Every path under [dir], with its type and size, except under [skip].
Map<String, String> _tree(Directory dir, String skip) => {
  for (final e in dir.listSync(recursive: true, followLinks: false))
    if (!p.isWithin(skip, e.path) && e.path != skip)
      p.relative(e.path, from: dir.path):
          '${e.statSync().type} ${e is File ? e.lengthSync() : ''}',
};

Matcher _refused(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

/// The real archive; it records what extract wrote, before the staging
/// folder is deleted.
class _MeasuringArchive implements BackupArchive {
  static const _real = ZipBackupArchive();
  final calls = <String>[];
  var unpackedBytes = 0;
  final types = <String, FileSystemEntityType>{};

  @override
  Future<void> write(
    File zip, {
    required String manifest,
    required List<(String, File)> files,
  }) => _real.write(zip, manifest: manifest, files: files);

  @override
  Future<List<ZipEntryInfo>> list(File zip) {
    calls.add('list');
    return _real.list(zip);
  }

  @override
  Future<Uint8List> read(File zip, String name, {required int maxBytes}) {
    calls.add('read');
    return _real.read(zip, name, maxBytes: maxBytes);
  }

  @override
  Future<void> extract(File zip, Map<String, ExtractTarget> targets) async {
    calls.add('extract');
    try {
      await _real.extract(zip, targets);
    } finally {
      for (final MapEntry(:key, value: (:path, size: _)) in targets.entries) {
        final type = FileSystemEntity.typeSync(path, followLinks: false);
        types[key] = type;
        if (type == FileSystemEntityType.file) {
          unpackedBytes += File(path).lengthSync();
        }
      }
    }
  }
}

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

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s03_26_hostile_');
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

  String docPath() => good.firstWhere((e) => e.$1.startsWith('documents/')).$1;
  String photoPath() => good.firstWhere((e) => e.$1.startsWith('photos/')).$1;

  File save(String name, List<int> bytes) =>
      File(p.join(zips.path, name))..writeAsBytesSync(bytes);

  /// A backup of [files] (name, bytes, and how the entry is written), with
  /// its manifest first, listing [listed] (default: the same files).
  File hostile(
    String name,
    List<_Raw> entries, {
    List<(String, List<int>)>? listed,
    Map<String, Object?> Function(Map<String, Object?> json)? edit,
    // S04-2: the app's schema is 4. S05-1 (2026-12-05): it is 5. S06-1
    // (2026-12-08): it is 6. S07-1 (2026-12-12): it is 7.
    // S17-1 (2026-12-29): it is 10.
    int schemaVersion = 10,
  }) {
    final manifest = _manifest(
      listed ?? [for (final e in entries) (e.name, e.data)],
      edit: edit,
      schemaVersion: schemaVersion,
    );
    return save(name, _zip([_Raw(manifestEntryName, manifest), ...entries]));
  }

  /// The good backup's entries, written by hand, with [extra] added.
  List<_Raw> goodEntries([List<_Raw> extra = const []]) => [
    for (final (n, d) in good) _Raw(n, d),
    ...extra,
  ];

  Future<void> expectRefused(
    File zip,
    BackupProblem problem, {
    int sizeLimit = backupSizeLimit,
    BackupArchive? archive,
    String? reason,
  }) async {
    await expectLater(
      target
          .service(
            sizeLimit: sizeLimit,
            archive: archive ?? const ZipBackupArchive(),
          )
          .prepareRestore(zip),
      _refused(problem),
      reason: reason,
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
  }

  test('QA S03-26 AC5: the hand-built zip of the good backup is accepted, '
      'so each refusal below is for the one thing changed', () async {
    final zip = hostile('good.zip', goodEntries());
    final service = target.service();
    final prepared = await service.prepareRestore(zip);
    await service.discard(prepared);
    expect(target.leftovers(), isEmpty);
    expect(_tree(tmp, zips.path), treeBefore);
  });

  group('QA S03-26 AC5: unsafe names', () {
    test('QA S03-26 AC5: "..", absolute paths, backslashes, drive letters, '
        'empty and "." parts, NUL, sidecars of the database and names the '
        'store would not build are each damaged, and nothing is written '
        'anywhere', () async {
      final doc = docPath();
      final parts = doc.split('/');
      final property = parts[1];
      final row = parts[2].split('.').first;
      final names = [
        '../escape.pdf',
        '../../escape.pdf',
        'documents/$property/../../../escape.pdf',
        'documents/$property/../$property/$row.pdf',
        'photos/$property/display/../../../../escape.jpg',
        '/tmp/qa_s03_26_escape.pdf',
        '//server/share/escape.pdf',
        r'documents\'
            '$property'
            r'\'
            '$row.pdf',
        r'..\..\escape.pdf',
        r'C:\escape.pdf',
        'C:/escape.pdf',
        'C:escape.pdf',
        'documents/$property/C:$row.pdf',
        'documents//$row.pdf',
        'documents/$property/./$row.pdf',
        './$manifestEntryName',
        'documents/$property/$row.pdf\u0000.txt',
        'documents/$property/$row.pdf/',
        'Documents/$property/$row.pdf',
        'documents/$property/$row.PDF',
        'MANIFEST.JSON',
        '$databaseEntryName-journal',
        '$databaseEntryName-wal',
        'device_id',
        restoreMarkerName,
        beforeRestoreName,
        'restore-staging-x/$databaseEntryName',
        'photos/$property/display/$row.png',
        'photos/$property/thumbs/$row.jpg',
        'documents/$property/$row.pdf.exe',
        'documents/not-a-uuid/$row.pdf',
        'documents/$property/%2e%2e.pdf',
      ];
      for (final name in names) {
        await expectRefused(
          hostile('name.zip', goodEntries([_Raw(name, utf8.encode('evil'))])),
          BackupProblem.damaged,
          reason: name,
        );
      }
      expect(File(p.join(tmp.path, 'escape.pdf')).existsSync(), isFalse);
      expect(File('/tmp/qa_s03_26_escape.pdf').existsSync(), isFalse);
    });

    test(
      'QA S03-26 AC5: a name that differs from the local header\'s is '
      'read from the central directory, and the local one is never used',
      () async {
        // The local header says "../../escape.jpg"; the central directory,
        // which both the check and the unpacking read, says the photo's path.
        final photo = photoPath();
        final entries = [
          for (final e in goodEntries())
            if (e.name == photo)
              _Raw(e.name, e.data, localName: '../../../escape.jpg')
            else
              e,
        ];
        final service = target.service();
        final prepared = await service.prepareRestore(
          hostile('local.zip', entries),
        );
        expect(
          File(p.joinAll([prepared.staging.path, ...photo.split('/')]))
              .existsSync(),
          isTrue,
        );
        await service.discard(prepared);
        expect(_tree(tmp, zips.path), treeBefore);
        for (final dir in [tmp, target.dir, target.root]) {
          expect(File(p.join(dir.path, 'escape.jpg')).existsSync(), isFalse);
        }
      },
    );

    test('QA S03-26 AC5: an Info-ZIP Unicode Path field that renames an entry '
        'to "../escape.pdf" is checked as that name, and refused', () async {
      final doc = docPath();
      final entries = [
        for (final e in goodEntries())
          if (e.name == doc)
            _Raw(e.name, e.data, extra: _unicodePath(e.name, '../escape.pdf'))
          else
            e,
      ];
      await expectRefused(
        hostile('unicode.zip', entries, listed: good),
        BackupProblem.damaged,
      );
    });

    test('QA S03-26 AC5: two names that differ only in case are two files; '
        'neither can overwrite the other (observation 52)', () async {
      // Android's app storage is case-sensitive, so both are unpacked, each
      // created exclusively, and each checked against its own SHA-256.
      final doc = docPath();
      final upper = doc.replaceFirst(
        doc.split('/')[1],
        doc.split('/')[1].toUpperCase(),
      );
      expect(upper, isNot(doc));
      final service = target.service();
      final prepared = await service.prepareRestore(
        hostile(
          'case.zip',
          goodEntries([_Raw(upper, utf8.encode('the other one'))]),
        ),
      );
      final staged = prepared.staging.path;
      final original = good.firstWhere((e) => e.$1 == doc).$2;
      expect(
        File(p.joinAll([staged, ...doc.split('/')])).readAsBytesSync(),
        original,
      );
      expect(
        File(p.joinAll([staged, ...upper.split('/')])).readAsStringSync(),
        'the other one',
      );
      await service.discard(prepared);
      expect(_tree(tmp, zips.path), treeBefore);
    });
  });

  group('QA S03-26 AC5: links, folders and other types', () {
    test('QA S03-26 AC5: a symbolic link (to the database, to /etc/passwd, '
        'to "..") is refused before anything is unpacked', () async {
      for (final link in ['../../$databaseEntryName', '/etc/passwd', '..']) {
        final archive = _MeasuringArchive();
        await expectRefused(
          hostile('link.zip', [
            for (final e in goodEntries())
              if (e.name == photoPath())
                _Raw(e.name, utf8.encode(link), mode: 0xa1ff, deflate: false)
              else
                e,
          ]),
          BackupProblem.damaged,
          archive: archive,
          reason: link,
        );
        // S06-20 (D56): the manifest, bounded, is read before the rest of
        // the listing is judged; nothing else is.
        expect(archive.calls, ['list', 'read'], reason: link);
      }
    });

    test('QA S03-26 AC5: a device, a FIFO, a socket, a folder by mode, by '
        'DOS attribute or by a trailing "/" is refused', () async {
      for (final (label, raw) in [
        ('char device', _Raw(photoPath(), [1], mode: 0x21b6)),
        ('block device', _Raw(photoPath(), [1], mode: 0x61b6)),
        ('fifo', _Raw(photoPath(), [1], mode: 0x11b6)),
        ('socket', _Raw(photoPath(), [1], mode: 0xc1b6)),
        ('folder by mode', _Raw(photoPath(), [], mode: 0x41ed)),
        (
          'folder by DOS attribute',
          _Raw(photoPath(), [], madeBy: _dos, mode: 0, dosAttributes: 0x10),
        ),
        ('folder by "/"', _Raw('documents/', [])),
      ]) {
        await expectRefused(
          hostile('type.zip', [
            for (final e in goodEntries())
              if (e.name != photoPath()) e,
            raw,
          ]),
          BackupProblem.damaged,
          reason: label,
        );
      }
    });

    test('QA S03-26 AC5: a link from a zip made on macOS (host 19) is read as '
        'a plain file: its target text is written as a regular file, never '
        'as a link (observation 53)', () async {
      final photo = photoPath();
      const linkTarget = '../../wildlife_plan_tracker.sqlite';
      final entries = [
        for (final e in goodEntries())
          if (e.name == photo)
            _Raw(
              e.name,
              utf8.encode(linkTarget),
              madeBy: _macos,
              mode: 0xa1ff,
              deflate: false,
            )
          else
            e,
      ];
      final archive = _MeasuringArchive();
      final service = target.service(archive: archive);
      final prepared = await service.prepareRestore(
        hostile('mac-link.zip', entries),
      );
      expect(archive.types[photo], FileSystemEntityType.file);
      final staged = File(
        p.joinAll([prepared.staging.path, ...photo.split('/')]),
      );
      expect(
        FileSystemEntity.typeSync(staged.path, followLinks: false),
        FileSystemEntityType.file,
      );
      expect(staged.readAsStringSync(), linkTarget);
      await service.discard(prepared);
      expect(_tree(tmp, zips.path), treeBefore);
    });
  });

  group('QA S03-26 AC5: duplicates', () {
    test('QA S03-26 AC5: a second manifest, a second database, or a second '
        'copy of a file is refused before anything is unpacked', () async {
      final db = good.firstWhere((e) => e.$1 == databaseEntryName).$2;
      for (final (label, extra) in [
        (
          'manifest',
          _Raw(manifestEntryName, _manifest([(databaseEntryName, db)])),
        ),
        ('database', _Raw(databaseEntryName, db)),
        ('file', _Raw(docPath(), utf8.encode('the second copy'))),
      ]) {
        final archive = _MeasuringArchive();
        await expectRefused(
          hostile('twice.zip', goodEntries([extra]), listed: good),
          BackupProblem.damaged,
          archive: archive,
          reason: label,
        );
        // S06-20 (D56): a second manifest is refused before either is
        // read; otherwise the manifest, bounded, is read first.
        expect(archive.calls, [
          'list',
          if (label != 'manifest') 'read',
        ], reason: label);
      }
    });

    test('QA S03-26 AC5: a Unicode Path field that renames an entry to '
        'another entry\'s name is a duplicate', () async {
      final doc = docPath();
      final photo = photoPath();
      final entries = [
        for (final e in goodEntries())
          if (e.name == photo)
            _Raw(e.name, e.data, extra: _unicodePath(e.name, doc))
          else
            e,
      ];
      await expectRefused(
        hostile('rename.zip', entries, listed: good),
        BackupProblem.damaged,
      );
    });
  });

  group('QA S03-26 AC5: sizes that lie, zip bombs and the limit', () {
    test('QA S03-26 AC5: an entry that unpacks past the size its central '
        'directory claims is cut off at that size and refused', () async {
      // The manifest and the central directory say 10 bytes; the data
      // inflates to 4 MB.
      final photo = photoPath();
      final big = List.filled(4 << 20, 0x41);
      final archive = _MeasuringArchive();
      await expectRefused(
        hostile(
          'lie.zip',
          [
            for (final e in goodEntries())
              if (e.name == photo) _Raw(e.name, big, centralSize: 10) else e,
          ],
          listed: [
            for (final e in good)
              e.$1 == photo ? (photo, List.filled(10, 0x41)) : e,
          ],
        ),
        BackupProblem.damaged,
        archive: archive,
      );
      expect(archive.calls, ['list', 'read', 'extract']);
      final declared = good
          .where((e) => e.$1 != photo)
          .fold(10, (n, e) => n + e.$2.length);
      expect(archive.unpackedBytes, lessThanOrEqualTo(declared));
    });

    test(
      'QA S03-26 AC5: a zip bomb that says so (8 MB of one byte in a few '
      'KB) over the limit is too large, before anything is unpacked',
      () async {
        final bomb = List.filled(8 << 20, 0);
        final archive = _MeasuringArchive();
        final property = docPath().split('/')[1];
        final zip = hostile(
          'bomb.zip',
          goodEntries([_Raw('photos/$property/${newUuid()}.jpg', bomb)]),
        );
        expect(zip.lengthSync(), lessThan(64 << 10));
        await expectRefused(
          zip,
          BackupProblem.tooLarge,
          sizeLimit: 1 << 20,
          archive: archive,
        );
        // S06-20 (D56): only the manifest, bounded, is read first.
        expect(archive.calls, ['list', 'read']);
      },
    );

    test('QA S03-26 AC5: entries each under the limit but over it in total '
        'are too large, before anything is unpacked', () async {
      final property = docPath().split('/')[1];
      final archive = _MeasuringArchive();
      await expectRefused(
        hostile('total.zip', [
          ...goodEntries(),
          for (var i = 0; i < 3; i++)
            _Raw(
              'photos/$property/${newUuid()}.jpg',
              List.filled(400 << 10, i),
            ),
        ]),
        BackupProblem.tooLarge,
        sizeLimit: 1 << 20,
        archive: archive,
      );
      // S06-20 (D56): only the manifest, bounded, is read first.
      expect(archive.calls, ['list', 'read']);
    });

    test('QA S03-26 AC5: a manifest over 16 MB, honest or lying about its '
        'size, is damaged', () async {
      final padding = ' ' * (17 << 20);
      final manifest = utf8.encode(
        utf8.decode(_manifest(good)).replaceFirst('{', '{$padding'),
      );
      await expectRefused(
        save(
          'big-manifest.zip',
          _zip([_Raw(manifestEntryName, manifest), ...goodEntries()]),
        ),
        BackupProblem.damaged,
      );
      await expectRefused(
        save(
          'lying-manifest.zip',
          _zip([
            _Raw(manifestEntryName, manifest, centralSize: 100),
            ...goodEntries(),
          ]),
        ),
        BackupProblem.damaged,
      );
    });

    test('QA S03-26 AC5 D03-51: an entry whose central directory says 0 '
        'bytes is never unpacked past 0 bytes, whatever its data descriptor '
        'claims', () async {
      // Three entries the central directory and the manifest list as 0
      // bytes, each with a data descriptor that claims (and holds) 8 MB of
      // zeros: about 24 KB of zip.
      final property = docPath().split('/')[1];
      final names = [
        for (var i = 0; i < 3; i++) 'photos/$property/${newUuid()}.jpg',
      ];
      final zip = hostile(
        'descriptor.zip',
        [
          ...goodEntries(),
          for (final name in names)
            _Raw(
              name,
              List.filled(8 << 20, 0),
              centralSize: 0,
              descriptorSize: 8 << 20,
            ),
        ],
        listed: [...good, for (final name in names) (name, <int>[])],
      );
      expect(zip.lengthSync(), lessThan(256 << 10));
      final archive = _MeasuringArchive();
      // Refused in the end, with nothing changed.
      await expectRefused(
        zip,
        BackupProblem.damaged,
        sizeLimit: 1 << 20,
        archive: archive,
      );
      // But it was unpacked first: 24 MB against a 1 MB limit, and against
      // a free-space check made for the declared total.
      final declared = good.fold(0, (n, e) => n + e.$2.length);
      expect(archive.unpackedBytes, lessThanOrEqualTo(declared));
    });

    test('QA S03-26 AC5: D03-51\'s zip is refused, with nothing changed on '
        'the phone afterwards', () async {
      final property = docPath().split('/')[1];
      final names = [
        for (var i = 0; i < 3; i++) 'photos/$property/${newUuid()}.jpg',
      ];
      final zip = hostile(
        'descriptor.zip',
        [
          ...goodEntries(),
          for (final name in names)
            _Raw(
              name,
              List.filled(8 << 20, 0),
              centralSize: 0,
              descriptorSize: 8 << 20,
            ),
        ],
        listed: [...good, for (final name in names) (name, <int>[])],
      );
      final archive = _MeasuringArchive();
      await expectRefused(
        zip,
        BackupProblem.damaged,
        sizeLimit: 1 << 20,
        archive: archive,
      );
      // Before the fix, 24 MB was written to the staging folder (D03-51).
      // Now nothing of the three entries is: each is refused before it is
      // unpacked, since its data descriptor disagrees with its central
      // directory.
      for (final name in names) {
        expect(archive.types[name], FileSystemEntityType.notFound);
      }
      expect(
        archive.unpackedBytes,
        lessThanOrEqualTo(good.fold<int>(0, (n, e) => n + e.$2.length)),
      );
    });
  });

  group('QA S03-26 AC5: the manifest against the zip', () {
    test('QA S03-26 AC5: a file the manifest leaves out, a file the zip '
        'lacks, the manifest listing itself, a size or SHA-256 that differs, '
        'or a path listed twice is damaged', () async {
      final doc = docPath();
      final db = good.firstWhere((e) => e.$1 == databaseEntryName).$2;
      final docBytes = good.firstWhere((e) => e.$1 == doc).$2;
      final cases = <(String, File)>[
        (
          'extra file',
          hostile(
            'extra.zip',
            goodEntries([
              _Raw(
                'photos/${doc.split('/')[1]}/${newUuid()}.jpg',
                utf8.encode('x'),
              ),
            ]),
            listed: good,
          ),
        ),
        (
          'missing file',
          hostile('missing.zip', [
            for (final e in goodEntries())
              if (e.name != doc) e,
          ], listed: good),
        ),
        (
          'lists the manifest',
          hostile(
            'self.zip',
            goodEntries(),
            edit: (m) => {
              ...m,
              'files': [
                ...(m['files']! as List),
                {
                  'path': manifestEntryName,
                  'size': 1,
                  'sha256': _sha([1]),
                },
              ],
            },
          ),
        ),
        (
          'SHA-256 of the database',
          hostile(
            'db-sha.zip',
            goodEntries(),
            edit: (m) => {
              ...m,
              'files': [
                for (final f
                    in (m['files']! as List).cast<Map<String, Object?>>())
                  f['path'] == databaseEntryName
                      ? {...f, 'sha256': _sha(utf8.encode('other'))}
                      : f,
              ],
            },
          ),
        ),
        (
          'SHA-256 in upper case',
          hostile(
            'upper-sha.zip',
            goodEntries(),
            edit: (m) => {
              ...m,
              'files': [
                for (final f
                    in (m['files']! as List).cast<Map<String, Object?>>())
                  {...f, 'sha256': (f['sha256'] as String).toUpperCase()},
              ],
            },
          ),
        ),
        (
          'size in the manifest',
          hostile(
            'size.zip',
            goodEntries(),
            edit: (m) => {
              ...m,
              'files': [
                for (final f
                    in (m['files']! as List).cast<Map<String, Object?>>())
                  f['path'] == doc ? {...f, 'size': docBytes.length + 1} : f,
              ],
            },
          ),
        ),
        (
          'path listed twice',
          hostile(
            'listed-twice.zip',
            goodEntries(),
            edit: (m) => {
              ...m,
              'files': [
                ...(m['files']! as List),
                {
                  'path': databaseEntryName,
                  'size': db.length,
                  'sha256': _sha(db),
                },
              ],
            },
          ),
        ),
      ];
      for (final (label, zip) in cases) {
        await expectRefused(zip, BackupProblem.damaged, reason: label);
      }
    });

    test('QA S03-26 AC5: a manifest that is not UTF-8, not JSON, not an '
        'object, or has a createdAt that is not UTC is damaged', () async {
      for (final (label, manifest) in <(String, List<int>)>[
        ('not UTF-8', [0xff, 0xfe, 0x7b, 0x7d]),
        ('not JSON', utf8.encode('{format: 1}')),
        ('a list', utf8.encode('[1]')),
        ('a string', utf8.encode('"backup"')),
        (
          'local createdAt',
          _manifest(
            good,
            edit: (m) => {...m, 'createdAt': '2026-03-14T20:42:00'},
          ),
        ),
        (
          'no createdAt',
          _manifest(good, edit: (m) => {...m}..remove('createdAt')),
        ),
        ('no files', _manifest(good, edit: (m) => {...m}..remove('files'))),
      ]) {
        await expectRefused(
          save(
            'm.zip',
            _zip([_Raw(manifestEntryName, manifest), ...goodEntries()]),
          ),
          BackupProblem.damaged,
          reason: label,
        );
      }
    });

    test('QA S03-26 AC5: an unknown format is refused: above 1 as a newer '
        'version, anything else as damaged', () async {
      for (final (format, problem) in <(Object?, BackupProblem)>[
        (2, BackupProblem.newerVersion),
        (1 << 40, BackupProblem.newerVersion),
        (0, BackupProblem.damaged),
        (-1, BackupProblem.damaged),
        (1.5, BackupProblem.damaged),
        ('1', BackupProblem.damaged),
        (null, BackupProblem.damaged),
      ]) {
        await expectRefused(
          hostile(
            'format.zip',
            goodEntries(),
            edit: (m) => {...m, 'format': format},
          ),
          problem,
          reason: '$format',
        );
      }
      await expectRefused(
        hostile(
          'no-format.zip',
          goodEntries(),
          edit: (m) => {...m}..remove('format'),
        ),
        BackupProblem.damaged,
      );
    });

    test('QA S03-26 AC5: a schema newer than the app\'s, in the manifest or '
        'in the file, is a newer version; a manifest and file that disagree, '
        'or a schema version below 1, is damaged', () async {
      Uint8List withUserVersion(int version) {
        final bytes = Uint8List.fromList(
          good.firstWhere((e) => e.$1 == databaseEntryName).$2,
        );
        bytes.setRange(60, 64, _le32(version).reversed);
        return bytes;
      }

      List<_Raw> withDatabase(Uint8List db) => [
        for (final e in goodEntries())
          if (e.name == databaseEntryName) _Raw(e.name, db) else e,
      ];

      await expectRefused(
        // S04-2: app is 4. S05-1 (2026-12-05): app is 5, so 6 is newer.
        // S06-1 (2026-12-08): app is 6, so 7 is newer. S07-1 (2026-12-12): app is 7,
        // so 8 is newer. S17-1 (2026-12-29): app is 10, so 11 is.
        hostile('m3.zip', goodEntries(), schemaVersion: 11),
        BackupProblem.newerVersion,
      );
      await expectRefused(
        hostile('f3.zip', withDatabase(withUserVersion(11))),
        BackupProblem.newerVersion,
      );
      await expectRefused(
        hostile(
          'both3.zip',
          withDatabase(withUserVersion(11)),
          schemaVersion: 11,
        ),
        BackupProblem.newerVersion,
      );
      await expectRefused(
        hostile('f1m2.zip', withDatabase(withUserVersion(1))),
        BackupProblem.damaged,
      );
      await expectRefused(
        hostile('m0.zip', goodEntries(), schemaVersion: 0),
        BackupProblem.damaged,
      );
    });
  });

  group('QA S03-26 AC5: the database', () {
    test(
      'QA S03-26 AC5: a database cut in half, an empty file, or a '
      'database whose pages are scrambled fails its check and is damaged',
      () async {
        final db = good.firstWhere((e) => e.$1 == databaseEntryName).$2;
        final scrambled = Uint8List.fromList(db);
        for (var i = 4096; i < scrambled.length; i += 13) {
          scrambled[i] ^= 0xa5;
        }
        for (final (label, bytes) in [
          ('half', Uint8List.sublistView(db, 0, db.length ~/ 2)),
          ('empty', Uint8List(0)),
          ('scrambled', scrambled),
        ]) {
          await expectRefused(
            hostile('db.zip', [
              for (final e in goodEntries())
                if (e.name == databaseEntryName) _Raw(e.name, bytes) else e,
            ]),
            BackupProblem.damaged,
            reason: label,
          );
        }
      },
    );

    test(
      'QA S03-26 AC5: checking the database writes nothing to the open '
      'one: it is detached afterwards and the phone\'s file is unchanged',
      () async {
        final before = target.databaseFile.readAsBytesSync();
        final service = target.service();
        final prepared = await service.prepareRestore(
          hostile('ok.zip', goodEntries()),
        );
        final attached = await target.db
            .customSelect('PRAGMA database_list')
            .get();
        expect(attached.map((r) => r.data['name']), ['main']);
        await service.discard(prepared);
        expect(target.databaseFile.readAsBytesSync(), before);
      },
    );
  });

  group('QA S03-26 AC5: not a zip, or not a backup', () {
    test('QA S03-26 AC5: an empty file, an empty zip, a PDF, a gzip, a '
        'backup cut short, a zip of folders only, a zip whose directory '
        'points nowhere, or a zip of photos is not a backup', () async {
      final whole = _zip([
        _Raw(manifestEntryName, _manifest(good)),
        ...goodEntries(),
      ]);
      final pointsNowhere = Uint8List.fromList(whole);
      // The end record's directory offset, made to point past the end.
      pointsNowhere.setRange(
        pointsNowhere.length - 6,
        pointsNowhere.length - 2,
        _le32(whole.length + 1000),
      );
      for (final (label, bytes) in <(String, List<int>)>[
        ('empty file', []),
        ('empty zip', _zip([])),
        ('pdf', utf8.encode('%PDF-1.4\n%âãÏÓ\n1 0 obj\n<<>>\nendobj\n')),
        ('gzip of a backup', GZipCodec().encode(whole)),
        ('first half', Uint8List.sublistView(whole, 0, whole.length ~/ 2)),
        (
          'last 30 bytes cut',
          Uint8List.sublistView(whole, 0, whole.length - 30),
        ),
        ('folders only', _zip([_Raw('documents/', []), _Raw('photos/', [])])),
        ('directory points nowhere', pointsNowhere),
        (
          'photos',
          _zip([
            _Raw('DCIM/IMG_0001.jpg', [0xff, 0xd8, 0xff]),
          ]),
        ),
      ]) {
        await expectRefused(
          save('not.zip', bytes),
          BackupProblem.notBackup,
          reason: label,
        );
      }
    });

    test('QA S03-26 AC5: an entry marked as encrypted is damaged', () async {
      final doc = docPath();
      await expectRefused(
        hostile('encrypted.zip', [
          for (final e in goodEntries())
            if (e.name == doc)
              _Raw(e.name, e.data, encrypted: true, deflate: false)
            else
              e,
        ]),
        BackupProblem.damaged,
      );
    });
  });

  test('QA S03-26 AC5: free space exactly what the restore needs is enough; '
      'one byte less is refused', () async {
    final zip = hostile('ok.zip', goodEntries());
    final unpacked = good.fold(0, (n, e) => n + e.$2.length);
    final needed = unpacked + await target.db.sizeInBytes();
    target.disk.free = needed - 1;
    await expectRefused(zip, BackupProblem.noSpace);
    target.disk.free = needed;
    final service = target.service();
    await service.discard(await service.prepareRestore(zip));
  });

  test('QA S03-26 AC5: the backup checks pass for the real export opened '
      'with a native database too (the staged copy is a database)', () async {
    final service = target.service();
    final prepared = await service.prepareRestore(
      hostile('ok.zip', goodEntries()),
    );
    final staged = AppDatabase(
      NativeDatabase(File(p.join(prepared.staging.path, databaseEntryName))),
    );
    expect(await rowsOf(staged), await source.rows());
    await staged.close();
    await service.discard(prepared);
  });

  // QA Sprint 6 round 5 (2026-12-10): S06-20 (D56, design 6.3). A zip that
  // claims a newer version is asked "newer version?" first, but only its
  // manifest is read, within its limit, and nothing is ever unpacked.
  group('QA S06-20 (round 5): hostile zips that claim a newer version', () {
    test('QA S06-20 AC1, AC2 (round 5): a newer schema or format beside a '
        'database that is a link, an unsafe or absolute name, a second copy '
        'of a file, or contents over the size limit in total, is a newer '
        'version (at this build\'s version each is damaged or too large, as '
        'before): only the manifest is read and nothing is '
        'unpacked', () async {
      final property = docPath().split('/')[1];
      for (final (label, change, asBefore)
          in <(String, List<_Raw> Function(), BackupProblem)>[
            (
              'the database a link',
              () => [
                for (final e in goodEntries())
                  if (e.name == databaseEntryName)
                    _Raw(e.name, utf8.encode('/etc/passwd'), mode: 0xa1ff)
                  else
                    e,
              ],
              BackupProblem.damaged,
            ),
            (
              'an unsafe name',
              () => goodEntries([
                _Raw('../../escaped.txt', [1, 2, 3]),
              ]),
              BackupProblem.damaged,
            ),
            (
              'an absolute name',
              () => goodEntries([
                _Raw('/tmp/qa-s06-20-escaped.txt', [1]),
              ]),
              BackupProblem.damaged,
            ),
            (
              'a second copy of a file',
              () => goodEntries([_Raw(docPath(), utf8.encode('again'))]),
              BackupProblem.damaged,
            ),
            (
              'contents over the limit in total',
              () => goodEntries([
                _Raw('photos/$property/${newUuid()}.jpg', List.filled(4096, 0)),
              ]),
              BackupProblem.tooLarge,
            ),
          ]) {
        for (final (claim, edit, problem)
            in <
              (
                String,
                Map<String, Object?> Function(Map<String, Object?>),
                BackupProblem,
              )
            >[
              // S17-1 (2026-12-29): this build's schema is 10, so 11 is
              // newer.
              (
                'schema 10',
                (m) => {...m, 'schemaVersion': 11},
                BackupProblem.newerVersion,
              ),
              (
                'format 2',
                (m) => {...m, 'format': 2},
                BackupProblem.newerVersion,
              ),
              ("this build's version", (m) => m, asBefore),
            ]) {
          final archive = _MeasuringArchive();
          await expectRefused(
            hostile('newer.zip', change(), listed: good, edit: edit),
            problem,
            // Contents over the limit: the good backup and 1 KB, under the
            // new photo's 4 KB.
            sizeLimit: label == 'contents over the limit in total'
                ? good.fold(0, (n, e) => n + e.$2.length) + 1024
                : backupSizeLimit,
            archive: archive,
            reason: '$label, $claim',
          );
          expect(archive.calls, ['list', 'read'], reason: '$label, $claim');
          expect(
            File('/tmp/qa-s06-20-escaped.txt').existsSync(),
            isFalse,
            reason: '$label, $claim',
          );
        }
      }
    });

    test('QA S06-20 AC3 (round 5): a manifest over 16 MB that claims a newer '
        'schema, honest or lying about its size, is damaged: the read '
        'refuses it before it is parsed, and nothing is unpacked', () async {
      final padding = ' ' * (17 << 20);
      final manifest = utf8.encode(
        utf8
            .decode(_manifest(good, schemaVersion: 11))
            .replaceFirst('{', '{$padding'),
      );
      for (final (label, raw) in [
        ('honest', _Raw(manifestEntryName, manifest)),
        ('lying', _Raw(manifestEntryName, manifest, centralSize: 100)),
      ]) {
        final archive = _MeasuringArchive();
        await expectRefused(
          save('big-newer.zip', _zip([raw, ...goodEntries()])),
          BackupProblem.damaged,
          archive: archive,
          reason: label,
        );
        expect(archive.calls, ['list', 'read'], reason: label);
      }
    });

    test('QA S06-20 AC3 (round 5): an encrypted manifest that claims a newer '
        'schema is damaged, and nothing is unpacked', () async {
      final archive = _MeasuringArchive();
      await expectRefused(
        save(
          'encrypted-manifest.zip',
          _zip([
            _Raw(
              manifestEntryName,
              _manifest(good, schemaVersion: 11),
              encrypted: true,
              deflate: false,
            ),
            ...goodEntries(),
          ]),
        ),
        BackupProblem.damaged,
        archive: archive,
      );
      expect(archive.calls, isNot(contains('extract')));
    });
  });
}
