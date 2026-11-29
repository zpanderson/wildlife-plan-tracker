import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A message for Home to show once, as a snackbar in its own Scaffold
/// (D01-5). A full-screen route posts it just before going Home, so the
/// snackbar lifts Home's "Log work" button instead of covering it, as
/// "Entry saved" does. Null when there is nothing to show.
class HomeNotice extends Notifier<String?> {
  @override
  String? build() => null;

  /// Asks Home to show [message].
  void post(String message) => state = message;

  /// The waiting message, now cleared so it shows only once.
  String? take() {
    final message = state;
    state = null;
    return message;
  }
}

final homeNoticeProvider = NotifierProvider<HomeNotice, String?>(
  HomeNotice.new,
);
