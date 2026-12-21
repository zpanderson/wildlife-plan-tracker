import 'repositories/local_settings_repository.dart';

/// Whether each form's "More details" fold was left open on this phone
/// (S08-2, Q289): kept in `local_settings` under `moreDetails.<form>`,
/// "true" or "false", closed when there is no row. Never synced, and a
/// restored backup keeps it (a preference, like the map's county lines).
class MoreDetailsStore {
  MoreDetailsStore(this._settings);

  final LocalSettingsRepository _settings;

  /// The setting's key for [form].
  static String keyOf(String form) => '${SettingKeys.moreDetailsPrefix}$form';

  /// The stored text read as open: only "true"; no row, or anything else,
  /// is closed.
  static bool openFrom(String? stored) => stored == 'true';

  /// Whether [form]'s fold was left open.
  Future<bool> isOpen(String form) async =>
      openFrom(await _settings.getValue(keyOf(form)));

  /// Remembers whether [form]'s fold is open.
  Future<void> setOpen(String form, bool open) =>
      _settings.setValue(keyOf(form), open ? 'true' : 'false');
}
