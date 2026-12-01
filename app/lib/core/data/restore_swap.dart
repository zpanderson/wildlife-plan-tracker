import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import '../domain/backup.dart';
import '../domain/stored_files.dart';
import '../platform/device_id_store.dart';
import 'database.dart';

/// The file that says a restore has begun to replace the data (S03-26
/// AC7). While it is there, the next start finishes the swap or undoes it,
/// and the app doesn't open its data until one of them is done
/// (observation 54).
const restoreMarkerName = 'restore-pending.json';

/// The start of a restore's staging folder's name. Each restore unpacks
/// into a fresh one beside the app's data.
const restoreStagingPrefix = 'restore-staging-';

/// The copy of the database a restore replaced (S03-26 AC6, Q97); only the
/// newest is kept.
const beforeRestoreName = 'wildlife_plan_tracker.before-restore.bak';

/// The folder, in the staging folder, that the replaced data moves to
/// until the staging folder is deleted.
const replacedFolderName = 'replaced';

/// The database's leftover files beside it, removed before the restored
/// database moves in: a stale journal must never be applied to it.
const _databaseSidecars = ['-journal', '-wal', '-shm'];

final _stagingName = RegExp(r'^restore-staging-[A-Za-z0-9_-]+$');

/// Called before each step of the swap, with a name for it. Tests throw
/// from it to stop the swap there (S03-26 AC7).
typedef SwapStepHook = Future<void> Function(String step);

Future<void> _noHook(String step) async {}

/// Whether anything, a link included, is at [path].
Future<bool> _exists(String path) async =>
    await FileSystemEntity.type(path, followLinks: false) !=
    FileSystemEntityType.notFound;

/// Moves whatever is at [from] to [to], never following a link.
Future<void> _move(String from, String to) async {
  switch (await FileSystemEntity.type(from, followLinks: false)) {
    case FileSystemEntityType.directory:
      await Directory(from).rename(to);
    case FileSystemEntityType.link:
      await Link(from).rename(to);
    case FileSystemEntityType.notFound:
      return;
    default:
      await File(from).rename(to);
  }
}

/// Deletes whatever is at [path]: a folder with everything in it, never
/// following a link.
Future<void> deleteEntity(String path) async {
  switch (await FileSystemEntity.type(path, followLinks: false)) {
    case FileSystemEntityType.directory:
      await Directory(path).delete(recursive: true);
    case FileSystemEntityType.link:
      await Link(path).delete();
    case FileSystemEntityType.notFound:
      return;
    default:
      await File(path).delete();
  }
}

/// How a committed restore ended, at the start or in the restore itself
/// (S03-26 AC7, observation 54).
enum RecoveryResult {
  /// No restore was waiting: the app opens as usual.
  nothingPending,

  /// The swap finished and the restored database opened.
  finished,

  /// The swap couldn't finish, so everything was put back as it was before
  /// the restore: the old database, folders and device id.
  rolledBack,

  /// The swap could neither finish nor be undone. The marker stays, and the
  /// app must not open its data: it would be a mix of the two.
  stuck,
}

/// What [RestoreSwap.recover] did, and the error that made it roll back or
/// stop.
final class RestoreRecovery {
  const RestoreRecovery(this.result, [this.error]);

  final RecoveryResult result;
  final Object? error;

  @override
  String toString() =>
      'RestoreRecovery(${result.name}${error == null ? '' : ': $error'})';
}

/// Checks that the database file at a path opens: opened, used once and
/// closed, through the app's open path (which upgrades an older file).
typedef DatabaseOpenCheck = Future<void> Function(String path);

/// [DatabaseOpenCheck] on a plain native connection with [AppDatabase]'s
/// own migration, for tests; `main` passes drift_flutter's open
/// (`openAppDatabase`), the one the app uses.
Future<void> _opensNatively(String path) async {
  final db = AppDatabase(NativeDatabase(File(path)));
  try {
    await db.customSelect('SELECT 1').get();
  } finally {
    await db.close();
  }
}

/// Run by `main` before the app starts and before the database opens
/// (S03-26 AC7, observation 54). A restore that stopped after its commit
/// point is either finished, with its database checked to open through
/// [opens], or, when it can't be finished, rolled back to the data from
/// before the restore. When neither works, the result is
/// [RecoveryResult.stuck], and the app must not open its data: `main`
/// shows the restore recovery screen instead.
Future<RestoreRecovery> finishPendingRestore(
  Future<Directory> Function() root, {
  DatabaseOpenCheck opens = _opensNatively,
}) async {
  try {
    final folder = await root();
    return await RestoreSwap(folder)
        .recover(opens: () => opens(p.join(folder.path, databaseEntryName)));
  } on Object catch (error) {
    // Not even the marker could be looked for: the data's state is unknown.
    return RestoreRecovery(RecoveryResult.stuck, error);
  }
}

Future<void> _noOpen() async {}

/// What the marker says: the staging folder, and which of the swapped items
/// were in the app's folder when the swap began (null in a marker that
/// doesn't say: it can be finished, but not rolled back).
typedef _Marker = ({String staging, Set<String>? had});

/// The all-or-nothing swap of a restore (S03-26 AC7), in the app's folder
/// [root]:
///
/// 1. the restore unpacks and checks everything in a staging folder, and
///    opens (and so upgrades) its database there (D03-52);
/// 2. [commit] writes [restoreMarkerName], naming that folder and what is
///    in the app's folder now: from here the restore is finished or undone,
///    whatever happens;
/// 3. each of the file store's folders moves in by rename, the device id
///    file moves aside (so the restored database gets a new device id, D4),
///    then the database moves in; what each replaces moves to the staging
///    folder's [replacedFolderName];
/// 4. the restored database is opened, through the open path given to
///    [commit] or [recover];
/// 5. the marker is removed, then (by the caller) the staging folder.
///
/// Each step can be run again: [recover], at the next start, takes up a
/// swap that stopped anywhere in steps 3 to 5. If it can't finish, it moves
/// everything back ([RecoveryResult.rolledBack]); if it can't do that
/// either, the marker stays ([RecoveryResult.stuck]), and the app doesn't
/// open its data (observation 54). With no marker, a staging folder is left
/// over from a restore that never committed, finished or was rolled back,
/// and [cleanUp] deletes it.
class RestoreSwap {
  RestoreSwap(this.root, {SwapStepHook? beforeStep})
    : _beforeStep = beforeStep ?? _noHook;

  final Directory root;
  final SwapStepHook _beforeStep;

  /// Whether the last [commit] or [recover] opened the restored database:
  /// from then on the restore is finished, even if removing the marker
  /// failed (the next start removes it).
  bool get openedRestored => _openedRestored;
  var _openedRestored = false;

  String _at(String name) => p.join(root.path, name);

  File get _marker => File(_at(restoreMarkerName));

  /// What the swap replaces, in the order it does.
  static final _items = [
    ...storedFileFolders,
    FileDeviceIdStore.fileName,
    databaseEntryName,
  ];

  /// Writes the marker for [staging], a folder directly in [root], then
  /// finishes the swap, with [opens] opening the restored database before
  /// the marker goes.
  Future<void> commit(
    Directory staging, {
    Future<void> Function() opens = _noOpen,
  }) async {
    final name = p.basename(staging.path);
    if (!_stagingName.hasMatch(name) ||
        !p.equals(staging.parent.path, root.path)) {
      throw ArgumentError.value(
        staging.path,
        'staging',
        'not a staging folder',
      );
    }
    _openedRestored = false;
    await _beforeStep('write marker');
    final had = [
      for (final item in _items)
        if (await _exists(_at(item))) item,
    ];
    final part = File('${_marker.path}.part');
    await part.writeAsString(
      jsonEncode({'staging': name, 'had': had}),
      flush: true,
    );
    await part.rename(_marker.path);
    await _finish(name, opens);
  }

  /// Whether a committed swap is waiting to be finished.
  Future<bool> get isPending => _marker.exists();

  /// Finishes a committed swap that stopped part way, if there is one, and
  /// returns whether there was. A marker this app didn't write is removed.
  /// [recover] also rolls back when this fails.
  Future<bool> finishPending({Future<void> Function() opens = _noOpen}) async {
    if (!await _marker.exists()) return false;
    final marker = await _readMarker();
    if (marker == null) {
      // Not a marker this app wrote: nothing can be finished from it.
      await _marker.delete();
      return false;
    }
    await _finish(marker.staging, opens);
    return true;
  }

  /// Takes up a committed swap, if there is one (observation 54):
  /// 1. finishes it, and checks with [opens] that the restored database
  ///    opens;
  /// 2. if that fails, moves everything back as it was before the restore,
  ///    once it has found every old item;
  /// 3. if that fails too, leaves the marker and returns
  ///    [RecoveryResult.stuck]: the app must not open its data.
  Future<RestoreRecovery> recover({
    Future<void> Function() opens = _noOpen,
  }) async {
    _openedRestored = false;
    if (!await _marker.exists()) {
      return const RestoreRecovery(RecoveryResult.nothingPending);
    }
    final marker = await _readMarker();
    if (marker == null) {
      // Not a marker this app wrote (it writes them whole, by rename), so
      // no swap of this app's is behind it.
      try {
        await _marker.delete();
      } on FileSystemException {
        // Left; it only holds up the clean-up of staging folders.
      }
      return const RestoreRecovery(RecoveryResult.nothingPending);
    }
    try {
      await _finish(marker.staging, opens);
      return const RestoreRecovery(RecoveryResult.finished);
    } on Object catch (error) {
      if (_openedRestored) {
        // Only the marker is left; the next start removes it.
        return RestoreRecovery(RecoveryResult.finished, error);
      }
      try {
        await _rollBack(marker);
        return RestoreRecovery(RecoveryResult.rolledBack, error);
      } on Object catch (rollBackError) {
        return RestoreRecovery(
          RecoveryResult.stuck,
          'finishing: $error; undoing: $rollBackError',
        );
      }
    }
  }

  Future<_Marker?> _readMarker() async {
    try {
      final json = jsonDecode(await _marker.readAsString());
      if (json case {'staging': final String name}
          when _stagingName.hasMatch(name)) {
        final had = switch (json['had']) {
          final List<Object?> list when list.every(_items.contains) =>
            list.cast<String>().toSet(),
          _ => null,
        };
        return (staging: name, had: had);
      }
    } on FormatException {
      // Unreadable: treated as no marker.
    }
    return null;
  }

  Future<void> _finish(
    String stagingName,
    Future<void> Function() opens,
  ) async {
    _openedRestored = false;
    final staging = _at(stagingName);
    if (!await _exists(staging)) {
      throw FileSystemException('The staging folder is missing', staging);
    }
    for (final folder in storedFileFolders) {
      await _swapIn(staging, folder);
    }
    await _beforeStep('remove ${FileDeviceIdStore.fileName}');
    await _setAside(staging, FileDeviceIdStore.fileName);
    if (await _exists(p.join(staging, databaseEntryName))) {
      await _removeSidecars();
    }
    await _swapIn(staging, databaseEntryName);
    await opens();
    _openedRestored = true;
    await _beforeStep('remove marker');
    if (await _marker.exists()) await _marker.delete();
  }

  /// Removes the database's leftover files beside it, before another
  /// database moves into its place: a stale journal must never be applied
  /// to it.
  Future<void> _removeSidecars() async {
    for (final suffix in _databaseSidecars) {
      final sidecar = _at('$databaseEntryName$suffix');
      if (!await _exists(sidecar)) continue;
      await _beforeStep('remove $databaseEntryName$suffix');
      await deleteEntity(sidecar);
    }
  }

  /// Moves `<staging>/<name>` to `<root>/<name>`, first moving what is
  /// there aside. Run again after a stop, it carries on where it was: the
  /// staged item is gone once it is in place, and a replaced item already
  /// set aside means whatever is now in its place came later (an empty
  /// database opened in between) and goes.
  Future<void> _swapIn(String staging, String name) async {
    final source = p.join(staging, name);
    if (!await _exists(source)) return;
    final target = _at(name);
    if (await _exists(target)) {
      final replaced = p.join(staging, replacedFolderName, name);
      if (await _exists(replaced)) {
        await _beforeStep('delete later $name');
        await deleteEntity(target);
      } else {
        await _beforeStep('move aside $name');
        await Directory(p.dirname(replaced)).create(recursive: true);
        await _move(target, replaced);
      }
    }
    await _beforeStep('move in $name');
    await _move(source, target);
  }

  /// Moves `<root>/<name>` aside with nothing to take its place, into
  /// [replacedFolderName], so a roll back can bring it back.
  Future<void> _setAside(String staging, String name) async {
    final target = _at(name);
    if (!await _exists(target)) return;
    final replaced = p.join(staging, replacedFolderName, name);
    if (await _exists(replaced)) {
      // Set aside already: this one came later.
      await deleteEntity(target);
      return;
    }
    await Directory(p.dirname(replaced)).create(recursive: true);
    await _move(target, replaced);
  }

  /// Where the item [name] from before the restore is now, or null when it
  /// can't be found: set aside in [replacedFolderName], or still in its
  /// place, which it is only while the backup's is still staged (the device
  /// id file has nothing staged).
  Future<String?> _oldItem(String staging, String name) async {
    final replaced = p.join(staging, replacedFolderName, name);
    if (await _exists(replaced)) return replaced;
    final target = _at(name);
    if (!await _exists(target)) return null;
    if (name == FileDeviceIdStore.fileName ||
        await _exists(p.join(staging, name))) {
      return target;
    }
    return null;
  }

  /// Moves everything back as it was before the restore (observation 54).
  /// Each item the marker says was there comes back from
  /// [replacedFolderName] (the database, failing that, is copied from
  /// [beforeRestoreName]), and each of the backup's goes back to the
  /// staging folder. Every old item is found before anything moves: if one
  /// is missing, nothing moves and this throws. Each step can be run again,
  /// and a later [recover] can still finish the swap instead.
  Future<void> _rollBack(_Marker marker) async {
    final had = marker.had;
    if (had == null) {
      throw StateError('The marker does not say what was there');
    }
    final staging = _at(marker.staging);
    if (!await _exists(staging)) {
      throw FileSystemException('The staging folder is missing', staging);
    }
    final copy = _at(beforeRestoreName);
    for (final name in _items) {
      if (!had.contains(name)) continue;
      if (await _oldItem(staging, name) != null) continue;
      if (name == databaseEntryName && await _exists(copy)) continue;
      throw StateError('$name from before the restore is missing');
    }
    for (final name in _items.reversed) {
      final target = _at(name);
      final old = had.contains(name) ? await _oldItem(staging, name) : null;
      if (old == target) continue;
      await _beforeStep('roll back $name');
      if (await _exists(target)) {
        if (name == databaseEntryName) await _removeSidecars();
        final staged = p.join(staging, name);
        if (name == FileDeviceIdStore.fileName || await _exists(staged)) {
          // A device id, or something that came later: nothing to keep.
          await deleteEntity(target);
        } else {
          await _move(target, staged);
        }
      }
      if (old != null) {
        await _move(old, target);
      } else if (had.contains(name)) {
        // Only the database gets here: the copy made before the restore.
        await File(copy).copy(target);
      }
    }
    await _beforeStep('roll back marker');
    await _marker.delete();
  }

  /// Deletes the staging folders in [root] that no restore needs: none
  /// while a swap is pending, and never one named in [keep] (a restore in
  /// progress). Also deletes a half-written database copy.
  Future<void> cleanUp({Set<String> keep = const {}}) async {
    if (await _marker.exists()) return;
    if (!await root.exists()) return;
    await for (final entity in root.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (_stagingName.hasMatch(name) && !keep.contains(name)) {
        await deleteEntity(entity.path);
      }
    }
    await deleteEntity(_at('$beforeRestoreName.part'));
    await deleteEntity(_at('$restoreMarkerName.part'));
  }
}
