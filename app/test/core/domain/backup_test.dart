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
