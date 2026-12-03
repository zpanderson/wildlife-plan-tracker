import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_archive.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/test_app.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('s03_26_swap_');
  });

  tearDown(() => root.delete(recursive: true));

  test('S03-26 AC7: with no marker there is nothing to finish', () async {
    expect(await RestoreSwap(root).finishPending(), isFalse);
  });

  test('S03-26 AC7: a marker this app did not write finishes nothing and '
      'is removed; its staging folder then goes', () async {
    final staging = Directory(p.join(root.path, 'restore-staging-abc'))
      ..createSync();
    Directory(p.join(staging.path, 'documents')).createSync();
    final documents = Directory(p.join(root.path, 'documents'))..createSync();
    for (final text in ['{"staging": "../elsewhere"}', 'not json', '[]']) {
      File(p.join(root.path, restoreMarkerName)).writeAsStringSync(text);
      expect(await RestoreSwap(root).finishPending(), isFalse);
      expect(File(p.join(root.path, restoreMarkerName)).existsSync(), isFalse);
    }
    expect(documents.existsSync(), isTrue);
    await RestoreSwap(root).cleanUp();
    expect(staging.existsSync(), isFalse);
  });

  test('S03-26 AC7: clean-up leaves the staging folder of a pending swap '
      'until it is finished', () async {
    final staging = Directory(p.join(root.path, 'restore-staging-abc'))
      ..createSync();
    File(p.join(root.path, restoreMarkerName))
        .writeAsStringSync('{"staging": "restore-staging-abc"}');
    await RestoreSwap(root).cleanUp();
    expect(staging.existsSync(), isTrue);
  });

  test('S03-26 AC7: commit refuses a folder that is not a staging folder in '
      'the app folder', () async {
    for (final path in [
      p.join(root.path, 'documents'),
      p.join(root.parent.path, 'restore-staging-abc'),
    ]) {
      await expectLater(
        RestoreSwap(root).commit(Directory(path)),
        throwsArgumentError,
      );
    }
    expect(File(p.join(root.path, restoreMarkerName)).existsSync(), isFalse);
  });

  test('S03-26 AC5: "No space left on device" is told apart', () {
    expect(
      isNoSpace(
        const FileSystemException('x', 'y', OSError('No space', noSpaceErrno)),
      ),
      isTrue,
    );
    expect(
      isNoSpace(const FileSystemException('x', 'y', OSError('Denied', 13))),
      isFalse,
    );
    expect(isNoSpace(StateError('x')), isFalse);
  });

  test(
    'S03-26: the start-up tasks clean up after backups, after the sweep',
    () async {
      final app = TestApp();
      final service = app.backup;
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      await runStartUpTasks(container);
      expect(service.calls, ['cleanUp']);
    },
  );
}
