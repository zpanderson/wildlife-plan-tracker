// S14-7: the text recognizer's Android setup. CI's builds are the first
// real check (no Android SDK here); these read the files to back it up.
// android_address_lookup_setup_test.dart pins minSdk 24 and the app's own
// permissions.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _plugin = 'google_mlkit_text_recognition';

/// The root folder of the resolved package [name].
Directory _packageRoot(String name) {
  final file = File('.dart_tool/package_config.json').absolute;
  final config = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  final packages = (config['packages']! as List).cast<Map<String, Object?>>();
  final entry = packages.firstWhere((p) => p['name'] == name);
  return Directory.fromUri(file.uri.resolve('${entry['rootUri']! as String}/'));
}

void main() {
  final root = _packageRoot(_plugin).path;
  final gradle = File('${root}android/build.gradle').readAsStringSync();

  test('S14-7: R8 is told of every recognizer the plugin names but does not '
      'bring, and of nothing else', () {
    // The rules file is the one Flutter's Gradle plugin looks for.
    final rules = {
      for (final match in RegExp(
        r'^-dontwarn (\S+)\.\*\*$',
        multiLine: true,
      ).allMatches(File('android/app/proguard-rules.pro').readAsStringSync()))
        match[1],
    };
    final kotlin = Directory('${root}android/src/main/kotlin')
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => file.readAsStringSync())
        .join('\n');
    final named = {
      for (final match in RegExp(
        r'import (com\.google\.mlkit\.vision\.text\.([a-z]+))\.[A-Z]',
      ).allMatches(kotlin))
        match[2]!: match[1]!,
    };
    expect(named, contains('latin'));
    final notBrought = {
      for (final match in RegExp(
        r'compileOnly\("com\.google\.mlkit:text-recognition-([a-z]+):',
      ).allMatches(gradle))
        match[1],
    };
    expect({...named.keys}..remove('latin'), notBrought);
    expect(rules, {for (final script in notBrought) named[script]});
  });

  test('S14-7: the plugin brings the bundled Latin model, which needs no '
      'download, and runs on Android versions the app does', () {
    expect(
      gradle,
      contains('implementation("com.google.mlkit:text-recognition:'),
    );
    expect(gradle, isNot(contains('play-services-mlkit')));
    final minSdk = RegExp(r'minSdk = (\d+)').firstMatch(gradle)![1]!;
    expect(int.parse(minSdk), lessThanOrEqualTo(24));
  });
}
