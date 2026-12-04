import '../domain/stored_files.dart' show isUuid;
import '../platform/device_id_store.dart';
import 'repositories/local_settings_repository.dart';
import 'repositories/stamped_repository.dart';

/// This phone's device id (S03-22, D4, F2): a UUID v4 kept apart from the
/// actor id (`currentUserId`, which never changes). It names this phone's
/// change stream (SYN-3), so two phones must never share one.
///
/// It is kept twice: in a file that Android's backup leaves out
/// ([DeviceIdStore]) and in `local_settings` as `deviceId`. When the two
/// don't match, the database came from another phone or an older backup,
/// and a new id is made. The phone's own records go with the old id
/// ([SettingKeys.clearedByRestore]), however the database arrived: the
/// app's own restore or Android's backup (S04-21).
class DeviceIdentity {
  DeviceIdentity({
    required this.store,
    required this.settings,
    String Function()? newDeviceId,
  }) : _newDeviceId = newDeviceId ?? newId;

  final DeviceIdStore store;
  final LocalSettingsRepository settings;
  final String Function() _newDeviceId;

  /// The device id for this start (S03-22 AC1, AC2). The id is kept when
  /// the file and the setting hold the same UUID. Otherwise (a first start,
  /// a missing file, a missing setting, or the two differing) a new one is
  /// made and stored in both ([renew]), which also clears the phone's
  /// "already asked" records (S04-21 AC2). The actor id is never touched.
  Future<String> ensure() async {
    final fromFile = await store.read();
    final fromDatabase = await settings.getValue(SettingKeys.deviceId);
    if (fromFile != null && fromFile == fromDatabase && isUuid(fromFile)) {
      return fromFile;
    }
    return renew();
  }

  /// Makes a new device id and stores it in `local_settings`, then in the
  /// file. A crash between the two leaves them differing, so the next start
  /// makes another; no two phones end up with one id. S03-26 calls this
  /// after a restore.
  ///
  /// First it removes every setting in [SettingKeys.clearedByRestore]: they
  /// describe the phone the database came from, not this one (S04-21 AC1).
  /// A crash before the new id is stored leaves the id's two copies
  /// differing, so the next start clears them again and renews; clearing
  /// twice is harmless (AC3). Other settings stay (AC4).
  Future<String> renew() async {
    for (final key in SettingKeys.clearedByRestore) {
      await settings.remove(key);
    }
    final id = _newDeviceId();
    await settings.setValue(SettingKeys.deviceId, id);
    await store.write(id);
    return id;
  }
}
