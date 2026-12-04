import '../domain/map/map_feature.dart';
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

  /// "Show" (S03-13 AC5, S04-31, S04-38): property [propertyId]'s saved
  /// filter with [feature] on show again ([MapFilter.showing], given
  /// [entryYearsByFeature], the years of work read at the tap), saved and
  /// returned.
  Future<MapFilter> showFeature(
    String propertyId,
    MapFeatureInfo feature, {
    Map<String, Set<int>> entryYearsByFeature = const {},
  }) async {
    final filter = (await load(propertyId))
        .showing(feature, entryYearsByFeature: entryYearsByFeature);
    await save(propertyId, filter);
    return filter;
  }
}
