import 'dart:io';

import 'package:file_picker/file_picker.dart';

/// Lets the user pick a backup zip to restore (S03-26 AC5). Widget tests use
/// a fake.
abstract interface class BackupFilePicker {
  /// The picked file, or null when the user cancelled. On Android the
  /// picker hands over a copy in the app's cache, which the restore reads
  /// as untrusted input.
  Future<File?> pickBackup();
}

/// [BackupFilePicker] on the system file picker (`file_picker`).
class SystemBackupFilePicker implements BackupFilePicker {
  const SystemBackupFilePicker();

  @override
  Future<File?> pickBackup() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    final path = file?.path;
    return path == null ? null : File(path);
  }
}
