// QA, Sprint 3 round 1: S03-22 (device identity). Probes on a real database
// file and a real device id file: the first start, two starts in a row, a
// database restored onto another phone (no file, or that phone's own file),
// a local_settings value that isn't a UUID, and the actor id, which must
// never change.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/device_id_store.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/test_app.dart' show FakeDeviceIdStore, TestApp;
import 'data_test_helpers.dart';

/// One phone: its app folder, holding the database file and the device id
/// file, as on Android (`app_flutter/`).
class _Phone {
  _Phone(this.folder);

  final Directory folder;
  var _now = DateTime.utc(2026, 11, 30, 12);

  File get databaseFile => File(p.join(folder.path, '$databaseName.sqlite'));
  File get deviceIdFile =>
      File(p.join(folder.path, FileDeviceIdStore.fileName));

  /// Starts the app once: opens the database, works the device id out, and
  /// returns it with the actor id, closing the database after.
  Future<({String deviceId, String actor, int writes})> start() async {
    final db = AppDatabase(NativeDatabase(databaseFile));
    try {
      _now = _now.add(const Duration(minutes: 1));
      final settings = LocalSettingsRepository(db, clock: () => _now);
      final store = _CountingStore(FileDeviceIdStore(() async => folder));
      final deviceId = await DeviceIdentity(
        store: store,
        settings: settings,
      ).ensure();
      return (
        deviceId: deviceId,
        actor: await settings.currentUserId(),
        writes: store.writes,
      );
    } finally {
      await db.close();
    }
  }

  /// The `currentUserId` row as stored, to check it is never rewritten.
  Future<Map<String, Object?>> actorRow() async {
    final db = AppDatabase(NativeDatabase(databaseFile));
    try {
      final row = await db
          .customSelect(
            'SELECT value, created_at, updated_at, updated_by, deleted_at '
            "FROM local_settings WHERE key = 'currentUserId'",
          )
          .getSingle();
      return row.data;
    } finally {
      await db.close();
    }
  }

  Future<void> setDeviceIdSetting(String value) async {
    final db = AppDatabase(NativeDatabase(databaseFile));
    try {
      await db.customStatement(
        "UPDATE local_settings SET value = ? WHERE key = 'deviceId'",
        [value],
      );
    } finally {
      await db.close();
    }
  }
}

class _CountingStore implements DeviceIdStore {
  _CountingStore(this._inner);

  final DeviceIdStore _inner;
  var writes = 0;

  @override
  Future<String?> read() => _inner.read();

  @override
  Future<void> write(String deviceId) {
    writes++;
    return _inner.write(deviceId);
  }
}

void main() {
  late Directory temp;
  late _Phone phoneA;
  late _Phone phoneB;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('qa_device_identity');
    phoneA = _Phone(Directory(p.join(temp.path, 'a'))..createSync());
    phoneB = _Phone(Directory(p.join(temp.path, 'b'))..createSync());
  });
  tearDown(() => temp.delete(recursive: true));

  group('QA S03-22 AC1 AC2: on a real database file', () {
    test('QA S03-22 AC1: a first start writes a lowercase UUID v4 to device_id and to local_settings, and makes the actor id too', () async {
      final first = await phoneA.start();
      expect(first.deviceId, isUuidV4);
      expect(phoneA.deviceIdFile.readAsStringSync(), first.deviceId);
      expect(first.writes, 1);
      expect(first.actor, matches(RegExp(r'^local:[0-9a-f-]{36}$')));
      expect(first.actor, isNot(contains(first.deviceId)));
    });

    test('QA S03-22 AC2: two starts in a row keep the id and write nothing; the actor id and its row stay as they were', () async {
      final first = await phoneA.start();
      final rowBefore = await phoneA.actorRow();
      final modified = phoneA.deviceIdFile.lastModifiedSync();
      final second = await phoneA.start();
      final third = await phoneA.start();
      expect(second.deviceId, first.deviceId);
      expect(third.deviceId, first.deviceId);
      expect(second.writes, 0);
      expect(third.writes, 0);
      expect(phoneA.deviceIdFile.lastModifiedSync(), modified);
      expect(second.actor, first.actor);
      expect(await phoneA.actorRow(), rowBefore);
    });

    test('QA S03-22 AC2: the database restored onto a second phone (no device_id there) gets a new id; the actor id is the same; the first phone keeps its own', () async {
      final a = await phoneA.start();
      final actorRow = await phoneA.actorRow();
      phoneA.databaseFile.copySync(phoneB.databaseFile.path);

      final b = await phoneB.start();
      expect(b.deviceId, isUuidV4);
      expect(b.deviceId, isNot(a.deviceId));
      expect(b.actor, a.actor);
      expect(await phoneB.actorRow(), actorRow);
      expect(phoneB.deviceIdFile.readAsStringSync(), b.deviceId);

      // Both phones start again: each keeps its own id.
      expect((await phoneA.start()).deviceId, a.deviceId);
      expect((await phoneB.start()).deviceId, b.deviceId);
    });

    test('QA S03-22 AC2: the database restored onto a phone that already had its own device_id (an older install) gets an id that is neither', () async {
      final a = await phoneA.start();
      final bBefore = await phoneB.start();
      phoneA.databaseFile.copySync(phoneB.databaseFile.path);
      final b = await phoneB.start();
      expect(b.deviceId, isNot(a.deviceId));
      expect(b.deviceId, isNot(bBefore.deviceId));
      expect(b.actor, a.actor);
      expect(b.actor, isNot(bBefore.actor));
    });

    test('QA S03-22 AC2: a reinstall (device_id gone with the app, database back from backup) gets a new id and keeps the actor id', () async {
      final a = await phoneA.start();
      phoneA.deviceIdFile.deleteSync();
      final again = await phoneA.start();
      expect(again.deviceId, isNot(a.deviceId));
      expect(again.actor, a.actor);
    });

    for (final bad in [
      '',
      '   ',
      'local:0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0',
      '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d\n',
      '../device_id',
      'null',
    ]) {
      test(
        'QA S03-22 AC2: a deviceId setting of ${_show(bad)}, even with the same text in the file, gives a new UUID v4 in both',
        () async {
          await phoneA.start();
          await phoneA.setDeviceIdSetting(bad);
          phoneA.deviceIdFile.writeAsStringSync(bad);
          final renewed = await phoneA.start();
          expect(renewed.deviceId, isUuidV4);
          expect(phoneA.deviceIdFile.readAsStringSync(), renewed.deviceId);
          expect((await phoneA.start()).deviceId, renewed.deviceId);
        },
      );
    }

    test('QA S03-22 AC2: a UUID setting with a file that holds the same id in upper case is treated as different and renewed', () async {
      final first = await phoneA.start();
      phoneA.deviceIdFile.writeAsStringSync(first.deviceId.toUpperCase());
      final renewed = await phoneA.start();
      expect(renewed.deviceId, isNot(first.deviceId));
      expect(renewed.deviceId, isUuidV4);
    });

    test('QA S03-22 AC2: the actor id is the same through a first start, a restore, a renew and many starts', () async {
      final actors = <String>{};
      final ids = <String>{};
      for (var i = 0; i < 5; i++) {
        final start = await phoneA.start();
        actors.add(start.actor);
        ids.add(start.deviceId);
        if (i.isOdd) phoneA.deviceIdFile.deleteSync();
      }
      expect(actors, hasLength(1));
      // Starts 0 and 1 share an id, as do 2 and 3; 4 is new.
      expect(ids, hasLength(3));
    });
  });

  group('QA S03-22: failures', () {
    test(
      'QA S03-22 S03-23 D03-2: when the device id file can\'t be written (an I/O error such as a full phone), start-up still sweeps the files within seconds',
      () async {
        final app = TestApp();
        final stray = 'documents/${newId()}/${newId()}.pdf';
        app.store.files[stray] = 1;
        app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
        // FileDeviceIdStore.write throws a FileSystemException, an
        // Exception: Riverpod 3 retries a FutureProvider that throws one
        // (StateError, which the developer's test uses, is an Error and
        // isn't retried), so `deviceIdProvider.future` stays pending.
        app.deviceIds.error = const FileSystemException(
          'No space left on device',
        );
        final container = ProviderContainer(overrides: app.overrides);
        addTearDown(container.dispose);

        await runStartUpTasks(container).timeout(const Duration(seconds: 5));

        expect(app.store.deleted, [stray]);
      },
      skip:
          'D03-2: today the sweep waits on the retried device id for over '
          '100 seconds',
    );

    test('QA S03-22 AC2: a crash between the setting and the file (setting written, file not) gives a new id on the next start', () async {
      final data = TestData();
      addTearDown(data.close);
      final settings = LocalSettingsRepository(
        data.db,
        clock: data.stamps.clock,
      );
      final store = FakeDeviceIdStore();
      final first = await DeviceIdentity(
        store: store,
        settings: settings,
      ).ensure();
      // The next renew writes the setting, then the file write fails.
      await expectLater(
        DeviceIdentity(store: _WriteFails(store), settings: settings).renew(),
        throwsA(isA<FileSystemException>()),
      );
      expect(store.id, first);
      expect(await settings.getValue(SettingKeys.deviceId), isNot(first));
      final next = await DeviceIdentity(
        store: store,
        settings: settings,
      ).ensure();
      expect(next, isNot(first));
      expect(store.id, next);
      expect(await settings.getValue(SettingKeys.deviceId), next);
    });
  });
}

/// Reads through to [_inner], but every write fails.
class _WriteFails implements DeviceIdStore {
  _WriteFails(this._inner);

  final FakeDeviceIdStore _inner;

  @override
  Future<String?> read() async => _inner.id;

  @override
  Future<void> write(String deviceId) async =>
      throw const FileSystemException('crash');
}

String _show(String value) =>
    value.isEmpty ? 'an empty string' : '"${value.replaceAll('\n', r'\n')}"';
