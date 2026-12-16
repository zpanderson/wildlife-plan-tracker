// S03-15 AC1, AC4 and AC13: the photo packages, the Android manifest, the
// adapters' boundaries, and nothing asked at start-up. CI's APK build is
// the first real check of the manifest (no Android SDK here).
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';

import 'support/photo_fakes.dart';
import 'support/test_app.dart';

const _manifest = 'android/app/src/main/AndroidManifest.xml';

String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

Map<String, String> _libSources() => {
  for (final file in Directory(
    'lib',
  ).listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart') && !file.path.endsWith('.g.dart'))
      file.path: file.readAsStringSync(),
};

/// The photo code (S03-14, S03-15).
Map<String, String> _photoSources() => {
  for (final MapEntry(:key, :value) in _libSources().entries)
    if (key.contains('/photos/') ||
        key.contains('photo_') ||
        key.contains('gallery_saver') ||
        key.contains('exif_reader') ||
        key.contains('image_size_reader') ||
        key.contains('display_copy_maker') ||
        key.contains('add_photos_sheet'))
      key: value,
};

void main() {
  group('S03-15 AC1: packages', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();

    for (final name in [
      'image_picker',
      'flutter_image_compress',
      'gal',
      'native_exif',
      'crypto',
    ]) {
      test('S03-15 AC1: $name is a dependency, pinned in pubspec.lock', () {
        expect(pubspec, contains(RegExp('^  $name: \\^', multiLine: true)));
        expect(
          lock,
          contains(
            RegExp(
              '^  $name:\\n    dependency: "direct main"',
              multiLine: true,
            ),
          ),
        );
      });
    }

    test("S03-15 AC1: exif isn't added: it failed the maintenance check, and the owner chose native_exif (Q112, O21)", () {
      expect(pubspec, isNot(contains(RegExp(r'^  exif:', multiLine: true))));
      expect(lock, isNot(contains(RegExp(r'^  exif:', multiLine: true))));
    });

    test('S03-15 AC1: no other package is added for photos, and there is no custom platform channel', () {
      for (final name in [
        'exif_reader',
        'image',
        'camera',
        'photo_manager',
        'image_gallery_saver',
        'saver_gallery',
      ]) {
        expect(
          pubspec,
          isNot(contains(RegExp('^  $name:', multiLine: true))),
          reason: name,
        );
      }
      // S01-8's disk space check has the app's one channel; the photo code
      // has none. S07-9 (2026-12-15, O76) added the app's second, the
      // tally's screen kept on (core/platform/screen_awake.dart).
      for (final MapEntry(:key, :value) in _photoSources().entries) {
        expect(value, isNot(contains('MethodChannel(')), reason: key);
        expect(value, isNot(contains('EventChannel(')), reason: key);
      }
      final channels = [
        for (final MapEntry(:key, :value) in _libSources().entries)
          if (value.contains('MethodChannel(')) key,
      ];
      expect(
        channels,
        unorderedEquals([
          'lib/core/platform/disk_space.dart',
          'lib/core/platform/screen_awake.dart',
        ]),
      );
    });
  });

  group('S03-15 AC1: the Android manifest', () {
    final manifest = _withoutComments(File(_manifest).readAsStringSync());

    test('S03-15 AC1: still removes READ_EXTERNAL_STORAGE and READ_MEDIA_* (S01-8)', () {
      for (final permission in [
        'READ_EXTERNAL_STORAGE',
        'READ_MEDIA_IMAGES',
        'READ_MEDIA_VIDEO',
        'READ_MEDIA_AUDIO',
      ]) {
        expect(
          manifest,
          contains(
            '<uses-permission android:name="android.permission.$permission" tools:node="remove" />',
          ),
          reason: permission,
        );
      }
    });

    test("S03-15 AC1: declares no CAMERA (image_picker's Android setup doesn't need it) and no ACCESS_MEDIA_LOCATION (Q66)", () {
      expect(manifest, isNot(contains('android.permission.CAMERA')));
      expect(manifest, isNot(contains('ACCESS_MEDIA_LOCATION')));
    });

    test("S03-15 AC1: declares WRITE_EXTERNAL_STORAGE up to API 29 with requestLegacyExternalStorage, as gal 3.0.1's Android setup says", () {
      expect(
        manifest,
        contains(
          RegExp(
            r'<uses-permission\s+android:name="android.permission.WRITE_EXTERNAL_STORAGE"\s+android:maxSdkVersion="29"\s*/>',
          ),
        ),
      );
      expect(manifest, contains('android:requestLegacyExternalStorage="true"'));
    });
  });

  group('S03-15: each package stays in its adapter (D10)', () {
    test('S03-15: image_picker, flutter_image_compress and gal are imported only by their adapters', () {
      const homes = {
        'package:image_picker/': 'lib/core/platform/photo_source.dart',
        'package:flutter_image_compress/':
            'lib/core/platform/display_copy_maker.dart',
        'package:gal/': 'lib/core/platform/gallery_saver.dart',
        'package:native_exif/': 'lib/core/platform/exif_reader.dart',
      };
      for (final MapEntry(key: path, value: source) in _libSources().entries) {
        for (final MapEntry(key: package, value: home) in homes.entries) {
          if (source.contains("import '$package")) {
            expect(path, home, reason: '$path imports $package');
          }
        }
      }
    });
  });

  group(
    'S03-15 AC13: the photo code uses no network API and no Google service',
    () {
      test(
        'S03-15 AC13: the photo files import nothing that reaches the network',
        () {
          final photoFiles = _photoSources();
          expect(photoFiles.length, greaterThanOrEqualTo(15));
          for (final MapEntry(:key, :value) in photoFiles.entries) {
            for (final banned in [
              'package:http/',
              'HttpClient',
              'Socket',
              'network_check',
              'googleapis',
              'google_sign_in',
              'url_launcher',
              'Uri.https',
              'Uri.http',
            ]) {
              expect(
                value,
                isNot(contains(banned)),
                reason: '$key uses $banned',
              );
            }
          }
        },
      );
    },
  );

  group('S03-15 AC4: nothing is asked at start-up', () {
    testWidgets(
      'S03-15 AC4: starting the app asks the camera, the gallery, gal and the location nothing',
      (tester) async {
        final app = TestApp();
        final source = FakePhotoSource();
        final gallery = FakeGallerySaver();
        final location = FakePhotoLocation();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...app.overrides,
              photoSourceProvider.overrideWithValue(source),
              gallerySaverProvider.overrideWithValue(gallery),
              locationServiceProvider.overrideWithValue(location),
            ],
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(source.cameraCalls, 0);
        expect(source.galleryLimits, isEmpty);
        expect(gallery.saves, isEmpty);
        expect(location.calls, 0);
      },
    );
  });
}
