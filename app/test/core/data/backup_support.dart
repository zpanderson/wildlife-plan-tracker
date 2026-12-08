// Shared setup for S03-26's backup tests: an app folder with a database in
// a file, its stored files, and the real zip archive, in a temporary
// folder.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/backup_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/store_lock.dart';
import 'package:wildlife_plan_tracker/core/domain/backup.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart'
    show storedFileFolders;
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart'
    show newId;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_archive.dart';
import 'package:wildlife_plan_tracker/core/platform/disk_space.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';

import 'data_test_helpers.dart';

export 'package:wildlife_plan_tracker/core/domain/backup.dart';

/// The time the fixture's backups are made.
final backupTime = DateTime.utc(2026, 3, 14, 20, 42);

/// A [DiskSpace] that reports [free] bytes (null: unknown).
class FakeDiskSpace implements DiskSpace {
  int? free;

  @override
  Future<int?> freeBytes(String path) async => free;
}

/// One app on the phone: its folder, its database in a file, its stored
/// files and its cache folder, under [dir].
class BackupApp {
  BackupApp(this.dir)
    : root = Directory(p.join(dir.path, 'app')),
      cache = Directory(p.join(dir.path, 'cache')) {
    root.createSync(recursive: true);
    db = open();
  }

  final Directory dir;
  final Directory root;
  final Directory cache;
  late AppDatabase db;
  final disk = FakeDiskSpace();
  final lock = StoreLock();
  var reopened = 0;
  var afterRestoreCalls = 0;

  File get databaseFile => File(p.join(root.path, databaseEntryName));

  AppDatabase open() => AppDatabase(NativeDatabase(databaseFile));

  late final store = LocalFileStore(() async => root);

  BackupService service({
    int sizeLimit = backupSizeLimit,
    SwapStepHook? beforeSwapStep,
    Future<void> Function()? afterRestore,
    BackupArchive archive = const ZipBackupArchive(),
    Future<void> Function()? beforeReopen,
    AppDatabase Function(String path)? openDatabase,
  }) => BackupService(
    appFolder: () async => root,
    cacheFolder: () async => cache,
    database: () => db,
    openDatabase:
        openDatabase ?? (path) => AppDatabase(NativeDatabase(File(path))),
    reopenDatabase: () async {
      reopened++;
      db = open();
      // A test's failing open, after the database object is made, as a
      // failed migration leaves it.
      await beforeReopen?.call();
      await db.customSelect('SELECT 1').get();
    },
    afterRestore:
        afterRestore ??
        () async {
          afterRestoreCalls++;
        },
    archive: archive,
    diskSpace: disk,
    lock: lock,
    clock: () => backupTime,
    sizeLimit: sizeLimit,
    beforeSwapStep: beforeSwapStep,
  );

  /// Every row of every table, by table, in id order.
  Future<Map<String, List<Map<String, Object?>>>> rows() => rowsOf(db);

  /// Every stored file under the store's folders, by path, with its bytes
  /// (S06-1: `reports/` too).
  Map<String, List<int>> files() {
    final found = <String, List<int>>{};
    for (final folder in storedFileFolders) {
      final dir = Directory(p.join(root.path, folder));
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final relative = p.posix.joinAll(
          p.split(p.relative(entity.path, from: root.path)),
        );
        found[relative] = entity.readAsBytesSync();
      }
    }
    return found;
  }

  /// The names in the app's folder that a restore leaves behind it.
  List<String> leftovers() => [
    for (final entity in root.listSync())
      if (p.basename(entity.path).startsWith(restoreStagingPrefix) ||
          p.basename(entity.path).endsWith('.part') ||
          p.basename(entity.path) == restoreMarkerName)
        p.basename(entity.path),
  ];

  /// A property with a plan, entries (one deleted), a plan file, a receipt
  /// and a photo with its display copy: rows in every shared table that
  /// has a writer, and files in both of the store's folders.
  Future<void> seed({String name = 'Home Ranch'}) async {
    final data = TestData(db);
    final property = await data.property(name);
    final plan = await data.activePlan(
      property.id,
      activities: const [Activity.habitatControl, Activity.census],
    );
    final practice = (await data.plans.getPractices(plan.id)).first;
    final entry = await data.entries.add(
      EntryFields(
        propertyId: property.id,
        activity: Activity.habitatControl,
        practiceKey: practice.practiceKey,
        startDate: DateTime.utc(2026, 3, 1),
        description: 'Cut cedar',
        notes: 'North pasture — “quoted” ✓',
      ),
    );
    final gone = await data.entries.add(
      EntryFields(
        propertyId: property.id,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 3, 2),
        description: 'Spotlight count',
      ),
    );
    await data.entries.softDelete(gone.id);
    await data.completions.markDone(property.id, practice.practiceKey, 2026);
    for (final (kind, ext, bytes) in [
      (DocumentKind.planSource, 'pdf', utf8.encode('%PDF-1.4 plan of $name')),
      (DocumentKind.receipt, 'jpg', List.generate(5000, (i) => i % 251)),
    ]) {
      final id = newUuid();
      final key = FileKey(
        kind: FileKind.planFile,
        propertyId: property.id,
        rowId: id,
        extension: ext,
      );
      await store.save(
        key,
        PickedFile(name: 'f.$ext', openRead: () => Stream.value(bytes)),
      );
      await data.documents.add(
        id: id,
        propertyId: property.id,
        kind: kind,
        fileName: 'f.$ext',
        localPath: key.relativePath,
        sizeBytes: bytes.length,
      );
    }
    final photo = newUuid();
    for (final (kind, ext) in [
      (FileKind.photoOriginal, 'jpg'),
      (FileKind.photoDisplay, 'jpg'),
    ]) {
      await store.save(
        FileKey(
          kind: kind,
          propertyId: property.id,
          rowId: photo,
          extension: ext,
        ),
        PickedFile(
          name: 'p.jpg',
          openRead: () => Stream.value(utf8.encode('$kind of $name')),
        ),
      );
    }
    expect(entry.id, isNotEmpty);
  }

  Future<void> close() => db.close();
}

/// Every row of every table of [db], by table, in id order.
Future<Map<String, List<Map<String, Object?>>>> rowsOf(AppDatabase db) async {
  return {
    for (final table in db.allTables)
      table.actualTableName: [
        for (final row
            in await db
                .customSelect(
                  'SELECT * FROM "${table.actualTableName}" ORDER BY id',
                )
                .get())
          row.data,
      ],
  };
}

String newUuid() => newId();

/// The entries of the zip [zip], unpacked, in order.
List<(String, Uint8List)> zipEntries(File zip) {
  final archive = ZipDecoder().decodeBytes(zip.readAsBytesSync());
  return [for (final file in archive.files) (file.name, file.content)];
}

/// Writes [entries] to a zip at [path], duplicates and all.
File writeZip(String path, List<ArchiveFile> entries) {
  final output = OutputFileStream(path);
  final encoder = ZipEncoder()..startEncode(output);
  for (final entry in entries) {
    encoder.add(entry);
  }
  encoder.endEncode();
  output.closeSync();
  return File(path);
}

/// A copy of the backup [zip] at [path], with [edit] applied to its entries
/// (name and bytes), and its manifest rewritten by [manifest] when given.
File editBackup(
  File zip,
  String path, {
  void Function(List<(String, Uint8List)> entries)? edit,
  Map<String, Object?> Function(Map<String, Object?> manifest)? manifest,
  bool rehash = false,
}) {
  final entries = zipEntries(zip);
  edit?.call(entries);
  final index = entries.indexWhere((e) => e.$1 == manifestEntryName);
  if (index < 0) {
    return writeZip(path, [
      for (final (name, data) in entries) ArchiveFile.bytes(name, data),
    ]);
  }
  var json = jsonDecode(utf8.decode(entries[index].$2)) as Map<String, Object?>;
  if (rehash) {
    final bytes = {for (final (name, data) in entries) name: data};
    json = {
      ...json,
      'files': [
        for (final file in json['files']! as List<Object?>)
          {
            ...(file! as Map<String, Object?>),
            'size': bytes[(file as Map)['path']]!.length,
            'sha256': sha256.convert(bytes[file['path']]!).toString(),
          },
      ],
    };
  }
  if (manifest != null) json = manifest(json);
  entries[index] = (manifestEntryName, utf8.encode(jsonEncode(json)));
  return writeZip(path, [
    for (final (name, data) in entries) ArchiveFile.bytes(name, data),
  ]);
}

/// Replaces every [from] in [file]'s bytes with [to], of the same length:
/// for names the zip encoder won't write (a backslash).
void patchBytes(File file, String from, String to) {
  expect(from.length, to.length);
  final bytes = file.readAsBytesSync();
  final a = ascii.encode(from);
  final b = ascii.encode(to);
  var count = 0;
  for (var i = 0; i + a.length <= bytes.length; i++) {
    var match = true;
    for (var j = 0; j < a.length && match; j++) {
      match = bytes[i + j] == a[j];
    }
    if (!match) continue;
    bytes.setRange(i, i + b.length, b);
    count++;
  }
  expect(count, greaterThan(0));
  file.writeAsBytesSync(bytes);
}
