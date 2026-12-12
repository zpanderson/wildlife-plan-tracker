/// The app's backup file (S03-26, SYN-10, O3, F6, F7): what is in the zip,
/// its manifest, and the checks a backup passes before a restore writes
/// anything. A backup is untrusted input: it may come from anywhere, so
/// every name, size and version in it is checked here first.
library;

import 'dart:convert';

import 'stored_files.dart';

/// The manifest's `format` this app writes and reads (D13): which parser
/// reads the backup. A backup with a higher one was made by a newer app.
const backupFormat = 1;

/// The largest backup, zipped or unpacked: 4 GB, the classic zip format's
/// limit (Q97).
const backupSizeLimit = 4 * 1024 * 1024 * 1024;

/// The manifest's name in the zip.
const manifestEntryName = 'manifest.json';

/// The database copy's name in the zip.
const databaseEntryName = 'wildlife_plan_tracker.sqlite';

/// The largest manifest read: far beyond one line per file of a 4 GB
/// backup.
const manifestSizeLimit = 16 * 1024 * 1024;

/// Why a backup couldn't be made or restored. Each has its message on the
/// Backup and restore screen.
enum BackupProblem {
  /// The data is over [backupSizeLimit] (S03-26 AC3).
  exportTooLarge,

  /// Writing the backup failed, e.g. for lack of space (AC3).
  exportFailed,

  /// Not a zip, or no manifest or database (AC5).
  notBackup,

  /// An unsafe name, a link, a duplicate, a size or SHA-256 that differs
  /// from the manifest, a damaged manifest or a database that fails its
  /// integrity check (AC5).
  damaged,

  /// Made by a newer version of the app: a higher `format` or schema
  /// version (AC5).
  newerVersion,

  /// The zip or its contents are over [backupSizeLimit] (AC5).
  tooLarge,

  /// Less free space than the restore needs (AC5).
  noSpace,

  /// The restore failed before anything on the phone changed.
  restoreFailed,

  /// The restore failed after it began to replace the data; the next start
  /// finishes it (AC7).
  restoreIncomplete,
}

/// A backup that couldn't be made or restored, and why.
final class BackupException implements Exception {
  const BackupException(this.problem, [this.detail]);

  final BackupProblem problem;

  /// What was found, for logs and tests; never shown.
  final String? detail;

  @override
  String toString() =>
      'BackupException(${problem.name}${detail == null ? '' : ': $detail'})';
}

/// One file in a backup, as the manifest lists it.
final class BackupFile {
  const BackupFile({
    required this.path,
    required this.size,
    required this.sha256,
  });

  /// Its name in the zip: [databaseEntryName] or a [FileKey] path.
  final String path;

  /// Its size in bytes.
  final int size;

  /// Its SHA-256, as 64 lowercase hex digits.
  final String sha256;

  Map<String, Object> toJson() => {
    'path': path,
    'size': size,
    'sha256': sha256,
  };

  @override
  bool operator ==(Object other) =>
      other is BackupFile &&
      other.path == path &&
      other.size == size &&
      other.sha256 == sha256;

  @override
  int get hashCode => Object.hash(path, size, sha256);

  @override
  String toString() => 'BackupFile($path, $size, $sha256)';
}

final _sha256 = RegExp(r'^[0-9a-f]{64}$');

/// A backup's `manifest.json` (S03-26 AC4).
final class BackupManifest {
  const BackupManifest({
    this.format = backupFormat,
    required this.createdAt,
    required this.schemaVersion,
    required this.files,
  });

  /// Which parser reads the backup (D13).
  final int format;

  /// When the backup was made (UTC).
  final DateTime createdAt;

  /// The database's schema version.
  final int schemaVersion;

  /// Every file in the zip except the manifest: the database first.
  final List<BackupFile> files;

  /// The manifest as written in the zip.
  String encode() => const JsonEncoder.withIndent('  ').convert({
    'format': format,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'schemaVersion': schemaVersion,
    'files': [for (final file in files) file.toJson()],
  });

  /// Reads [text] as a manifest. Keys it doesn't know are ignored (D13).
  /// Throws a [BackupException]: [BackupProblem.newerVersion] for a
  /// `format` above [backupFormat], else [BackupProblem.damaged] for
  /// anything that isn't a well-formed manifest.
  static BackupManifest parse(String text) {
    Never damaged(String why) =>
        throw BackupException(BackupProblem.damaged, 'manifest: $why');
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      damaged('not JSON');
    }
    if (json is! Map<String, Object?>) damaged('not an object');
    final format = json['format'];
    if (format is! int || format < 1) damaged('format $format');
    if (format > backupFormat) {
      throw BackupException(BackupProblem.newerVersion, 'format $format');
    }
    final createdAt = switch (json['createdAt']) {
      final String text => DateTime.tryParse(text),
      _ => null,
    };
    if (createdAt == null || !createdAt.isUtc) damaged('createdAt');
    final schemaVersion = json['schemaVersion'];
    if (schemaVersion is! int || schemaVersion < 1) {
      damaged('schemaVersion $schemaVersion');
    }
    final list = json['files'];
    if (list is! List<Object?>) damaged('files');
    final files = <BackupFile>[];
    for (final item in list) {
      if (item
          case {
            'path': final String path,
            'size': final int size,
            'sha256': final String sha256,
          }
          when size >= 0 && _sha256.hasMatch(sha256)) {
        files.add(BackupFile(path: path, size: size, sha256: sha256));
      } else {
        damaged('file $item');
      }
    }
    return BackupManifest(
      format: format,
      createdAt: createdAt,
      schemaVersion: schemaVersion,
      files: files,
    );
  }
}

/// What a zip entry is, from its header.
enum ZipEntryType {
  file,
  directory,

  /// A symbolic or hard link.
  link,

  /// Anything else a header can claim: a device, a pipe or a socket.
  other,
}

/// A zip entry as its central directory lists it, before anything in it is
/// read. [size] is the size it claims, unpacked.
typedef ZipEntryInfo = ({String name, int size, ZipEntryType type});

/// Whether [name] is a name a backup may hold (S03-26 AC5): the manifest,
/// the database, or a path the file store would build (S03-23), which has
/// no `..`, no backslash, no leading `/` and nothing but checked ids.
bool isBackupEntryName(String name) {
  if (name.isEmpty ||
      name.startsWith('/') ||
      name.contains(r'\') ||
      name.contains(':') ||
      name
          .split('/')
          .any((part) => part.isEmpty || part == '.' || part == '..')) {
    return false;
  }
  return name == manifestEntryName ||
      name == databaseEntryName ||
      FileKey.tryParse(name) != null;
}

/// Checks a backup before anything in it is unpacked, in D56's order
/// (S06-20, design 6.3), once the zip's own size was checked against the
/// limit and [entries] were listed (step 1):
/// 2. [checkBackupManifestEntry]: the manifest and the database are there,
///    and the manifest's entry is a plain file listed once;
/// 3. [readManifest] reads the manifest, its size bounded by
///    [manifestSizeLimit], and it is parsed;
/// 4. [checkBackupVersion]: a `format` or schema version above this
///    build's is [BackupProblem.newerVersion], and nothing else is judged;
/// 5. only then [checkBackupListing] and [checkBackupManifest].
///
/// So an older app says a newer backup is from a newer version, whatever
/// that version added to what a backup may hold, and no safety check is
/// lost: steps 2 to 4 read one entry of bounded size. Returns the
/// manifest; throws a [BackupException] with the first problem found.
Future<BackupManifest> checkBackup(
  List<ZipEntryInfo> entries, {
  required Future<List<int>> Function() readManifest,
  required int schemaVersion,
  int sizeLimit = backupSizeLimit,
}) async {
  checkBackupManifestEntry(entries);
  final BackupManifest manifest;
  try {
    manifest = BackupManifest.parse(utf8.decode(await readManifest()));
  } on FormatException catch (error) {
    throw BackupException(BackupProblem.damaged, 'manifest: $error');
  }
  checkBackupVersion(manifest, schemaVersion: schemaVersion);
  checkBackupListing(entries, sizeLimit: sizeLimit);
  checkBackupManifest(manifest, entries, schemaVersion: schemaVersion);
  return manifest;
}

/// Checks what a restore needs before it reads the manifest (S06-20, D56's
/// step 2), and nothing else of the listing. Throws a [BackupException]:
/// - [BackupProblem.notBackup] with no manifest or no database;
/// - [BackupProblem.damaged] when the manifest's entry isn't a plain file
///   or is listed twice.
void checkBackupManifestEntry(List<ZipEntryInfo> entries) {
  final names = {for (final entry in entries) entry.name};
  if (!names.contains(manifestEntryName) ||
      !names.contains(databaseEntryName)) {
    throw const BackupException(BackupProblem.notBackup);
  }
  final manifests = [
    for (final entry in entries)
      if (entry.name == manifestEntryName) entry,
  ];
  if (manifests.length > 1) {
    throw const BackupException(BackupProblem.damaged, 'twice manifest');
  }
  final type = manifests.single.type;
  if (type != ZipEntryType.file) {
    throw BackupException(
      BackupProblem.damaged,
      '${type.name} $manifestEntryName',
    );
  }
}

/// Compares [manifest]'s `format` and schema version with this build's
/// [backupFormat] and [schemaVersion] (S06-20, D56's step 4). Throws a
/// [BackupException] ([BackupProblem.newerVersion]) when either is higher.
void checkBackupVersion(BackupManifest manifest, {required int schemaVersion}) {
  if (manifest.format > backupFormat) {
    throw BackupException(
      BackupProblem.newerVersion,
      'format ${manifest.format}',
    );
  }
  if (manifest.schemaVersion > schemaVersion) {
    throw BackupException(
      BackupProblem.newerVersion,
      'schema ${manifest.schemaVersion}',
    );
  }
}

/// Checks a zip's listing before anything but the manifest is read from it
/// (S03-26 AC5; from S06-20, after [checkBackupVersion]). Throws a
/// [BackupException]:
/// - [BackupProblem.notBackup] with no manifest or no database;
/// - [BackupProblem.damaged] for a name [isBackupEntryName] refuses, an
///   entry that isn't a plain file (a link, a folder or anything else) or
///   a name listed twice;
/// - [BackupProblem.tooLarge] for an entry, or all of them, over
///   [sizeLimit].
void checkBackupListing(
  List<ZipEntryInfo> entries, {
  int sizeLimit = backupSizeLimit,
}) {
  final names = {for (final entry in entries) entry.name};
  if (!names.contains(manifestEntryName) ||
      !names.contains(databaseEntryName)) {
    throw const BackupException(BackupProblem.notBackup);
  }
  final seen = <String>{};
  var total = 0;
  for (final entry in entries) {
    if (!isBackupEntryName(entry.name)) {
      throw BackupException(BackupProblem.damaged, 'name ${entry.name}');
    }
    if (entry.type != ZipEntryType.file) {
      throw BackupException(
        BackupProblem.damaged,
        '${entry.type.name} ${entry.name}',
      );
    }
    if (!seen.add(entry.name)) {
      throw BackupException(BackupProblem.damaged, 'twice ${entry.name}');
    }
    if (entry.size < 0) {
      throw BackupException(BackupProblem.damaged, 'size ${entry.name}');
    }
    total += entry.size;
    if (entry.size > sizeLimit || total > sizeLimit) {
      throw BackupException(BackupProblem.tooLarge, '$total bytes');
    }
  }
}

/// Checks [manifest] against the zip's checked [entries] and this app's
/// [schemaVersion] (S03-26 AC5). Throws a [BackupException]:
/// - [BackupProblem.newerVersion] for a `format` or schema version above
///   this build's ([checkBackupVersion], which [checkBackup] runs first);
/// - [BackupProblem.damaged] when the manifest and the zip don't list the
///   same files with the same sizes, or the manifest lists one twice.
void checkBackupManifest(
  BackupManifest manifest,
  List<ZipEntryInfo> entries, {
  required int schemaVersion,
}) {
  checkBackupVersion(manifest, schemaVersion: schemaVersion);
  final sizes = {
    for (final entry in entries)
      if (entry.name != manifestEntryName) entry.name: entry.size,
  };
  final listed = <String>{};
  for (final file in manifest.files) {
    if (!listed.add(file.path)) {
      throw BackupException(BackupProblem.damaged, 'listed twice ${file.path}');
    }
    if (sizes[file.path] != file.size) {
      throw BackupException(BackupProblem.damaged, 'size of ${file.path}');
    }
  }
  if (listed.length != sizes.length) {
    throw const BackupException(BackupProblem.damaged, 'unlisted entries');
  }
}

/// The export's file name for the local date [localDate] (S03-26 AC3):
/// `wildlife-plan-tracker-backup-2026-03-14.zip`.
String backupFileName(DateTime localDate) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'wildlife-plan-tracker-backup-'
      '${localDate.year.toString().padLeft(4, '0')}-'
      '${two(localDate.month)}-${two(localDate.day)}.zip';
}

/// Whether [name] is an export's file name, which the next export or start
/// deletes from the cache folder.
bool isBackupFileName(String name) =>
    RegExp(r'^wildlife-plan-tracker-backup-\d{4}-\d{2}-\d{2}\.zip$')
        .hasMatch(name);
