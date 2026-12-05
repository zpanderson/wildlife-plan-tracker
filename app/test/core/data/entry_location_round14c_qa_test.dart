// QA round 14c, S03-19 AC3 and AC4: the re-check of D03-191 (a restore
// clears the location prompt's records) and D03-192 ("location off" no
// longer spends the entry form's one prompt). Everything goes through the
// app's own providers (`entryLocationProvider`, `locationServiceProvider`,
// `backupServiceProvider`) over a fake geolocator platform, so the record
// of the prompt is wired as on a phone. Beyond the developer's tests: the
// app closed with the prompt up, a refusal for good, the map or the camera
// asking first (refused, allowed, or with location off), location turned
// off after the prompt, and a restore onto a phone with records of its own.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';

import '../../support/notification_fakes.dart';
import '../platform/location_service_test.dart' show FakeGeolocatorPlatform;
import 'data_test_helpers.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');

/// A phone that keeps the answer to Android's prompt. While [held] is set,
/// the prompt stays up until it completes.
class _Phone extends FakeGeolocatorPlatform {
  Completer<LocationPermission>? held;

  @override
  Future<LocationPermission> requestPermission() async {
    final gate = held;
    if (gate != null) {
      calls.add('requestPermission');
      permission = await gate.future;
      return permission;
    }
    permission = await super.requestPermission();
    return permission;
  }
}

/// A phone that has never shown the location prompt; the user allows it.
_Phone _neverAsked() => _Phone()
  ..permission = LocationPermission.denied
  ..requested = LocationPermission.whileInUse;

int _prompts(_Phone platform) =>
    platform.calls.where((c) => c == 'requestPermission').length;

/// The app on an in-memory database, its location service the real
/// adapter over whatever `GeolocatorPlatform.instance` is when first read.
ProviderContainer _appOn(AppDatabase db) =>
    ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);

/// An app whose folders are under [tmp]/[name] (path_provider faked), for
/// the restore.
ProviderContainer _appIn(Directory tmp, String name) {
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

Future<String?> _value(ProviderContainer app, String key) =>
    app.read(localSettingsRepositoryProvider).getValue(key);

/// A new entry form's request, through the app's own provider.
Future<LoggedFix?> _newForm(ProviderContainer app) =>
    app.read(entryLocationProvider).request();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late GeolocatorPlatform original;
  setUp(() => original = GeolocatorPlatform.instance);
  tearDown(() => GeolocatorPlatform.instance = original);

  group('QA S03-19 AC3, AC4 (D03-192): the one prompt', () {
    late AppDatabase db;
    late ProviderContainer app;

    void start(_Phone phone) {
      GeolocatorPlatform.instance = phone;
      app = _appOn(db);
    }

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() async {
      app.dispose();
      await db.close();
    });

    test('QA S03-19 AC4 (D03-192): the app closed while the first form\'s '
        'prompt is up: both records are kept, and after the next start no '
        'form asks again, with location on or off', () async {
      final phone = _neverAsked()..held = Completer<LocationPermission>();
      start(phone);
      unawaited(_newForm(app));
      await pumpEventQueue();
      expect(_prompts(phone), 1, reason: 'the prompt is up');
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');
      expect(await _value(app, SettingKeys.locationPermissionAsked), 'true');

      // The app is closed with the prompt up: never answered, so Android
      // still says "denied". The next start, location off, then on.
      app.dispose();
      final next = _neverAsked()..serviceEnabled = false;
      start(next);
      expect(await _newForm(app), isNull);
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');
      next.serviceEnabled = true;
      expect(await _newForm(app), isNull);
      expect(_prompts(next), 0);
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');
    });

    test('QA S03-19 AC3 (D03-192): refused for good at the first form: the '
        'prompt stays spent; later forms with location off, then on, ask '
        'nothing and find nothing', () async {
      final phone = _neverAsked()..requested = LocationPermission.deniedForever;
      start(phone);
      expect(await _newForm(app), isNull);
      expect(_prompts(phone), 1);
      phone.serviceEnabled = false;
      expect(await _newForm(app), isNull);
      phone.serviceEnabled = true;
      expect(await _newForm(app), isNull);
      expect(_prompts(phone), 1);
      expect(phone.calls, isNot(contains('getCurrentPosition')));
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');
    });

    test('QA S03-19 AC3 (D03-192): the map or the camera asks first and the '
        'user refuses: entry forms never ask, with location on, off or on '
        'again', () async {
      final phone = _neverAsked()..requested = LocationPermission.denied;
      start(phone);
      // The map's "my location", the camera intake and "Place on map" all
      // ask through locationServiceProvider.
      expect(
        await app.read(locationServiceProvider).currentPosition(),
        isA<LocationPermissionDenied>(),
      );
      expect(_prompts(phone), 1);
      expect(await _newForm(app), isNull);
      phone.serviceEnabled = false;
      expect(await _newForm(app), isNull);
      phone.serviceEnabled = true;
      expect(await _newForm(app), isNull);
      expect(_prompts(phone), 1);
      expect(await _value(app, SettingKeys.locationAskedForEntries), isNull);
    });

    test('QA S03-19 AC3 (D03-192): the map or the camera asks first while '
        'location is off (no prompt): the first entry form with location on '
        'shows it once', () async {
      final phone = _neverAsked()..serviceEnabled = false;
      start(phone);
      expect(
        await app.read(locationServiceProvider).currentPosition(),
        isA<LocationOff>(),
      );
      expect(await _value(app, SettingKeys.locationPermissionAsked), isNull);
      expect(await _newForm(app), isNull, reason: 'location still off');
      expect(_prompts(phone), 0);
      phone.serviceEnabled = true;
      expect(await _newForm(app), isNotNull);
      expect(await _newForm(app), isNotNull);
      expect(_prompts(phone), 1);
    });

    test('QA S03-19 AC3 (D03-192): the prompt shown and allowed, location '
        'turned off before the fix: none, and the prompt stays spent; a form '
        'with location still off asks nothing; with location on, the fix '
        'without a prompt', () async {
      final phone = _neverAsked()
        ..fix = () async => throw const LocationServiceDisabledException();
      start(phone);
      expect(await _newForm(app), isNull);
      expect(_prompts(phone), 1);
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');

      phone.serviceEnabled = false;
      expect(await _newForm(app), isNull);
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');
      phone
        ..serviceEnabled = true
        ..fix = () async => FakeGeolocatorPlatform.position(30.75, -98.67);
      expect(await _newForm(app), isNotNull);
      expect(_prompts(phone), 1);
    });

    test('QA S03-19 AC3 (D03-192): location turned off while the prompt is '
        'up, and the user refuses: the prompt stays spent', () async {
      final phone = _neverAsked()..held = Completer<LocationPermission>();
      start(phone);
      final form = _newForm(app);
      await pumpEventQueue();
      phone
        ..serviceEnabled = false
        ..held!.complete(LocationPermission.denied);
      expect(await form, isNull);
      phone
        ..held = null
        ..serviceEnabled = true;
      expect(await _newForm(app), isNull);
      expect(_prompts(phone), 1);
      expect(await _value(app, SettingKeys.locationAskedForEntries), 'true');
    });

    test('QA S03-19 AC3 (D03-192): permission already given in Android\'s '
        'settings, location off at the first form: no prompt ever; the fix '
        'once location is on', () async {
      final phone = _Phone()..serviceEnabled = false;
      start(phone);
      expect(await _newForm(app), isNull);
      phone.serviceEnabled = true;
      expect(await _newForm(app), isNotNull);
      expect(await _newForm(app), isNotNull);
      expect(_prompts(phone), 0);
    });
  });

  group('QA S03-19 AC3, AC4 (D03-191): a restore through the app', () {
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_pathProvider, null),
    );

    test("QA S03-19 AC3 (D03-191): phone A's backup carries all four "
        'phone records; phone B, which had records of its own, restores it '
        'with backupServiceProvider: none of the four is left, the other '
        'settings are A\'s, and B\'s first entry form shows the prompt once '
        'and records it again', () async {
      final tmp = await Directory.systemTemp.createTemp('qa14c_restore_');
      addTearDown(() => tmp.delete(recursive: true));
      const phoneKeys = [
        SettingKeys.remindersPermissionAsked,
        SettingKeys.remindersScheduledAt,
        SettingKeys.locationAskedForEntries,
        SettingKeys.locationPermissionAsked,
      ];

      final a = _appIn(tmp, 'a');
      await TestData(a.read(databaseProvider)).property('Home Ranch');
      final settingsA = a.read(localSettingsRepositoryProvider);
      await settingsA.setValues({
        for (final key in phoneKeys) key: 'true',
        SettingKeys.lastPropertyId: 'from-a',
      });
      final zip =
          (await a
                  .read(backupServiceProvider)
                  .export(localDate: DateTime(2026, 3, 14)))
              .copySync(p.join(tmp.path, 'backup.zip'));
      a.dispose();

      final phone = _neverAsked();
      GeolocatorPlatform.instance = phone;
      final b = _appIn(tmp, 'b');
      await b.read(localSettingsRepositoryProvider).setValues({
        SettingKeys.locationAskedForEntries: 'true',
        SettingKeys.remindersPermissionAsked: 'true',
      });
      final service = b.read(backupServiceProvider);
      await service.restore(await service.prepareRestore(zip));

      for (final key in phoneKeys) {
        expect(await _value(b, key), isNull, reason: key);
      }
      expect(await _value(b, SettingKeys.lastPropertyId), 'from-a');

      expect(await _newForm(b), isNotNull);
      expect(_prompts(phone), 1);
      expect(await _value(b, SettingKeys.locationAskedForEntries), 'true');
      expect(await _value(b, SettingKeys.locationPermissionAsked), 'true');
      expect(await _newForm(b), isNotNull);
      expect(_prompts(phone), 1);
      b.dispose();
    });

    test('QA S03-19 AC4 (observation 310): a phone that refused the prompt '
        'once restores its own backup: the restore clears its records, so '
        'its next entry form shows the prompt a second time on this '
        'install', () async {
      final tmp = await Directory.systemTemp.createTemp('qa14c_same_');
      addTearDown(() => tmp.delete(recursive: true));
      final phone = _neverAsked()..requested = LocationPermission.denied;
      GeolocatorPlatform.instance = phone;
      final b = _appIn(tmp, 'b');
      await TestData(b.read(databaseProvider)).property('Home Ranch');
      expect(await _newForm(b), isNull);
      expect(_prompts(phone), 1);
      final zip =
          (await b
                  .read(backupServiceProvider)
                  .export(localDate: DateTime(2026, 3, 14)))
              .copySync(p.join(tmp.path, 'backup.zip'));
      final service = b.read(backupServiceProvider);
      await service.restore(await service.prepareRestore(zip));

      expect(await _newForm(b), isNull);
      // What the build does today (Q97's rule for the reminders' prompt
      // applied to location, D03-191); observation 310 is for the analyst.
      expect(_prompts(phone), 2);
      b.dispose();
    });
  });
}
