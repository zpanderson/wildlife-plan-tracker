import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/backup_service.dart';
import '../data/device_identity.dart';
import '../data/providers.dart';
import '../data/repositories/local_settings_repository.dart';
import '../platform/backup_archive.dart';
import '../platform/backup_file_picker.dart';
import '../platform/disk_space.dart';
import '../platform/share_sheet.dart';

export '../data/backup_service.dart'
    show BackupException, BackupProblem, BackupService, PreparedRestore;

/// The menu item on Home and the Properties tab, and the screen's title
/// (S03-26 AC2).
const backupAndRestoreLabel = 'Backup and restore';

/// The share sheet (S03-26 AC3). Widget tests override it.
final shareSheetProvider = Provider<ShareSheet>(
  (ref) => const SystemShareSheet(),
);

/// The picker for a backup to restore (S03-26 AC5). Widget tests override
/// it.
final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => const SystemBackupFilePicker(),
);

/// The zip writer and reader (S03-26).
final backupArchiveProvider = Provider<BackupArchive>(
  (ref) => const ZipBackupArchive(),
);

/// The free space on the phone (S03-26 AC5).
final diskSpaceProvider = Provider<DiskSpace>(
  (ref) => const ChannelDiskSpace(),
);

/// Export and restore (S03-26). It reads the database each time rather
/// than watching it: a restore closes it and opens it again, which
/// rebuilds every screen, and the service carries on through that.
/// Widget tests override it with a fake.
final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    appFolder: getApplicationDocumentsDirectory,
    cacheFolder: getTemporaryDirectory,
    database: () => ref.read(databaseProvider),
    // The app's own open path, on the staged copy (D03-52).
    openDatabase: (path) => openAppDatabase(path: path),
    reopenDatabase: () async {
      ref.invalidate(databaseProvider);
      // Opened now, through the normal path, which upgrades an older
      // backup's database (S02-5's migration).
      await ref.read(databaseProvider).customSelect('SELECT 1').get();
    },
    afterRestore: () async {
      final settings = ref.read(localSettingsRepositoryProvider);
      await DeviceIdentity(
        store: ref.read(deviceIdStoreProvider),
        settings: settings,
      ).renew();
      ref.invalidate(deviceIdProvider);
      for (final key in SettingKeys.clearedByRestore) {
        await settings.remove(key);
      }
    },
    archive: ref.watch(backupArchiveProvider),
    diskSpace: ref.watch(diskSpaceProvider),
    lock: ref.watch(storeLockProvider),
    clock: ref.watch(clockProvider),
  ),
);
