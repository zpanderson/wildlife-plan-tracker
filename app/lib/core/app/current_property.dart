import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database.dart';
import '../data/providers.dart';
import '../data/repositories/local_settings_repository.dart';
import '../data/watch_providers.dart';
import 'map_overview.dart';

/// The property Home shows (USR-2): the one `lastPropertyId` points to, or
/// the first by name when it points nowhere (S01-7 AC10). Null when there
/// are no properties.
Property? pickCurrentProperty(List<Property> properties, String? lastId) {
  for (final property in properties) {
    if (property.id == lastId) return property;
  }
  return properties.isEmpty ? null : properties.first;
}

/// The current property, from the property list and `lastPropertyId`.
final currentPropertyProvider = Provider<AsyncValue<Property?>>((ref) {
  final properties = ref.watch(propertiesProvider);
  final lastId = ref.watch(lastPropertyIdProvider);
  if (properties case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (lastId case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (!properties.hasValue || !lastId.hasValue) return const AsyncLoading();
  return AsyncData(pickCurrentProperty(properties.requireValue, lastId.value));
});

/// The current property's id, or null while loading or with no properties.
final currentPropertyIdProvider = Provider<String?>(
  (ref) => ref.watch(currentPropertyProvider).value?.id,
);

/// The one way a property is chosen (D25, D28; overview design 4.1,
/// finding V1). [select] is the only writer of `lastPropertyId` in the
/// app (S04-14 AC1): every picker, route and save that makes a property
/// current goes through it, whether it holds a `WidgetRef`
/// ([selectCurrentProperty]) or a `Ref` (the router's `/home?propertyId=`).
class CurrentPropertySelector {
  CurrentPropertySelector({
    required this._settings,
    required this._endOverview,
  });

  final LocalSettingsRepository _settings;
  final void Function() _endOverview;

  /// Makes the property [id] the current one, remembered across restarts
  /// in `lastPropertyId` (S01-7 AC5, AC7, AC8), and then ends the Map
  /// tab's overview (D28).
  ///
  /// The overview ends explicitly, never because the id changed: choosing
  /// the property that is already current changes no provider, and still
  /// ends it (S04-14 AC4).
  Future<void> select(String id) async {
    await _settings.setValue(SettingKeys.lastPropertyId, id);
    _endOverview();
  }
}

/// The app's [CurrentPropertySelector].
final currentPropertySelectorProvider = Provider<CurrentPropertySelector>(
  (ref) => CurrentPropertySelector(
    settings: ref.watch(localSettingsRepositoryProvider),
    endOverview: () => ref.read(mapOverviewProvider.notifier).end(),
  ),
);

/// Makes the property [id] the current one through
/// [CurrentPropertySelector.select]: remembered across restarts, and the
/// Map tab's overview ends (S01-7 AC5, AC7, AC8; S04-14 AC1).
Future<void> selectCurrentProperty(WidgetRef ref, String id) =>
    ref.read(currentPropertySelectorProvider).select(id);
