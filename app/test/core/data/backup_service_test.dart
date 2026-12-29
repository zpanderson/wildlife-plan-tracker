import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/report_build_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_archive.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import '../../support/report_build_fakes.dart';
import '../../support/report_rows.dart';
import 'backup_support.dart';
import 'data_test_helpers.dart';

Matcher _refused(BackupProblem problem) => throwsA(
  isA<BackupException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  // Each test opens two apps' databases, and reopens them, on purpose.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late BackupApp target;
  late File backup;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s03_26_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    target = BackupApp(Directory(p.join(tmp.path, 'target')));
    await source.seed();
    backup = await source.service().export(localDate: DateTime(2026, 3, 14));
  });

  tearDown(() async {
    await source.close();
    await target.close();
    await tmp.delete(recursive: true);
  });

  group('S03-26 AC3: export', () {
    test('S03-26 AC3: the zip is named for the local date, in the cache '
        'folder, and holds the manifest first, the database and every '
        'stored file', () async {
      expect(
        backup.path,
        p.join(
          source.cache.path,
          'wildlife-plan-tracker-backup-2026-03-14.zip',
        ),
      );
      final names = [for (final (name, _) in zipEntries(backup)) name];
      expect(names.first, manifestEntryName);
      expect(names[1], databaseEntryName);
      expect(names.skip(2).toSet(), source.files().keys.toSet());
      expect(source.files(), hasLength(4));
      // Only the zip is left in the cache folder.
      expect(
        [for (final e in source.cache.listSync()) p.basename(e.path)],
        [p.basename(backup.path)],
      );
    });

    test('S03-26 AC3: the database copy is made with VACUUM INTO: a whole '
        'database, not the open file', () async {
      final db = zipEntries(backup)
          .firstWhere((e) => e.$1 == databaseEntryName)
          .$2;
      expect(ascii.decode(db.sublist(0, 15)), 'SQLite format 3');
    });

    test('S03-26 AC3: a file under the store folders that the store would '
        'not build, and a link, are left out', () async {
      final property = Directory(p.join(source.root.path, 'documents'))
          .listSync()
          .whereType<Directory>()
          .first;
      File(p.join(property.path, 'notes.txt')).writeAsStringSync('x');
      Link(p.join(property.path, '11111111-2222-4333-8444-555555555555.pdf'))
          .createSync('/etc/hostname');
      final again = await source.service().export(
        localDate: DateTime(2026, 3, 15),
      );
      final names = [for (final (name, _) in zipEntries(again)) name];
      expect(names.where((n) => n.endsWith('notes.txt')), isEmpty);
      expect(names.where((n) => n.contains('11111111-2222')), isEmpty);
      expect(names, hasLength(6));
    });

    test('S03-26 AC3: data over the size limit is refused before anything '
        'is written', () async {
      await source.service().cleanUp();
      expect(source.cache.listSync(), isEmpty);
      await expectLater(
        source
            .service(sizeLimit: 1000)
            .export(localDate: DateTime(2026, 3, 14)),
        _refused(BackupProblem.exportTooLarge),
      );
      expect(source.cache.listSync(), isEmpty);
    });

    test('S03-26 AC3: a failed export deletes its partial zip', () async {
      await source.service().cleanUp();
      final failing = _FailingArchive();
      await expectLater(
        source
            .service(archive: failing)
            .export(localDate: DateTime(2026, 3, 14)),
        _refused(BackupProblem.exportFailed),
      );
      expect(failing.wrotePartial, isTrue);
      expect(source.cache.listSync(), isEmpty);
    });

    test('S03-26: earlier exports are deleted at the next export and at '
        'start', () async {
      final earlier = await source.service().export(
        localDate: DateTime(2026, 3, 10),
      );
      expect(backup.existsSync(), isFalse);
      expect(earlier.existsSync(), isTrue);
      File(p.join(source.cache.path, 'other.zip')).writeAsStringSync('x');
      await source.service().cleanUp();
      expect(earlier.existsSync(), isFalse);
      expect(File(p.join(source.cache.path, 'other.zip')).existsSync(), isTrue);
    });
  });

  group('S03-26 AC4: the manifest and the round trip', () {
    test('S03-26 AC4: manifest.json has format 1, createdAt in UTC, the '
        "schema version, and each file's path, size and SHA-256", () async {
      final entries = {for (final (n, d) in zipEntries(backup)) n: d};
      final manifest = BackupManifest.parse(
        utf8.decode(entries[manifestEntryName]!),
      );
      expect(manifest.format, 1);
      expect(manifest.createdAt, backupTime);
      expect(manifest.schemaVersion, source.db.schemaVersion);
      expect(
        manifest.files.map((f) => f.path).toSet(),
        entries.keys.toSet()..remove(manifestEntryName),
      );
      for (final file in manifest.files) {
        expect(file.size, entries[file.path]!.length, reason: file.path);
      }
      final text = utf8.decode(entries[manifestEntryName]!);
      expect(text, contains('"createdAt": "2026-03-14T20:42:00.000Z"'));
    });

    test('S03-26 AC4: exporting a fixture and restoring it into an empty '
        'app folder gives the same rows, value for value, and the same '
        'files, byte for byte', () async {
      final rows = await source.rows();
      expect(rows['properties'], hasLength(1));
      expect(rows['log_entries'], hasLength(2));
      expect(rows['documents'], hasLength(2));
      expect(rows['changes'], isNotEmpty);
      final files = source.files();
      final service = target.service();
      final prepared = await service.prepareRestore(backup);
      await service.restore(prepared);
      expect(await target.rows(), rows);
      expect(target.files(), files);
      expect(target.leftovers(), isEmpty);
    });
  });

  group('S03-26 AC5: a refused backup changes nothing', () {
    late Map<String, List<Map<String, Object?>>> rowsBefore;
    late Map<String, List<int>> filesBefore;

    setUp(() async {
      await target.seed(name: 'Phone Ranch');
      rowsBefore = await target.rows();
      filesBefore = target.files();
    });

    Future<void> expectRefused(
      File zip,
      BackupProblem problem, {
      int sizeLimit = backupSizeLimit,
    }) async {
      await expectLater(
        target.service(sizeLimit: sizeLimit).prepareRestore(zip),
        _refused(problem),
      );
      expect(await target.rows(), rowsBefore);
      expect(target.files(), filesBefore);
      expect(target.leftovers(), isEmpty);
      expect(
        File(p.join(target.root.path, beforeRestoreName)).existsSync(),
        isFalse,
      );
    }

    String at(String name) => p.join(tmp.path, name);

    test('S03-26 AC5: not a zip, or no manifest or no database, is not a '
        'backup', () async {
      await expectRefused(
        File(at('text.zip'))..writeAsStringSync('hello'),
        BackupProblem.notBackup,
      );
      await expectRefused(File(at('missing.zip')), BackupProblem.notBackup);
      await expectRefused(
        editBackup(
          backup,
          at('no-manifest.zip'),
          edit: (e) => e.removeWhere((x) => x.$1 == manifestEntryName),
        ),
        BackupProblem.notBackup,
      );
      await expectRefused(
        editBackup(
          backup,
          at('no-db.zip'),
          edit: (e) => e.removeWhere((x) => x.$1 == databaseEntryName),
        ),
        BackupProblem.notBackup,
      );
      await expectRefused(
        writeZip(at('photos.zip'), [
          ArchiveFile.string('holiday/IMG_0001.jpg', 'jpeg'),
        ]),
        BackupProblem.notBackup,
      );
    });

    test('S03-26 AC5: an entry named with "..", an absolute path, a '
        'backslash, or a path the store would not build is damaged or '
        'unsafe, and nothing is written outside', () async {
      for (final name in [
        '../escaped.txt',
        'documents/../../escaped.txt',
        '/tmp/s03_26_escaped.txt',
        'notes.txt',
        'documents/x/y.pdf',
      ]) {
        await expectRefused(
          editBackup(
            backup,
            at('bad.zip'),
            edit: (e) => e.add((name, utf8.encode('evil'))),
            rehash: true,
          ),
          BackupProblem.damaged,
        );
      }
      expect(File(at('escaped.txt')).existsSync(), isFalse);
      expect(
        File(p.join(target.dir.path, 'escaped.txt')).existsSync(),
        isFalse,
      );
      expect(File('/tmp/s03_26_escaped.txt').existsSync(), isFalse);
      // A backslash: the zip encoder writes "/", so the name is patched in
      // the zip's bytes.
      final path = zipEntries(backup)
          .map((e) => e.$1)
          .firstWhere((n) => n.startsWith('documents/'));
      final zip = editBackup(backup, at('backslash.zip'));
      patchBytes(zip, path, path.replaceFirst('/', r'\'));
      await expectRefused(zip, BackupProblem.damaged);
    });

    test('S03-26 AC5: an entry that is a link is refused, and nothing is '
        'unpacked', () async {
      final name = zipEntries(backup)
          .map((e) => e.$1)
          .firstWhere((n) => n.startsWith('photos/'));
      final zip = writeZip(at('link.zip'), [
        for (final (n, d) in zipEntries(backup))
          if (n == name)
            ArchiveFile.symlink(n, '/etc/passwd')
          else
            ArchiveFile.bytes(n, d),
      ]);
      final listed = await const ZipBackupArchive().list(zip);
      expect(listed.firstWhere((e) => e.name == name).type, ZipEntryType.link);
      await expectRefused(zip, BackupProblem.damaged);
    });

    test('S03-26 AC5: a duplicate entry is refused', () async {
      final entries = zipEntries(backup);
      final doc = entries.firstWhere((e) => e.$1.startsWith('documents/'));
      final zip = writeZip(at('twice.zip'), [
        for (final (n, d) in entries) ArchiveFile.bytes(n, d),
        ArchiveFile.bytes(doc.$1, utf8.encode('other content')),
      ]);
      final listed = await const ZipBackupArchive().list(zip);
      expect(listed.where((e) => e.name == doc.$1), hasLength(2));
      await expectRefused(zip, BackupProblem.damaged);
    });

    test('S03-26 AC5: a file whose size or SHA-256 differs from the '
        'manifest is damaged', () async {
      String docPath(List<(String, List<int>)> e) =>
          e.firstWhere((x) => x.$1.startsWith('documents/')).$1;
      await expectRefused(
        editBackup(
          backup,
          at('size.zip'),
          edit: (e) {
            final i = e.indexWhere((x) => x.$1 == docPath(e));
            e[i] = (e[i].$1, Uint8List.fromList([...e[i].$2, 33]));
          },
        ),
        BackupProblem.damaged,
      );
      await expectRefused(
        editBackup(
          backup,
          at('hash.zip'),
          edit: (e) {
            final i = e.indexWhere((x) => x.$1 == docPath(e));
            final bytes = [...e[i].$2];
            bytes[0] ^= 0xff;
            e[i] = (e[i].$1, Uint8List.fromList(bytes));
          },
        ),
        BackupProblem.damaged,
      );
    });

    test('S03-26 AC5: a database that fails PRAGMA integrity_check, or '
        'is not a database, is damaged', () async {
      Uint8List corrupt(Uint8List db) {
        final bytes = Uint8List.fromList(db);
        // Page 2 onwards: the tables' pages, scrambled.
        for (var i = 4096; i < bytes.length; i += 7) {
          bytes[i] ^= 0x5a;
        }
        return bytes;
      }

      for (final (label, change) in [
        ('scrambled', corrupt),
        ('text', (Uint8List _) => Uint8List.fromList(utf8.encode('no db'))),
      ]) {
        await expectRefused(
          editBackup(
            backup,
            at('$label.zip'),
            edit: (e) {
              final i = e.indexWhere((x) => x.$1 == databaseEntryName);
              e[i] = (databaseEntryName, change(e[i].$2));
            },
            rehash: true,
          ),
          BackupProblem.damaged,
        );
      }
    });

    test('S03-26 AC5: a database from a newer schema version, by the '
        'manifest or by the file, is from a newer app', () async {
      await expectRefused(
        editBackup(
          backup,
          at('newer-manifest.zip'),
          // S04-2: app is 4. S05-1 (2026-12-05): app is 5, so 6 is newer.
          // S06-1 (2026-12-08): app is 6, so 7 is newer. S07-1 (2026-12-12): app
          // is 7, so 8 is newer. S17-1 (2026-12-29): app is 10, so 11 is.
          manifest: (m) => {...m, 'schemaVersion': 11},
        ),
        BackupProblem.newerVersion,
      );
      // user_version is the 4 bytes at offset 60 of the header.
      await expectRefused(
        editBackup(
          backup,
          at('newer-file.zip'),
          edit: (e) {
            final i = e.indexWhere((x) => x.$1 == databaseEntryName);
            final bytes = Uint8List.fromList(e[i].$2);
            // S04-2: app is 4. S05-1 (2026-12-05): app is 5. S06-1
            // (2026-12-08): app is 6. S07-1 (2026-12-12): app is 7. S10-1
            // (2026-12-22): app is 8. S17-1 (2026-12-29): app is 10.
            bytes.setRange(60, 64, [0, 0, 0, 11]);
            e[i] = (databaseEntryName, bytes);
          },
          rehash: true,
        ),
        BackupProblem.newerVersion,
      );
    });

    test('S03-26 AC5: a manifest with an unknown format is refused', () async {
      await expectRefused(
        editBackup(
          backup,
          at('format2.zip'),
          manifest: (m) => {...m, 'format': 2},
        ),
        BackupProblem.newerVersion,
      );
      await expectRefused(
        editBackup(
          backup,
          at('format-x.zip'),
          manifest: (m) => {...m, 'format': 'x'},
        ),
        BackupProblem.damaged,
      );
    });

    test('S03-26 AC5: a zip, or its unpacked contents, over the size limit '
        'is too large', () async {
      final zipSize = backup.lengthSync();
      await expectRefused(
        backup,
        BackupProblem.tooLarge,
        sizeLimit: zipSize - 1,
      );
      final unpacked = zipEntries(backup).fold(0, (n, e) => n + e.$2.length);
      expect(unpacked, greaterThan(zipSize));
      await expectRefused(
        backup,
        BackupProblem.tooLarge,
        sizeLimit: zipSize + 1,
      );
    });

    test('S03-26 AC5: less free space than the unpacked contents need is '
        'refused', () async {
      target.disk.free = 1000;
      await expectRefused(backup, BackupProblem.noSpace);
      target.disk.free = 1 << 40;
      final prepared = await target.service().prepareRestore(backup);
      await target.service().discard(prepared);
    });

    test('S03-26 AC5: "No space left on device" while unpacking is the '
        'free-space refusal', () async {
      await expectLater(
        target.service(archive: _NoSpaceArchive()).prepareRestore(backup),
        _refused(BackupProblem.noSpace),
      );
      expect(await target.rows(), rowsBefore);
      expect(target.leftovers(), isEmpty);
    });
  });

  group('S03-26 AC6: replace', () {
    test('S03-26 AC6: Cancel (discard) changes nothing and removes the '
        'staging folder', () async {
      await target.seed(name: 'Phone Ranch');
      final rows = await target.rows();
      final service = target.service();
      final prepared = await service.prepareRestore(backup);
      expect(prepared.createdAt, backupTime);
      expect(target.leftovers(), [p.basename(prepared.staging.path)]);
      await service.discard(prepared);
      expect(target.leftovers(), isEmpty);
      expect(await target.rows(), rows);
    });

    test('S03-26 AC6: Replace keeps the replaced database as '
        'before-restore.bak (the newest only), replaces the database and '
        'the files, opens the database again and runs the after-restore '
        'step', () async {
      await target.seed(name: 'Phone Ranch');
      final before = await target.rows();
      final service = target.service();
      await service.restore(await service.prepareRestore(backup));
      expect(target.reopened, 1);
      expect(target.afterRestoreCalls, 1);
      expect(await target.rows(), await source.rows());
      expect(target.files(), source.files());
      final bak = File(p.join(target.root.path, beforeRestoreName));
      final old = AppDatabase(NativeDatabase(bak));
      expect(await rowsOf(old), before);
      await old.close();

      // A second restore keeps only the newest copy: the first restore's.
      final restored = await target.rows();
      await service.restore(await service.prepareRestore(backup));
      final newest = AppDatabase(NativeDatabase(bak));
      expect(await rowsOf(newest), restored);
      await newest.close();
      expect(
        target.root.listSync().where(
          (e) => p.basename(e.path).contains('before-restore'),
        ),
        hasLength(1),
      );
      expect(target.leftovers(), isEmpty);
    });

    test('S03-26 AC6: the restore makes a new device id, whatever the '
        'backup holds, even a backup from this phone', () async {
      final ids = FileDeviceIdStore(() async => target.root);
      LocalSettingsRepository settings() =>
          LocalSettingsRepository(target.db, clock: () => backupTime);
      DeviceIdentity identity() =>
          DeviceIdentity(store: ids, settings: settings());
      await target.seed(name: 'Phone Ranch');
      final first = await identity().ensure();
      // A backup made on this same phone holds this phone's id.
      final own = await target.service().export(
        localDate: DateTime(2026, 3, 14),
      );
      final service = target.service(
        afterRestore: () async => identity().renew(),
      );
      await service.restore(await service.prepareRestore(own));
      final second = await ids.read();
      expect(second, isNot(first));
      expect(await settings().getValue(SettingKeys.deviceId), second);
      expect(await identity().ensure(), second);
    });

    test('S03-26 AC6: without the after-restore step (it failed), the '
        'device id is still renewed at the next start: the swap removed '
        'its file', () async {
      final ids = FileDeviceIdStore(() async => target.root);
      final first = await DeviceIdentity(
        store: ids,
        settings: LocalSettingsRepository(target.db, clock: () => backupTime),
      ).ensure();
      final own = await target.service().export(
        localDate: DateTime(2026, 3, 14),
      );
      final service = target.service(
        afterRestore: () async => throw StateError('failed'),
      );
      await service.restore(await service.prepareRestore(own));
      expect(await ids.read(), isNull);
      final next = await DeviceIdentity(
        store: ids,
        settings: LocalSettingsRepository(target.db, clock: () => backupTime),
      ).ensure();
      expect(next, isNot(first));
    });
  });

  group('S03-26 AC7: a stopped restore', () {
    test('S03-26 AC7: a failure before the swap commits leaves the data as '
        'it was, the database open, and no staging folder', () async {
      await target.seed(name: 'Phone Ranch');
      final rows = await target.rows();
      final files = target.files();
      final service = target.service(
        beforeSwapStep: (step) async {
          if (step == 'write marker') throw const FileSystemException('x');
        },
      );
      await expectLater(
        service.restore(await service.prepareRestore(backup)),
        _refused(BackupProblem.restoreFailed),
      );
      expect(target.reopened, 1);
      expect(await target.rows(), rows);
      expect(target.files(), files);
      expect(target.leftovers(), isEmpty);
    });

    test('S03-26 AC7: a failure after the swap commits is finished at once '
        'when it can be', () async {
      await target.seed(name: 'Phone Ranch');
      var failed = false;
      final service = target.service(
        beforeSwapStep: (step) async {
          if (step == 'move in photos' && !failed) {
            failed = true;
            throw const FileSystemException('x');
          }
        },
      );
      await service.restore(await service.prepareRestore(backup));
      expect(failed, isTrue);
      expect(await target.rows(), await source.rows());
      expect(target.files(), source.files());
      expect(target.leftovers(), isEmpty);
    });

    test('S03-26 AC7: stopped before each move and before the database '
        'swap, the next start finds the data from before or the restored '
        'data, complete, never a mix, and no staging folder', () async {
      final restoredRows = await source.rows();
      final restoredFiles = source.files();
      final steps = <String>[];
      for (var stop = 0; ; stop++) {
        final app = BackupApp(Directory(p.join(tmp.path, 'stop$stop')));
        await app.seed(name: 'Phone Ranch');
        await DeviceIdentity(
          store: FileDeviceIdStore(() async => app.root),
          settings: LocalSettingsRepository(app.db, clock: () => backupTime),
        ).ensure();
        final beforeRows = await app.rows();
        final beforeFiles = app.files();
        final prepared = await app.service().prepareRestore(backup);
        // What restore does before the swap.
        await app.db.close();
        var calls = 0;
        String? stoppedAt;
        final swap = RestoreSwap(
          app.root,
          beforeStep: (step) async {
            if (calls++ == stop) {
              stoppedAt = step;
              throw const FileSystemException('stopped');
            }
          },
        );
        try {
          await swap.commit(prepared.staging);
        } on FileSystemException {
          // The phone stopped here.
        }
        // The next start.
        await finishPendingRestore(() async => app.root);
        app.db = app.open();
        await app.service().cleanUp();
        final rows = await app.rows();
        final files = app.files();
        if (stoppedAt == null || steps.contains('write marker')) {
          expect(rows, restoredRows, reason: 'stopped at $stoppedAt');
          expect(files, restoredFiles, reason: 'stopped at $stoppedAt');
          expect(
            File(p.join(app.root.path, FileDeviceIdStore.fileName))
                .existsSync(),
            isFalse,
          );
        } else {
          expect(rows, beforeRows, reason: 'stopped at $stoppedAt');
          expect(files, beforeFiles, reason: 'stopped at $stoppedAt');
        }
        expect(app.leftovers(), isEmpty, reason: 'stopped at $stoppedAt');
        await app.close();
        if (stoppedAt == null) break;
        steps.add(stoppedAt!);
      }
      expect(steps, [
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
    });

    test('S03-26 AC7: an empty database opened between a stop and the next '
        'start goes, and the restored one takes its place', () async {
      await target.seed(name: 'Phone Ranch');
      final prepared = await target.service().prepareRestore(backup);
      await target.db.close();
      try {
        await RestoreSwap(
          target.root,
          beforeStep: (step) async {
            if (step == 'move in $databaseEntryName') {
              throw const FileSystemException('stopped');
            }
          },
        ).commit(prepared.staging);
      } on FileSystemException {
        // Stopped with the old database moved aside.
      }
      expect(target.databaseFile.existsSync(), isFalse);
      // The app opened anyway (finishing failed): an empty database.
      target.db = target.open();
      await target.db.customSelect('SELECT 1').get();
      await target.db.close();
      await finishPendingRestore(() async => target.root);
      target.db = target.open();
      expect(await target.rows(), await source.rows());
    });
  });

  group('S03-26: the start-up sweep and a restore never overlap', () {
    test('S03-26: unpacking waits for a sweep that holds the lock, and the '
        'sweep holds it', () async {
      final data = TestData(target.db);
      final sweep = FileSweep(
        store: target.store,
        documents: data.documents,
        planDocuments: data.planDocuments,
        clock: () => backupTime,
        lock: target.lock,
      );
      final release = Completer<void>();
      final archive = _RecordingArchive();
      // The sweep is running.
      final held = target.lock.run(() => release.future);
      final swept = sweep.run();
      final prepared = target.service(archive: archive).prepareRestore(backup);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(archive.calls, isEmpty);
      release.complete();
      await held;
      await swept;
      final restore = await prepared;
      expect(archive.calls, ['list', 'read', 'extract']);
      await target.service().discard(restore);
    });

    test('S03-26: each restore unpacks into a fresh staging folder', () async {
      final service = target.service();
      final a = await service.prepareRestore(backup);
      final b = await service.prepareRestore(backup);
      expect(a.staging.path, isNot(b.staging.path));
      // A start's clean-up leaves the restores waiting for an answer.
      await service.cleanUp();
      expect(a.staging.existsSync(), isTrue);
      expect(b.staging.existsSync(), isTrue);
      await service.discard(a);
      await service.discard(b);
      // A staging folder from a restore that never committed goes at the
      // next start.
      final stale = Directory(p.join(target.root.path, 'restore-staging-old'))
        ..createSync();
      File(p.join(stale.path, databaseEntryName)).writeAsStringSync('x');
      await target.service().cleanUp();
      expect(stale.existsSync(), isFalse);
    });
  });

  group('S06-1 AC7: a built report in a backup', () {
    test("S06-1 AC7: the export holds a built report's file under "
        'reports/ beside its row, and a restore brings both back, byte for '
        'byte', () async {
      final propertyId =
          (await source.rows())['properties']!.single['id']! as String;
      final id = newUuid();
      await insertReportRow(source.db, id: id, propertyId: propertyId);
      final key = FileKey(
        kind: FileKind.report,
        propertyId: propertyId,
        rowId: id,
        extension: 'pdf',
      );
      await source.store.save(
        key,
        PickedFile(
          name: 'r.pdf',
          openRead: () => Stream.value(utf8.encode('%PDF-1.7 report')),
        ),
      );
      final path = 'reports/$propertyId/$id.pdf';
      expect(key.relativePath, path);

      final zip = await source.service().export(
        localDate: DateTime(2026, 3, 15),
      );
      final names = [for (final (name, _) in zipEntries(zip)) name];
      expect(names, contains(path));
      expect(names.skip(2).toSet(), source.files().keys.toSet());
      expect(source.files(), hasLength(5));

      final rows = await source.rows();
      final files = source.files();
      final service = target.service();
      await service.restore(await service.prepareRestore(zip));
      expect(await target.rows(), rows);
      expect(target.files(), files);
      expect(target.files()[path], utf8.encode('%PDF-1.7 report'));
    });
  });

  group('S06-13 AC8: a backup made after a build', () {
    test('S06-13 AC8: a PDF built by the build service is in a backup made '
        'after it, and restoring that backup brings back its reports row '
        'and its file, byte for byte', () async {
      final propertyId =
          (await source.rows())['properties']!.single['id']! as String;
      final outcome = await testReportBuildService(
        source.db,
        store: source.store,
        work: Directory(p.join(tmp.path, 'source-work')),
        clock: () => DateTime.utc(2026, 3, 15, 9),
        lock: source.lock,
      ).start(reportBuildRequest(propertyId)).outcome;
      final built = (outcome as ReportBuilt).report;
      final path = 'reports/$propertyId/${built.id}.pdf';
      expect(source.files(), contains(path));

      final zip = await source.service().export(
        localDate: DateTime(2026, 3, 15),
      );
      expect([for (final (name, _) in zipEntries(zip)) name], contains(path));
      final rows = await source.rows();
      expect(rows['reports'], hasLength(1));
      final files = source.files();
      final service = target.service();
      await service.restore(await service.prepareRestore(zip));
      final restored = await target.rows();
      expect(restored['reports'], rows['reports']);
      expect(restored, rows);
      expect(target.files()[path], files[path]);
      expect(target.files(), files);
    });
  });

  group('QA S06-1 (round 1): the reports folder in a restore', () {
    test('QA S06-1 AC7 (round 1): restoring a backup with no built report '
        "onto a phone that holds one replaces the phone's reports/ folder "
        "too: the phone's report row and its file are both gone, and "
        "nothing of it is left beside the backup's data", () async {
      await target.seed(name: 'Phone Ranch');
      final propertyId =
          (await target.rows())['properties']!.single['id']! as String;
      final id = newUuid();
      await insertReportRow(target.db, id: id, propertyId: propertyId);
      await target.store.save(
        FileKey(
          kind: FileKind.report,
          propertyId: propertyId,
          rowId: id,
          extension: 'pdf',
        ),
        PickedFile(
          name: 'r.pdf',
          openRead: () => Stream.value(utf8.encode('%PDF-1.7 phone')),
        ),
      );
      final path = 'reports/$propertyId/$id.pdf';
      expect(target.files(), contains(path));
      expect([
        for (final (name, _) in zipEntries(backup)) name,
      ], isNot(contains(startsWith('reports/'))));

      final rows = await source.rows();
      final files = source.files();
      final service = target.service();
      await service.restore(await service.prepareRestore(backup));
      expect(await target.rows(), rows);
      expect(rows['reports'], isEmpty);
      expect(target.files(), files);
      expect(
        Directory(p.join(target.root.path, 'reports')).existsSync()
            ? Directory(p.join(target.root.path, 'reports'))
                  .listSync(recursive: true)
                  .whereType<File>()
            : const <File>[],
        isEmpty,
      );
    });
  });

  group('S06-20: a restore asks "newer version?" first (D56)', () {
    late Map<String, List<Map<String, Object?>>> rowsBefore;
    late Map<String, List<int>> filesBefore;
    late int app;

    setUp(() async {
      await target.seed(name: 'Phone Ranch');
      rowsBefore = await target.rows();
      filesBefore = target.files();
      app = target.db.schemaVersion;
    });

    String at(String name) => p.join(tmp.path, name);

    /// Expects [zip] refused for [problem] with nothing on the phone
    /// changed and nothing unpacked; returns what was asked of the archive.
    Future<List<String>> expectRefused(
      File zip,
      BackupProblem problem, {
      int sizeLimit = backupSizeLimit,
    }) async {
      final archive = _RecordingArchive();
      await expectLater(
        target
            .service(archive: archive, sizeLimit: sizeLimit)
            .prepareRestore(zip),
        _refused(problem),
      );
      expect(archive.calls, isNot(contains('extract')));
      expect(await target.rows(), rowsBefore);
      expect(target.files(), filesBefore);
      expect(target.leftovers(), isEmpty);
      return archive.calls;
    }

    // Names this build doesn't know: a new folder, a new kind of file in a
    // known folder, a new file beside the database.
    final property = newUuid();
    final row = newUuid();
    final unknownNames = [
      'audio/$property/$row.m4a',
      'reports/$property/$row.docx',
      'settings.json',
    ];

    void addUnknown(List<(String, Uint8List)> entries) {
      for (final name in unknownNames) {
        entries.add((name, utf8.encode('from a later version')));
      }
    }

    test('S06-20 AC1: a backup whose manifest has a schema version or a '
        "format above this build's, holding names this build doesn't know, "
        'is refused as made by a newer version, not as damaged; only the '
        'manifest is read, and nothing is unpacked', () async {
      for (final (label, change) in [
        (
          'schema',
          (Map<String, Object?> m) => {...m, 'schemaVersion': app + 1},
        ),
        ('format', (Map<String, Object?> m) => {...m, 'format': 2}),
      ]) {
        final zip = editBackup(
          backup,
          at('newer-$label.zip'),
          edit: addUnknown,
          manifest: change,
        );
        expect(await expectRefused(zip, BackupProblem.newerVersion), [
          'list',
          'read',
        ], reason: label);
      }
    });

    test('S06-20 AC1: a newer backup is refused as made by a newer version '
        'whatever else its listing holds: a link, a duplicate, or contents '
        'over the size limit', () async {
      final newer = editBackup(
        backup,
        at('newer.zip'),
        edit: addUnknown,
        manifest: (m) => {...m, 'schemaVersion': app + 1},
      );
      // Fresh entries for each zip: an encoded ArchiveFile isn't reused.
      List<ArchiveFile> entries() => [
        for (final (n, d) in zipEntries(newer)) ArchiveFile.bytes(n, d),
      ];
      final link = writeZip(at('newer-link.zip'), [
        ...entries(),
        ArchiveFile.symlink('photos/$property/$row.jpg', '/etc/passwd'),
      ]);
      expect(
        (await const ZipBackupArchive().list(link))
            .firstWhere((e) => e.name == 'photos/$property/$row.jpg')
            .type,
        ZipEntryType.link,
      );
      final twice = writeZip(at('newer-twice.zip'), [
        ...entries(),
        ArchiveFile.bytes(databaseEntryName, utf8.encode('another')),
      ]);
      for (final zip in [link, twice]) {
        expect(await expectRefused(zip, BackupProblem.newerVersion), [
          'list',
          'read',
        ]);
      }
      final zipSize = newer.lengthSync();
      final unpacked = zipEntries(newer).fold(0, (n, e) => n + e.$2.length);
      expect(unpacked, greaterThan(zipSize + 1));
      await expectRefused(
        newer,
        BackupProblem.newerVersion,
        sizeLimit: zipSize + 1,
      );
    });

    test("S06-20 AC2: a backup of this build's version holding a name it "
        "doesn't know is damaged, as before, once its manifest is "
        'read', () async {
      for (final name in unknownNames) {
        final zip = editBackup(
          backup,
          at('unknown.zip'),
          edit: (e) => e.add((name, utf8.encode('?'))),
          rehash: true,
        );
        expect(await expectRefused(zip, BackupProblem.damaged), [
          'list',
          'read',
        ], reason: name);
      }
    });

    test('S06-20 AC2: a zip over the size limit is too large, as before, '
        'before it is listed, whatever version it claims', () async {
      final newer = editBackup(
        backup,
        at('newer.zip'),
        manifest: (m) => {...m, 'schemaVersion': app + 1},
      );
      for (final zip in [backup, newer]) {
        expect(
          await expectRefused(
            zip,
            BackupProblem.tooLarge,
            sizeLimit: zip.lengthSync() - 1,
          ),
          isEmpty,
        );
      }
    });

    test('S06-20 AC3: no manifest or no database is not a backup, and the '
        'manifest is never read', () async {
      for (final name in [manifestEntryName, databaseEntryName]) {
        final zip = editBackup(
          backup,
          at('no-$name.zip'),
          edit: (e) {
            e.removeWhere((x) => x.$1 == name);
            addUnknown(e);
          },
        );
        expect(await expectRefused(zip, BackupProblem.notBackup), [
          'list',
        ], reason: name);
      }
    });

    test("S06-20 AC3: a manifest entry that isn't a plain file, or is "
        'listed twice, is damaged before it is read, even when each copy '
        'claims a newer version', () async {
      final newer = editBackup(
        backup,
        at('newer.zip'),
        manifest: (m) => {...m, 'schemaVersion': app + 1},
      );
      final entries = zipEntries(newer);
      final twice = writeZip(at('manifest-twice.zip'), [
        for (final (n, d) in entries) ArchiveFile.bytes(n, d),
        ArchiveFile.bytes(manifestEntryName, entries.first.$2),
      ]);
      final link = writeZip(at('manifest-link.zip'), [
        for (final (n, d) in entries)
          if (n == manifestEntryName)
            ArchiveFile.symlink(n, '/etc/passwd')
          else
            ArchiveFile.bytes(n, d),
      ]);
      for (final zip in [twice, link]) {
        expect(await expectRefused(zip, BackupProblem.damaged), ['list']);
      }
    });

    test("S06-20 AC3: a manifest that doesn't parse is damaged, and nothing "
        'is unpacked', () async {
      for (final text in ['{', '[]', '{"format": 1, "schemaVersion": 99}']) {
        final entries = zipEntries(backup);
        final zip = writeZip(at('bad-manifest.zip'), [
          for (final (n, d) in entries)
            ArchiveFile.bytes(
              n,
              n == manifestEntryName ? utf8.encode(text) : d,
            ),
          ArchiveFile.bytes(unknownNames.first, utf8.encode('?')),
        ]);
        expect(await expectRefused(zip, BackupProblem.damaged), [
          'list',
          'read',
        ], reason: text);
      }
    });

    test('S06-20 AC4: the names a backup may hold (the names '
        'isBackupEntryName takes) are pinned beside the schema version and '
        'the backup format; one added without a higher schema version or '
        'format fails here', () async {
      final manifest = BackupManifest.parse(
        utf8.decode(
          zipEntries(backup).firstWhere((e) => e.$1 == manifestEntryName).$2,
        ),
      );
      final version = (
        schemaVersion: manifest.schemaVersion,
        format: manifest.format,
      );
      expect(version, (schemaVersion: app, format: backupFormat));
      expect(
        _heldByVersion.keys,
        contains(version),
        reason:
            'What a backup may hold changed with schema $app and format '
            '$backupFormat: pin the new set under its version here (D56).',
      );
      final pinned = _heldByVersion[version]!;
      expect(
        _namesTaken(),
        pinned,
        reason:
            'isBackupEntryName takes a different set of names than schema '
            '$app, format $backupFormat pinned. A name a backup may hold '
            'comes with a higher schema version or backup format (D56).',
      );
      expect(storedFileFolders, ['documents', 'photos', 'reports']);
      // The pins only go up: a later one has a higher schema or format.
      final keys = _heldByVersion.keys.toList();
      for (var i = 1; i < keys.length; i++) {
        expect(
          keys[i].schemaVersion > keys[i - 1].schemaVersion ||
              keys[i].format > keys[i - 1].format,
          isTrue,
          reason: '${keys[i]}',
        );
      }
    });
  });
}

/// What a backup may hold (the names [isBackupEntryName] takes, with
/// `<property>` and `<row>` for the ids), by the schema version and backup
/// format that first held it (S06-20 AC4, D56). A pin is never edited: what
/// a later version adds comes with a higher schema version or format, and a
/// new pin.
final Map<({int schemaVersion, int format}), Set<String>> _heldByVersion = {
  (schemaVersion: 6, format: 1): _heldAtSchema6,
  // S07-1 (2026-12-12, D56): schema 7 adds tables but no kind of file, so a
  // backup may hold what schema 6's may.
  (schemaVersion: 7, format: 1): {..._heldAtSchema6},
  // S10-1 (2026-12-22, D56): schema 8 adds a table but no kind of file.
  (schemaVersion: 8, format: 1): {..._heldAtSchema6},
  // S15-4 (2026-12-25, D56): schema 9 adds a table but no kind of file.
  (schemaVersion: 9, format: 1): {..._heldAtSchema6},
  // S17-1 (2026-12-29, D56): schema 10 adds two tables but no kind of file.
  (schemaVersion: 10, format: 1): {..._heldAtSchema6},
};

/// What a schema 6, format 1 backup may hold (S06-20 AC4).
final Set<String> _heldAtSchema6 = {
  manifestEntryName,
  databaseEntryName,
  for (final ext in [
    'pdf',
    'doc',
    'docx',
    'odt',
    'rtf',
    'txt',
    'jpg',
    'jpeg',
    'png',
    'heic',
    'heif',
    'tif',
    'tiff',
  ])
    'documents/<property>/<row>.$ext',
  for (final ext in ['jpg', 'jpeg', 'png', 'heic', 'heif'])
    'photos/<property>/<row>.$ext',
  'photos/<property>/display/<row>.jpg',
  'reports/<property>/<row>.pdf',
};

/// The names [isBackupEntryName] takes, out of every name the file store
/// builds and a grid of names near them, with `<property>` and `<row>` for
/// the ids.
Set<String> _namesTaken() {
  const property = '11111111-2222-4333-8444-555555555555';
  const row = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
  final extensions = {
    for (final kind in FileKind.values) ...kind.extensions,
    ...['json', 'csv', 'm4a', 'mp4', 'webp', 'gpx', 'kml', 'zip', 'sqlite'],
    ...['xml', 'html', 'svg', 'gif', 'mov', 'bin', 'pdfa', 'xlsx', 'md'],
  };
  final folders = {
    ...storedFileFolders,
    for (final kind in FileKind.values) kind.name,
    ...['audio', 'video', 'maps', 'tiles', 'exports', 'census', 'sync'],
    ...['backups', 'settings', 'forms', 'answers', 'imagery', 'notes'],
  };
  const subfolders = ['display', 'thumbs', 'original', 'pages', 'reports'];
  final candidates = <String>{
    manifestEntryName,
    databaseEntryName,
    'device_id',
    'settings.json',
    '$databaseEntryName-wal',
    '$databaseEntryName-journal',
    // Every name a key builds, whatever its kind and extension.
    for (final kind in FileKind.values)
      for (final ext in kind.extensions)
        FileKey(
          kind: kind,
          propertyId: property,
          rowId: row,
          extension: ext,
        ).relativePath,
    for (final ext in extensions) ...[
      '$row.$ext',
      for (final folder in folders) ...[
        '$folder/$row.$ext',
        '$folder/$property/$row.$ext',
        for (final sub in subfolders) '$folder/$property/$sub/$row.$ext',
      ],
    ],
  };
  return {
    for (final name in candidates)
      if (isBackupEntryName(name))
        name.replaceAll(property, '<property>').replaceAll(row, '<row>'),
  };
}

/// Writes part of a zip, then fails.
class _FailingArchive implements BackupArchive {
  var wrotePartial = false;

  @override
  Future<void> write(
    File zip, {
    required String manifest,
    required List<(String, File)> files,
  }) async {
    zip.writeAsStringSync('PK partial');
    wrotePartial = true;
    throw const FileSystemException('No space left on device');
  }

  @override
  Future<List<ZipEntryInfo>> list(File zip) => throw UnimplementedError();

  @override
  Future<Uint8List> read(File zip, String name, {required int maxBytes}) =>
      throw UnimplementedError();

  @override
  Future<void> extract(File zip, Map<String, ExtractTarget> targets) =>
      throw UnimplementedError();
}

/// The real archive, recording what is asked of it.
class _RecordingArchive implements BackupArchive {
  final calls = <String>[];
  static const _real = ZipBackupArchive();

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
  Future<void> extract(File zip, Map<String, ExtractTarget> targets) {
    calls.add('extract');
    return _real.extract(zip, targets);
  }
}

/// The real archive, whose unpacking runs out of space part way.
class _NoSpaceArchive extends _RecordingArchive {
  @override
  Future<void> extract(File zip, Map<String, ExtractTarget> targets) async {
    final first = targets.values.first;
    File(first.path).writeAsStringSync('partial');
    throw const BackupException(BackupProblem.noSpace, 'ENOSPC');
  }
}
