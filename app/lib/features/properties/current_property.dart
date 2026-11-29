import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/local_settings_repository.dart';
import '../../core/data/watch_providers.dart';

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

/// Makes the property [id] the current one and remembers it across
/// restarts in `lastPropertyId` (S01-7 AC5, AC7, AC8).
Future<void> selectCurrentProperty(WidgetRef ref, String id) => ref
    .read(localSettingsRepositoryProvider)
    .setValue(SettingKeys.lastPropertyId, id);
