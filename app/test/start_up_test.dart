// S03-22 and S03-23 AC3: the start-up work runs after the first frame,
// without holding it up.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import 'support/test_app.dart';

void main() {
  test('S03-22 AC1 S03-23 AC3: the start-up tasks make the device id, then sweep the files', () async {
    final app = TestApp();
    final stray = 'documents/${newId()}/${newId()}.pdf';
    app.store.files[stray] = 1;
    app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
    final container = ProviderContainer(overrides: app.overrides);
    addTearDown(container.dispose);

    await runStartUpTasks(container);

    expect(app.deviceIds.id, isNotNull);
    expect(await app.settings.getValue(SettingKeys.deviceId), app.deviceIds.id);
    expect(app.store.files, isEmpty);
    expect(app.store.deleted, [stray]);
  });

  test(
    'S03-23 AC3: a failure in the device id step doesn\'t stop the sweep',
    () async {
      final app = TestApp();
      final stray = 'photos/${newId()}/${newId()}.jpg';
      app.store.files[stray] = 1;
      app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
      app.deviceIds.error = StateError('no folder');
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);

      await runStartUpTasks(container);

      expect(app.store.deleted, [stray]);
    },
  );

  test('S03-22 D03-2: a FileSystemException in the device id step fails deviceIdProvider at once, and it is not retried (no second renew)', () async {
    final app = TestApp();
    final store = _FailingWrites();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(app.db),
        clockProvider.overrideWithValue(app.clock),
        deviceIdStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container
          .read(deviceIdProvider.future)
          .timeout(const Duration(seconds: 2)),
      throwsA(isA<FileSystemException>()),
    );
    final setting = await app.settings.getValue(SettingKeys.deviceId);
    // Riverpod's default retry would have run again within 200 ms.
    await Future<void>.delayed(const Duration(milliseconds: 800));

    expect(store.attempts, 1);
    expect(await app.settings.getValue(SettingKeys.deviceId), setting);
  });

  test('S03-23 AC3 D03-2: a device id that never comes doesn\'t hold up the sweep past the wait', () async {
    final app = TestApp();
    final stray = 'documents/${newId()}/${newId()}.pdf';
    app.store.files[stray] = 1;
    app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
    final container = ProviderContainer(
      overrides: [
        ...app.overrides,
        deviceIdProvider.overrideWith((ref) => Completer<String>().future),
      ],
    );
    addTearDown(container.dispose);

    await runStartUpTasks(
      container,
      deviceIdTimeout: const Duration(milliseconds: 50),
    ).timeout(const Duration(seconds: 5));

    expect(app.store.deleted, [stray]);
    expect(deviceIdWait, lessThanOrEqualTo(const Duration(seconds: 10)));
  });

  testWidgets(
    'S03-22 AC1 S03-23 AC3: AppStartUp shows its child first, and runs the tasks after the first frame',
    (tester) async {
      final app = TestApp();
      final stray = 'documents/${newId()}/${newId()}.pdf';
      app.store.files[stray] = 1;
      app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
      final seenAtBuild = <String?>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: AppStartUp(
            child: Builder(
              builder: (context) {
                seenAtBuild.add(app.deviceIds.id);
                return const Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('First screen'),
                );
              },
            ),
          ),
        ),
      );
      // The first frame was built before any start-up work ran.
      expect(find.text('First screen'), findsOneWidget);
      expect(seenAtBuild, [null]);

      await tester.runAsync(() async {
        for (var i = 0; i < 50 && app.store.deleted.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pump();

      expect(app.deviceIds.id, isNotNull);
      expect(app.store.deleted, [stray]);
    },
  );
}

/// A device id store whose file can't be written, as on a full phone:
/// `FileDeviceIdStore.write` throws a [FileSystemException], an `Exception`.
class _FailingWrites implements DeviceIdStore {
  var attempts = 0;

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String deviceId) async {
    attempts++;
    throw const FileSystemException('No space left on device');
  }
}
