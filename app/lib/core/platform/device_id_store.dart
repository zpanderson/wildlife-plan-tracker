import 'dart:io';

import 'package:path/path.dart' as p;

/// Where this phone's device id is kept outside the database (S03-22, D4).
/// The file is left out of Android's backup, so a database restored onto
/// another phone, or from an older backup, arrives without it. Unit tests
/// use a fake.
abstract interface class DeviceIdStore {
  /// The stored id, trimmed, or null when there is none or it can't be
  /// read.
  Future<String?> read();

  /// Stores [deviceId], replacing any earlier one.
  Future<void> write(String deviceId);
}

/// [DeviceIdStore] as a small file in the app's folder, next to the
/// database. Android's backup rules include only the database
/// (`android/app/src/main/res/xml/backup_rules.xml` and
/// `data_extraction_rules.xml`), so this file is never backed up.
class FileDeviceIdStore implements DeviceIdStore {
  FileDeviceIdStore(this._root);

  /// The file's name in the app's folder.
  static const fileName = 'device_id';

  final Future<Directory> Function() _root;

  Future<File> _file() async => File(p.join((await _root()).path, fileName));

  @override
  Future<String?> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return null;
      final id = (await file.readAsString()).trim();
      return id.isEmpty ? null : id;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> write(String deviceId) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(deviceId, flush: true);
  }
}
