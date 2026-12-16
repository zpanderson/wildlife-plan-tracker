// S07-9 AC15 (O76, D62): `ScreenAwake` is an interface with a fake for
// tests (test/support/screen_awake_fake.dart) and an adapter that calls one
// method on the app's own channel in MainActivity.kt, which sets and clears
// Android's FLAG_KEEP_SCREEN_ON: no permission and no package. The Kotlin
// can't be compiled here (no Android SDK; CI's APK build compiles it), so
// this reads it; the manual check is the diff.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/platform/screen_awake.dart';

import '../../support/screen_awake_fake.dart';

const _mainActivity =
    'android/app/src/main/kotlin/com/wildlifeplantracker/app/MainActivity.kt';
const _manifest = 'android/app/src/main/AndroidManifest.xml';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelScreenAwake.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('S07-9 AC15: the adapter calls one method, keepScreenOn, with "on", on '
      "the app's own channel", () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    const awake = ChannelScreenAwake();
    await awake.keepOn(true);
    await awake.keepOn(false);
    expect(
      ChannelScreenAwake.channelName,
      'com.wildlifeplantracker.app/screen_awake',
    );
    expect([for (final c in calls) c.method], ['keepScreenOn', 'keepScreenOn']);
    expect(
      [for (final c in calls) c.arguments],
      [
        {'on': true},
        {'on': false},
      ],
    );
  });

  test('S07-9 AC15: with no channel (another platform) or an error, nothing '
      'happens: the count goes on', () async {
    const awake = ChannelScreenAwake();
    await awake.keepOn(true);
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'boom');
    });
    await awake.keepOn(false);
  });

  test('S07-9 AC15: the fake records each call and says whether the screen '
      'is kept on', () async {
    final fake = FakeScreenAwake();
    expect(fake.isOn, isFalse);
    await fake.keepOn(true);
    expect(fake.isOn, isTrue);
    await fake.keepOn(false);
    expect(fake.isOn, isFalse);
    expect(fake.calls, [true, false]);
  });

  test("S07-9 AC15: MainActivity.kt's handler names the same channel and "
      'method, and sets and clears FLAG_KEEP_SCREEN_ON on the window', () {
    final kotlin = File(_mainActivity).readAsStringSync();
    expect(kotlin, contains('"${ChannelScreenAwake.channelName}"'));
    expect(kotlin, contains('"${ChannelScreenAwake.methodName}"'));
    expect(kotlin, contains('call.argument<Boolean>("on")'));
    expect(
      kotlin,
      contains(
        'window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)',
      ),
    );
    expect(
      kotlin,
      contains(
        'window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)',
      ),
    );
    expect(kotlin, contains('import android.view.WindowManager'));
  });

  test('S07-9 AC15 (O76): no permission and no package: the manifest has no '
      'WAKE_LOCK, and no wakelock package is a dependency', () {
    final manifest = File(_manifest).readAsStringSync();
    expect(manifest, isNot(contains('WAKE_LOCK')));
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('wakelock')));
    final lock = File('pubspec.lock').readAsStringSync();
    expect(lock, isNot(contains('wakelock')));
  });
}
