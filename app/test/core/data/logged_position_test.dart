// S03-19: storing where an entry was logged (AC2, AC5), and the entry
// form's one request for the phone's position (AC1, AC3) with the
// geolocator adapter's record of Android's prompt.
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../platform/location_service_test.dart' show FakeGeolocatorPlatform;
import 'data_test_helpers.dart';

/// A [LocationService] that answers [result], and stands for Android's
/// prompt: asked while not [permitted], it counts a prompt and then grants
/// or refuses as [grantOnPrompt] says.
class PromptingLocation implements LocationService {
  PromptingLocation({this.permitted = false, this.grantOnPrompt = true});

  bool permitted;
  bool grantOnPrompt;
  LocationResult result = const LocationFound(
    latitude: 30.7510241234,
    longitude: -98.6754139876,
    accuracyMeters: 7.9,
  );
  var prompts = 0;
  final timeouts = <Duration>[];

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) async {
    timeouts.add(timeout);
    if (!permitted) {
      prompts++;
      permitted = grantOnPrompt;
      if (!permitted) return const LocationPermissionDenied();
    }
    return result;
  }
}

class _ThrowingLocation implements LocationService {
  @override
  Future<bool> hasPermission() => throw StateError('broken');

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) => throw StateError('broken');
}

void main() {
  late TestData data;
  late String propertyId;

  EntryFields fields({String description = 'Filled the feeders'}) =>
      EntryFields(
        propertyId: propertyId,
        activity: Activity.supplementalFood,
        startDate: DateTime.utc(2026, 3, 14),
        description: description,
      );

  final fix = LoggedFix.tryCreate(30.7510241234, -98.6754139876, 7.9)!;

  setUp(() async {
    data = TestData();
    data.stamps.now = DateTime.utc(2026, 3, 14, 20);
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  group('S03-19 AC5: LogEntryRepository and the logged position', () {
    test('S03-19 AC2, AC5: addLogged stores the three columns as the phone '
        'reported them; add stores none', () async {
      final logged = await data.entries.addLogged(fields(), fix);
      expect(logged.loggedLatitude, 30.7510241234);
      expect(logged.loggedLongitude, -98.6754139876);
      expect(logged.loggedAccuracyM, 7.9);
      final stored = (await data.entries.getEntry(logged.id))!;
      expect(stored.loggedLatitude, 30.7510241234);
      expect(stored.loggedAccuracyM, 7.9);

      final plain = await data.entries.add(fields());
      expect(plain.loggedLatitude, isNull);
      expect(plain.loggedLongitude, isNull);
      expect(plain.loggedAccuracyM, isNull);
      expect(
        (await data.entries.addLogged(fields(), null)).loggedLatitude,
        isNull,
      );
    });

    test('S03-19 AC5: update never changes the logged position: editing the '
        'date, the text or the practice leaves it as it was', () async {
      final logged = await data.entries.addLogged(fields(), fix);
      final updated = await data.entries.update(
        logged.id,
        EntryFields(
          propertyId: propertyId,
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 3, 1),
          description: 'Cleared brush',
        ),
      );
      expect(updated.description, 'Cleared brush');
      expect(updated.loggedLatitude, 30.7510241234);
      expect(updated.loggedLongitude, -98.6754139876);
      expect(updated.loggedAccuracyM, 7.9);

      final none = await data.entries.add(fields());
      final stillNone = await data.entries.update(
        none.id,
        fields(description: 'Edited'),
      );
      expect(stillNone.loggedLatitude, isNull);
    });

    test('S03-19 AC5 (M10): the three logged columns are one set-once group '
        'in the registry', () {
      final table = tableRegistry['log_entries'];
      for (final column in [
        'logged_latitude',
        'logged_longitude',
        'logged_accuracy_m',
      ]) {
        expect(table.columns[column], ColumnRole.setOnce, reason: column);
      }
      expect(
        table.groups,
        contains(
          unorderedEquals([
            'logged_latitude',
            'logged_longitude',
            'logged_accuracy_m',
          ]),
        ),
      );
    });

    test('S03-19 AC2: EntryService.add stores the position with the entry '
        'in its transaction, and nothing when the entry is refused', () async {
      final service = EntryService(
        db: data.db,
        entries: data.entries,
        entryFeatures: EntryFeatureRepository(
          data.db,
          clock: data.stamps.clock,
          currentUserId: data.stamps.currentUserId,
        ),
      );
      final entry = await service.add(fields(), loggedPosition: fix);
      expect(entry.loggedAccuracyM, 7.9);
      await expectLater(
        service.add(
          fields(),
          featureIds: ['not-a-feature'],
          loggedPosition: fix,
        ),
        throwsA(anything),
      );
      final rows = await data.db.select(data.db.logEntries).get();
      expect(rows, hasLength(1));
    });
  });

  group('S03-19 AC1, AC3: PhoneEntryLocation', () {
    late LocalSettingsRepository settings;
    setUp(
      () =>
          settings = LocalSettingsRepository(data.db, clock: data.stamps.clock),
    );

    test(
      'S03-19 AC1, AC3: the first entry form asks once, with a 30-second '
      'timeout, records location.askedForEntries, and gets the fix',
      () async {
        final location = PromptingLocation();
        final entryLocation = PhoneEntryLocation(
          location: location,
          settings: settings,
        );
        expect(await entryLocation.request(), fix);
        expect(location.prompts, 1);
        expect(location.timeouts, [const Duration(seconds: 30)]);
        expect(
          await settings.getValue(SettingKeys.locationAskedForEntries),
          'true',
        );
      },
    );

    test(
      'S03-19 AC3: after a refusal, later forms never ask again and ask '
      'for no position; once permission is given (by the map), it is used',
      () async {
        final location = PromptingLocation(grantOnPrompt: false);
        final entryLocation = PhoneEntryLocation(
          location: location,
          settings: settings,
        );
        expect(await entryLocation.request(), isNull);
        expect(await entryLocation.request(), isNull);
        expect(await entryLocation.request(), isNull);
        expect(location.prompts, 1);
        expect(location.timeouts, hasLength(1));

        location.permitted = true;
        expect(await entryLocation.request(), fix);
        expect(location.prompts, 1);
      },
    );

    test('S03-19 AC3: when the map or the camera has already asked, the entry '
        'form never asks, and records nothing', () async {
      await settings.setValue(SettingKeys.locationPermissionAsked, 'true');
      final location = PromptingLocation();
      final entryLocation = PhoneEntryLocation(
        location: location,
        settings: settings,
      );
      expect(await entryLocation.request(), isNull);
      expect(location.prompts, 0);
      expect(location.timeouts, isEmpty);
      expect(
        await settings.getValue(SettingKeys.locationAskedForEntries),
        isNull,
      );
      location.permitted = true;
      expect(await entryLocation.request(), fix);
    });

    test('S03-19 AC2: location off, a timeout, a refusal, an error and a '
        'fix without a usable accuracy all give no position', () async {
      final location = PromptingLocation(permitted: true);
      final entryLocation = PhoneEntryLocation(
        location: location,
        settings: settings,
      );
      for (final result in <LocationResult>[
        const LocationOff(),
        const LocationTimedOut(),
        const LocationPermissionDenied(),
        const LocationPermissionDeniedForever(),
        const LocationFound(
          latitude: 30.75,
          longitude: -98.67,
          accuracyMeters: double.nan,
        ),
        const LocationFound(
          latitude: 30.75,
          longitude: -98.67,
          accuracyMeters: -1,
        ),
        const LocationFound(latitude: 91, longitude: -98.67, accuracyMeters: 8),
      ]) {
        location.result = result;
        expect(await entryLocation.request(), isNull, reason: '$result');
      }
      expect(
        await PhoneEntryLocation(
          location: _ThrowingLocation(),
          settings: settings,
        ).request(),
        isNull,
      );
      expect(await const NoEntryLocation().request(), isNull);
    });
  });

  group('S03-19 AC3: the geolocator adapter and the prompt', () {
    test('S03-19 AC3: Android\'s prompt is recorded just before it is asked '
        'for, whoever asks; not when permission is already given or refused '
        'for good', () async {
      final platform = FakeGeolocatorPlatform()
        ..permission = LocationPermission.denied;
      var recorded = 0;
      final service = GeolocatorLocationService(platform, () async {
        recorded++;
        platform.calls.add('recorded');
      });
      await service.currentPosition();
      expect(recorded, 1);
      expect(
        platform.calls.indexOf('recorded'),
        platform.calls.indexOf('requestPermission') - 1,
      );

      for (final permission in [
        LocationPermission.whileInUse,
        LocationPermission.always,
        LocationPermission.deniedForever,
      ]) {
        platform.permission = permission;
        await service.currentPosition();
      }
      expect(recorded, 1);
    });

    test(
      'S03-19 AC3: a failing record never stops the prompt or the fix',
      () async {
        final platform = FakeGeolocatorPlatform()
          ..permission = LocationPermission.denied;
        final service = GeolocatorLocationService(
          platform,
          () async => throw StateError('disk full'),
        );
        expect(await service.currentPosition(), isA<LocationFound>());
        expect(platform.calls, contains('requestPermission'));
      },
    );

    test('S03-19 AC3: hasPermission asks nothing: true only while granted, '
        'false when it fails', () async {
      final platform = FakeGeolocatorPlatform();
      final service = GeolocatorLocationService(platform);
      final answers = <LocationPermission, bool>{
        LocationPermission.whileInUse: true,
        LocationPermission.always: true,
        LocationPermission.denied: false,
        LocationPermission.deniedForever: false,
        LocationPermission.unableToDetermine: false,
      };
      for (final MapEntry(key: permission, value: granted) in answers.entries) {
        platform.permission = permission;
        expect(await service.hasPermission(), granted, reason: '$permission');
      }
      expect(platform.calls, isNot(contains('requestPermission')));
      expect(platform.calls, isNot(contains('getCurrentPosition')));
      expect(await const UnavailableLocationService().hasPermission(), isFalse);
    });
  });
}
