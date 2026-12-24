/// The app's version (S03-20 AC4, RPT-5, Q78). Pure Dart.
///
/// It is the `version:` of `pubspec.yaml`, kept here because reading it at
/// run time would need a package the owner hasn't approved. Bump both
/// together: a unit test fails when they differ.
library;

/// The app's version as `pubspec.yaml` gives it: `<name>+<build>`.
const appVersion = '0.11.0+18';

/// [version] as the About screen shows it: "Version 0.1.0 (build 1)" for
/// `0.1.0+1`, and "Version 0.3.0" for `0.3.0`, which has no build number.
String formatAppVersion(String version) {
  final plus = version.indexOf('+');
  if (plus < 0) return 'Version $version';
  final name = version.substring(0, plus);
  final build = version.substring(plus + 1);
  return build.isEmpty ? 'Version $name' : 'Version $name (build $build)';
}
