import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import '../domain/backup.dart';
import '../domain/stored_files.dart';
import '../platform/backup_archive.dart';
import '../platform/disk_space.dart';
import 'database.dart';
import 'restore_swap.dart';
import 'store_lock.dart';
import 'write/stamp.dart' show Clock;

export '../domain/backup.dart' show BackupException, BackupProblem;

/// A backup that passed every check and is unpacked in its staging folder,
/// waiting for the user to confirm the restore (S03-26 AC6).
final class PreparedRestore {
  const PreparedRestore(this.manifest, this.staging);

  final BackupManifest manifest;

  /// The fresh folder it is unpacked in, beside the app's data.
  final Directory staging;

  /// When the backup was made (UTC).
  DateTime get createdAt => manifest.createdAt;
}

/// The start of the name of the export's work folder in the cache folder.
const _exportWorkPrefix = 'backup-work-';

/// Exports everything in the app to one zip and restores one (S03-26, F6,
/// SYN-10, O3).
///
/// A backup holds `manifest.json`, a copy of the database made with
/// `VACUUM INTO`, and every file under the file store's folders whose path
/// the store would build (S03-23). A restore reads the zip as untrusted
/// input (F7): it checks the listing, the manifest and the sizes before it
/// writes anything, unpacks into a fresh staging folder, checks every
/// file's size and SHA-256 and the database's integrity and version there,
/// and only then, once the user confirms, swaps it in ([RestoreSwap]).
///
/// The export, the unpacking and the swap each hold [lock], which the
/// start-up sweep holds too.
class BackupService {
  BackupService({
    required this.appFolder,
    required this.cacheFolder,
    required this.database,
    required this.openDatabase,
    required this.reopenDatabase,
    required this.afterRestore,
    required this.archive,
    required this.diskSpace,
    required this.lock,
    required this.clock,
    this.sizeLimit = backupSizeLimit,
    this._beforeSwapStep,
  });

  /// The app's folder: the database, the file store's folders and the
  /// device id file.
  final Future<Directory> Function() appFolder;

  /// Where exports are written for the share sheet.
  final Future<Directory> Function() cacheFolder;

  /// The open database, read each time: a restore replaces it.
  final AppDatabase Function() database;

  /// Opens the database file at a path through the app's own open path
  /// (`openAppDatabase`), whose migration upgrades an older file when it is
  /// first used. A restore opens the backup's database this way in its
  /// staging folder before anything is replaced (D03-52).
  final AppDatabase Function(String path) openDatabase;

  /// Opens the database again, on whatever file is now in place, through
  /// the normal start-up path (which upgrades an older one).
  final Future<void> Function() reopenDatabase;

  /// Runs on the restored database once it is open: a new device id (D4,
  /// AC6) and the per-phone settings cleared (Q97).
  final Future<void> Function() afterRestore;

  final BackupArchive archive;
  final DiskSpace diskSpace;
  final StoreLock lock;
  final Clock clock;

  /// [backupSizeLimit]; smaller in tests.
  final int sizeLimit;

  final SwapStepHook? _beforeSwapStep;

  /// The staging folders of restores waiting for the user's answer, which
  /// [cleanUp] leaves alone.
  final _active = <String>{};

  Future<RestoreSwap> _swap() async =>
      RestoreSwap(await appFolder(), beforeStep: _beforeSwapStep);

  // ---------------------------------------------------------------- export

  /// Writes a backup to the cache folder, named for [localDate] (today's
  /// local date), and returns it (S03-26 AC3, AC4). Earlier exports there
  /// are deleted first. Throws a [BackupException]:
  /// [BackupProblem.exportTooLarge] before anything is written, or
  /// [BackupProblem.exportFailed], leaving no zip.
  Future<File> export({required DateTime localDate}) => lock.run(() async {
    final Directory cache;
    final List<(String, File)> files;
    final AppDatabase db;
    try {
      cache = await cacheFolder();
      await cache.create(recursive: true);
      await _deleteOldExports(cache);
      db = database();
      files = await _storedFiles(await appFolder());
      var total = await db.sizeInBytes();
      for (final (_, file) in files) {
        total += await file.length();
      }
      if (total > sizeLimit) {
        throw BackupException(BackupProblem.exportTooLarge, '$total bytes');
      }
    } on BackupException {
      rethrow;
    } on Object catch (error) {
      throw BackupException(BackupProblem.exportFailed, '$error');
    }
    final zip = File(p.join(cache.path, backupFileName(localDate)));
    Directory? work;
    try {
      work = await cache.createTemp(_exportWorkPrefix);
      final copy = File(p.join(work.path, databaseEntryName));
      await db.vacuumInto(copy.path);
      final entries = [(databaseEntryName, copy), ...files];
      final sizes = [for (final (_, file) in entries) await file.length()];
      if (sizes.fold(0, (a, b) => a + b) > sizeLimit) {
        throw const BackupException(BackupProblem.exportTooLarge);
      }
      final hashes = await _hashes([for (final (_, file) in entries) file]);
      final manifest = BackupManifest(
        createdAt: clock().toUtc(),
        schemaVersion: db.schemaVersion,
        files: [
          for (final (i, (name, _)) in entries.indexed)
            BackupFile(path: name, size: sizes[i], sha256: hashes[i]),
        ],
      );
      await archive.write(zip, manifest: manifest.encode(), files: entries);
      return zip;
    } on Object catch (error) {
      await _quietly(() => deleteEntity(zip.path));
      if (error is BackupException &&
          error.problem == BackupProblem.exportTooLarge) {
        rethrow;
      }
      throw BackupException(BackupProblem.exportFailed, '$error');
    } finally {
      if (work != null) await _quietly(() => deleteEntity(work!.path));
    }
  });

  /// Every regular file under the store's folders whose path the store
  /// would build, as its name in the zip and the file. Links are never
  /// followed, and a top folder that isn't a real folder is skipped, as
  /// the sweep does (D03-1). Anything else there is left out: a restore
  /// would refuse it.
  Future<List<(String, File)>> _storedFiles(Directory root) async {
    final found = <(String, File)>[];
    for (final name in storedFileFolders) {
      final folder = p.join(root.path, name);
      final type = await FileSystemEntity.type(folder, followLinks: false);
      if (type != FileSystemEntityType.directory) continue;
      await for (final entity in Directory(
        folder,
      ).list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final relative = p.posix.joinAll(
          p.split(p.relative(entity.path, from: root.path)),
        );
        if (FileKey.tryParse(relative) == null) continue;
        found.add((relative, entity));
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return found;
  }

  Future<void> _deleteOldExports(Directory cache) async {
    await for (final entity in cache.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (isBackupFileName(name) || name.startsWith(_exportWorkPrefix)) {
        await _quietly(() => deleteEntity(entity.path));
      }
    }
  }

  // --------------------------------------------------------------- restore

  /// Checks the backup [zip] and unpacks it into a fresh staging folder,
  /// changing nothing else (S03-26 AC5). Throws a [BackupException] with
  /// the reason it is refused; the staging folder is then gone.
  Future<PreparedRestore> prepareRestore(File zip) => lock.run(() async {
    final db = database();
    final int zipSize;
    try {
      zipSize = await zip.length();
    } on FileSystemException catch (error) {
      throw BackupException(BackupProblem.notBackup, '$error');
    }
    if (zipSize > sizeLimit) {
      throw BackupException(BackupProblem.tooLarge, '$zipSize bytes');
    }
    final entries = await archive.list(zip);
    checkBackupListing(entries, sizeLimit: sizeLimit);
    final BackupManifest manifest;
    try {
      manifest = BackupManifest.parse(
        utf8.decode(
          await archive.read(
            zip,
            manifestEntryName,
            maxBytes: manifestSizeLimit,
          ),
        ),
      );
    } on FormatException catch (error) {
      throw BackupException(BackupProblem.damaged, '$error');
    }
    checkBackupManifest(manifest, entries, schemaVersion: db.schemaVersion);

    final root = await appFolder();
    final unpacked = manifest.files.fold(0, (sum, file) => sum + file.size);
    final free = await diskSpace.freeBytes(root.path);
    // The unpacked files, and the copy of the database it replaces.
    if (free != null && free < unpacked + await db.sizeInBytes()) {
      throw BackupException(BackupProblem.noSpace, '$free bytes free');
    }

    final Directory staging;
    try {
      staging = await root.createTemp(restoreStagingPrefix);
    } on Object catch (error) {
      throw _failure(error);
    }
    final name = p.basename(staging.path);
    _active.add(name);
    try {
      // Every path is built from the checked names, inside the fresh
      // folder.
      final targets = {
        for (final file in manifest.files)
          file.path: (
            path: p.joinAll([staging.path, ...file.path.split('/')]),
            size: file.size,
          ),
      };
      for (final target in targets.values) {
        await Directory(p.dirname(target.path)).create(recursive: true);
      }
      // Each file gets its manifest's size and no more (D03-51), so the
      // size limit and the free-space check above hold.
      await archive.extract(zip, targets);
      final paths = [
        for (final file in manifest.files) targets[file.path]!.path,
      ];
      for (final (i, file) in manifest.files.indexed) {
        if (await File(paths[i]).length() != file.size) {
          throw BackupException(BackupProblem.damaged, 'size ${file.path}');
        }
      }
      final hashes = await _hashes([for (final path in paths) File(path)]);
      for (final (i, file) in manifest.files.indexed) {
        if (hashes[i] != file.sha256) {
          throw BackupException(BackupProblem.damaged, 'SHA-256 ${file.path}');
        }
      }
      final staged = targets[databaseEntryName]!.path;
      await _checkDatabase(db, staged, manifest);
      await _checkOpens(staged);
      // Every folder the swap replaces is there, empty or not, so nothing
      // of the phone's data stays beside the backup's.
      for (final folder in storedFileFolders) {
        await Directory(p.join(staging.path, folder)).create();
      }
      return PreparedRestore(manifest, staging);
    } on Object catch (error) {
      _active.remove(name);
      await _quietly(() => deleteEntity(staging.path));
      throw _failure(error);
    }
  });

  Future<void> _checkDatabase(
    AppDatabase db,
    String path,
    BackupManifest manifest,
  ) async {
    final ({bool intact, int schemaVersion}) check;
    try {
      check = await db.inspectFile(path);
    } on Object catch (error) {
      throw BackupException(BackupProblem.damaged, 'database: $error');
    }
    if (!check.intact) {
      throw const BackupException(BackupProblem.damaged, 'integrity_check');
    }
    if (check.schemaVersion > db.schemaVersion) {
      throw BackupException(
        BackupProblem.newerVersion,
        'schema ${check.schemaVersion}',
      );
    }
    if (check.schemaVersion != manifest.schemaVersion) {
      throw BackupException(
        BackupProblem.damaged,
        'schema ${check.schemaVersion}, manifest ${manifest.schemaVersion}',
      );
    }
  }

  /// Opens the staged database at [path] through the app's own open path,
  /// so the same migration that runs at start-up upgrades it here, before
  /// anything on the phone changes (D03-52). Then its schema must be the
  /// app's: the current version, and every table, column, index and
  /// foreign key of a fresh database, with no views or triggers of its
  /// own, and no row may break a foreign key. Anything else is damaged.
  Future<void> _checkOpens(String path) async {
    final staged = openDatabase(path);
    try {
      final shape = await staged.schemaShape();
      final version = await staged.storedSchemaVersion();
      if (version != staged.schemaVersion) {
        throw BackupException(
          BackupProblem.damaged,
          'opened at schema $version, not ${staged.schemaVersion}',
        );
      }
      final fresh = AppDatabase(NativeDatabase.memory());
      final List<String> expected;
      try {
        expected = await fresh.schemaShape();
      } finally {
        await fresh.close();
      }
      final missing = expected.where((line) => !shape.contains(line));
      final extra = shape.where((line) => !expected.contains(line));
      if (missing.isNotEmpty || extra.isNotEmpty) {
        throw BackupException(
          BackupProblem.damaged,
          'schema: missing ${missing.take(3).toList()}, '
          'extra ${extra.take(3).toList()}',
        );
      }
      final broken = await staged.foreignKeyProblems();
      if (broken > 0) {
        throw BackupException(
          BackupProblem.damaged,
          '$broken rows break a foreign key',
        );
      }
    } on BackupException {
      rethrow;
    } on Object catch (error) {
      throw BackupException(
        _isFull(error) ? BackupProblem.noSpace : BackupProblem.damaged,
        'open: $error',
      );
    } finally {
      try {
        await staged.close();
      } on Object catch (error) {
        throw BackupException(BackupProblem.damaged, 'close: $error');
      }
    }
    // Closed cleanly, it leaves no journal: the file alone is the database
    // the swap moves in.
    for (final suffix in const ['-journal', '-wal']) {
      if (await File('$path$suffix').exists()) {
        throw BackupException(BackupProblem.damaged, 'left $suffix');
      }
    }
  }

  /// Drops a prepared restore the user cancelled: only its staging folder
  /// goes (S03-26 AC6).
  Future<void> discard(PreparedRestore prepared) => lock.run(() async {
    _active.remove(p.basename(prepared.staging.path));
    await _quietly(() => deleteEntity(prepared.staging.path));
  });

  /// Replaces everything in the app with [prepared] (S03-26 AC6, AC7):
  /// 1. copies the database with `VACUUM INTO` to [beforeRestoreName];
  /// 2. closes it, and swaps the backup's database and files in
  ///    ([RestoreSwap]): from the marker on, all or nothing;
  /// 3. opens the database again through the normal start-up path, and
  ///    only then removes the marker;
  /// 4. runs [afterRestore] (a new device id);
  /// 5. deletes the staging folder, with the replaced files.
  ///
  /// When the swap or the open fails after the marker, it is finished once
  /// more, or else undone, as the next start would ([RestoreSwap.recover]).
  ///
  /// Throws only a [BackupException]: [BackupProblem.restoreFailed] when
  /// the phone's data is as it was (nothing was replaced, or it was all put
  /// back) and the database is open again; [BackupProblem.restoreIncomplete]
  /// when the swap could neither finish nor be undone. Then the database
  /// stays closed, so nothing reads or writes a mix of the two, and the
  /// next start finishes or undoes it before the app opens its data.
  Future<void> restore(PreparedRestore prepared) => lock.run(() async {
    final staging = prepared.staging;
    final name = p.basename(staging.path);
    final Directory root;
    final RestoreSwap swap;
    try {
      root = await appFolder();
      swap = await _swap();
    } on Object catch (error) {
      throw _failure(error, BackupProblem.restoreFailed);
    }
    Future<void> givenUp(Object error) async {
      _active.remove(name);
      await _quietly(() => deleteEntity(staging.path));
      await _quietly(reopenDatabase);
    }

    try {
      final db = database();
      if (!await staging.exists()) {
        throw const BackupException(BackupProblem.restoreFailed, 'staging');
      }
      final copy = p.join(root.path, beforeRestoreName);
      await deleteEntity('$copy.part');
      await db.vacuumInto('$copy.part');
      await File('$copy.part').rename(copy);
      await db.close();
    } on Object catch (error) {
      await givenUp(error);
      throw _failure(error, BackupProblem.restoreFailed);
    }

    // Opens the restored database; a failed open is closed again, so the
    // swap can be undone.
    Future<void> opens() async {
      try {
        await reopenDatabase();
      } on Object {
        await _quietly(() => database().close());
        rethrow;
      }
    }

    try {
      await swap.commit(staging, opens: opens);
    } on Object catch (error) {
      final bool pending;
      try {
        pending = await swap.isPending;
      } on Object catch (checkError) {
        throw BackupException(
          BackupProblem.restoreIncomplete,
          '$error; marker: $checkError',
        );
      }
      if (!pending) {
        // Before the marker: nothing was replaced.
        await givenUp(error);
        throw _failure(error, BackupProblem.restoreFailed);
      }
      if (!swap.openedRestored) {
        // After it: finish once more, else undo, as the next start would.
        final recovery = await swap.recover(opens: opens);
        switch (recovery.result) {
          case RecoveryResult.finished:
            break;
          case RecoveryResult.rolledBack:
            await givenUp(error);
            throw BackupException(
              BackupProblem.restoreFailed,
              'undone after: ${recovery.error}',
            );
          case RecoveryResult.nothingPending || RecoveryResult.stuck:
            // The database stays closed: what is on disk may be a mix.
            throw BackupException(
              BackupProblem.restoreIncomplete,
              '${recovery.error ?? error}',
            );
        }
      }
    }
    _active.remove(name);
    // The device id file was set aside by the swap, so a failure here still
    // ends with a new id at the next start.
    await _quietly(afterRestore);
    // Kept while the marker is (its removal failed): the next start needs
    // it to finish.
    await _quietly(() async {
      if (!await swap.isPending) await deleteEntity(staging.path);
    });
  });

  /// Start-up housekeeping, after the first frame: deletes earlier exports
  /// from the cache folder and staging folders no restore needs.
  Future<void> cleanUp() => lock.run(() async {
    await _quietly(() async {
      final cache = await cacheFolder();
      if (await cache.exists()) await _deleteOldExports(cache);
    });
    await _quietly(() async => (await _swap()).cleanUp(keep: {..._active}));
  });

  /// Whether [error] is SQLite's "database or disk is full".
  static bool _isFull(Object error) =>
      isNoSpace(error) ||
      '$error'.contains('SQLITE_FULL') ||
      '$error'.contains('database or disk is full');

  BackupException _failure(
    Object error, [
    BackupProblem otherwise = BackupProblem.restoreFailed,
  ]) {
    if (error is BackupException) return error;
    if (isNoSpace(error)) {
      return BackupException(BackupProblem.noSpace, '$error');
    }
    return BackupException(otherwise, '$error');
  }
}

/// Runs [action], ignoring a failure: for clean-up that the next start
/// retries.
Future<void> _quietly(Future<void> Function() action) async {
  try {
    await action();
  } on Object {
    // Tried again later.
  }
}

/// The SHA-256 of each of [files], as lowercase hex, worked out in a
/// background isolate a chunk at a time.
Future<List<String>> _hashes(List<File> files) {
  final paths = [for (final file in files) file.path];
  return Isolate.run(() => [for (final path in paths) _hash(path)]);
}

String _hash(String path) {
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
