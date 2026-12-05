// S03-9: the geolocator implementation behind `LocationService` (D10),
// with a fake of geolocator's platform interface, so no plugin runs.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

/// Answers what a test sets, and records every call.
class FakeGeolocatorPlatform extends GeolocatorPlatform {
  var serviceEnabled = true;
  var permission = LocationPermission.whileInUse;

  /// What `requestPermission` answers.
  var requested = LocationPermission.whileInUse;

  /// What `getCurrentPosition` does: a position, or throws.
  Future<Position> Function() fix = () async => position(30.751024, -98.675413);

  final calls = <String>[];
  final settings = <LocationSettings?>[];

  static Position position(
    double latitude,
    double longitude, {
    double accuracy = 8,
    bool hasAccuracy = true,
  }) => Position(
    latitude: latitude,
    longitude: longitude,
    timestamp: DateTime.utc(2026, 11, 28),
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    hasAccuracy: hasAccuracy,
  );

  @override
  Future<bool> isLocationServiceEnabled() async {
    calls.add('isLocationServiceEnabled');
    return serviceEnabled;
  }

  @override
  Future<LocationPermission> checkPermission() async {
    calls.add('checkPermission');
    return permission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    calls.add('requestPermission');
    return requested;
  }

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) {
    calls.add('getCurrentPosition');
    settings.add(locationSettings);
    return fix();
  }

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    calls.add('getPositionStream');
    return const Stream.empty();
  }
}

void main() {
  late FakeGeolocatorPlatform platform;
  late GeolocatorLocationService service;

  setUp(() {
    platform = FakeGeolocatorPlatform();
    service = GeolocatorLocationService(platform);
  });

  group('S03-9: one fix through geolocator', () {
    test(
      'S03-9 AC2: a fix gives its position and accuracy, from one '
      'request with the 30-second time limit and no stream (NFR-8)',
      () async {
        final result = await service.currentPosition();
        expect(result, isA<LocationFound>());
        final found = result as LocationFound;
        expect(found.latitude, 30.751024);
        expect(found.longitude, -98.675413);
        expect(found.accuracyMeters, 8);
        expect(platform.calls, [
          'isLocationServiceEnabled',
          'checkPermission',
          'getCurrentPosition',
        ]);
        expect(
          platform.settings.single?.timeLimit,
          const Duration(seconds: 30),
        );
        expect(locationTimeout, const Duration(seconds: 30));
      },
    );

    test('S03-9 AC2: the timeout given is the one used', () async {
      await service.currentPosition(timeout: const Duration(seconds: 5));
      expect(platform.settings.single?.timeLimit, const Duration(seconds: 5));
    });

    test('S03-9 AC3: making the service asks nothing of the phone (no '
        'prompt at start-up)', () {
      GeolocatorLocationService(platform);
      expect(platform.calls, isEmpty);
    });

    test('S03-9 AC3: the permission is asked the first time a position is '
        'needed', () async {
      platform.permission = LocationPermission.denied;
      platform.requested = LocationPermission.whileInUse;
      expect(await service.currentPosition(), isA<LocationFound>());
      expect(platform.calls, [
        'isLocationServiceEnabled',
        'checkPermission',
        'requestPermission',
        'getCurrentPosition',
      ]);
    });

    test('S03-9 AC3: permission refused gives "permission denied", with no '
        'fix asked for', () async {
      platform.permission = LocationPermission.denied;
      platform.requested = LocationPermission.denied;
      expect(await service.currentPosition(), isA<LocationPermissionDenied>());
      expect(platform.calls, isNot(contains('getCurrentPosition')));
    });

    test('S03-9 AC3: refused for good gives "denied for good", and Android '
        "isn't asked again", () async {
      platform.permission = LocationPermission.deniedForever;
      expect(
        await service.currentPosition(),
        isA<LocationPermissionDeniedForever>(),
      );
      expect(platform.calls, ['isLocationServiceEnabled', 'checkPermission']);
    });

    test('S03-9 AC3: location turned off gives "location off", before any '
        'prompt', () async {
      platform.serviceEnabled = false;
      platform.permission = LocationPermission.denied;
      expect(await service.currentPosition(), isA<LocationOff>());
      expect(platform.calls, ['isLocationServiceEnabled']);
    });

    test('S03-9 AC3: no fix within the time limit gives "timeout"', () async {
      platform.fix = () async => throw TimeoutException('no fix');
      expect(await service.currentPosition(), isA<LocationTimedOut>());
    });

    test('S03-9 AC3: location turned off or refused while asking maps to '
        'its message, and nothing else throws', () async {
      platform.fix = () async => throw const LocationServiceDisabledException();
      expect(await service.currentPosition(), isA<LocationOff>());
      platform.fix = () async => throw const PermissionDeniedException('no');
      expect(await service.currentPosition(), isA<LocationPermissionDenied>());
      platform.fix = () async => throw StateError('plugin failed');
      expect(await service.currentPosition(), isA<LocationTimedOut>());
    });

    test(
      'S03-9 AC2: a fix with no accuracy, or out of range, is no fix',
      () async {
        platform.fix = () async =>
            FakeGeolocatorPlatform.position(30.75, -98.68, hasAccuracy: false);
        expect(await service.currentPosition(), isA<LocationTimedOut>());
        platform.fix = () async => FakeGeolocatorPlatform.position(91, -98.68);
        expect(await service.currentPosition(), isA<LocationTimedOut>());
      },
    );

    test("S03-9: the app's location service is geolocator's", () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(locationServiceProvider),
        isA<GeolocatorLocationService>(),
      );
    });
  });
}
