/// Device-local settings as text under keys, the way `local_settings`
/// holds them. The data layer's `LocalSettingsRepository` implements it, so
/// domain models such as `ReminderSettings` can read and write their keys
/// without importing the database (D10).
abstract interface class SettingsStore {
  /// The value stored under [key], or null when it is unset or removed.
  Future<String?> getValue(String key);

  /// Stores each of [values] under its key, together: all or none.
  Future<void> setValues(Map<String, String> values);
}
