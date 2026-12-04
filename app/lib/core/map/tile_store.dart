// The app's own tile store (S03-8 AC12; MAP-10, M7, D20).
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../domain/map/tile_math.dart';
import 'base_layer.dart';
import 'tile_source.dart';

/// The most the store keeps: 500 MB (O13). Start-up removes the least
/// recently used tiles until the store fits (MB is 1,000,000 bytes, as in
/// the app's other sizes).
const maxTileStoreBytes = 500 * 1000 * 1000;

/// How old a stored tile may get before it is fetched again while online.
/// Its age never stops it being shown (M7). USGS's imagery is refreshed
/// every year or two, so a month keeps it current without asking again for
/// every tile every day (the service says `max-age=86400`).
const tileRefreshAge = Duration(days: 30);

/// How long one tile request may take before it counts as failed.
const tileRequestTimeout = Duration(seconds: 20);

/// The user agent of every tile request: the application id, and nothing
/// about the property, its features or the phone's position (O13, NFR-7).
const tileUserAgent = 'com.wildlifeplantracker.app';

/// The folder under the app support folder that holds the tiles.
const tileFolderName = 'map_tiles';

/// What [TileStore.fetchAndStore] did with one tile (S04-23 AC1): stored,
/// none there, the request failed, or the write failed. A save tells them
/// apart to know when it can't go on (S04-24).
sealed class TileSaveResult {
  const TileSaveResult();
}

/// The tile was fetched and written to the store: [size] bytes.
final class TileStored extends TileSaveResult {
  const TileStored(this.size);

  final int size;

  @override
  bool operator ==(Object other) => other is TileStored && other.size == size;

  @override
  int get hashCode => size.hashCode;

  @override
  String toString() => 'TileStored($size)';
}

/// The server has no tile there (a 404): it answered, and there is
/// nothing to store.
final class TileNoneThere extends TileSaveResult {
  const TileNoneThere();

  @override
  bool operator ==(Object other) => other is TileNoneThere;

  @override
  int get hashCode => (TileNoneThere).hashCode;

  @override
  String toString() => 'TileNoneThere()';
}

/// No usable answer: no connection, a timeout, another status, or a body
/// that isn't an image (S04-23 AC2). Nothing was stored.
final class TileRequestFailed extends TileSaveResult {
  const TileRequestFailed();

  @override
  bool operator ==(Object other) => other is TileRequestFailed;

  @override
  int get hashCode => (TileRequestFailed).hashCode;

  @override
  String toString() => 'TileRequestFailed()';
}

/// The server answered with the tile, but it couldn't be written (a full
/// disk), so it isn't held (D03-180).
final class TileWriteFailed extends TileSaveResult {
  const TileWriteFailed();

  @override
  bool operator ==(Object other) => other is TileWriteFailed;

  @override
  int get hashCode => (TileWriteFailed).hashCode;

  @override
  String toString() => 'TileWriteFailed()';
}

/// A tile as fetched, and whether it was written to the store. A tile that
/// couldn't be written (a full disk) still shows this time, but isn't held
/// (D03-180).
typedef _Fetched = ({TileResult result, bool stored});

/// How stale a tile's "last used" time may get before reading it updates
/// it, so reads don't write to the disk each time.
const _touchAfter = Duration(hours: 1);

/// Tiles as files, `map_tiles/<layer id>/<z>/<x>/<y>` under the app support
/// folder, shown from the store first (M7, D20):
///
/// - A stored tile is always shown, whatever its age and whatever headers
///   came with it. Its age (the file's modified time, set when it was
///   fetched) only decides whether it is fetched again, in the background,
///   while online.
/// - A tile not stored is fetched; offline it is blank and reported as
///   failed (S03-8 AC8).
/// - Only a JPEG or a PNG is stored or shown ([isTileImage]): an answer
///   that isn't one is a failed request, and a stored file that isn't one
///   (kept by an earlier version) is deleted when read and fetched again
///   as if missing (S04-23 AC2, AC3).
/// - A tile is written to a temporary name and then renamed, so a crash
///   never leaves half a tile. One that can't be written (a full disk)
///   still shows this time, isn't held, and is fetched again next time;
///   a save counts it as failed (D03-180).
/// - The file's access time records when it was last used, for
///   [trimToCap].
///
/// It is local state: never in the database, a backup, an export or sync.
/// Android's "Clear cache" doesn't reach it; Property details' "Clear
/// saved imagery" does ([clear]).
class TileStore implements TileSource, SavedImagery {
  TileStore({
    required this.client,
    required this.supportFolder,
    required this.clock,
    this.maxBytes = maxTileStoreBytes,
    this.refreshAge = tileRefreshAge,
    this.timeout = tileRequestTimeout,
    this.userAgent = tileUserAgent,
  });

  final http.Client client;

  /// The app support folder; the store is its `map_tiles/` folder.
  final Future<Directory> Function() supportFolder;
  final DateTime Function() clock;

  /// The store's cap in bytes; [trimToCap] removes tiles beyond it.
  final int maxBytes;
  final Duration refreshAge;
  final Duration timeout;
  final String userAgent;

  final _inFlight = <String, Future<_Fetched>>{};
  final _random = Random();

  /// The store's folder (it may not exist yet).
  Future<Directory> root() async =>
      Directory(p.join((await supportFolder()).path, tileFolderName));

  /// The file of tile [z]/[x]/[y] of the layer [layerId]. The id is checked
  /// by the base layer parser (`layerIdPattern`), so it is a plain folder
  /// name.
  Future<File> fileFor(String layerId, int z, int x, int y) async {
    if (!layerIdPattern.hasMatch(layerId) || z < 0 || x < 0 || y < 0) {
      throw ArgumentError('Not a tile: $layerId/$z/$x/$y');
    }
    return File(p.join((await root()).path, layerId, '$z', '$x', '$y'));
  }

  /// The stored tile [z]/[x]/[y] of [layerId], or null; it never asks the
  /// server. For the report's map and other readers (RPT-6). A stored file
  /// that isn't an image is deleted, and is null (S04-23 AC3).
  Future<Uint8List?> read(String layerId, int z, int x, int y) async {
    try {
      final file = await fileFor(layerId, z, x, y);
      final bytes = await file.readAsBytes();
      if (isTileImage(bytes)) return bytes;
      await _deleteNotImage(file, bytes);
      return null;
    } on FileSystemException {
      return null;
    }
  }

  /// Deletes [file], read as [bytes], when it isn't an image: kept by a
  /// version before S04-23 checked the first bytes (observation 146). An
  /// empty file is left to [holds] and the write that replaces it.
  Future<void> _deleteNotImage(File file, Uint8List bytes) async {
    if (bytes.isEmpty) return;
    try {
      await file.delete();
    } on FileSystemException {
      // Still not shown; the next read tries again.
    }
  }

  @override
  Future<TileResult> tile(BaseLayer layer, int z, int x, int y) async {
    final File file;
    try {
      file = await fileFor(layer.id, z, x, y);
    } on Object {
      return const TileResult.failed();
    }
    final stored = await _readStored(file);
    if (stored != null) {
      if (clock().difference(stored.modified) >= refreshAge) {
        // Fetched again in the background; the stored tile shows now, and
        // a failure changes nothing.
        unawaited(_fetch(layer, z, x, y, file));
      }
      return TileResult.stored(stored.bytes);
    }
    return (await _fetch(layer, z, x, y, file)).result;
  }

  /// The stored tile's bytes and when it was fetched, or null when there is
  /// none (or it can't be read). Marks it used.
  Future<({Uint8List bytes, DateTime modified})?> _readStored(File file) async {
    try {
      final stat = await file.stat();
      if (stat.type != FileSystemEntityType.file) return null;
      final bytes = await file.readAsBytes();
      if (!isTileImage(bytes)) {
        // Not an image (S04-23 AC3): fetched again as if missing.
        await _deleteNotImage(file, bytes);
        return null;
      }
      final now = clock();
      if (now.difference(stat.accessed) >= _touchAfter) {
        try {
          await file.setLastAccessed(now);
        } on FileSystemException {
          // Only the least-recently-used order suffers.
        }
      }
      return (bytes: bytes, modified: stat.modified);
    } on FileSystemException {
      return null;
    }
  }

  /// Whether tile [z]/[x]/[y] of [layerId] is stored, whatever its age. It
  /// never asks the server and doesn't mark the tile used (S03-28 AC3).
  Future<bool> holds(String layerId, int z, int x, int y) async {
    try {
      final stat = await (await fileFor(layerId, z, x, y)).stat();
      return stat.type == FileSystemEntityType.file && stat.size > 0;
    } on Object {
      return false;
    }
  }

  /// Fetches tile [z]/[x]/[y] of [layer] and stores it as a viewed tile is
  /// stored: the same file, written to a temporary name and renamed, with
  /// the same request (S03-28 AC3). What happened (S04-23 AC1): stored,
  /// with its size; none there (the server has no tile there); the request
  /// failed; or the write failed (a full disk), so it isn't held
  /// (D03-180). A tile with no file name (not a tile of a layer the app
  /// knows) asks nothing and is a failed request. Never throws.
  Future<TileSaveResult> fetchAndStore(
    BaseLayer layer,
    int z,
    int x,
    int y,
  ) async {
    final File file;
    try {
      file = await fileFor(layer.id, z, x, y);
    } on Object {
      return const TileRequestFailed();
    }
    final (:result, :stored) = await _fetch(layer, z, x, y, file);
    if (result.fetch == TileFetch.failed) return const TileRequestFailed();
    final bytes = result.bytes;
    if (bytes == null) return const TileNoneThere();
    return stored ? TileStored(bytes.length) : const TileWriteFailed();
  }

  /// Completes when every request under way, background ones included, has
  /// finished.
  Future<void> settled() => Future.wait(_inFlight.values.toList());

  /// One request per tile at a time.
  Future<_Fetched> _fetch(BaseLayer layer, int z, int x, int y, File file) =>
      _inFlight[file.path] ??= _download(layer.tileUri(z, x, y), file)
          .whenComplete(() {
            // A block, not `=>`: returning the removed future would make this
            // future wait for itself.
            _inFlight.remove(file.path);
          });

  Future<_Fetched> _download(Uri uri, File file) async {
    const failed = (result: TileResult.failed(), stored: false);
    final http.Response response;
    try {
      // Only the tile's address and the user agent leave the phone.
      response = await client
          .get(uri, headers: {'User-Agent': userAgent})
          .timeout(timeout);
    } on Object {
      return failed;
    }
    if (response.statusCode == HttpStatus.notFound) {
      // The server has no tile here (outside its coverage): blank, but the
      // server was reached. Nothing to store.
      return (
        result: const TileResult(null, TileFetch.succeeded),
        stored: false,
      );
    }
    final contentType = response.headers['content-type'] ?? '';
    final bytes = response.bodyBytes;
    if (response.statusCode != HttpStatus.ok ||
        !contentType.toLowerCase().startsWith('image/') ||
        !isTileImage(bytes)) {
      // An error page or a captive portal's page is never stored, even
      // when it claims to be an image (S04-23 AC2): it is a failed
      // request, and the next view asks again.
      return failed;
    }
    // The server answered with the tile, so it shows whether or not it can
    // be written; only a written tile is held (D03-180).
    final stored = await _write(file, bytes);
    return (result: TileResult(bytes, TileFetch.succeeded), stored: stored);
  }

  /// Writes [bytes] to a temporary name beside [file] and renames it, then
  /// stamps it as fetched and used now. Whether the tile is now in [file]:
  /// a failure (a full disk) leaves no new file and no temporary one, and
  /// is false (D03-180).
  Future<bool> _write(File file, Uint8List bytes) async {
    final temp = File(
      '${file.path}.${_random.nextInt(1 << 32).toRadixString(16)}.tmp',
    );
    try {
      await file.parent.create(recursive: true);
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
    } on FileSystemException {
      try {
        if (await temp.exists()) await temp.delete();
      } on FileSystemException {
        // Removed with the other leftovers by the next trim.
      }
      return false;
    }
    try {
      final now = clock();
      await file.setLastModified(now);
      await file.setLastAccessed(now);
    } on FileSystemException {
      // The tile is stored; only its age and the least-recently-used order
      // are off.
    }
    return true;
  }

  /// Removes leftover temporary files, then the least recently used tiles
  /// until the store is at most [maxBytes] (S03-8 AC12). Run at start-up.
  Future<void> trimToCap() async {
    final folder = await root();
    if (!await folder.exists()) return;
    final tiles = <({File file, int size, DateTime used})>[];
    var total = 0;
    await for (final entity in folder.list(recursive: true)) {
      if (entity is! File) continue;
      try {
        if (entity.path.endsWith('.tmp')) {
          await entity.delete();
          continue;
        }
        final stat = await entity.stat();
        tiles.add((file: entity, size: stat.size, used: stat.accessed));
        total += stat.size;
      } on FileSystemException {
        continue;
      }
    }
    if (total <= maxBytes) return;
    tiles.sort((a, b) => a.used.compareTo(b.used));
    for (final tile in tiles) {
      if (total <= maxBytes) break;
      try {
        await tile.file.delete();
        total -= tile.size;
      } on FileSystemException {
        continue;
      }
    }
  }

  @override
  Future<int> sizeBytes() async {
    final folder = await root();
    if (!await folder.exists()) return 0;
    var total = 0;
    await for (final entity in folder.list(recursive: true)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } on FileSystemException {
          continue;
        }
      }
    }
    return total;
  }

  @override
  Future<void> clear() async {
    final folder = await root();
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}
