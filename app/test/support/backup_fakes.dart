// Fakes for S03-26's backup: the service, the share sheet and the picker.
// TestApp overrides the app's with these, so no test reaches the phone's
// folders, share sheet or picker.
import 'dart:async';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/domain/backup.dart';
import 'package:wildlife_plan_tracker/core/platform/backup_file_picker.dart';
import 'package:wildlife_plan_tracker/core/platform/share_sheet.dart';

/// A [BackupService] whose answers the test sets, and that records calls.
/// Each call waits for its completer when one is set.
class FakeBackupService implements BackupService {
  final calls = <String>[];
  Completer<void>? exportGate;
  Completer<void>? restoreGate;
  BackupProblem? exportFails;
  BackupProblem? prepareFails;
  BackupProblem? restoreFails;

  /// Thrown by restore when set: an error that isn't a BackupException.
  Object? restoreThrows;
  DateTime createdAt = DateTime.utc(2026, 3, 14, 20, 42);
  DateTime? exportedFor;

  @override
  Future<File> export({required DateTime localDate}) async {
    calls.add('export');
    exportedFor = localDate;
    await exportGate?.future;
    if (exportFails case final problem?) throw BackupException(problem);
    return File('/cache/${backupFileName(localDate)}');
  }

  @override
  Future<PreparedRestore> prepareRestore(File zip) async {
    calls.add('prepare ${zip.path}');
    if (prepareFails case final problem?) throw BackupException(problem);
    return PreparedRestore(
      BackupManifest(createdAt: createdAt, schemaVersion: 2, files: const []),
      Directory('/app/restore-staging-test'),
    );
  }

  @override
  Future<void> discard(PreparedRestore prepared) async => calls.add('discard');

  @override
  Future<void> restore(PreparedRestore prepared) async {
    calls.add('restore');
    await restoreGate?.future;
    if (restoreThrows case final error?) throw error;
    if (restoreFails case final problem?) throw BackupException(problem);
  }

  @override
  Future<void> cleanUp() async => calls.add('cleanUp');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeShareSheet implements ShareSheet {
  final shared = <({String path, String mimeType})>[];

  /// When set, each share throws it, sharing nothing (S06-13 AC5, AC11).
  Object? failWith;

  /// When set, a share waits for it before it answers.
  Completer<void>? hold;

  @override
  Future<void> shareFile(File file, {required String mimeType}) async {
    if (hold case final hold?) await hold.future;
    if (failWith case final error?) throw error;
    shared.add((path: file.path, mimeType: mimeType));
  }

  /// Each [shareFiles]' paths, one list a sheet (S07-15 AC6).
  final sharedTogether = <List<String>>[];

  /// One sheet for [files]: each also in [shared].
  @override
  Future<void> shareFiles(List<File> files, {required String mimeType}) async {
    if (hold case final hold?) await hold.future;
    if (failWith case final error?) throw error;
    sharedTogether.add([for (final file in files) file.path]);
    for (final file in files) {
      shared.add((path: file.path, mimeType: mimeType));
    }
  }
}

class FakeBackupFilePicker implements BackupFilePicker {
  File? next = File('/picked/backup.zip');
  var calls = 0;

  @override
  Future<File?> pickBackup() async {
    calls++;
    return next;
  }
}
