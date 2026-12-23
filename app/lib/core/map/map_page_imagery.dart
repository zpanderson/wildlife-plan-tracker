// The imagery of the report's maps (S13-3, S13-4; map-work.md 4.6; D20,
// D93): their tiles, from the tile store, with those it lacks fetched before
// the build renders. Never throws and never waits past its limit: whatever
// is missing then, the page does without.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../domain/map/tile_math.dart';
import '../domain/report/report_map.dart';
import 'base_layer.dart';
import 'imagery_downloader.dart';
import 'tile_store.dart';

/// The page's imagery as a build uses it: the layer with the tiles this
/// phone has, and those tiles' bytes.
final class MapPageTiles {
  const MapPageTiles(this.imagery, this.bytes);

  final MapImagery imagery;
  final Map<TileId, Uint8List> bytes;
}

/// [layer] as the page's layout reads it, with the tiles [onPhone].
MapImagery mapImageryOf(
  BaseLayer layer, {
  Iterable<TileId> onPhone = const [],
}) => MapImagery(
  attribution: layer.attribution,
  minZoom: layer.minZoom,
  maxNativeZoom: layer.maxNativeZoom,
  tileSize: layer.tileSize,
  onPhone: onPhone,
);

/// Gets a map page's tiles.
class MapPageImagery {
  MapPageImagery({
    required this.store,
    required this.downloader,
    required this.layer,
    this.limit = maxSaveSilence,
  });

  final TileStore store;

  /// Fetches as "Save imagery for offline use" does: two requests at a
  /// time, ending when they keep failing or the phone is full.
  final ImageryDownloader downloader;

  /// The layer every map uses.
  final Future<BaseLayer> Function() layer;

  /// The longest a build waits for the page's tiles, answers or not (O41's
  /// 60 seconds).
  final Duration limit;

  /// [map]'s tiles that are on this phone once the missing ones have been
  /// fetched, as far as they could be within [limit] or before [stopped]
  /// completes. Null when the layer can't be read.
  Future<MapPageTiles?> tilesFor(ReportMap map, {Future<void>? stopped}) async {
    try {
      final layer = await this.layer();
      final wanted = mapImageryOf(layer).tilesFor(map);
      // Read first: a stored file that isn't an image goes, and is then
      // fetched again (S04-23 AC3).
      var bytes = await _read(layer, wanted);
      if (bytes.length < wanted.length) {
        await _fetch(layer, wanted, stopped);
        bytes = await _read(layer, wanted);
      }
      return MapPageTiles(mapImageryOf(layer, onPhone: bytes.keys), bytes);
    } on Object {
      return null;
    }
  }

  /// Whether a map page made now, with no signal, would have imagery.
  Future<bool> isOnPhone(ReportMap map) async {
    final layer = await this.layer();
    for (final tile in mapImageryOf(layer).neededFor(map)) {
      if (!await store.holds(layer.id, tile.z, tile.x, tile.y)) return false;
    }
    return true;
  }

  Future<Map<TileId, Uint8List>> _read(
    BaseLayer layer,
    List<TileId> tiles,
  ) async => {
    for (final tile in tiles)
      tile: ?await store.read(layer.id, tile.z, tile.x, tile.y),
  };

  Future<void> _fetch(
    BaseLayer layer,
    List<TileId> tiles,
    Future<void>? stopped,
  ) async {
    final stop = StopSignal();
    final done = Completer<void>();
    void end() {
      if (!done.isCompleted) done.complete();
    }

    final timer = Timer(limit, end);
    unawaited(stopped?.then((_) => end()));
    unawaited(
      downloader
          .save(
            ImageryPlan(
              layer: layer,
              tiles: TilePlan(
                tiles: tiles,
                minZoom: tiles.map((tile) => tile.z).reduce(math.min),
                deepestZoom: tiles.map((tile) => tile.z).reduce(math.max),
                maxNativeZoom: layer.maxNativeZoom,
              ),
            ),
            stop: stop,
          )
          .then((_) => end(), onError: (Object _) => end()),
    );
    await done.future;
    timer.cancel();
    // Requests still open end by themselves, and no other starts.
    stop.stop();
  }
}
