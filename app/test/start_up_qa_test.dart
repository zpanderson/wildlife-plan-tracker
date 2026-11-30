// QA, Sprint 3 round 2b: the fix for D03-2. The device id step must fail
// at once and never be retried, and the start-up sweep must wait for it at
// most `deviceIdWait` (10 seconds), without slowing a normal start.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import 'support/test_app.dart';

void main() {
  group('QA D03-2: deviceIdProvider is never retried', () {
    test('QA S03-22 D03-2: Riverpod\'s default would retry a FileSystemException, so the provider\'s own retry is what stops it', () {
      const error = FileSystemException('No space left on device');
      expect(ProviderContainer.defaultRetry(0, error), isNotNull);
      expect(ProviderContainer.defaultRetry(9, error), isNotNull);
    });

    test('QA S03-22 D03-2: even under a container that retries everything every millisecond, a FileSystemException fails deviceIdProvider once, with no retry pending, and renews the id once', () async {
      final app = TestApp();
      final store = _FailingWrites();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(app.db),
          clockProvider.overrideWithValue(app.clock),
          deviceIdStoreProvider.overrideWithValue(store),
        ],
        retry: (_, _) => const Duration(milliseconds: 1),
      );
      addTearDown(container.dispose);
      // Keep the provider alive, as a listening screen would.
      container.listen(deviceIdProvider, (_, _) {});

      await expectLater(
        container
            .read(deviceIdProvider.future)
            .timeout(const Duration(seconds: 2)),
        throwsA(isA<FileSystemException>()),
      );
      final setting = await app.settings.getValue(SettingKeys.deviceId);
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final state = container.read(deviceIdProvider);
      expect(state.hasError, isTrue);
      expect(state.retrying, isFalse);
      expect(state.isLoading, isFalse);
      expect(store.attempts, 1);
      expect(await app.settings.getValue(SettingKeys.deviceId), setting);
    });

    test('QA S03-22 D03-2: a read error (the file can\'t be opened) is not retried either, and the sweep runs at once', () async {
      final app = TestApp();
      final stray = 'documents/${newId()}/${newId()}.pdf';
      app.store.files[stray] = 1;
      app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
      app.deviceIds.error = const FileSystemException('Permission denied');
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final clock = Stopwatch()..start();

      await runStartUpTasks(container);

      expect(clock.elapsed, lessThan(const Duration(seconds: 2)));
      expect(app.store.deleted, [stray]);
      expect(container.read(deviceIdProvider).retrying, isFalse);
    });
  });

  group('QA D03-2: the sweep waits for the device id at most 10 seconds', () {
    testWidgets(
      'QA S03-23 AC3 D03-2: with the default wait, a device id that never comes holds the sweep for exactly 10 seconds: not at 9.999 s, done at 10 s',
      (tester) async {
        final app = TestApp();
        final sweep = _RecordingSweep(app);
        final container = ProviderContainer(
          overrides: [
            ...app.overrides,
            deviceIdProvider.overrideWith((ref) => Completer<String>().future),
            fileSweepProvider.overrideWithValue(sweep),
          ],
        );
        addTearDown(container.dispose);
        var done = false;

        unawaited(runStartUpTasks(container).then((_) => done = true));
        await tester.pump(const Duration(milliseconds: 9999));
        expect(sweep.runs, 0);
        expect(done, isFalse);
        await tester.pump(const Duration(milliseconds: 1));

        expect(sweep.runs, 1);
        expect(done, isTrue);
        expect(deviceIdWait, const Duration(seconds: 10));
      },
    );

    testWidgets(
      'QA S03-23 AC3 D03-2: a device id that comes after 3 seconds is waited for, and the sweep runs then, not at 10 seconds',
      (tester) async {
        final app = TestApp();
        final sweep = _RecordingSweep(app);
        final container = ProviderContainer(
          overrides: [
            ...app.overrides,
            deviceIdProvider.overrideWith(
              (ref) => Future.delayed(const Duration(seconds: 3), () => 'id'),
            ),
            fileSweepProvider.overrideWithValue(sweep),
          ],
        );
        addTearDown(container.dispose);

        unawaited(runStartUpTasks(container));
        await tester.pump(const Duration(milliseconds: 2999));
        expect(sweep.runs, 0);
        await tester.pump(const Duration(milliseconds: 1));

        expect(sweep.runs, 1);
      },
    );

    testWidgets(
      'QA S03-23 AC3 D03-2: a device id that fails after the wait has passed raises no uncaught error, and the sweep ran at 10 seconds',
      (tester) async {
        final app = TestApp();
        final sweep = _RecordingSweep(app);
        final container = ProviderContainer(
          overrides: [
            ...app.overrides,
            deviceIdProvider.overrideWith(
              (ref) => Future<String>.delayed(
                const Duration(seconds: 12),
                () => throw const FileSystemException('late'),
              ),
            ),
            fileSweepProvider.overrideWithValue(sweep),
          ],
        );
        addTearDown(container.dispose);

        unawaited(runStartUpTasks(container));
        await tester.pump(const Duration(seconds: 10));
        expect(sweep.runs, 1);
        await tester.pump(const Duration(seconds: 5));

        expect(sweep.runs, 1);
        expect(tester.takeException(), isNull);
      },
    );

    test('QA S03-22 S03-23 AC3 D03-2: a normal start isn\'t slowed: the id is made and the sweep done well within a second, with the default wait', () async {
      final app = TestApp();
      final stray = 'photos/${newId()}/${newId()}.jpg';
      app.store.files[stray] = 1;
      app.store.modified[stray] = app.now.subtract(const Duration(days: 2));
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final clock = Stopwatch()..start();

      await runStartUpTasks(container);

      expect(clock.elapsed, lessThan(const Duration(seconds: 1)));
      expect(app.deviceIds.id, isNotNull);
      expect(app.deviceIds.writes, 1);
      expect(app.store.deleted, [stray]);
    });
  });
}

/// A sweep that only counts its runs, so the wait can be timed.
class _RecordingSweep extends FileSweep {
  _RecordingSweep(TestApp app)
    : super(
        store: app.store,
        documents: app.documents,
        planDocuments: app.planDocuments,
        clock: app.clock,
      );

  var runs = 0;

  @override
  Future<List<String>> run() async {
    runs++;
    return const [];
  }
}

/// A device id store whose file can't be written, as on a full phone.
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
