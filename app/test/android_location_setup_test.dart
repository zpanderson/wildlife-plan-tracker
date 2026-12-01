// S03-9's Android setup. CI's APK build is the first real check (no Android
// SDK here); these read the files to back it up: the package, the
// permissions, and no background location (NFR-8).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _manifest = 'android/app/src/main/AndroidManifest.xml';

String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

void main() {
  group('S03-9: geolocator and the Android manifest', () {
    test('S03-9: geolocator is a dependency, pinned in pubspec.lock', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final lock = File('pubspec.lock').readAsStringSync();
      expect(pubspec, contains(RegExp(r'^  geolocator: \^', multiLine: true)));
      expect(
        lock,
        contains(
          RegExp(
            r'^  geolocator:\n    dependency: "direct main"',
            multiLine: true,
          ),
        ),
      );
    });

    test('S03-9: the manifest declares fine and coarse location, and no '
        'background location (NFR-8)', () {
      final manifest = _withoutComments(File(_manifest).readAsStringSync());
      for (final permission in [
        'ACCESS_FINE_LOCATION',
        'ACCESS_COARSE_LOCATION',
      ]) {
        expect(
          manifest,
          contains(
            '<uses-permission android:name="android.permission.$permission" />',
          ),
          reason: permission,
        );
      }
      expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
      expect(manifest, isNot(contains('FOREGROUND_SERVICE_LOCATION')));
    });

    test('S03-9 (NFR-8): no app code opens a position stream', () {
      final sources = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in sources) {
        expect(
          file.readAsStringSync(),
          isNot(contains('getPositionStream')),
          reason: file.path,
        );
      }
    });
  });
}
