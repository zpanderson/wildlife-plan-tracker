// QA, Sprint 3 round 6a: S03-26 AC7, observation 54, through main.dart's
// own startApp (drift_flutter's open of the restored database, with only
// path_provider faked). A start that finds a restore it can't finish shows
// the recovery screen instead of the app: "The backup wasn't restored"
// when it undid it, "The restore couldn't finish" when it could do
// neither; the app (and so its database) never starts on a mix.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';
import 'package:wildlife_plan_tracker/features/settings/restore_recovery_screen.dart';
import 'package:wildlife_plan_tracker/main.dart';

import 'core/data/backup_support.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('qa_s03_26_r6a_start_');
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, null);
    tmp.deleteSync(recursive: true);
  });

  void appFolderIs(Directory root) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pathProvider, (call) async {
          return switch (call.method) {
            'getApplicationDocumentsDirectory' => root.path,
            'getTemporaryDirectory' => p.join(tmp.path, 'cache'),
            _ => null,
          };
        });
  }

  /// Every file under [root] with its bytes, as text for comparing.
  Map<String, String> snapshot(Directory root) => {
    for (final e in root.listSync(recursive: true, followLinks: false))
      if (e is File)
        p.relative(e.path, from: root.path): base64.encode(e.readAsBytesSync()),
  };

  testWidgets('QA S03-26 AC7 observation 54: startApp, when a restore can be '
      'neither finished nor undone, shows "The restore couldn\'t finish" '
      'with Try again and Share database file, never the app, and touches '
      'nothing on the disk; Try again, still stuck, stays there', (
    tester,
  ) async {
    final root = Directory(p.join(tmp.path, 'app'))..createSync();
    File(p.join(root.path, databaseEntryName)).writeAsStringSync('old data');
    File(p.join(root.path, restoreMarkerName)).writeAsStringSync(
      jsonEncode({
        // A staging folder that is gone: it can't be finished or undone.
        'staging': '${restoreStagingPrefix}gone',
        'had': ['documents', 'photos', 'device_id', databaseEntryName],
      }),
    );
    final before = snapshot(root);
    appFolderIs(root);

    await tester.runAsync(startApp);
    await tester.pumpAndSettle();
    expect(find.text(restoreStuckTitle), findsOneWidget);
    expect(find.text(restoreStuckText), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, restoreTryAgainLabel),
      findsOneWidget,
    );
    expect(find.text(shareDatabaseLabel), findsOneWidget);
    expect(find.byType(WildlifePlanTrackerApp), findsNothing);
    expect(snapshot(root), before);

    await tester.tap(find.widgetWithText(FilledButton, restoreTryAgainLabel));
    // Try again runs startApp again, on the real disk: give it real time,
    // then the frame it ran.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(find.text(restoreStuckTitle), findsOneWidget);
    // A fresh recovery screen (startApp ran it again), not a busy one.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, restoreTryAgainLabel),
          )
          .onPressed,
      isNotNull,
    );
    expect(find.byType(WildlifePlanTrackerApp), findsNothing);
    expect(snapshot(root), before);
  });

  testWidgets('QA S03-26 AC7 observation 54: startApp, when the restored '
      'database won\'t open through drift_flutter, undoes the restore, says '
      '"The backup wasn\'t restored" with Continue, and the phone\'s rows, '
      'files and device id are back before the app starts', (tester) async {
    late BackupApp phone;
    late Map<String, List<Map<String, Object?>>> oldRows;
    late Map<String, List<int>> oldFiles;
    late String? oldId;
    await tester.runAsync(() async {
      final source = BackupApp(Directory(p.join(tmp.path, 'source')));
      await source.seed();
      final backup = await source.service().export(
        localDate: DateTime(2026, 3, 14),
      );
      await source.close();
      phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
      await phone.seed(name: 'Phone Ranch');
      await FileDeviceIdStore(() async => phone.root).write('qa-old-id');
      oldId = await FileDeviceIdStore(() async => phone.root).read();
      oldRows = await phone.rows();
      oldFiles = phone.files();
      final service = phone.service();
      final prepared = await service.prepareRestore(backup);
      // After the checks, the staged database becomes one no open can
      // read, so the start's open fails.
      File(p.join(prepared.staging.path, databaseEntryName))
          .writeAsStringSync('not a database');
      await phone.db.vacuumInto(p.join(phone.root.path, beforeRestoreName));
      await phone.db.close();
      // The phone is killed mid-swap.
      try {
        await RestoreSwap(
          phone.root,
          beforeStep: (step) async {
            if (step == 'move in photos') throw const FileSystemException('');
          },
        ).commit(prepared.staging);
      } on FileSystemException {
        // Killed here.
      }
    });
    expect(
      File(p.join(phone.root.path, restoreMarkerName)).existsSync(),
      isTrue,
    );
    appFolderIs(phone.root);

    await tester.runAsync(startApp);
    await tester.pumpAndSettle();
    expect(find.text(restoreUndoneTitle), findsOneWidget);
    expect(find.text(restoreUndoneText), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, restoreContinueLabel),
      findsOneWidget,
    );
    expect(find.byType(WildlifePlanTrackerApp), findsNothing);
    expect(
      File(p.join(phone.root.path, restoreMarkerName)).existsSync(),
      isFalse,
    );
    await tester.runAsync(() async {
      final after = BackupApp(phone.dir);
      expect(await after.rows(), oldRows);
      expect(after.files(), oldFiles);
      expect(await FileDeviceIdStore(() async => phone.root).read(), oldId);
      await after.close();
    });
  });
}
