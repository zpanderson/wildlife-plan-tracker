import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/backup.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';

const _property = '11111111-2222-4333-8444-555555555555';
const _row = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
final _hash = 'ab' * 32;

ZipEntryInfo _file(String name, [int size = 10]) =>
    (name: name, size: size, type: ZipEntryType.file);

final _minimal = [_file(manifestEntryName), _file(databaseEntryName, 4096)];

Matcher _refused(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

BackupManifest _manifest({int schemaVersion = 2, List<BackupFile>? files}) =>
    BackupManifest(
      createdAt: DateTime.utc(2026, 3, 14, 20, 42),
      schemaVersion: schemaVersion,
      files:
          files ??
          [BackupFile(path: databaseEntryName, size: 4096, sha256: _hash)],
    );

void main() {
  group('S03-26 AC4: the manifest', () {
    test('S03-26 AC4: it has format 1, createdAt in UTC, schemaVersion and '
        "each file's path, size and SHA-256, and reads back the same", () {
      final manifest = _manifest(
        files: [
          BackupFile(path: databaseEntryName, size: 4096, sha256: _hash),
          BackupFile(
            path: 'documents/$_property/$_row.pdf',
            size: 12,
            sha256: 'cd' * 32,
          ),
        ],
      );
      final text = manifest.encode();
      expect(text, contains('"format": 1'));
      expect(text, contains('"createdAt": "2026-03-14T20:42:00.000Z"'));
      expect(text, contains('"schemaVersion": 2'));
      expect(text, contains('"path": "documents/$_property/$_row.pdf"'));
      final read = BackupManifest.parse(text);
      expect(read.format, 1);
      expect(read.createdAt, DateTime.utc(2026, 3, 14, 20, 42));
      expect(read.createdAt.isUtc, isTrue);
      expect(read.schemaVersion, 2);
      expect(read.files, manifest.files);
    });

    test('S03-26 AC4: keys it does not know are ignored (D13)', () {
      final read = BackupManifest.parse(
        '{"format": 1, "createdAt": "2026-03-14T20:42:00.000Z", '
        '"schemaVersion": 2, "appVersion": "0.3.0", "files": '
        '[{"path": "$databaseEntryName", "size": 1, "sha256": "$_hash", '
        '"note": "x"}]}',
      );
      expect(read.files.single.path, databaseEntryName);
    });

    test('S03-26 AC5: a manifest with a higher format is from a newer app; '
        'an unknown or missing one is damaged', () {
      String withFormat(String format) =>
          '{"format": $format, "createdAt": "2026-03-14T20:42:00.000Z", '
          '"schemaVersion": 2, "files": []}';
      expect(
        () => BackupManifest.parse(withFormat('2')),
        _refused(BackupProblem.newerVersion),
      );
      for (final format in ['0', '-1', '"1"', 'null', '1.5']) {
        expect(
          () => BackupManifest.parse(withFormat(format)),
          _refused(BackupProblem.damaged),
          reason: format,
        );
      }
    });

    test('S03-26 AC5: a manifest that is not well formed is damaged', () {
      for (final text in [
        'not json',
        '[]',
        '{"format": 1}',
        '{"format": 1, "createdAt": "2026-03-14T20:42:00", '
            '"schemaVersion": 2, "files": []}',
        '{"format": 1, "createdAt": "2026-03-14T20:42:00.000Z", '
            '"schemaVersion": 0, "files": []}',
        '{"format": 1, "createdAt": "2026-03-14T20:42:00.000Z", '
            '"schemaVersion": 2, "files": [{"path": "a"}]}',
        '{"format": 1, "createdAt": "2026-03-14T20:42:00.000Z", '
            '"schemaVersion": 2, "files": [{"path": "a", "size": -1, '
            '"sha256": "$_hash"}]}',
        '{"format": 1, "createdAt": "2026-03-14T20:42:00.000Z", '
            '"schemaVersion": 2, "files": [{"path": "a", "size": 1, '
            '"sha256": "XYZ"}]}',
      ]) {
        expect(
          () => BackupManifest.parse(text),
          _refused(BackupProblem.damaged),
          reason: text,
        );
      }
    });
  });

  group('S03-26 AC5: entry names', () {
    test('S03-26 AC5: the manifest, the database and paths the file store '
        'builds are allowed', () {
      for (final name in [
        manifestEntryName,
        databaseEntryName,
        'documents/$_property/$_row.pdf',
        'documents/$_property/$_row.jpg',
        'photos/$_property/$_row.heic',
        'photos/$_property/display/$_row.jpg',
      ]) {
        expect(isBackupEntryName(name), isTrue, reason: name);
      }
    });

    test('S03-26 AC5: absolute names, "..", backslashes and anything the '
        'file store would not build are refused', () {
      for (final name in [
        '',
        '/$databaseEntryName',
        '../$databaseEntryName',
        'documents/../$databaseEntryName',
        'documents/$_property/../$_row.pdf',
        r'documents\'
            '$_property\\$_row.pdf',
        'documents/$_property\\..\\$_row.pdf',
        './$databaseEntryName',
        'documents//$_row.pdf',
        'documents/$_property/$_row.exe',
        'documents/$_property/$_row.PDF',
        'documents/not-a-uuid/$_row.pdf',
        'documents/$_property/$_row.pdf/',
        'documents/$_property/',
        'photos/$_property/display/$_row.png',
        'device_id',
        'wildlife_plan_tracker.sqlite-journal',
        'C:/$databaseEntryName',
        'other/$_property/$_row.pdf',
      ]) {
        expect(isBackupEntryName(name), isFalse, reason: name);
      }
    });

    test('S03-26 AC5: FileKey.tryParse gives back only the paths a key '
        'builds', () {
      final key = FileKey(
        kind: FileKind.photoDisplay,
        propertyId: _property,
        rowId: _row,
        extension: 'jpg',
      );
      expect(
        FileKey.tryParse(key.relativePath)?.relativePath,
        key.relativePath,
      );
      expect(FileKey.tryParse('photos/$_property/display/x/$_row.jpg'), isNull);
      expect(FileKey.tryParse('documents/$_property/.pdf'), isNull);
    });
  });

  group('S03-26 AC5: the listing is checked before anything is read', () {
    test('S03-26 AC5: no manifest or no database is not a backup', () {
      expect(
        () => checkBackupListing([_file(databaseEntryName)]),
        _refused(BackupProblem.notBackup),
      );
      expect(
        () => checkBackupListing([_file(manifestEntryName)]),
        _refused(BackupProblem.notBackup),
      );
      expect(
        () => checkBackupListing([_file('photo.jpg')]),
        _refused(BackupProblem.notBackup),
      );
      expect(
        () => checkBackupListing(const []),
        _refused(BackupProblem.notBackup),
      );
    });

    test('S03-26 AC5: an unsafe name, a link, a folder, a device and a '
        'duplicate are refused', () {
      for (final extra in <ZipEntryInfo>[
        _file('../evil'),
        _file('/etc/passwd'),
        _file(r'documents\x'),
        (
          name: 'documents/$_property/$_row.pdf',
          size: 0,
          type: ZipEntryType.link,
        ),
        (
          name: 'documents/$_property/$_row.pdf',
          size: 0,
          type: ZipEntryType.other,
        ),
        (
          name: 'documents/$_property/$_row.pdf',
          size: 0,
          type: ZipEntryType.directory,
        ),
        _file(databaseEntryName),
        _file(manifestEntryName),
      ]) {
        expect(
          () => checkBackupListing([..._minimal, extra]),
          _refused(BackupProblem.damaged),
          reason: '$extra',
        );
      }
      expect(() => checkBackupListing(_minimal), returnsNormally);
    });

    test('S03-26 AC5: an entry, or all of them, over the size limit is too '
        'large', () {
      expect(
        () => checkBackupListing([
          _file(manifestEntryName),
          _file(databaseEntryName, backupSizeLimit + 1),
        ]),
        _refused(BackupProblem.tooLarge),
      );
      expect(
        () => checkBackupListing([
          _file(manifestEntryName, 10),
          _file(databaseEntryName, 60),
          _file('documents/$_property/$_row.pdf', 31),
        ], sizeLimit: 100),
        _refused(BackupProblem.tooLarge),
      );
      expect(
        () => checkBackupListing([
          _file(manifestEntryName, 10),
          _file(databaseEntryName, 60),
          _file('documents/$_property/$_row.pdf', 30),
        ], sizeLimit: 100),
        returnsNormally,
      );
      expect(backupSizeLimit, 4 * 1024 * 1024 * 1024);
    });
  });

  group('S03-26 AC5: the manifest matches the zip', () {
    test('S03-26 AC5: a newer schema version is from a newer app', () {
      expect(
        () => checkBackupManifest(
          _manifest(schemaVersion: 3),
          _minimal,
          schemaVersion: 2,
        ),
        _refused(BackupProblem.newerVersion),
      );
      expect(
        () => checkBackupManifest(
          _manifest(schemaVersion: 1),
          _minimal,
          schemaVersion: 2,
        ),
        returnsNormally,
      );
    });

    test('S03-26 AC5: a size that differs, a file the zip lacks, an entry '
        'the manifest lacks and a file listed twice are damaged', () {
      final db = BackupFile(path: databaseEntryName, size: 4096, sha256: _hash);
      final doc = BackupFile(
        path: 'documents/$_property/$_row.pdf',
        size: 10,
        sha256: _hash,
      );
      for (final (files, entries) in [
        (
          [BackupFile(path: databaseEntryName, size: 4095, sha256: _hash)],
          _minimal,
        ),
        ([db, doc], _minimal),
        ([db], [..._minimal, _file(doc.path)]),
        ([db, db], _minimal),
        (<BackupFile>[], _minimal),
      ]) {
        expect(
          () => checkBackupManifest(
            _manifest(files: files),
            entries,
            schemaVersion: 2,
          ),
          _refused(BackupProblem.damaged),
          reason: '$files',
        );
      }
      expect(
        () => checkBackupManifest(_manifest(files: [db, doc]), [
          ..._minimal,
          _file(doc.path),
        ], schemaVersion: 2),
        returnsNormally,
      );
    });
  });

  test('S06-1 AC5: a schema 6 manifest checked by an app whose newest '
      'schema is 5 is refused as made by a newer version, before any path '
      'is read: a reports/ file it lists, with sizes that would otherwise '
      'be damaged, changes nothing', () {
    final report = BackupFile(
      path: 'reports/$_property/$_row.pdf',
      size: 99,
      sha256: _hash,
    );
    final manifest = _manifest(
      schemaVersion: 6,
      files: [
        BackupFile(path: databaseEntryName, size: 4096, sha256: _hash),
        report,
      ],
    );
    expect(
      () => checkBackupManifest(manifest, [
        ..._minimal,
        _file(report.path, 99),
      ], schemaVersion: 5),
      _refused(BackupProblem.newerVersion),
    );
    // The sizes and listing don't match: still "newer version", since the
    // schema is compared first.
    expect(
      () => checkBackupManifest(manifest, _minimal, schemaVersion: 5),
      _refused(BackupProblem.newerVersion),
    );
    expect(
      () => checkBackupManifest(manifest, [
        ..._minimal,
        _file(report.path, 99),
      ], schemaVersion: 6),
      returnsNormally,
    );
    expect(
      () => checkBackupManifest(manifest, _minimal, schemaVersion: 6),
      _refused(BackupProblem.damaged),
    );
  });

  test('S07-1 AC11: a schema 7 manifest checked by an app whose newest '
      'schema is 6 (v0.6.0) is refused as made by a newer version; this '
      "build reads it, and the backup's format is still 1 (no new kind of "
      'file, D56)', () {
    final manifest = _manifest(schemaVersion: 7);
    expect(manifest.format, 1);
    expect(backupFormat, 1);
    expect(
      () => checkBackupManifest(manifest, _minimal, schemaVersion: 6),
      _refused(BackupProblem.newerVersion),
    );
    expect(
      () => checkBackupManifest(manifest, _minimal, schemaVersion: 7),
      returnsNormally,
    );
    // A schema 6 backup is read by this build, to be upgraded (D56).
    expect(
      () => checkBackupManifest(
        _manifest(schemaVersion: 6),
        _minimal,
        schemaVersion: 7,
      ),
      returnsNormally,
    );
  });

  test('S10-1: a schema 8 manifest is refused by an app at schema 7 '
      '(v0.7.3) as made by a newer version and read by this build, and the '
      "backup's format is still 1 (design 6.9, D56)", () {
    final manifest = _manifest(schemaVersion: 8);
    expect(manifest.format, 1);
    expect(
      () => checkBackupManifest(manifest, _minimal, schemaVersion: 7),
      _refused(BackupProblem.newerVersion),
    );
    for (final version in [7, 8]) {
      expect(
        () => checkBackupManifest(
          _manifest(schemaVersion: version),
          _minimal,
          schemaVersion: 8,
        ),
        returnsNormally,
      );
    }
  });

  group('S06-20: a restore asks "newer version?" first (D56)', () {
    // The app these tests play: schema 6, backup format 1.
    const app = 6;

    String manifestText({
      int format = backupFormat,
      int schemaVersion = app,
      List<BackupFile>? files,
    }) => BackupManifest(
      format: format,
      createdAt: DateTime.utc(2026, 12, 10, 9),
      schemaVersion: schemaVersion,
      files:
          files ??
          [BackupFile(path: databaseEntryName, size: 4096, sha256: _hash)],
    ).encode();

    /// Runs [checkBackup] with [text] as the manifest, counting the reads.
    Future<BackupManifest> check(
      List<ZipEntryInfo> entries,
      String text, {
      List<String>? reads,
      int sizeLimit = backupSizeLimit,
    }) => checkBackup(
      entries,
      readManifest: () async {
        reads?.add(manifestEntryName);
        return utf8.encode(text);
      },
      schemaVersion: app,
      sizeLimit: sizeLimit,
    );

    // Entries this build doesn't know, or would refuse, of every kind.
    final unknown = <String, ZipEntryInfo>{
      'a new folder': _file('audio/$_property/$_row.m4a'),
      'a new kind of file': _file('reports/$_property/$_row.docx'),
      'a new top-level file': _file('settings.json'),
      'a new folder in a folder': _file('photos/$_property/thumbs/$_row.jpg'),
      'a link': (
        name: 'documents/$_property/$_row.pdf',
        size: 0,
        type: ZipEntryType.link,
      ),
      'a folder': (name: 'maps/', size: 0, type: ZipEntryType.directory),
      'a device': (name: 'dev', size: 0, type: ZipEntryType.other),
      'the database twice': _file(databaseEntryName),
      'an entry over the size limit': _file(
        'audio/$_property/$_row.m4a',
        backupSizeLimit + 1,
      ),
      'a negative size': _file('documents/$_property/$_row.pdf', -1),
      'an unsafe name': _file('../escaped.txt'),
    };

    test('S06-20 AC1: a manifest with a schema version above this '
        "build's, beside an entry this build doesn't know (a new folder, a "
        'new kind of file, a link, a duplicate, a size over the limit), is '
        'refused as made by a newer version, not as damaged, and only the '
        'manifest is read', () async {
      for (final MapEntry(key: label, value: extra) in unknown.entries) {
        final reads = <String>[];
        await expectLater(
          check(
            [..._minimal, extra],
            manifestText(schemaVersion: app + 1),
            reads: reads,
          ),
          _refused(BackupProblem.newerVersion),
          reason: label,
        );
        expect(reads, [manifestEntryName], reason: label);
      }
      // The manifest's own list, sizes and all, isn't judged either.
      await expectLater(
        check(
          [..._minimal, unknown['a new folder']!],
          manifestText(
            schemaVersion: app + 1,
            files: [
              BackupFile(path: 'audio/x', size: 1, sha256: _hash),
              BackupFile(path: 'audio/x', size: 2, sha256: _hash),
            ],
          ),
        ),
        _refused(BackupProblem.newerVersion),
      );
    });

    test('S06-20 AC1: a manifest with a format above this build\'s, beside '
        "an entry this build doesn't know, is refused as made by a newer "
        'version, not as damaged', () async {
      for (final MapEntry(key: label, value: extra) in unknown.entries) {
        await expectLater(
          check([..._minimal, extra], manifestText(format: backupFormat + 1)),
          _refused(BackupProblem.newerVersion),
          reason: label,
        );
      }
      // A later format may change everything else in the manifest.
      await expectLater(
        check([
          ..._minimal,
          unknown['a new folder']!,
        ], jsonEncode({'format': backupFormat + 1, 'files': 'elsewhere'})),
        _refused(BackupProblem.newerVersion),
      );
      // Over the limit in total, entry by entry under it.
      await expectLater(
        check(
          [
            _file(manifestEntryName, 10),
            _file(databaseEntryName, 60),
            _file('audio/$_property/$_row.m4a', 31),
          ],
          manifestText(format: backupFormat + 1),
          sizeLimit: 100,
        ),
        _refused(BackupProblem.newerVersion),
      );
    });

    test("S06-20 AC2: a backup of this build's version, or an older one, "
        "with a name it doesn't know, an entry that isn't a plain file or a "
        'name listed twice is damaged, as before', () async {
      for (final schemaVersion in [app, app - 1]) {
        for (final MapEntry(key: label, value: extra) in unknown.entries) {
          if (label == 'an entry over the size limit') continue;
          await expectLater(
            check([
              ..._minimal,
              extra,
            ], manifestText(schemaVersion: schemaVersion)),
            _refused(BackupProblem.damaged),
            reason: '$schemaVersion $label',
          );
        }
      }
      await expectLater(check(_minimal, manifestText()), completes);
    });

    test("S06-20 AC2: a backup of this build's version with an entry, or "
        'all of them, over the size limit is too large, as before', () async {
      await expectLater(
        check([
          _file(manifestEntryName),
          _file(databaseEntryName, backupSizeLimit + 1),
        ], manifestText()),
        _refused(BackupProblem.tooLarge),
      );
      await expectLater(
        check(
          [
            _file(manifestEntryName, 10),
            _file(databaseEntryName, 60),
            _file('documents/$_property/$_row.pdf', 31),
          ],
          manifestText(),
          sizeLimit: 100,
        ),
        _refused(BackupProblem.tooLarge),
      );
    });

    test('S06-20 AC3: no manifest or no database is not a backup, and the '
        'manifest is never read', () async {
      for (final entries in [
        [_file(databaseEntryName)],
        [_file(manifestEntryName)],
        [_file('audio/$_property/$_row.m4a')],
        <ZipEntryInfo>[],
      ]) {
        final reads = <String>[];
        await expectLater(
          check(entries, manifestText(schemaVersion: app + 1), reads: reads),
          _refused(BackupProblem.notBackup),
          reason: '$entries',
        );
        expect(reads, isEmpty);
      }
    });

    test("S06-20 AC3: a manifest entry that isn't a plain file, or is "
        'listed twice, is damaged before it is read, whatever version it '
        'claims', () async {
      for (final entries in [
        [..._minimal, _file(manifestEntryName)],
        for (final type in [
          ZipEntryType.link,
          ZipEntryType.directory,
          ZipEntryType.other,
        ])
          [
            (name: manifestEntryName, size: 10, type: type),
            _file(databaseEntryName),
          ],
      ]) {
        final reads = <String>[];
        await expectLater(
          check(entries, manifestText(schemaVersion: app + 1), reads: reads),
          _refused(BackupProblem.damaged),
          reason: '$entries',
        );
        expect(reads, isEmpty);
      }
    });

    test('S06-20 AC3: a manifest over manifestSizeLimit (the read refuses '
        "it), not UTF-8, or that doesn't parse is damaged", () async {
      await expectLater(
        checkBackup(
          [..._minimal, unknown['a new folder']!],
          readManifest: () async => throw const BackupException(
            BackupProblem.damaged,
            'manifest.json too large',
          ),
          schemaVersion: app,
        ),
        _refused(BackupProblem.damaged),
      );
      await expectLater(
        checkBackup(
          _minimal,
          readManifest: () async => [0xff, 0xfe, 0x7b],
          schemaVersion: app,
        ),
        _refused(BackupProblem.damaged),
      );
      for (final text in [
        '',
        '{',
        '[]',
        '{"format": "2", "schemaVersion": 7}',
        jsonEncode({'format': 1, 'schemaVersion': app + 1}),
      ]) {
        await expectLater(
          check([..._minimal, unknown['a new folder']!], text),
          _refused(BackupProblem.damaged),
          reason: text,
        );
      }
    });

    test('S06-20: a backup that passes every step gives back its '
        'manifest', () async {
      final doc = BackupFile(
        path: 'documents/$_property/$_row.pdf',
        size: 10,
        sha256: _hash,
      );
      final db = BackupFile(path: databaseEntryName, size: 4096, sha256: _hash);
      final manifest = await check([
        ..._minimal,
        _file(doc.path),
      ], manifestText(files: [db, doc]));
      expect(manifest.files, [db, doc]);
      expect(manifest.schemaVersion, app);
    });
  });

  test('S03-26 AC3: the export is named for the local date', () {
    expect(
      backupFileName(DateTime(2026, 3, 4)),
      'wildlife-plan-tracker-backup-2026-03-04.zip',
    );
    expect(
      isBackupFileName('wildlife-plan-tracker-backup-2026-03-04.zip'),
      isTrue,
    );
    expect(
      isBackupFileName('wildlife-plan-tracker-backup-2026-03-04.zip.x'),
      isFalse,
    );
    expect(isBackupFileName('photos.zip'), isFalse);
  });
}
