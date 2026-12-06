import '../domain/map/map_filter.dart';
import 'repositories/local_settings_repository.dart';

/// The map's filters, kept per property on this phone (MAP-9; S03-7 AC7).
/// They are device-local and never synced, so each person's phone keeps its
/// own view: `local_settings` under `map.filters.<propertyId>`.
class MapFilterStore {
  MapFilterStore(this._settings);

  final LocalSettingsRepository _settings;

  /// The setting's key for property [propertyId].
  static String keyFor(String propertyId) =>
      '${SettingKeys.mapFiltersPrefix}$propertyId';

  /// Property [propertyId]'s filter; the default filter when none is saved
  /// or the saved value can't be read (S03-6 AC12). Never throws on the
  /// stored value.
  Future<MapFilter> load(String propertyId) async =>
      MapFilter.fromJson(await _settings.getValue(keyFor(propertyId)));

  /// [load], emitted again whenever the property's filter changes.
  Stream<MapFilter> watch(String propertyId) =>
      _settings.watchValue(keyFor(propertyId)).map(MapFilter.fromJson);

  /// Saves [filter] for property [propertyId] only.
  Future<void> save(String propertyId, MapFilter filter) =>
      _settings.setValue(keyFor(propertyId), filter.toJson());

  // "Show" is `showHiddenFeature` (`features/map/map_data.dart`): it loads,
  // applies design 6.3's rule (`showingInView`, or `showingOnDate`) and
  // saves. S04-38's `showFeature` went with S05-25 AC1 (2026-12-06), so
  // one "Show" rule is left.
}
