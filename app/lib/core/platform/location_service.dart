import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  /// One position, or why there is none. Never throws.
  Future<LocationResult> currentPosition({Duration timeout = locationTimeout});
}

/// Stands in until S03-9 adds the `geolocator` implementation: it finds no
/// position, which shows S03-9 AC3's timeout message.
class UnavailableLocationService implements LocationService {
  const UnavailableLocationService();

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async => const LocationTimedOut();
}

/// The phone's location service. S03-9 replaces the default with
/// `geolocator`'s; widget tests override it with a fake.
final locationServiceProvider = Provider<LocationService>(
  (ref) => const UnavailableLocationService(),
);
