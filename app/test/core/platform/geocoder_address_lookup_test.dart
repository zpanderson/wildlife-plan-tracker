// S04-1: GeocoderAddressLookup over a stand-in for Android's Geocoder,
// through geocoding_android's own test hooks (`PigeonOverrides`), so no
// plugin runs: Android 13 and the Geocoder's presence, one
// getFromLocationName per lookup, each Address copied as received, and an
// error, a throw or a callback that never comes giving "unavailable".

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding_android/geocoder.dart' as android;
// The plugin's test hooks are only in its generated source.
// ignore: implementation_imports
import 'package:geocoding_android/src/geocoder/geocoder.g.dart'
    show PigeonOverrides;
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';

/// An Android `Address` with the parts given.
class FakeAndroidAddress extends android.Address {
  FakeAndroidAddress({
    this.number,
    this.street,
    this.city,
    this.county,
    this.state,
    this.zip,
    this.country,
    this.latitude,
    this.longitude,
    this.line,
  }) : super.pigeon_detached();

  final String? number, street, city, county, state, zip, country, line;
  final double? latitude, longitude;

  @override
  Future<String?> getSubThouroughfare() async => number;
  @override
  Future<String?> getThouroughfare() async => street;
  @override
  Future<String?> getLocality() async => city;
  @override
  Future<String?> getSubAdminArea() async => county;
  @override
  Future<String?> getAdminArea() async => state;
  @override
  Future<String?> getPostalCode() async => zip;
  @override
  Future<String?> getCountryCode() async => country;
  @override
  Future<bool> hasLatitude() async => latitude != null;
  @override
  Future<bool> hasLongitude() async => longitude != null;
  // Android gives 0 when there is none; the adapter must not read it.
  @override
  Future<double?> getLatitude() async => latitude ?? 0;
  @override
  Future<double?> getLongitude() async => longitude ?? 0;
  @override
  Future<int> getMaxAddressLineIndex() async => line == null ? -1 : 0;
  @override
  Future<String?> getAddressLine(int index) async => line;
}

/// One getFromLocationName call.
typedef GeocodeCall = ({
  String query,
  int maxResults,
  android.GeographicBounds? bounds,
});

/// A Geocoder whose answer the test gives through [respond].
class FakeGeocoder extends android.Geocoder {
  FakeGeocoder(this.respond) : super.pigeon_detached();

  final void Function(android.GeocodeListener listener) respond;
  final calls = <GeocodeCall>[];

  @override
  Future<void> getFromLocationName(
    String locationName,
    int maxResults,
    android.GeocodeListener listener,
    android.GeographicBounds? bounds,
  ) async {
    calls.add((query: locationName, maxResults: maxResults, bounds: bounds));
    respond(listener);
  }
}

void main() {
  var sdk = 34;
  var present = true;
  FakeGeocoder? geocoder;
  var geocodersMade = 0;

  void answerWith(void Function(android.GeocodeListener listener) respond) {
    PigeonOverrides.geocoder_new = ({locale}) {
      geocodersMade++;
      return geocoder = FakeGeocoder(respond);
    };
  }

  setUp(() {
    sdk = 34;
    present = true;
    geocoder = null;
    geocodersMade = 0;
    PigeonOverrides.build_getSdkVersion = () async => sdk;
    PigeonOverrides.geocoder_isPresent = () async => present;
    PigeonOverrides.geocodeListener_new =
        ({required onError, required onGeocode}) =>
            android.GeocodeListener.pigeon_detached(
              onError: onError,
              onGeocode: onGeocode,
            );
    PigeonOverrides.geographicBounds_new =
        ({
          required lowerLeftLatitude,
          required lowerLeftLongitude,
          required upperRightLatitude,
          required upperRightLongitude,
        }) => android.GeographicBounds.pigeon_detached(
          lowerLeftLatitude: lowerLeftLatitude,
          lowerLeftLongitude: lowerLeftLongitude,
          upperRightLatitude: upperRightLatitude,
          upperRightLongitude: upperRightLongitude,
        );
    answerWith((listener) => listener.onGeocode(listener, const []));
  });
  tearDown(PigeonOverrides.pigeon_reset);

  const query = '1234 County Road 102, Llano, TX 78643';

  group('S04-1: isAvailable', () {
    test('S04-1 (O30): Android 13 (API 33) and later with a Geocoder is '
        'available', () async {
      for (final level in [33, 34, 36]) {
        sdk = level;
        expect(await GeocoderAddressLookup().isAvailable(), isTrue);
      }
    });

    test('S04-1 (O30): Android 12L (API 32) and earlier is not, and the '
        'Geocoder is never asked', () async {
      sdk = 32;
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isFalse);
      expect(await lookup.find(query), isA<AddressLookupUnavailable>());
      expect(geocodersMade, 0);
    });

    test('S04-1: no Geocoder on the phone is not available', () async {
      present = false;
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isFalse);
      expect(await lookup.find(query), isA<AddressLookupUnavailable>());
      expect(geocodersMade, 0);
    });

    test('S04-1: an error while asking is not available, never a '
        'throw', () async {
      PigeonOverrides.build_getSdkVersion = () async =>
          throw StateError('no channel');
      expect(await GeocoderAddressLookup().isAvailable(), isFalse);
      PigeonOverrides.build_getSdkVersion = () async => 34;
      PigeonOverrides.geocoder_isPresent = () async =>
          throw StateError('no channel');
      expect(await GeocoderAddressLookup().isAvailable(), isFalse);
    });
  });

  group('S04-1: find', () {
    test('S04-1: one getFromLocationName call, asking for 5 places, with '
        'the box as given', () async {
      final lookup = GeocoderAddressLookup();
      await lookup.find(query, within: texasLookupBounds);
      final call = geocoder!.calls.single;
      expect(call.query, query);
      expect(call.maxResults, lookupResultsAsked);
      expect(call.bounds!.lowerLeftLatitude, 25.8);
      expect(call.bounds!.lowerLeftLongitude, -106.7);
      expect(call.bounds!.upperRightLatitude, 36.6);
      expect(call.bounds!.upperRightLongitude, -93.5);

      await lookup.find('12 Elm, TX');
      expect(geocoder!.calls.single.bounds, isNull);
      expect(geocodersMade, 2);
    });

    test('S04-1: each Address is copied as received, in order; a latitude '
        'or longitude only when Android has it', () async {
      answerWith(
        (listener) => listener.onGeocode(listener, [
          FakeAndroidAddress(
            number: '1234',
            street: 'County Road 102',
            city: 'Llano',
            county: 'Llano County',
            state: 'Texas',
            zip: '78643',
            country: 'US',
            latitude: 30.751024,
            longitude: -98.675413,
            line: '1234 County Rd 102, Llano, TX 78643, USA',
          ),
          null,
          FakeAndroidAddress(city: 'Llano', state: 'TX', country: 'US'),
          FakeAndroidAddress(street: 'Main St', latitude: 30.7),
        ]),
      );
      final result = await GeocoderAddressLookup().find(query);
      final places = (result as AddressLookupFound).places;
      expect(places, hasLength(3));
      final first = places[0];
      expect(first.streetNumber, '1234');
      expect(first.streetName, 'County Road 102');
      expect(first.city, 'Llano');
      expect(first.county, 'Llano County');
      expect(first.state, 'Texas');
      expect(first.postalCode, '78643');
      expect(first.countryCode, 'US');
      expect(first.latitude, 30.751024);
      expect(first.longitude, -98.675413);
      expect(first.addressLine, '1234 County Rd 102, Llano, TX 78643, USA');
      final town = places[1];
      expect(town.streetName, isNull);
      expect(town.city, 'Llano');
      expect(town.state, 'TX');
      expect(town.latitude, isNull);
      expect(town.longitude, isNull);
      expect(town.addressLine, isNull);
      expect(places[2].latitude, 30.7);
      expect(places[2].longitude, isNull);
    });

    test('S04-1: no places is found with none', () async {
      final result = await GeocoderAddressLookup().find(query);
      expect((result as AddressLookupFound).places, isEmpty);
    });

    test("S04-1: the listener's onError is unavailable", () async {
      answerWith((listener) => listener.onError(listener, 'grpc failed'));
      expect(
        await GeocoderAddressLookup().find(query),
        isA<AddressLookupUnavailable>(),
      );
    });

    test('S04-1: a throw anywhere is unavailable', () async {
      answerWith((_) => throw StateError('IOException'));
      expect(
        await GeocoderAddressLookup().find(query),
        isA<AddressLookupUnavailable>(),
      );
      PigeonOverrides.geocoder_new = ({locale}) =>
          throw StateError('no Geocoder');
      expect(
        await GeocoderAddressLookup().find(query),
        isA<AddressLookupUnavailable>(),
      );
    });

    test('S04-1: a callback that never comes is unavailable once the '
        'timeout ends', () async {
      answerWith((_) {});
      final lookup = GeocoderAddressLookup(
        timeout: const Duration(milliseconds: 50),
      );
      final watch = Stopwatch()..start();
      expect(await lookup.find(query), isA<AddressLookupUnavailable>());
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('S04-1: a second answer from the listener is ignored', () async {
      answerWith((listener) {
        listener.onGeocode(listener, [
          FakeAndroidAddress(street: 'Main St', country: 'US'),
        ]);
        listener.onError(listener, 'late');
        listener.onGeocode(listener, const []);
      });
      final result = await GeocoderAddressLookup().find(query);
      expect(
        (result as AddressLookupFound).places.single.streetName,
        'Main St',
      );
    });
  });

  group('S04-3 AC11: what isAvailable keeps', () {
    var sdkChecks = 0;
    var presenceChecks = 0;

    setUp(() {
      sdkChecks = 0;
      presenceChecks = 0;
      PigeonOverrides.build_getSdkVersion = () async {
        sdkChecks++;
        return sdk;
      };
      PigeonOverrides.geocoder_isPresent = () async {
        presenceChecks++;
        return present;
      };
    });

    test('S04-3 AC11: a true answer is kept for the run: later calls ask '
        'the phone nothing', () async {
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isTrue);
      present = false;
      sdk = 30;
      expect(await lookup.isAvailable(), isTrue);
      expect(await lookup.isAvailable(), isTrue);
      expect(sdkChecks, 1);
      expect(presenceChecks, 1);
    });

    test('S04-3 AC11: a false answer from a completed check (Android 12 or '
        'earlier) is kept', () async {
      sdk = 32;
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isFalse);
      sdk = 34;
      expect(await lookup.isAvailable(), isFalse);
      expect(sdkChecks, 1);
      expect(presenceChecks, 0);
    });

    test('S04-3 AC11: a false answer from a completed check (no Geocoder) '
        'is kept', () async {
      present = false;
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isFalse);
      present = true;
      expect(await lookup.isAvailable(), isFalse);
      expect(sdkChecks, 1);
      expect(presenceChecks, 1);
    });

    test("S04-3 AC11: a check that threw isn't kept: the next call asks "
        'again, and its true answer is then kept', () async {
      var failing = true;
      PigeonOverrides.build_getSdkVersion = () async {
        sdkChecks++;
        if (failing) throw StateError('busy');
        return sdk;
      };
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isFalse);
      expect(sdkChecks, 1);

      failing = false;
      expect(await lookup.isAvailable(), isTrue);
      expect(sdkChecks, 2);
      expect(await lookup.isAvailable(), isTrue);
      expect(sdkChecks, 2);
    });

    test("S04-3 AC11: a Geocoder check that threw isn't kept", () async {
      var failing = true;
      PigeonOverrides.geocoder_isPresent = () async {
        presenceChecks++;
        if (failing) throw StateError('busy');
        return present;
      };
      final lookup = GeocoderAddressLookup();
      expect(await lookup.isAvailable(), isFalse);
      failing = false;
      expect(await lookup.isAvailable(), isTrue);
      expect(presenceChecks, 2);
    });

    test("S04-3 AC11: a check that timed out isn't kept: the next call asks "
        'again', () async {
      var hang = true;
      PigeonOverrides.build_getSdkVersion = () {
        sdkChecks++;
        // A check that never answers while the phone is busy.
        return hang ? Completer<int>().future : Future.value(sdk);
      };
      final lookup = GeocoderAddressLookup(
        timeout: const Duration(milliseconds: 50),
      );
      expect(await lookup.isAvailable(), isFalse);
      expect(sdkChecks, 1);

      hang = false;
      expect(await lookup.isAvailable(), isTrue);
      expect(sdkChecks, 2);
    });

    test('S04-3 AC11: calls while a check runs share it', () async {
      final answer = Completer<int>();
      PigeonOverrides.build_getSdkVersion = () {
        sdkChecks++;
        return answer.future;
      };
      final lookup = GeocoderAddressLookup();
      final first = lookup.isAvailable();
      final second = lookup.isAvailable();
      answer.complete(34);
      expect(await first, isTrue);
      expect(await second, isTrue);
      expect(sdkChecks, 1);
    });

    test('S04-3 AC11: after a failed check, find asks again, and reaches '
        'the Geocoder once the check passes', () async {
      var failing = true;
      PigeonOverrides.build_getSdkVersion = () async {
        if (failing) throw StateError('busy');
        return sdk;
      };
      final lookup = GeocoderAddressLookup();
      expect(await lookup.find(query), isA<AddressLookupUnavailable>());
      expect(geocodersMade, 0);
      failing = false;
      expect(await lookup.find(query), isA<AddressLookupFound>());
      expect(geocodersMade, 1);
    });
  });
}
