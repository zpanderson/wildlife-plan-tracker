// S03-26 AC1: the backup's packages are added and pinned. Their checks on
// pub.dev (maintained, Flutter version, minSdk 24) are recorded in the
// story's handoff.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('S03-26 AC1: archive, share_plus and crypto are direct dependencies, '
      'pinned in pubspec.lock', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    for (final name in ['archive', 'share_plus', 'crypto']) {
      expect(
        RegExp('^  $name: \\^\\d', multiLine: true).hasMatch(pubspec),
        isTrue,
        reason: name,
      );
      expect(
        RegExp(
          '^  $name:\\n    dependency: "direct main"',
          multiLine: true,
        ).hasMatch(lock),
        isTrue,
        reason: name,
      );
    }
  });

  test('S03-26: the free-space channel in MainActivity.kt is the one '
      'ChannelDiskSpace calls', () {
    const channel = 'com.wildlifeplantracker.app/disk_space';
    expect(
      File(
        'android/app/src/main/kotlin/com/wildlifeplantracker/app/'
        'MainActivity.kt',
      ).readAsStringSync(),
      allOf(contains('"$channel"'), contains('"freeBytes"')),
    );
    expect(
      File('lib/core/platform/disk_space.dart').readAsStringSync(),
      allOf(contains("'$channel'"), contains("'freeBytes'")),
    );
  });
}
