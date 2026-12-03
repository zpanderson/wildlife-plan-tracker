// S04-1 AC7: the address lookup's Android setup. CI's APK build (AC8) is
// the first real check (no Android SDK here); these read the files to back
// it up: the packages, no new permission and no `<queries>` entry in the
// app's manifest, the plugin's own manifest empty, and minSdk 24.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _manifest = 'android/app/src/main/AndroidManifest.xml';

String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

/// The `android:name` of each `<uses-permission>` in [xml].
List<String> _permissions(String xml) => [
  for (final match in RegExp(
    r'<uses-permission\b[^>]*android:name="([^"]+)"',
    dotAll: true,
  ).allMatches(xml))
    match.group(1)!,
];

/// The `<queries>` element's content.
String _queries(String xml) =>
    RegExp(r'<queries>(.*?)</queries>', dotAll: true).firstMatch(xml)?[1] ?? '';

/// The root folder of the resolved package [name], from
/// `.dart_tool/package_config.json`.
Directory _packageRoot(String name) {
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final packages = (config['packages']! as List).cast<Map<String, Object?>>();
  final entry = packages.firstWhere((p) => p['name'] == name);
  final root = Uri.parse(entry['rootUri']! as String);
  return Directory.fromUri(
    root.isAbsolute
        ? root
        : File('.dart_tool/package_config.json').absolute.uri.resolveUri(root),
  );
}

void main() {
  group('S04-1 AC7: the address lookup and the Android manifest', () {
    test('S04-1: geocoding and geocoding_android are direct dependencies, '
        'pinned in pubspec.lock (O24, O29)', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final lock = File('pubspec.lock').readAsStringSync();
      for (final name in ['geocoding', 'geocoding_android']) {
        expect(
          pubspec,
          contains(RegExp('^  $name: \\^', multiLine: true)),
          reason: name,
        );
        expect(
          lock,
          contains(
            RegExp(
              '^  $name:\\n    dependency: "direct main"',
              multiLine: true,
            ),
          ),
          reason: name,
        );
      }
    });

    test('S04-1 AC7: the manifest declares the same permissions as v0.3.0, '
        'and none for the lookup', () {
      final manifest = _withoutComments(File(_manifest).readAsStringSync());
      expect(_permissions(manifest), [
        'android.permission.READ_EXTERNAL_STORAGE',
        'android.permission.READ_MEDIA_IMAGES',
        'android.permission.READ_MEDIA_VIDEO',
        'android.permission.READ_MEDIA_AUDIO',
        'android.permission.INTERNET',
        'android.permission.POST_NOTIFICATIONS',
        'android.permission.RECEIVE_BOOT_COMPLETED',
        'android.permission.ACCESS_FINE_LOCATION',
        'android.permission.ACCESS_COARSE_LOCATION',
        'android.permission.WRITE_EXTERNAL_STORAGE',
      ]);
    });

    test('S04-1 AC7: <queries> has no entry for the lookup: only text '
        'processing and the browsers', () {
      final manifest = _withoutComments(File(_manifest).readAsStringSync());
      expect(RegExp('<queries>').allMatches(manifest), hasLength(1));
      final queries = _queries(manifest);
      final actions = [
        for (final match in RegExp(
          r'<action android:name="([^"]+)"',
        ).allMatches(queries))
          match.group(1)!,
      ];
      expect(actions, [
        'android.intent.action.PROCESS_TEXT',
        'android.intent.action.VIEW',
        'android.intent.action.VIEW',
      ]);
      expect(queries, isNot(contains('<package')));
      expect(queries, isNot(contains('<provider')));
      expect(queries.toLowerCase(), isNot(contains('geocod')));
      expect(manifest.toLowerCase(), isNot(contains('geocod')));
    });

    test("S04-1 AC7: the plugin's own manifest is empty: no permission, no "
        '<queries>, no component (design 4.1)', () {
      final manifest = File(
        '${_packageRoot('geocoding_android').path}'
        '/android/src/main/AndroidManifest.xml',
      );
      expect(manifest.existsSync(), isTrue);
      final xml = _withoutComments(manifest.readAsStringSync());
      expect(xml, isNot(contains('<uses-permission')));
      expect(xml, isNot(contains('<queries')));
      expect(xml, isNot(contains('<application')));
    });

    test('S04-1 AC7: minSdk stays 24', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(
        RegExp(
          r'^\s*minSdk = (\S+)$',
          multiLine: true,
        ).allMatches(gradle).map((m) => m[1]),
        ['24'],
      );
    });
  });
}
