import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../data/providers.dart' show localSettingsRepositoryProvider;
import '../data/repositories/local_settings_repository.dart';

/// How long one position request may take (S03-9 AC2).
const locationTimeout = Duration(seconds: 30);

/// What asking for the phone's position gave (S03-9's notes).
sealed class LocationResult {
  const LocationResult();
}

/// A position: latitude and longitude in degrees, and its accuracy in
/// metres.
final class LocationFound extends LocationResult {
  const LocationFound({
    required this.latitude,
    required this.longitude,
    required this.accuracyMetres,
  });

  final double latitude;
  final double longitude;
  final double accuracyMetres;
}

/// The user refused location access (it can be asked again).
final class LocationPermissionDenied extends LocationResult {
  const LocationPermissionDenied();
}

/// The user refused location access for good; only Android Settings can
/// allow it.
final class LocationPermissionDeniedForever extends LocationResult {
  const LocationPermissionDeniedForever();
}

/// Location is turned off on the phone.
final class LocationOff extends LocationResult {
  const LocationOff();
}

/// No position within the timeout.
final class LocationTimedOut extends LocationResult {
  const LocationTimedOut();
}

/// The phone's position, one fix at a time (NFR-8, Q55): never a stream,
/// and the permission is asked the first time a position is needed, never
/// at start-up. Platform plugins sit behind this interface (D10); tests use
/// a fake.
abstract interface class LocationService {
  /// One position, or why there is none. Never throws. Asks for the
  /// permission (Android's prompt) when it hasn't been given.
  Future<LocationResult> currentPosition({Duration timeout = locationTimeout});

  /// Whether location permission is granted now, asking nothing and never
  /// showing Android's prompt (S03-19 AC3): entry forms that may not ask
  /// check this first. Never throws; false when it can't be told.
  Future<bool> hasPermission();
}

/// Finds no position: for platforms with no location service. Shows S03-9
/// AC3's timeout message.
class UnavailableLocationService implements LocationService {
  const UnavailableLocationService();

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async => const LocationTimedOut();

  @override
  Future<bool> hasPermission() async => false;
}

/// The phone's location through `geolocator` (S03-9): one fix per call,
/// never a position stream (NFR-8, Q55). The permission is asked here, the
/// first time a position is needed, never at start-up.
///
/// [platform] is `geolocator`'s platform interface; tests pass a fake.
/// [onPermissionRequest] is called just before Android's prompt is asked
/// for, whoever asks (the map, the camera or an entry form), so entry forms
/// know the phone has asked (S03-19 AC3).
class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService([
    GeolocatorPlatform? platform,
    this.onPermissionRequest,
  ]) : _platform = platform ?? GeolocatorPlatform.instance;

  final GeolocatorPlatform _platform;
  final Future<void> Function()? onPermissionRequest;

  @override
  Future<bool> hasPermission() async {
    try {
      return switch (await _platform.checkPermission()) {
        LocationPermission.whileInUse || LocationPermission.always => true,
        _ => false,
      };
    } on Object {
      return false;
    }
  }

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    try {
      if (!await _platform.isLocationServiceEnabled()) {
        return const LocationOff();
      }
      var permission = await _platform.checkPermission();
      if (permission == LocationPermission.denied) {
        try {
          await onPermissionRequest?.call();
        } on Object {
          // Recording it never stops the prompt.
        }
        permission = await _platform.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied || LocationPermission.unableToDetermine:
          return const LocationPermissionDenied();
        case LocationPermission.deniedForever:
          return const LocationPermissionDeniedForever();
        case LocationPermission.whileInUse || LocationPermission.always:
          break;
      }
      // One fix; `timeLimit` cancels the request when it runs out.
      final position = await _platform.getCurrentPosition(
        locationSettings: LocationSettings(timeLimit: timeout),
      );
      final latitude = position.latitude;
      final longitude = position.longitude;
      final accuracy = position.accuracy;
      // A fix with no accuracy can't be judged (the 100 ft warning, "Logged
      // on site"), so it counts as none: the user tries again.
      if (!position.hasAccuracy ||
          !_inRange(latitude, 90) ||
          !_inRange(longitude, 180) ||
          !accuracy.isFinite ||
          accuracy < 0) {
        return const LocationTimedOut();
      }
      return LocationFound(
        latitude: latitude,
        longitude: longitude,
        accuracyMetres: accuracy,
      );
    } on TimeoutException {
      return const LocationTimedOut();
    } on LocationServiceDisabledException {
      return const LocationOff();
    } on PermissionDeniedException {
      return const LocationPermissionDenied();
    } on Object {
      // Never throws (the interface): any other failure is no position.
      return const LocationTimedOut();
    }
  }

  static bool _inRange(double value, double limit) =>
      value.isFinite && value >= -limit && value <= limit;
}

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
