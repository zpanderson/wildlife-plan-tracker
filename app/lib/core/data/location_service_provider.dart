// The location service's provider lives here, beside the record it writes,
// so `core/platform/` imports nothing from `core/data/` (D10; S04-35 AC5).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../platform/location_service.dart';
import 'providers.dart' show localSettingsRepositoryProvider;
import 'repositories/local_settings_repository.dart';

/// The phone's location service: `geolocator`'s (S03-9). Each time it asks
/// for Android's prompt it records `location.permissionAsked` (S03-19 AC3).
/// Widget tests override it with a fake.
final locationServiceProvider = Provider<LocationService>(
  (ref) => GeolocatorLocationService(
    null,
    () => ref
        .read(localSettingsRepositoryProvider)
        .setValue(SettingKeys.locationPermissionAsked, 'true'),
  ),
);
