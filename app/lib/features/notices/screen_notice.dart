import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A message for a screen to show once, as a snackbar in its own Scaffold
/// (D01-5, D02-50). A full-screen route posts it as it leaves for that
/// screen, so the snackbar shows in that screen's Scaffold and stays there:
/// it lifts the screen's buttons instead of covering them, and a route
/// pushed over the screen covers it rather than the other way round. Null
/// when there is nothing to show.
class ScreenNotice extends Notifier<String?> {
  @override
  String? build() => null;

  /// Asks the screen to show [message].
  void post(String message) => state = message;

  /// The waiting message, now cleared so it shows only once.
  String? take() {
    final message = state;
    state = null;
    return message;
  }
}

/// Home's notices, e.g. "Plan saved as version 1" (D01-5).
final homeNoticeProvider = NotifierProvider<ScreenNotice, String?>(
  ScreenNotice.new,
);

/// The Plan screen's notices: "Plan updated" and "Plan saved as version n"
/// (D02-50).
final planNoticeProvider = NotifierProvider<ScreenNotice, String?>(
  ScreenNotice.new,
);

/// Shows [noticeProvider]'s messages in the screen's own messenger. The
/// screen wraps its Scaffold in `ScaffoldMessenger(key: messengerKey, ...)`.
mixin ScreenNoticeHost<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  /// The notices this screen shows.
  NotifierProvider<ScreenNotice, String?> get noticeProvider;

  /// The key of the screen's own [ScaffoldMessenger].
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // Fires at once too, for a notice posted before this screen was built
    // (a wizard opened by a link, with no screen underneath).
    ref.listenManual<String?>(noticeProvider, (_, message) {
      if (message != null) _showNoticeAfterFrame();
    }, fireImmediately: true);
  }

  /// Shows the waiting notice once this frame is built: the listener can
  /// fire during a build, where neither the notice nor the messenger may
  /// change.
  void _showNoticeAfterFrame() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        final messenger = messengerKey.currentState;
        if (!mounted || messenger == null) return;
        final message = ref.read(noticeProvider.notifier).take();
        if (message == null) return;
        messenger.showSnackBar(SnackBar(content: Text(message)));
      })
      ..ensureVisualUpdate();
  }
}
