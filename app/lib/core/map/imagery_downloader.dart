// Saving a property's imagery for use with no signal (S03-28; MAP-11, O14,
// Q102), into S03-8's tile store (D20).
import 'dart:async';
import 'dart:math' as math;

import '../domain/map/geometry.dart';
import '../domain/map/tile_math.dart';
import 'base_layer.dart';
import 'tile_store.dart';

/// What one save fetches: [layer]'s tiles over a property (S03-28 AC2).
final class ImageryPlan {
  const ImageryPlan({required this.layer, required this.tiles});

  final BaseLayer layer;
  final TilePlan tiles;

  int get tileCount => tiles.tileCount;

  /// Whether the deepest levels were dropped to stay within
  /// [maxSavedTiles], so the most detailed imagery won't be saved.
  bool get droppedLevels => tiles.droppedLevels;

  int get deepestZoom => tiles.deepestZoom;
}

/// The plan for [area] on [layer] (S03-28 AC2): from [savedImageryMinZoom]
/// to the layer's `maxNativeZoom`, dropping the deepest levels when that is
/// more than [maxSavedTiles] tiles.
ImageryPlan imageryPlan(AreaGeometry area, BaseLayer layer) => ImageryPlan(
  layer: layer,
  tiles: planTiles(
    area,
    maxNativeZoom: layer.maxNativeZoom,
    minZoom: math.max(savedImageryMinZoom, layer.minZoom),
  ),
);

/// How far a save has got: [done] of [total] tiles (those already stored
/// count as done), with [failed] of them skipped and [bytesSaved] written.
final class ImageryProgress {
  const ImageryProgress({
    required this.done,
    required this.total,
    this.failed = 0,
    this.bytesSaved = 0,
  });

  final int done;
  final int total;
  final int failed;
  final int bytesSaved;

  @override
  bool operator ==(Object other) =>
      other is ImageryProgress &&
      other.done == done &&
      other.total == total &&
      other.failed == failed &&
      other.bytesSaved == bytesSaved;

  @override
  int get hashCode => Object.hash(done, total, failed, bytesSaved);

  @override
  String toString() =>
      'ImageryProgress($done of $total, $failed failed, $bytesSaved bytes)';
}

/// How a save ended.
final class ImagerySaveResult {
  const ImagerySaveResult({
    required this.total,
    required this.alreadyStored,
    required this.fetched,
    required this.failed,
    required this.bytesSaved,
    required this.stopped,
  });

  /// The tiles planned.
  final int total;

  /// Planned tiles the store already held, which weren't asked for.
  final int alreadyStored;

  /// Tiles asked for and answered (stored, or none there).
  final int fetched;

  /// Tiles that couldn't be loaded; skipped.
  final int failed;
  final int bytesSaved;

  /// Whether "Stop" ended it early.
  final bool stopped;

  @override
  String toString() =>
      'ImagerySaveResult($total planned, $alreadyStored stored, $fetched '
      'fetched, $failed failed, stopped: $stopped)';
}

/// Asks a running save to end: it ends before its next request, and what
/// is stored stays (S03-28 AC3).
final class StopSignal {
  var _stopped = false;

  bool get stopped => _stopped;

  void stop() => _stopped = true;
}

/// Saves a plan's tiles (S03-28 AC3). Widget tests use a fake.
abstract interface class ImageryDownloader {
  /// Fetches the planned tiles not yet stored, reporting [onProgress] as it
  /// goes, until done or [stop]. A tile that fails is skipped and counted.
  /// Never throws for a tile.
  Future<ImagerySaveResult> save(
    ImageryPlan plan, {
    void Function(ImageryProgress progress)? onProgress,
    StopSignal? stop,
  });
}

/// [ImageryDownloader] into the app's [TileStore]: the same files, the
/// same requests (a tile address and the application id as user agent,
/// nothing about the property; O13), at most [maxConcurrent] at once.
class TileStoreDownloader implements ImageryDownloader {
  TileStoreDownloader(
    this.store, {
    this.maxConcurrent = maxConcurrentTileRequests,
  });

  final TileStore store;
  final int maxConcurrent;

  @override
  Future<ImagerySaveResult> save(
    ImageryPlan plan, {
    void Function(ImageryProgress progress)? onProgress,
    StopSignal? stop,
  }) async {
    final layer = plan.layer;
    final total = plan.tileCount;
    final missing = <TileId>[];
    for (final tile in plan.tiles.tiles) {
      if (!await store.holds(layer.id, tile.z, tile.x, tile.y)) {
        missing.add(tile);
      }
    }
    final alreadyStored = total - missing.length;
    var done = alreadyStored;
    var fetched = 0;
    var failed = 0;
    var bytes = 0;
    void report() => onProgress?.call(
      ImageryProgress(
        done: done,
        total: total,
        failed: failed,
        bytesSaved: bytes,
      ),
    );
    report();

    var next = 0;
    Future<void> worker() async {
      while (next < missing.length && !(stop?.stopped ?? false)) {
        final tile = missing[next++];
        final saved = await store.fetchAndStore(layer, tile.z, tile.x, tile.y);
        if (saved == null) {
          failed++;
        } else {
          fetched++;
          bytes += saved;
        }
        done++;
        report();
      }
    }

    await Future.wait([
      for (var i = 0; i < math.min(maxConcurrent, missing.length); i++)
        worker(),
    ]);
    return ImagerySaveResult(
      total: total,
      alreadyStored: alreadyStored,
      fetched: fetched,
      failed: failed,
      bytesSaved: bytes,
      stopped: (stop?.stopped ?? false) && done < total,
    );
  }
}
