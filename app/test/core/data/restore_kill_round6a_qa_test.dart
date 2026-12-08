// QA, Sprint 3 round 6a: S03-26 AC7, observation 54. The process is
// killed (frozen there: the hook never returns, as a kill leaves the disk)
// at every step of:
// - the swap inside restore;
// - the undo inside restore (the restored database won't open);
// - the start's own finish or undo (a second kill), including between
//   opening the restored database and removing the marker.
// After each, the next start runs twice over (on a fresh copy of the
// frozen state each time): once with an open that works, once with one
// that fails. It must end finished, undone or stuck: never with the marker
// gone and the data a mix. Undone means the phone's rows, files and device
// id file are all back. Stuck means the marker stays (main shows the
// recovery screen, never the app), and a later start with the cause gone
// ends whole.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';

import 'backup_support.dart';

DeviceIdentity _identity(BackupApp app) => DeviceIdentity(
  store: FileDeviceIdStore(() async => app.root),
  settings: LocalSettingsRepository(app.db, clock: () => backupTime),
);

/// What a next start found on disk.
enum _State { old, restored, mixed }

/// A hook that lets [stop] steps pass and freezes at the next one.
class _Freezer {
  _Freezer(this.stop);

  final int stop;
  var _calls = 0;
  final steps = <String>[];
  final frozen = Completer<String>();

  Future<void> call(String step) {
    steps.add(step);
    if (_calls++ == stop) {
      frozen.complete(step);
      return Completer<void>().future; // never comes back
    }
    return Future.value();
  }
}

Future<void> _failingOpen(String path) async =>
    throw StateError('the open fails at this start');

/// Copies the folder [from] to [to], links and all (there are none).
void _copyTree(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync(followLinks: false)) {
    final target = p.join(to.path, p.basename(e.path));
    if (e is Directory) {
      _copyTree(e, Directory(target));
    } else if (e is File) {
      e.copySync(target);
    }
  }
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late File backup;
  late Map<String, List<Map<String, Object?>>> restoredRows;
  late Map<String, List<int>> restoredFiles;
  final opened = <BackupApp>[];

  setUpAll(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s03_26_r6a_kill_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    await source.seed();
    backup = (await source.service().export(localDate: DateTime(2026, 3, 14)))
        .copySync(p.join(tmp.path, 'backup.zip'));
    restoredRows = await source.rows();
    restoredFiles = source.files();
  });

  tearDownAll(() async {
    for (final app in opened) {
      try {
        await app.close();
      } on Object {
        // Closed already.
      }
    }
    await source.close();
    await tmp.delete(recursive: true);
  });

  var phones = 0;

  /// A used phone: its own property, files, person and device id.
  Future<
    (
      BackupApp,
      Map<String, List<Map<String, Object?>>>,
      Map<String, List<int>>,
      String,
    )
  >
  usedPhone() async {
    final app = BackupApp(Directory(p.join(tmp.path, 'phone${phones++}')));
    opened.add(app);
    await app.seed(name: 'Phone Ranch');
    await LocalSettingsRepository(
      app.db,
      clock: () => backupTime,
    ).currentUserId();
    final id = await _identity(app).ensure();
    return (app, await app.rows(), app.files(), id);
  }

  bool markerIn(Directory root) =>
      File(p.join(root.path, restoreMarkerName)).existsSync();

  /// Opens the database on disk in [dir] (only once no marker is left),
  /// and says whether everything is the phone's old data, the restored
  /// data, or a mix.
  Future<(_State, String)> classify(
    Directory dir,
    Map<String, List<Map<String, Object?>>> oldRows,
    Map<String, List<int>> oldFiles,
    String oldId,
  ) async {
    final app = BackupApp(dir);
    try {
      final rows = await app.rows();
      final files = app.files();
      final id = await FileDeviceIdStore(() async => app.root).read();
      final rowsAre = rows.toString() == oldRows.toString()
          ? 'old'
          : rows.toString() == restoredRows.toString()
          ? 'restored'
          : 'other';
      final filesAre = files.toString() == oldFiles.toString()
          ? 'old'
          : files.toString() == restoredFiles.toString()
          ? 'restored'
          : 'other';
      final idIs = id == oldId ? 'old' : (id == null ? 'none' : 'new');
      final what = 'rows $rowsAre, files $filesAre, device id $idIs';
      if (rowsAre == 'old' && filesAre == 'old' && idIs == 'old') {
        return (_State.old, what);
      }
      if (rowsAre == 'restored' && filesAre == 'restored' && idIs != 'old') {
        return (_State.restored, what);
      }
      return (_State.mixed, what);
    } finally {
      await app.close();
    }
  }

  /// The next start on a copy of [frozen] (the app's folder as the kill
  /// left it), with an open that works or fails; then the start after,
  /// with the cause gone, when the first is stuck. Returns what each start
  /// ended as.
  Future<String> nextStarts(
    Directory frozen,
    String name, {
    required bool openFails,
    required Map<String, List<Map<String, Object?>>> oldRows,
    required Map<String, List<int>> oldFiles,
    required String oldId,
    required String reason,
  }) async {
    final dir = Directory(p.join(tmp.path, name));
    _copyTree(frozen, Directory(p.join(dir.path, 'app')));
    final root = Directory(p.join(dir.path, 'app'));
    final recovery = await finishPendingRestore(
      () async => root,
      opens: openFails
          ? _failingOpen
          : (path) async {
              final db = AppDatabase(NativeDatabase(File(path)));
              try {
                await db.customSelect('SELECT 1').get();
              } finally {
                await db.close();
              }
            },
    );
    final why =
        '$reason, next start with the open '
        '${openFails ? 'failing' : 'working'}: ${recovery.result.name}';
    var ended = recovery.result.name;
    if (recovery.result == RecoveryResult.stuck) {
      // main() shows the recovery screen; the app never opens its data.
      expect(markerIn(root), isTrue, reason: why);
      final again = await finishPendingRestore(() async => root);
      ended = '$ended, then ${again.result.name}';
      expect(
        again.result,
        isNot(RecoveryResult.stuck),
        reason: '$why: Try again, with the cause gone',
      );
    }
    expect(markerIn(root), isFalse, reason: why);
    final (state, what) = await classify(dir, oldRows, oldFiles, oldId);
    expect(state, isNot(_State.mixed), reason: '$why: $what');
    switch (recovery.result) {
      case RecoveryResult.rolledBack:
        expect(state, _State.old, reason: '$why: $what');
      case RecoveryResult.finished:
        expect(state, _State.restored, reason: '$why: $what');
      case RecoveryResult.nothingPending || RecoveryResult.stuck:
        break;
    }
    // The start's clean-up leaves nothing of the restore behind.
    final next = BackupApp(dir);
    await next.service().cleanUp();
    expect(next.leftovers(), isEmpty, reason: why);
    await next.close();
    return '$ended (${state.name})';
  }

  /// Runs a restore on a fresh used phone, frozen at its [stop]th step.
  /// [openFails]: the restored database won't open in this restore (both
  /// tries), so restore undoes the swap. Returns the step it froze at
  /// (null when it ran to the end), the phone and its old data.
  Future<
    (
      String?,
      BackupApp,
      Map<String, List<Map<String, Object?>>>,
      Map<String, List<int>>,
      String,
      List<String>,
    )
  >
  frozenRestore(int stop, {required bool openFails}) async {
    final (app, oldRows, oldFiles, oldId) = await usedPhone();
    final freezer = _Freezer(stop);
    var opens = 0;
    final service = app.service(
      beforeSwapStep: freezer.call,
      afterRestore: () async => _identity(app).renew(),
      beforeReopen: () async {
        if (openFails && ++opens <= 2) throw StateError('migration failed');
      },
    );
    final prepared = await service.prepareRestore(backup);
    final step = await Future.any<String?>([
      freezer.frozen.future,
      service.restore(prepared).then((_) => null, onError: (_) => null),
    ]);
    return (step, app, oldRows, oldFiles, oldId, freezer.steps);
  }

  test('QA S03-26 AC7 observation 54: killed at every step of the swap '
      'inside restore, the next start (open working or failing) ends '
      'finished, undone or stuck, never on a mix; undone brings back the '
      'device id file', () async {
    final seen = <String, List<String>>{};
    for (var stop = 0; ; stop++) {
      final (step, app, oldRows, oldFiles, oldId, _) = await frozenRestore(
        stop,
        openFails: false,
      );
      if (step == null) break;
      for (final openFails in [false, true]) {
        final ended = await nextStarts(
          app.root,
          'swap$stop-$openFails',
          openFails: openFails,
          oldRows: oldRows,
          oldFiles: oldFiles,
          oldId: oldId,
          reason: 'killed at "$step"',
        );
        (seen[step] ??= []).add(ended);
      }
    }
    // ignore: avoid_print
    print('QA swap kills: $seen');
    expect(seen.keys, [
      'write marker',
      'move aside documents',
      'move in documents',
      'move aside photos',
      'move in photos',
      // S06-1 (2026-12-08): built reports' folder. The phone has none yet,
      // so nothing is moved aside.
      'move in reports',
      'remove device_id',
      'move aside $databaseEntryName',
      'move in $databaseEntryName',
      'remove marker',
    ]);
    // Killed before the marker: nothing was pending; after it, a working
    // open finishes and a failing one undoes.
    expect(seen['write marker'], [
      'nothingPending (old)',
      'nothingPending (old)',
    ]);
    for (final step in seen.keys.skip(1)) {
      expect(seen[step], [
        'finished (restored)',
        'rolledBack (old)',
      ], reason: step);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('QA S03-26 AC7 observation 54: killed at every step of the undo '
      'inside restore (the restored database wouldn\'t open), the next start '
      'ends finished, undone or stuck, never on a mix', () async {
    final seen = <String, List<String>>{};
    List<String>? all;
    for (var stop = 0; ; stop++) {
      final (step, app, oldRows, oldFiles, oldId, steps) = await frozenRestore(
        stop,
        openFails: true,
      );
      if (step == null) {
        all = steps;
        // Not frozen: the restore was undone, and said so truly.
        final (state, what) = await classify(app.dir, oldRows, oldFiles, oldId);
        expect(state, _State.old, reason: what);
        break;
      }
      for (final openFails in [false, true]) {
        final ended = await nextStarts(
          app.root,
          'undo$stop-$openFails',
          openFails: openFails,
          oldRows: oldRows,
          oldFiles: oldFiles,
          oldId: oldId,
          reason: 'killed at step $stop "$step"',
        );
        seen['$stop $step'] = [...?seen['$stop $step'], ended];
      }
    }
    // ignore: avoid_print
    print('QA undo kills: steps $all\n$seen');
    // The undo's own steps were among those killed at.
    expect(all, contains('roll back $databaseEntryName'));
    expect(all, contains('roll back device_id'));
    expect(all, contains('roll back documents'));
    expect(all, contains('roll back marker'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('QA S03-26 AC7 observation 54: killed halfway through an undo step '
      '(the backup\'s item already back in staging, the phone\'s not yet '
      'back; or the new device id deleted, the old not yet back), the next '
      'start ends finished or undone, never on a mix', () async {
    final seen = <String, List<String>>{};
    for (final name in [
      databaseEntryName,
      'device_id',
      'photos',
      'documents',
    ]) {
      final (app, oldRows, oldFiles, oldId) = await usedPhone();
      final frozen = Completer<void>();
      late Directory staging;
      var opens = 0;
      final service = app.service(
        beforeReopen: () async {
          if (++opens <= 2) throw StateError('migration failed');
        },
        beforeSwapStep: (step) async {
          if (step != 'roll back $name') return;
          // The step's first half, as _rollBack does it, then the kill.
          final target = p.join(app.root.path, name);
          if (name == 'device_id') {
            if (File(target).existsSync()) File(target).deleteSync();
          } else if (FileSystemEntity.isDirectorySync(target)) {
            Directory(target).renameSync(p.join(staging.path, name));
          } else {
            File(target).renameSync(p.join(staging.path, name));
          }
          frozen.complete();
          await Completer<void>().future;
        },
      );
      final prepared = await service.prepareRestore(backup);
      staging = prepared.staging;
      unawaited(service.restore(prepared));
      await frozen.future;
      for (final openFails in [false, true]) {
        (seen[name] ??= []).add(
          await nextStarts(
            app.root,
            'half-$name-$openFails',
            openFails: openFails,
            oldRows: oldRows,
            oldFiles: oldFiles,
            oldId: oldId,
            reason: 'killed halfway through "roll back $name"',
          ),
        );
      }
    }
    for (final name in seen.keys) {
      expect(seen[name], [
        'finished (restored)',
        'rolledBack (old)',
      ], reason: name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('QA S03-26 AC7 (observation 70, as it is now): when only removing the '
      'marker fails, the restore counts as done and the app runs with the '
      'marker still there; a next start whose open fails then undoes it, '
      'and what was saved in between is lost', () async {
    final (app, oldRows, oldFiles, oldId) = await usedPhone();
    final service = app.service(
      afterRestore: () async => _identity(app).renew(),
      beforeSwapStep: (step) async {
        if (step == 'remove marker') {
          throw const FileSystemException('the marker could not be deleted');
        }
      },
    );
    // "Backup restored": no error reaches the screen.
    await service.restore(await service.prepareRestore(backup));
    expect(markerIn(app.root), isTrue);
    expect(await app.rows(), isNot(oldRows));
    final renewed = await FileDeviceIdStore(() async => app.root).read();
    expect(renewed, isNotNull);
    expect(renewed, isNot(oldId));
    // The user works on the restored data in this session.
    await app.db.customStatement(
      "UPDATE properties SET name = 'Saved after the restore'",
    );
    await app.close();

    // The next start, whose open fails once: the restore is undone, and
    // the work saved after it with it.
    final recovery = await finishPendingRestore(
      () async => app.root,
      opens: _failingOpen,
    );
    expect(recovery.result, RecoveryResult.rolledBack);
    final after = BackupApp(app.dir);
    opened.add(after);
    final names = [
      for (final row in (await after.rows())['properties']!) row['name'],
    ];
    expect(names, isNot(contains('Saved after the restore')));
    expect(await after.rows(), oldRows);
    expect(after.files(), oldFiles);
  });

  test('QA S03-26 AC7 (observation 70, as it is now): the same, with a next '
      'start whose open works: the restore is finished again, the work is '
      'kept, and the device id made after the restore is deleted, so a '
      'third one is made', () async {
    final (app, _, _, oldId) = await usedPhone();
    final service = app.service(
      afterRestore: () async => _identity(app).renew(),
      beforeSwapStep: (step) async {
        if (step == 'remove marker') {
          throw const FileSystemException('the marker could not be deleted');
        }
      },
    );
    await service.restore(await service.prepareRestore(backup));
    final renewed = await FileDeviceIdStore(() async => app.root).read();
    await app.db.customStatement(
      "UPDATE properties SET name = 'Saved after the restore'",
    );
    await app.close();
    final recovery = await finishPendingRestore(() async => app.root);
    expect(recovery.result, RecoveryResult.finished);
    expect(markerIn(app.root), isFalse);
    final after = BackupApp(app.dir);
    opened.add(after);
    expect(
      (await after.rows())['properties']!.map((r) => r['name']),
      contains('Saved after the restore'),
    );
    expect(await FileDeviceIdStore(() async => app.root).read(), isNull);
    expect(renewed, isNot(oldId));
  });

  test('QA S03-26 AC7 observation 54: a second kill, inside the start\'s own '
      'finish or undo (between opening the restored database and removing '
      'the marker included), and the start after that still ends finished, '
      'undone or stuck, never on a mix', () async {
    final seen = <String, String>{};
    for (final first in [
      'move in documents',
      'move in photos',
      'move in $databaseEntryName',
      'remove marker',
    ]) {
      // The restore, killed at [first].
      final (app, oldRows, oldFiles, oldId) = await usedPhone();
      final killRestore = Completer<void>();
      final service = app.service(
        beforeSwapStep: (step) {
          if (step == first) {
            killRestore.complete();
            return Completer<void>().future;
          }
          return Future.value();
        },
      );
      final prepared = await service.prepareRestore(backup);
      unawaited(service.restore(prepared));
      await killRestore.future;
      final killedAt = Directory(p.join(tmp.path, 'k-${phones++}'));
      _copyTree(app.root, killedAt);

      for (final startOpenFails in [false, true]) {
        for (var stop = 0; ; stop++) {
          // The first start, on a copy, killed at its [stop]th step.
          final start1 = Directory(p.join(tmp.path, 's1-${phones++}', 'app'));
          _copyTree(killedAt, start1);
          final freezer = _Freezer(stop);
          final run = RestoreSwap(start1, beforeStep: freezer.call).recover(
            opens: startOpenFails
                ? () => _failingOpen('')
                : () async {
                    final db = AppDatabase(
                      NativeDatabase(
                        File(p.join(start1.path, databaseEntryName)),
                      ),
                    );
                    try {
                      await db.customSelect('SELECT 1').get();
                    } finally {
                      await db.close();
                    }
                  },
          );
          final step = await Future.any<String?>([
            freezer.frozen.future,
            run.then((_) => null),
          ]);
          if (step == null) break;
          for (final openFails in [false, true]) {
            final reason =
                'restore killed at "$first", first start (open '
                '${startOpenFails ? 'failing' : 'working'}) killed at '
                '"$step"';
            seen['$reason, second start open '
                '${openFails ? 'failing' : 'working'}'] = await nextStarts(
              start1,
              's2-${phones++}',
              openFails: openFails,
              oldRows: oldRows,
              oldFiles: oldFiles,
              oldId: oldId,
              reason: reason,
            );
          }
        }
      }
    }
    // ignore: avoid_print
    print(
      'QA second kills:\n${seen.entries.map((e) => '${e.key}: ${e.value}').join('\n')}',
    );
    // The kill between opening the restored database and removing the
    // marker, at the start, was among them.
    expect(
      seen.keys.where((k) => k.contains('working) killed at "remove marker"')),
      isNotEmpty,
    );
    expect(
      seen.keys.where((k) => k.contains('killed at "roll back device_id"')),
      isNotEmpty,
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
