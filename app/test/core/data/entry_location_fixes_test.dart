// S03-19 AC3, round 13b's defects in the entry form's one prompt:
// D03-191 (a restore brings back the other phone's "already asked"
// records) and D03-192 (the prompt spent unseen while location is off).
// The prompt goes through the real geolocator adapter over a fake
// platform, wired as `locationServiceProvider` wires it; the restore
// through the app's own wiring, faking only path_provider's folders.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../../support/notification_fakes.dart';
import '../platform/location_service_test.dart' show FakeGeolocatorPlatform;
import 'data_test_helpers.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

/// A phone that keeps the answer to Android's prompt, and can turn location
/// off while a fix is being found.
class _Phone extends FakeGeolocatorPlatform {
  @override
  Future<LocationPermission> requestPermission() async {
    permission = await super.requestPermission();
    return permission;
  }
}

/// The entry form's request on [settings], through the real adapter over
/// [platform], recording the prompt as `locationServiceProvider` does.
PhoneEntryLocation _entryLocation(
  _Phone platform,
  LocalSettingsRepository settings,
) => PhoneEntryLocation(
  location: GeolocatorLocationService(
    platform,
    () => settings.setValue(SettingKeys.locationPermissionAsked, 'true'),
  ),
  settings: settings,
);

/// A phone that has never shown the location prompt; the user allows it.
_Phone _neverAsked() => _Phone()
  ..permission = LocationPermission.denied
  ..requested = LocationPermission.whileInUse;

int _prompts(_Phone platform) =>
    platform.calls.where((c) => c == 'requestPermission').length;

ProviderContainer _app(Directory tmp, String name) {
  final docs = Directory(p.join(tmp.path, name, 'app_flutter'))
    ..createSync(recursive: true);
  final cache = Directory(p.join(tmp.path, name, 'cache'))
    ..createSync(recursive: true);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_pathProvider, (call) async {
        return switch (call.method) {
          'getApplicationDocumentsDirectory' => docs.path,
          'getTemporaryDirectory' => cache.path,
          _ => null,
        };
      });
  return ProviderContainer(
    overrides: [
      notificationSchedulerProvider.overrideWithValue(
        FakeNotificationScheduler(),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  group('S03-19 AC3 (D03-192): location off at the first new form', () {
    late TestData data;
    late LocalSettingsRepository settings;

    setUp(() {
      data = TestData();
      settings = LocalSettingsRepository(data.db, clock: data.stamps.clock);
    });
    tearDown(() => data.close());

    test('S03-19 AC3 (D03-192): forms opened with location off show no prompt '
        'and spend none; the first form with location on shows it once, '
        'records location.askedForEntries and gets the fix', () async {
      final platform = _neverAsked()..serviceEnabled = false;
      final entryLocation = _entryLocation(platform, settings);
      expect(await entryLocation.request(), isNull);
      expect(await entryLocation.request(), isNull);
      expect(_prompts(platform), 0);
      expect(
        await settings.getValue(SettingKeys.locationAskedForEntries),
        isNull,
      );
      expect(
        await settings.getValue(SettingKeys.locationPermissionAsked),
        isNull,
      );

      platform.serviceEnabled = true;
      expect(await entryLocation.request(), isNotNull);
      expect(_prompts(platform), 1);
      expect(
        await settings.getValue(SettingKeys.locationAskedForEntries),
        'true',
      );
      // At most once per install (AC4).
      expect(await entryLocation.request(), isNotNull);
      expect(_prompts(platform), 1);
    });

    test(
      'S03-19 AC3 (D03-192): refused at the first form with location on, '
      'the prompt stays spent even when later forms find location off',
      () async {
        final platform = _neverAsked()..requested = LocationPermission.denied;
        final entryLocation = _entryLocation(platform, settings);
        expect(await entryLocation.request(), isNull);
        expect(_prompts(platform), 1);
        platform.serviceEnabled = false;
        expect(await entryLocation.request(), isNull);
        platform.serviceEnabled = true;
        expect(await entryLocation.request(), isNull);
        expect(_prompts(platform), 1);
        expect(
          await settings.getValue(SettingKeys.locationAskedForEntries),
          'true',
        );
      },
    );

    test(
      'S03-19 AC3 (D03-192): the prompt shown, then location turned off '
      'while the fix is found: no position, and the prompt stays spent',
      () async {
        final platform = _neverAsked()
          ..fix = () async => throw const LocationServiceDisabledException();
        final entryLocation = _entryLocation(platform, settings);
        expect(await entryLocation.request(), isNull);
        expect(_prompts(platform), 1);
        expect(
          await settings.getValue(SettingKeys.locationAskedForEntries),
          'true',
        );
        platform.fix = () async =>
            FakeGeolocatorPlatform.position(30.75, -98.67);
        expect(await entryLocation.request(), isNotNull);
        expect(_prompts(platform), 1);
      },
    );

    test('S03-19 AC3 (D03-192): location off at the first form, then the map '
        'asks: the entry form never asks, and uses the permission', () async {
      final platform = _neverAsked()..serviceEnabled = false;
      final entryLocation = _entryLocation(platform, settings);
      expect(await entryLocation.request(), isNull);

      platform.serviceEnabled = true;
      // The map's "my location" (S03-9), through the same adapter.
      final map = GeolocatorLocationService(
        platform,
        () => settings.setValue(SettingKeys.locationPermissionAsked, 'true'),
      );
      expect(await map.currentPosition(), isA<LocationFound>());
      expect(_prompts(platform), 1);

      expect(await entryLocation.request(), isNotNull);
      expect(_prompts(platform), 1);
      expect(
        await settings.getValue(SettingKeys.locationAskedForEntries),
        isNull,
      );
    });
  });

  group('S03-19 AC3, AC4 (D03-191): a restore', () {
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_pathProvider, null),
    );

    test('S03-19 AC3 (D03-191): clearedByRestore holds both records of the '
        'location prompt', () {
      expect(
        SettingKeys.clearedByRestore,
        containsAll([
          SettingKeys.locationAskedForEntries,
          SettingKeys.locationPermissionAsked,
        ]),
      );
    });

    test("S03-19 AC3 (D03-191): a phone restored from another phone's backup, "
        "through the app's own restore, has neither record, and its first new "
        'entry form shows the prompt once', () async {
      final tmp = await Directory.systemTemp.createTemp('d03_191_restore_');
      addTearDown(() => tmp.delete(recursive: true));

      // Phone A asked from an entry form and from the map, then exports.
      final a = _app(tmp, 'a');
      final settingsA = a.read(localSettingsRepositoryProvider);
      await TestData(a.read(databaseProvider)).property('Home Ranch');
      await settingsA.setValues({
        SettingKeys.locationAskedForEntries: 'true',
        SettingKeys.locationPermissionAsked: 'true',
      });
      final zip =
          (await a
                  .read(backupServiceProvider)
                  .export(localDate: DateTime(2026, 3, 14)))
              .copySync(p.join(tmp.path, 'backup.zip'));
      a.dispose();

      // Phone B, which has never asked, restores A's backup.
      final b = _app(tmp, 'b');
      final service = b.read(backupServiceProvider);
      await service.restore(await service.prepareRestore(zip));
      final settingsB = b.read(localSettingsRepositoryProvider);
      expect(
        await settingsB.getValue(SettingKeys.locationAskedForEntries),
        isNull,
      );
      expect(
        await settingsB.getValue(SettingKeys.locationPermissionAsked),
        isNull,
      );
      final properties = await b
          .read(databaseProvider)
          .select(b.read(databaseProvider).properties)
          .get();
      expect(properties.map((row) => row.name), ['Home Ranch']);

      final platform = _neverAsked();
      expect(await _entryLocation(platform, settingsB).request(), isNotNull);
      expect(_prompts(platform), 1);
      b.dispose();
    });
  });
}
