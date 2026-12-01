import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app_version.dart';

void main() {
  test('S03-20 AC4: appVersion equals the version in pubspec.yaml, so the two cannot drift', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();
    final line = pubspec.singleWhere((l) => l.startsWith('version:'));
    final version = line.substring('version:'.length).trim();
    expect(version, isNotEmpty);
    expect(
      appVersion,
      version,
      reason: 'Bump appVersion in lib/core/app_version.dart with pubspec.yaml',
    );
  });

  test('S03-20 AC4: "0.1.0+1" reads "Version 0.1.0 (build 1)"', () {
    expect(formatAppVersion('0.1.0+1'), 'Version 0.1.0 (build 1)');
  });

  test('S03-20 AC4: "0.3.0" reads "Version 0.3.0"', () {
    expect(formatAppVersion('0.3.0'), 'Version 0.3.0');
  });
}
