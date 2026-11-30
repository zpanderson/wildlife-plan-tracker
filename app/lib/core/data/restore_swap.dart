import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/backup.dart';
import '../domain/stored_files.dart';
import '../platform/device_id_store.dart';

/// The file that says a restore has begun to replace the data (S03-26
/// AC7). While it is there, the next start finishes the swap.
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

/// Finishes a restore that stopped part way through its swap (S03-26 AC7),
/// before the database opens: `main` runs it before the app starts. Renames
/// only, so it is quick; a failure is left for the next start.
Future<void> finishPendingRestore(Future<Directory> Function() root) async {
  try {
    await RestoreSwap(await root()).finishPending();
  } on Object {
    // Tried again at the next start.
  }
}

/// The all-or-nothing swap of a restore (S03-26 AC7), in the app's folder
/// [root]:
///
/// 1. the restore unpacks and checks everything in a staging folder;
/// 2. [commit] writes [restoreMarkerName], naming that folder: from here
///    the restore is finished, whatever happens;
/// 3. each of the file store's folders, then the database, moves in by
///    rename; what it replaces moves to the staging folder's
///    [replacedFolderName]. The device id file is removed, so the restored
///    database always gets a new device id (D4);
/// 4. the marker is removed, then the staging folder.
///
/// Each step can be run again: [finishPending], at the next start, takes
/// up a swap that stopped anywhere in step 3. With no marker, a staging
/// folder is left over from a restore that never committed, and
/// [cleanUp] deletes it.
class RestoreSwap {
  RestoreSwap(this.root, {SwapStepHook? beforeStep})
    : _beforeStep = beforeStep ?? _noHook;

  final Directory root;
  final SwapStepHook _beforeStep;

  String _at(String name) => p.join(root.path, name);

  File get _marker => File(_at(restoreMarkerName));

  /// Writes the marker for [staging], a folder directly in [root], then
  /// finishes the swap.
  Future<void> commit(Directory staging) async {
    final name = p.basename(staging.path);
    if (!_stagingName.hasMatch(name) ||
        !p.equals(staging.parent.path, root.path)) {
      throw ArgumentError.value(
        staging.path,
        'staging',
        'not a staging folder',
      );
    }
    await _beforeStep('write marker');
    final part = File('${_marker.path}.part');
    await part.writeAsString(jsonEncode({'staging': name}), flush: true);
    await part.rename(_marker.path);
    await _finish(name);
  }

  /// Whether a committed swap is waiting to be finished.
  Future<bool> get isPending => _marker.exists();

  /// Finishes a committed swap that stopped part way, if there is one, and
  /// returns whether there was. Run at start, before the database opens.
  Future<bool> finishPending() async {
    if (!await _marker.exists()) return false;
    final name = await _readMarker();
    if (name == null) {
      // Not a marker this app wrote: nothing can be finished from it.
      await _marker.delete();
      return false;
    }
    await _finish(name);
    return true;
  }

  Future<String?> _readMarker() async {
    try {
      final json = jsonDecode(await _marker.readAsString());
      if (json case {'staging': final String name}
          when _stagingName.hasMatch(name)) {
        return name;
      }
    } on FormatException {
      // Unreadable: treated as no marker.
    }
    return null;
  }

  Future<void> _finish(String stagingName) async {
    final staging = _at(stagingName);
    for (final folder in storedFileFolders) {
      await _swapIn(staging, folder);
    }
    await _beforeStep('remove ${FileDeviceIdStore.fileName}');
    await deleteEntity(_at(FileDeviceIdStore.fileName));
    if (await _exists(p.join(staging, databaseEntryName))) {
      for (final suffix in _databaseSidecars) {
        final sidecar = _at('$databaseEntryName$suffix');
        if (!await _exists(sidecar)) continue;
        await _beforeStep('remove $databaseEntryName$suffix');
        await deleteEntity(sidecar);
      }
    }
    await _swapIn(staging, databaseEntryName);
    await _beforeStep('remove marker');
    if (await _marker.exists()) await _marker.delete();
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
