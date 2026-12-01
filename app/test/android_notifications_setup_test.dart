// S03-5 AC1 and AC11 are manual (CI builds the APK; the main session checks
// the run). These read the files to back the manual checks up: the
// packages, the manifest, Gradle, the icon, and that the reminder code
// uses no network.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _manifest = 'android/app/src/main/AndroidManifest.xml';
const _gradle = 'android/app/build.gradle.kts';

String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

String _withoutKotlinComments(String source) => source
    .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
    .replaceAll(RegExp(r'//[^\n]*'), '');

void main() {
  group('S03-5 AC1: packages and the Android project', () {
    test('S03-5 AC1: flutter_local_notifications and timezone are '
        'dependencies, pinned in pubspec.lock', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final lock = File('pubspec.lock').readAsStringSync();
      for (final name in ['flutter_local_notifications', 'timezone']) {
        expect(pubspec, contains(RegExp('^  $name: \\^', multiLine: true)));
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

    test('S03-5 AC1: the manifest declares POST_NOTIFICATIONS, '
        'RECEIVE_BOOT_COMPLETED and the plugin\'s receivers, and no '
        'exact-alarm permission (Q30)', () {
      final manifest = _withoutComments(File(_manifest).readAsStringSync());
      for (final permission in [
        'android.permission.POST_NOTIFICATIONS',
        'android.permission.RECEIVE_BOOT_COMPLETED',
      ]) {
        expect(
          manifest,
          contains('<uses-permission android:name="$permission" />'),
        );
      }
      expect(manifest, isNot(contains('SCHEDULE_EXACT_ALARM')));
      expect(manifest, isNot(contains('USE_EXACT_ALARM')));
      const plugin = 'com.dexterous.flutterlocalnotifications';
      expect(
        manifest,
        contains(
          RegExp(
            r'<receiver\s+android:exported="false"\s+'
            'android:name="$plugin.ScheduledNotificationReceiver" />',
          ),
        ),
      );
      final boot = RegExp(
        r'<receiver\s+android:exported="false"\s+'
        'android:name="$plugin.ScheduledNotificationBootReceiver">'
        r'(.*?)</receiver>',
        dotAll: true,
      ).firstMatch(manifest);
      expect(boot, isNotNull);
      for (final action in [
        'android.intent.action.BOOT_COMPLETED',
        'android.intent.action.MY_PACKAGE_REPLACED',
        'android.intent.action.QUICKBOOT_POWERON',
        'com.htc.intent.action.QUICKBOOT_POWERON',
      ]) {
        expect(
          boot!.group(1),
          contains('<action android:name="$action" />'),
          reason: action,
        );
      }
    });

    test('S03-5 AC1: Gradle enables core library desugaring and compiles '
        'against API 37 or later', () {
      final gradle = _withoutKotlinComments(File(_gradle).readAsStringSync());
      expect(gradle, contains('isCoreLibraryDesugaringEnabled = true'));
      expect(
        gradle,
        contains(
          'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")',
        ),
      );
      expect(
        gradle,
        contains('compileSdk = maxOf(flutter.compileSdkVersion, 37)'),
      );
      expect(gradle, contains('minSdk = 24'));
    });

    test('S03-5 AC1: the small icon exists and release builds keep it', () {
      final scheduler = File('lib/core/platform/notification_scheduler.dart')
          .readAsStringSync();
      final name = RegExp(r"const _smallIcon = '(\w+)';")
          .firstMatch(scheduler)!
          .group(1)!;
      expect(
        File('android/app/src/main/res/drawable/$name.xml').existsSync(),
        isTrue,
      );
      expect(
        File('android/app/src/main/res/raw/keep.xml').readAsStringSync(),
        contains('tools:keep="@drawable/$name"'),
      );
    });
  });

  test('S03-5 AC11: the reminder code uses no network API and no Google '
      'service', () {
    final files = [
      ...Directory('lib/core/domain/reminders')
          .listSync()
          .whereType<File>()
          .map((f) => f.path),
      'lib/core/data/reminder_sync.dart',
      'lib/core/platform/notification_scheduler.dart',
      'lib/core/app/notifications.dart',
    ];
    final banned = RegExp(
      r"import '(dart:io|package:http/|package:googleapis|"
      r'package:google_sign_in|package:url_launcher|[./]*platform/network_check'
      r'|[./]*platform/link_opener)',
    );
    for (final path in files) {
      final source = File(path).readAsStringSync();
      expect(banned.hasMatch(source), isFalse, reason: path);
      expect(source, isNot(contains('HttpClient')), reason: path);
    }
  });
}
