import 'package:flutter/services.dart';

/// How much space is free on the phone (S03-26 AC5). Unit tests use a fake.
abstract interface class DiskSpace {
  /// The bytes free for the app on the storage that holds [path], or null
  /// when it can't be told; a restore then relies on a write failing with
  /// "No space left on device".
  Future<int?> freeBytes(String path);
}

/// [DiskSpace] on Android's `StatFs`, through the app's own channel in
/// `MainActivity.kt`. Anywhere else, or on any error, it can't tell.
class ChannelDiskSpace implements DiskSpace {
  const ChannelDiskSpace();

  static const _channel = MethodChannel(
    'com.wildlifeplantracker.app/disk_space',
  );

  @override
  Future<int?> freeBytes(String path) async {
    try {
      return await _channel.invokeMethod<int>('freeBytes', {'path': path});
    } on Object {
      return null;
    }
  }
}
