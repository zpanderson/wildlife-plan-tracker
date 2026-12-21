import 'repositories/local_settings_repository.dart';

/// The overview's map layers on this phone (S04-45 AC2; MAP-14, D34):
/// whether it draws the county lines and the counties' names. Kept in
/// `local_settings` under `map.countyLines`, "true" or "false", off when
/// there is no row; never synced, and a restored backup keeps it. Unlike
/// the overview's mode (D28), which is where the user is, this is how the
/// overview looks once there.
class MapLayersStore {
  MapLayersStore(this._settings);

  final LocalSettingsRepository _settings;

  /// The stored text read as the option: on only for "true"; no row, or
  /// anything else, is off.
  static bool countyLinesFrom(String? stored) => stored == 'true';

  /// Whether the county lines and names are on.
  Future<bool> countyLines() async =>
      countyLinesFrom(await _settings.getValue(SettingKeys.mapCountyLines));

  /// [countyLines], emitted again whenever it changes.
  Stream<bool> watchCountyLines() => _settings
      .watchValue(SettingKeys.mapCountyLines)
      .map(countyLinesFrom)
      .distinct();

  /// Turns the county lines and names on or off on this phone.
  Future<void> setCountyLines(bool on) =>
      _settings.setValue(SettingKeys.mapCountyLines, on ? 'true' : 'false');

  /// Whether both maps show their "+" and "−" buttons on this phone
  /// (S08-12, Q285): off with no row, as for [countyLinesFrom].
  Future<bool> zoomButtons() async =>
      countyLinesFrom(await _settings.getValue(SettingKeys.mapZoomButtons));

  /// [zoomButtons], emitted again whenever it changes.
  Stream<bool> watchZoomButtons() => _settings
      .watchValue(SettingKeys.mapZoomButtons)
      .map(countyLinesFrom)
      .distinct();

  /// Shows or hides the maps' "+" and "−" buttons on this phone.
  Future<void> setZoomButtons(bool on) =>
      _settings.setValue(SettingKeys.mapZoomButtons, on ? 'true' : 'false');
}
