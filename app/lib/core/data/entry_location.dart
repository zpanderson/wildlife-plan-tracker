import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/map/logged_site.dart';
import '../platform/location_service.dart';
import 'location_service_provider.dart';
import 'providers.dart' show localSettingsRepositoryProvider;
import 'repositories/local_settings_repository.dart';

/// Where a new entry was logged (S03-19 AC1 to AC3; LOG-14, NFR-8): one
/// fix, asked for once when a new entry's form opens. Entry forms never
/// ask while editing, and never a position stream.
abstract interface class EntryLocation {
  /// One fix with a 30-second timeout, or null when there is none:
  /// permission refused or not granted, location off, a timeout, an error,
  /// or a fix with no accuracy or out of range (observation 102). Never
  /// throws.
  Future<LoggedFix?> request();
}

/// Finds nothing at once, asking nothing: for tests that don't care where
/// an entry was logged.
class NoEntryLocation implements EntryLocation {
  const NoEntryLocation();

  @override
  Future<LoggedFix?> request() async => null;
}

/// The phone's position for an entry form (S03-19 AC3): Android's prompt
/// is shown at most once per install from an entry form
/// (`location.askedForEntries`, recorded whatever the answer, but not when
/// location was off so the prompt couldn't show, D03-192), and never after
/// the map or the camera has asked (`location.permissionAsked`).
/// Otherwise a position is asked for only while permission is granted, so
/// one given later, through the map for example, is used.
class PhoneEntryLocation implements EntryLocation {
  PhoneEntryLocation({required this.location, required this.settings});

  final LocationService location;
  final LocalSettingsRepository settings;

  @override
  Future<LoggedFix?> request() async {
    try {
      final ask = entryMayAskForLocation(
        askedForEntries:
            await settings.getValue(SettingKeys.locationAskedForEntries) ==
            'true',
        askedElsewhere:
            await settings.getValue(SettingKeys.locationPermissionAsked) ==
            'true',
      );
      // Recorded before the prompt, so it shows at most once even if the
      // app is closed while it is up.
      if (ask) {
        await settings.setValue(SettingKeys.locationAskedForEntries, 'true');
      }
      // Without the prompt, a position only while permission is granted.
      if (!ask && !await location.hasPermission()) return null;
      final result = await location.currentPosition(timeout: locationTimeout);
      // Location off is answered before Android's prompt, so the prompt
      // wasn't shown: it isn't spent, and a later form asks (D03-192). If
      // the prompt was shown after all (location turned off while the fix
      // was found), `location.permissionAsked` says so, and it stays spent.
      if (ask &&
          result is LocationOff &&
          await settings.getValue(SettingKeys.locationPermissionAsked) !=
              'true') {
        await settings.remove(SettingKeys.locationAskedForEntries);
      }
      return switch (result) {
        LocationFound(
          :final latitude,
          :final longitude,
          :final accuracyMeters,
        ) =>
          LoggedFix.tryCreate(latitude, longitude, accuracyMeters),
        _ => null,
      };
    } on Object {
      // Never stops the form: saved without a position (AC2).
      return null;
    }
  }
}

/// The position entry forms ask for (S03-19). Widget tests override it.
final entryLocationProvider = Provider<EntryLocation>(
  (ref) => PhoneEntryLocation(
    location: ref.watch(locationServiceProvider),
    settings: ref.watch(localSettingsRepositoryProvider),
  ),
);
