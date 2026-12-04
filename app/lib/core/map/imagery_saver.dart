// The save of a property's imagery that is under way (S03-28 AC5): it
// outlives Property details, and ends when the app does.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'imagery_downloader.dart';
import 'map_providers.dart';

/// The downloader saves use. Widget tests override it with a fake.
final imageryDownloaderProvider = Provider<ImageryDownloader>(
  (ref) => TileStoreDownloader(ref.watch(tileStoreProvider)),
);

/// A save of property [propertyId]'s imagery: under way while [result] is
/// null, then finished until its message has been shown.
final class ImagerySaving {
  const ImagerySaving({
    required this.propertyId,
    required this.progress,
    this.result,
    this.stopping = false,
  });

  final String propertyId;
  final ImageryProgress progress;

  /// "Stop" was tapped, and the open requests haven't ended yet (S04-24
  /// AC3).
  final bool stopping;

  /// How it ended; null while it runs.
  final ImagerySaveResult? result;

  bool get running => result == null;
}

/// One save at a time, for the whole app (the tile store is shared). It
/// runs while the app is open, whatever screen shows, and never in the
/// background: when the app closes, the provider is disposed and the save
/// stops before its next request (S03-28 AC5). Saving again fetches only
/// what is missing (AC3).
class ImagerySaver extends Notifier<ImagerySaving?> {
  StopSignal? _stop;

  @override
  ImagerySaving? build() {
    ref.onDispose(() => _stop?.stop());
    return null;
  }

  /// Whether a save is under way.
  bool get isRunning => state?.running ?? false;

  /// Starts saving [plan] for property [propertyId]; false when a save is
  /// already under way.
  bool start(String propertyId, ImageryPlan plan) {
    if (isRunning) return false;
    final stop = _stop = StopSignal();
    state = ImagerySaving(
      propertyId: propertyId,
      progress: ImageryProgress(done: 0, total: plan.tileCount),
    );
    unawaited(_run(propertyId, plan, stop));
    return true;
  }

  Future<void> _run(
    String propertyId,
    ImageryPlan plan,
    StopSignal stop,
  ) async {
    final downloader = ref.read(imageryDownloaderProvider);
    var last = ImageryProgress(done: 0, total: plan.tileCount);
    ImagerySaveResult result;
    try {
      result = await downloader.save(
        plan,
        stop: stop,
        onProgress: (progress) {
          last = progress;
          if (ref.mounted && identical(_stop, stop)) {
            state = ImagerySaving(
              propertyId: propertyId,
              progress: progress,
              stopping: stop.stopped,
            );
          }
        },
      );
    } on Object {
      // The downloader skips failed tiles; anything else ends the save
      // with what is left counted as failed.
      result = ImagerySaveResult(
        total: last.total,
        alreadyStored: 0,
        fetched: last.done - last.failed,
        failed: last.total - last.done + last.failed,
        bytesSaved: last.bytesSaved,
        stopReason: stop.stopped ? ImagerySaveStop.user : null,
      );
    }
    if (!ref.mounted || !identical(_stop, stop)) return;
    _stop = null;
    state = ImagerySaving(
      propertyId: propertyId,
      progress: last,
      result: result,
    );
  }

  /// "Stop": the save starts no further request, and reads "Stopping…"
  /// until the open ones end (S04-24 AC3); what is stored stays.
  void stop() {
    final stop = _stop;
    final saving = state;
    if (stop == null || stop.stopped) return;
    stop.stop();
    if (saving != null && saving.running) {
      state = ImagerySaving(
        propertyId: saving.propertyId,
        progress: saving.progress,
        stopping: true,
      );
    }
  }

  /// The finished save's message has been shown (or isn't needed).
  void acknowledge() {
    if (state?.result != null) state = null;
  }
}

/// The save under way, or just finished (S03-28 AC4, AC5).
final imagerySaverProvider = NotifierProvider<ImagerySaver, ImagerySaving?>(
  ImagerySaver.new,
);
