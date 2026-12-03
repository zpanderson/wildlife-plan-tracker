// The address lookup behind an interface (S04-1, O24, O29, D23, D10): the
// phone's own lookup, Android's Geocoder, through `geocoding_android`. This
// is the only file in lib/ that imports `package:geocoding` or
// `package:geocoding_android`. The adapter holds no rule: what a result
// means is decided in `core/domain/address_lookup.dart`.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding_android/geocoder.dart' as android;

import '../domain/address_lookup.dart';
import '../domain/map/geometry.dart' show GeoBounds;

/// What one lookup gave.
sealed class AddressLookupResult {
  const AddressLookupResult();
}

/// The places the lookup found, in its order; may be empty.
final class AddressLookupFound extends AddressLookupResult {
  const AddressLookupFound(this.places);

  final List<LookupPlace> places;
}

/// No answer: no signal, an error, a timeout, or no lookup on this phone.
/// Silent: the address is typed by hand (NFR-15).
final class AddressLookupUnavailable extends AddressLookupResult {
  const AddressLookupUnavailable();
}

/// The phone's address lookup (D23).
abstract interface class AddressLookup {
  /// Whether this phone can look addresses up without blocking: Android 13
  /// and later with a Geocoder (O30). Never throws; false when it can't be
  /// told.
  Future<bool> isAvailable();

  /// The places matching [query], searched within [within] when given.
  /// Never throws, and completes within [lookupTimeout].
  Future<AddressLookupResult> find(String query, {GeoBounds? within});
}

/// [AddressLookup] over Android's Geocoder (design 4.1): one
/// `getFromLocationName` call per lookup, asking for [lookupResultsAsked]
/// places, with the listener's `onGeocode` giving the places and its
/// `onError` "unavailable". Only on Android 13 and later (API 33), where
/// the call doesn't block (O30). With no plugin behind it (a test, another
/// platform), it is unavailable.
class GeocoderAddressLookup implements AddressLookup {
  GeocoderAddressLookup({this.timeout = lookupTimeout});

  /// How long a lookup may take, the callback included.
  final Duration timeout;

  /// The first Android version whose Geocoder answers through a listener
  /// without blocking: 13 (API 33).
  static const minSdkVersion = 33;

  /// The answer of a check that completed, kept for the adapter's life
  /// (the app's run): true, or false where the phone can't look up (below
  /// Android 13, or no Geocoder). Null until a check completes.
  bool? _known;

  /// The check running now, shared by everyone who asks while it runs.
  Future<bool>? _checking;

  /// Listeners waiting for an answer, kept so nothing collects them before
  /// the Geocoder calls back.
  final _waiting = <android.GeocodeListener>{};

  /// A completed check's answer is kept; one that threw or timed out gives
  /// false and isn't kept, so the next call (the next form that opens) asks
  /// again (S04-3 AC11).
  @override
  Future<bool> isAvailable() {
    final known = _known;
    if (known != null) return Future.value(known);
    return _checking ??= _checkAvailable().whenComplete(() => _checking = null);
  }

  Future<bool> _checkAvailable() async {
    try {
      final available = await (() async {
        final sdk = await android.Build.getSdkVersion();
        if (sdk < minSdkVersion) return false;
        return android.Geocoder.isPresent();
      })().timeout(timeout);
      return _known = available;
    } on Object {
      return false;
    }
  }

  @override
  Future<AddressLookupResult> find(String query, {GeoBounds? within}) async {
    try {
      return await _find(query, within).timeout(timeout);
    } on Object {
      return const AddressLookupUnavailable();
    }
  }

  Future<AddressLookupResult> _find(String query, GeoBounds? within) async {
    // The Geocoder is never reached where it isn't available: below
    // Android 13 the listener call doesn't exist.
    if (!await isAvailable()) return const AddressLookupUnavailable();
    final answer = Completer<List<android.Address?>?>();
    final listener = android.GeocodeListener(
      onGeocode: (_, addresses) {
        if (!answer.isCompleted) answer.complete(addresses);
      },
      onError: (_, _) {
        if (!answer.isCompleted) answer.complete(null);
      },
    );
    _waiting.add(listener);
    try {
      final bounds = within == null
          ? null
          : android.GeographicBounds(
              lowerLeftLatitude: within.southWest.latitude,
              lowerLeftLongitude: within.southWest.longitude,
              upperRightLatitude: within.northEast.latitude,
              upperRightLongitude: within.northEast.longitude,
            );
      await android.Geocoder().getFromLocationName(
        query,
        lookupResultsAsked,
        listener,
        bounds,
      );
      final addresses = await answer.future;
      if (addresses == null) return const AddressLookupUnavailable();
      return AddressLookupFound([
        for (final address in addresses)
          if (address != null) await _placeOf(address),
      ]);
    } finally {
      _waiting.remove(listener);
    }
  }

  /// [address]'s parts, as received.
  static Future<LookupPlace> _placeOf(android.Address address) async {
    final hasLatitude = await address.hasLatitude();
    final hasLongitude = await address.hasLongitude();
    return LookupPlace(
      streetNumber: await address.getSubThouroughfare(),
      streetName: await address.getThouroughfare(),
      city: await address.getLocality(),
      state: await address.getAdminArea(),
      postalCode: await address.getPostalCode(),
      countryCode: await address.getCountryCode(),
      latitude: hasLatitude ? await address.getLatitude() : null,
      longitude: hasLongitude ? await address.getLongitude() : null,
      county: await address.getSubAdminArea(),
      addressLine: await address.getMaxAddressLineIndex() >= 0
          ? await address.getAddressLine(0)
          : null,
    );
  }
}

/// The phone's address lookup. Widget tests override it with a fake
/// (`test/support/address_lookup_fakes.dart`), unavailable by default.
final addressLookupProvider = Provider<AddressLookup>(
  (ref) => GeocoderAddressLookup(),
);

/// The phone's Android version as an API level (33 is Android 13), or null
/// when it can't be told. Only the developer's check screen reads it
/// (S04-1 AC9).
final androidSdkVersionProvider = FutureProvider<int?>((ref) async {
  try {
    return await android.Build.getSdkVersion().timeout(lookupTimeout);
  } on Object {
    return null;
  }
});
