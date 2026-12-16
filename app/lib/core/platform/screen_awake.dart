import 'package:flutter/services.dart';

/// Keeps the phone's screen on while the tally shows (S07-9 AC2, AC15;
/// D62, O76): a spotlight count is tallied for an hour or two with the
/// phone in one hand, and the screen mustn't go dark between deer. Widget
/// tests use a fake.
abstract interface class ScreenAwake {
  /// Keeps the screen on while [on] is true; with false, the screen sleeps
  /// as the phone's settings say again.
  Future<void> keepOn(bool on);
}

/// [ScreenAwake] on Android's `FLAG_KEEP_SCREEN_ON`, set and cleared on the
/// app's window through the app's own channel in `MainActivity.kt` (O76):
/// no permission and no package. The flag holds only while the app's
/// window shows. Anywhere else, or on any error, nothing happens: the
/// screen sleeps as usual, and the count goes on.
class ChannelScreenAwake implements ScreenAwake {
  const ChannelScreenAwake();

  /// The channel's name, as `MainActivity.kt` names it.
  static const channelName = 'com.wildlifeplantracker.app/screen_awake';

  /// The one method, with its argument `on` (a bool).
  static const methodName = 'keepScreenOn';

  static const _channel = MethodChannel(channelName);

  @override
  Future<void> keepOn(bool on) async {
    try {
      await _channel.invokeMethod<void>(methodName, {'on': on});
    } on Object {
      // No channel (a test, another platform) or a failure: the screen
      // sleeps as the phone's settings say.
    }
  }
}
