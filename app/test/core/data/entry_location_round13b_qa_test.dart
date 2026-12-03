// QA round 13b, S03-19 AC3: the entry form's one prompt through the real
// geolocator adapter (with a fake platform), when the phone's location is
// off as the first new entry form opens.
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../platform/location_service_test.dart' show FakeGeolocatorPlatform;
import 'data_test_helpers.dart';

/// Like a phone, the answer to the prompt is kept.
class _Phone extends FakeGeolocatorPlatform {
  @override
  Future<LocationPermission> requestPermission() async {
    permission = await super.requestPermission();
    return permission;
  }
}

void main() {
  late TestData data;
  late LocalSettingsRepository settings;
  late _Phone platform;
  late PhoneEntryLocation entryLocation;

  setUp(() {
    data = TestData();
    settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
    // A phone that has never asked: permission "denied" until requested,
    // and the user allows it when asked.
    platform = _Phone()
      ..permission = LocationPermission.denied
      ..requested = LocationPermission.whileInUse;
    entryLocation = PhoneEntryLocation(
      // Wired as locationServiceProvider wires it.
      location: GeolocatorLocationService(
        platform,
        () => settings.setValue(SettingKeys.locationPermissionAsked, 'true'),
      ),
      settings: settings,
    );
  });
  tearDown(() => data.close());

  test('QA S03-19 AC3: with location on, the first form shows the prompt '
      'once, records both settings and gets the fix; the next form asks '
      'nothing more and uses the permission', () async {
    expect(await entryLocation.request(), isNotNull);
    expect(platform.calls.where((c) => c == 'requestPermission'), hasLength(1));
    expect(
      await settings.getValue(SettingKeys.locationAskedForEntries),
      'true',
    );
    expect(
      await settings.getValue(SettingKeys.locationPermissionAsked),
      'true',
    );
    expect(await entryLocation.request(), isNotNull);
    expect(platform.calls.where((c) => c == 'requestPermission'), hasLength(1));
  });

  test(
    'QA S03-19 AC3 (D03-192): the first new form opened with the phone\'s '
    'location off can\'t show the prompt; once location is on, a later new '
    'form asks once and records the position',
    () async {
      platform.serviceEnabled = false;
      expect(await entryLocation.request(), isNull);
      expect(platform.calls, isNot(contains('requestPermission')));

      platform.serviceEnabled = true;
      final fix = await entryLocation.request();
      expect(
        platform.calls.where((c) => c == 'requestPermission'),
        hasLength(1),
        reason:
            'askedForEntries: '
            '${await settings.getValue(SettingKeys.locationAskedForEntries)}'
            '; permissionAsked: '
            '${await settings.getValue(SettingKeys.locationPermissionAsked)}'
            '; AC3: "Given location permission has never been asked for, '
            'then the first new entry form asks for it once, through '
            'Android\'s prompt"',
      );
      expect(fix, isNotNull);
    },
    // D03-192: location.askedForEntries is recorded before the request,
    // but the adapter answers "location off" before it reaches the
    // prompt, so the one prompt is spent without being shown.
    skip: false,
  );
}
