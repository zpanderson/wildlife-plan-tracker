// S07-9 AC2, AC15: the phone's screen as the tally keeps it on, for
// widget tests: every call is recorded, and nothing reaches the channel.
import 'package:wildlife_plan_tracker/core/platform/screen_awake.dart';

/// A [ScreenAwake] that records each call.
class FakeScreenAwake implements ScreenAwake {
  /// Each `keepOn` call's value, in order.
  final calls = <bool>[];

  /// Whether the screen is kept on now: the last call's value, false with
  /// none.
  bool get isOn => calls.isNotEmpty && calls.last;

  @override
  Future<void> keepOn(bool on) async => calls.add(on);
}
